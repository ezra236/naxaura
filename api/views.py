# api/views.py
from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework import status, permissions
from django.contrib.auth import authenticate, get_user_model
from django.utils import timezone
from django.conf import settings
from .serializers import SignupSerializer, SigninSerializer
from .models import Device, RefreshToken, OTP
from .auth_utils import create_access_token, create_refresh_token, store_refresh_token, create_otp_for_user
from .tasks import send_email_template
from django_redis import get_redis_connection
from datetime import timedelta

User = get_user_model()

redis_client = get_redis_connection("default")

def _brute_force_check(username_or_ip):
    key = f"bf:{username_or_ip}"
    attempts = redis_client.get(key)
    if attempts is None:
        return 0
    return int(attempts)

def _brute_force_register_attempt(username_or_ip):
    key = f"bf:{username_or_ip}"
    ttl = settings.BRUTE_FORCE_WINDOW
    current = redis_client.incr(key)
    if current == 1:
        redis_client.expire(key, ttl)
    return current

def _brute_force_clear(username_or_ip):
    key = f"bf:{username_or_ip}"
    redis_client.delete(key)

class SignupView(APIView):
    permission_classes = (permissions.AllowAny,)
    def post(self, request):
        serializer = SignupSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        user = serializer.save()
        # (Optionally) send welcome email
        context = {'app_icon_path': '/static/email/icon.png'}
        send_email_template.delay('Welcome to Naxasp', user.email, 'email/welcome.html', context, user.id)
        return Response({'detail':'User created'}, status=status.HTTP_201_CREATED)

class SigninView(APIView):
    permission_classes = (permissions.AllowAny,)
    def post(self, request):
        serializer = SigninSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        username = serializer.validated_data['username']
        password = serializer.validated_data['password']
        device_identifier = serializer.validated_data['device_identifier']
        device_name = serializer.validated_data.get('device_name', '')

        ip = request.META.get('REMOTE_ADDR', 'unknown')
        bf_key = f"{username}:{ip}"

        if _brute_force_check(bf_key) >= settings.BRUTE_FORCE_MAX_ATTEMPTS:
            return Response({'detail':'Too many failed attempts'}, status=status.HTTP_429_TOO_MANY_REQUESTS)

        user = authenticate(request, username=username, password=password)
        if user is None:
            _brute_force_register_attempt(bf_key)
            return Response({'detail':'Invalid credentials'}, status=status.HTTP_401_UNAUTHORIZED)

        _brute_force_clear(bf_key)

        device, created = Device.objects.get_or_create(user=user, device_identifier=device_identifier, defaults={'name':device_name})
        if not device.is_trusted:
            # New device or untrusted: create OTP and send email, return pending state
            otp = create_otp_for_user(user, 'new_device', device_identifier=device_identifier, ttl_seconds=600)
            context = {'code': otp.code, 'device_name': device_name, 'app_icon_path': '/static/email/icon.png'}
            send_email_template.delay('Naxasp - New device verification', user.email, 'email/new_device_otp.html', context, user.id)
            return Response({'detail':'verification_required','otp_ttl_seconds':600}, status=status.HTTP_202_ACCEPTED)

        # Trusted device -> issue tokens
        access = create_access_token(user)
        raw_refresh = create_refresh_token()
        store_refresh_token(user, device, raw_refresh)
        return Response({
            'access': access,
            'refresh': raw_refresh,
            'user': {'id': user.id, 'username': user.username}
        })

class VerifyNewDeviceView(APIView):
    permission_classes = (permissions.AllowAny,)
    def post(self, request):
        user = None
        username = request.data.get('username')
        code = request.data.get('code')
        device_identifier = request.data.get('device_identifier')
        try:
            user = User.objects.get(username=username)
        except User.DoesNotExist:
            return Response({'detail':'Invalid'}, status=status.HTTP_400_BAD_REQUEST)
        # find OTP
        try:
            otp = OTP.objects.get(user=user, code=code, purpose='new_device', consumed=False, device_identifier=device_identifier)
        except OTP.DoesNotExist:
            return Response({'detail':'Invalid code'}, status=status.HTTP_400_BAD_REQUEST)
        if otp.expires_at < timezone.now():
            return Response({'detail':'Code expired'}, status=status.HTTP_400_BAD_REQUEST)
        otp.consumed = True
        otp.save()
        # mark device trusted
        device, _ = Device.objects.get_or_create(user=user, device_identifier=device_identifier)
        device.is_trusted = True
        device.save()
        # Issue tokens
        access = create_access_token(user)
        raw_refresh = create_refresh_token()
        store_refresh_token(user, device, raw_refresh)
        return Response({'access':access, 'refresh':raw_refresh})

