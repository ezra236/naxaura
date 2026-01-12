# api/models.py
import uuid
from django.conf import settings
from django.db import models
from django.contrib.auth.models import AbstractUser
from django.utils import timezone
from django.contrib.auth.hashers import make_password, check_password

class User(AbstractUser):
    # extend as needed
    email_verified = models.BooleanField(default=False)

class Device(models.Model):
    """
    Track devices per-user. Device ID comes from client (e.g., device_info).
    """
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    user = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name='devices')
    device_identifier = models.CharField(max_length=255)  # client-provided device id
    name = models.CharField(max_length=255, blank=True)  # client-sent friendly name
    last_seen = models.DateTimeField(auto_now=True)
    created_at = models.DateTimeField(auto_now_add=True)
    is_trusted = models.BooleanField(default=False)  # device was verified via MFA

    class Meta:
        unique_together = ('user', 'device_identifier')

class RefreshToken(models.Model):
    """
    Store refresh tokens hashed for revocation/multi-device logout.
    """
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    user = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name='refresh_tokens')
    device = models.ForeignKey(Device, on_delete=models.CASCADE, related_name='refresh_tokens', null=True)
    token_hash = models.CharField(max_length=255)  # hashed token
    created_at = models.DateTimeField(auto_now_add=True)
    expires_at = models.DateTimeField()
    revoked = models.BooleanField(default=False)

    def set_token(self, raw_token):
        self.token_hash = make_password(raw_token)

    def check_token(self, raw_token):
        return check_password(raw_token, self.token_hash)

class OTP(models.Model):
    """
    OTP for verifying new-device logins and password resets.
    """
    PURPOSE_CHOICES = [
        ('new_device', 'New device verification'),
        ('password_reset', 'Password reset'),
    ]
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    user = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name='otps')
    code = models.CharField(max_length=8)
    purpose = models.CharField(max_length=32, choices=PURPOSE_CHOICES)
    created_at = models.DateTimeField(auto_now_add=True)
    expires_at = models.DateTimeField()
    consumed = models.BooleanField(default=False)
    device_identifier = models.CharField(max_length=255, null=True, blank=True)
