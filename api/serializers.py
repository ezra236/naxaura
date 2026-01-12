# api/serializers.py
from rest_framework import serializers
from django.contrib.auth import get_user_model
from .models import Device

User = get_user_model()

class SignupSerializer(serializers.ModelSerializer):
    password = serializers.CharField(write_only=True)
    class Meta:
        model = User
        fields = ('username','email','password','first_name','last_name')

    def create(self, validated_data):
        password = validated_data.pop('password')
        user = User(**validated_data)
        user.set_password(password)
        user.save()
        return user

class SigninSerializer(serializers.Serializer):
    username = serializers.CharField()
    password = serializers.CharField()
    device_identifier = serializers.CharField()
    device_name = serializers.CharField(required=False, allow_blank=True)

class DeviceSerializer(serializers.ModelSerializer):
    class Meta:
        model = Device
        fields = ('device_identifier','name','is_trusted','last_seen')
