# api/auth_utils.py
import jwt
import secrets
from django.utils import timezone
from datetime import timedelta
from django.conf import settings
from .models import RefreshToken, Device, OTP

def create_access_token(user):
    payload = {
        'user_id': user.id,
        'username': user.username,
        'exp': timezone.now() + settings.ACCESS_TOKEN_LIFETIME,
        'iat': timezone.now(),
    }
    token = jwt.encode(payload, settings.JWT_SIGNING_KEY, algorithm='HS256')
    return token

def create_refresh_token():
    return secrets.token_urlsafe(64)

def store_refresh_token(user, device, raw_token):
    expires_at = timezone.now() + settings.REFRESH_TOKEN_LIFETIME
    rt = RefreshToken(user=user, device=device, expires_at=expires_at)
    rt.set_token(raw_token)
    rt.save()
    return rt

def generate_otp():
    # 6 digit numeric otp
    return f"{secrets.randbelow(10**6):06d}"

def create_otp_for_user(user, purpose, device_identifier=None, ttl_seconds=600):
    code = generate_otp()
    expires_at = timezone.now() + timedelta(seconds=ttl_seconds)
    otp = OTP.objects.create(user=user, code=code, purpose=purpose, expires_at=expires_at, device_identifier=device_identifier)
    return otp
