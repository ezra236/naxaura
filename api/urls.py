# api/urls.py
from django.urls import path
from .views import (
    SignupView, SigninView, VerifyNewDeviceView, RefreshTokenView, LogoutView, LogoutAllView,
    PasswordResetRequestView, PasswordResetVerifyView, PasswordResetConfirmView, TokenVerifyView
)

urlpatterns = [
    path('signup/', SignupView.as_view()),
    path('signin/', SigninView.as_view()),
    path('verify-new-device/', VerifyNewDeviceView.as_view()),
    path('token/refresh/', RefreshTokenView.as_view()),
    path('logout/', LogoutView.as_view()),
    path('logout/all/', LogoutAllView.as_view()),
    path('password-reset/request/', PasswordResetRequestView.as_view()),
    path('password-reset/verify/', PasswordResetVerifyView.as_view()),
    path('password-reset/confirm/', PasswordResetConfirmView.as_view()),
    path('token/verify/', TokenVerifyView.as_view()),
]
