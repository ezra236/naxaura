// lib/services/auth_service.dart
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'storage_service.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:uuid/uuid.dart';

class AuthService extends ChangeNotifier {
  final Dio dio = Dio();
  final StorageService storage = StorageService();
  String? accessToken;
  String? refreshToken;
  bool isAuthenticated = false;
  String baseUrl = 'http://192.168.100.9:8000/api'; // use your backend url

  AuthService() {
    _setupInterceptors();
  }

  Future<void> init() async {
    accessToken = await storage.getAccessToken();
    refreshToken = await storage.getRefreshToken();
    if (accessToken != null) {
      // verify token with backend
      try {
        final res = await dio.post('$baseUrl/token/verify/', data: {'token': accessToken});
        if (res.statusCode == 200) {
          isAuthenticated = true;
        } else {
          await tryRefresh();
        }
      } catch (e) {
        await tryRefresh();
      }
    }
    notifyListeners();
  }

  void _setupInterceptors() {
    dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        if (accessToken != null) {
          options.headers['Authorization'] = 'Bearer $accessToken';
        }
        return handler.next(options);
      },
      onError: (e, handler) async {
        if (e.response?.statusCode == 401) {
          // try refresh
          final refreshed = await tryRefresh();
          if (refreshed) {
            final request = e.requestOptions;
            request.headers['Authorization'] = 'Bearer $accessToken';
            final cloneReq = await dio.fetch(request);
            return handler.resolve(cloneReq);
          } else {
            // force logout
            await logoutLocal();
            return handler.next(e);
          }
        }
        return handler.next(e);
      },
    ));
  }

  Future<String> _getDeviceId() async {
    final existing = await storage.getDeviceId();
    if (existing != null) return existing;
    final deviceInfo = DeviceInfoPlugin();
    String id = const Uuid().v4();
    try {
      final info = await deviceInfo.deviceInfo;
      id = info.data['id'] ?? id;
    } catch (ex) {
      id = const Uuid().v4();
    }
    await storage.saveDeviceId(id);
    return id;
  }

  Future<bool> signIn(String username, String password, {String deviceName = 'mobile'}) async {
    final deviceId = await _getDeviceId();
    final res = await dio.post('$baseUrl/signin/', data: {
      'username': username,
      'password': password,
      'device_identifier': deviceId,
      'device_name': deviceName,
    }, options: Options(validateStatus: (_) => true));
    if (res.statusCode == 200) {
      accessToken = res.data['access'];
      refreshToken = res.data['refresh'];
      await storage.saveAccessToken(accessToken!);
      await storage.saveRefreshToken(refreshToken!);
      isAuthenticated = true;
      notifyListeners();
      return true;
    } else if (res.statusCode == 202 && res.data['detail'] == 'verification_required') {
      // new device - app should navigate to NewLoginWidget to input OTP
      // store ephemeral state if needed
      return Future.error({'need_verification': true});
    } else {
      return Future.error(res.data ?? 'Sign in failed');
    }
  }

  Future<bool> verifyNewDevice(String username, String code) async {
    final deviceId = await _getDeviceId();
    final res = await dio.post('$baseUrl/verify-new-device/', data: {
      'username': username,
      'code': code,
      'device_identifier': deviceId,
    }, options: Options(validateStatus: (_) => true));
    if (res.statusCode == 200) {
      accessToken = res.data['access'];
      refreshToken = res.data['refresh'];
      await storage.saveAccessToken(accessToken!);
      await storage.saveRefreshToken(refreshToken!);
      isAuthenticated = true;
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<bool> tryRefresh() async {
    final storedRefresh = await storage.getRefreshToken();
    if (storedRefresh == null) return false;
    try {
      final res = await dio.post('$baseUrl/token/refresh/', data: {'refresh': storedRefresh});
      if (res.statusCode == 200) {
        accessToken = res.data['access'];
        refreshToken = res.data['refresh'];
        await storage.saveAccessToken(accessToken!);
        await storage.saveRefreshToken(refreshToken!);
        isAuthenticated = true;
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  Future<void> logoutLocal() async {
    accessToken = null;
    refreshToken = null;
    isAuthenticated = false;
    await storage.deleteAll();
    notifyListeners();
  }

  // logout server-side: supply refresh token to revoke
  Future<void> logoutServer() async {
    final storedRefresh = await storage.getRefreshToken();
    if (storedRefresh != null) {
      await dio.post('$baseUrl/logout/', data: {'refresh': storedRefresh}, options: Options(validateStatus: (_) => true));
    }
    await logoutLocal();
  }

  // signup, password reset flows below
  Future<bool> signUp(Map<String, dynamic> payload) async {
    final res = await dio.post('$baseUrl/signup/', data: payload, options: Options(validateStatus: (_) => true));
    return res.statusCode == 201;
  }

  Future<void> requestPasswordReset(String email) async {
    await dio.post('$baseUrl/password-reset/request/', data: {'email': email});
  }

  Future<bool> verifyPasswordResetCode(String email, String code) async {
    final res = await dio.post('$baseUrl/password-reset/verify/', data: {'email': email, 'code': code});
    return res.statusCode == 200;
  }

  Future<bool> confirmNewPassword(String email, String newPassword) async {
    final res = await dio.post('$baseUrl/password-reset/confirm/', data: {'email': email, 'new_password': newPassword});
    return res.statusCode == 200;
  }
}