class RefreshTokenView(APIView):
    permission_classes = (permissions.AllowAny,)
    def post(self, request):
        raw = request.data.get('refresh')
        if not raw:
            return Response({'detail':'missing'}, status=status.HTTP_400_BAD_REQUEST)
        # find matching RefreshToken row by checking hashed ones (inefficient if many; index by id in token in real impl)
        valid = None
        for rt in RefreshToken.objects.filter(revoked=False, expires_at__gt=timezone.now()):
            if rt.check_token(raw):
                valid = rt
                break
        if not valid:
            return Response({'detail':'invalid refresh token'}, status=status.HTTP_401_UNAUTHORIZED)
        user = valid.user
        access = create_access_token(user)
        # optionally rotate refresh token for extra security
        new_raw = create_refresh_token()
        valid.revoked = True
        valid.save()
        new_rt = store_refresh_token(user, valid.device, new_raw)
        return Response({'access':access, 'refresh':new_raw})

class LogoutView(APIView):
    def post(self, request):
        # expects 'refresh' token to revoke single device refresh token
        raw = request.data.get('refresh')
        if not raw:
            return Response({'detail':'missing'}, status=status.HTTP_400_BAD_REQUEST)
        for rt in RefreshToken.objects.filter(revoked=False):
            if rt.check_token(raw):
                rt.revoked = True
                rt.save()
                return Response({'detail':'revoked'})
        return Response({'detail':'not found'}, status=status.HTTP_404_NOT_FOUND)

class LogoutAllView(APIView):
    def post(self, request):
        # expects authenticated user context (could be done using access token)
        user_id = request.data.get('user_id')
        try:
            user = User.objects.get(id=user_id)
        except User.DoesNotExist:
            return Response({'detail':'invalid'})
        RefreshToken.objects.filter(user=user).update(revoked=True)
        return Response({'detail':'all sessions revoked'})

class PasswordResetRequestView(APIView):
    permission_classes = (permissions.AllowAny,)
    def post(self, request):
        email = request.data.get('email')
        try:
            user = User.objects.get(email=email)
        except User.DoesNotExist:
            # don't leak
            return Response({'detail':'ok'})
        otp = create_otp_for_user(user, 'password_reset', ttl_seconds=600)
        context = {'code': otp.code, 'app_icon_path': '/static/email/icon.png'}
        send_email_template.delay('Naxasp - Password reset code', user.email, 'email/password_reset.html', context, user.id)
        return Response({'detail':'ok'})

class PasswordResetVerifyView(APIView):
    permission_classes = (permissions.AllowAny,)
    def post(self, request):
        email = request.data.get('email')
        code = request.data.get('code')
        try:
            user = User.objects.get(email=email)
        except User.DoesNotExist:
            return Response({'detail':'invalid'}, status=status.HTTP_400_BAD_REQUEST)
        try:
            otp = OTP.objects.get(user=user, code=code, purpose='password_reset', consumed=False)
        except OTP.DoesNotExist:
            return Response({'detail':'invalid'}, status=status.HTTP_400_BAD_REQUEST)
        if otp.expires_at < timezone.now():
            return Response({'detail':'expired'}, status=status.HTTP_400_BAD_REQUEST)
        otp.consumed = True
        otp.save()
        return Response({'detail':'verified'})

class PasswordResetConfirmView(APIView):
    permission_classes = (permissions.AllowAny,)
    def post(self, request):
        email = request.data.get('email')
        new_password = request.data.get('new_password')
        try:
            user = User.objects.get(email=email)
        except User.DoesNotExist:
            return Response({'detail':'invalid'}, status=status.HTTP_400_BAD_REQUEST)
        user.set_password(new_password)
        user.save()
        return Response({'detail':'password set'})

class TokenVerifyView(APIView):
    permission_classes = (permissions.AllowAny,)
    def post(self, request):
        token = request.data.get('token')
        import jwt
        try:
            payload = jwt.decode(token, settings.JWT_SIGNING_KEY, algorithms=['HS256'])
            return Response({'valid': True, 'payload': payload})
        except jwt.ExpiredSignatureError:
            return Response({'valid': False, 'reason': 'expired'}, status=status.HTTP_401_UNAUTHORIZED)
        except Exception:
            return Response({'valid': False, 'reason': 'invalid'}, status=status.HTTP_401_UNAUTHORIZED)
