// lib/services/storage_service.dart
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class StorageService {
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  static const _keyAccess = 'access_token';
  static const _keyRefresh = 'refresh_token';
  static const _keyDeviceId = 'device_id';
  static const _keyHasLaunched = 'has_launched';

  // Access / Refresh tokens
  Future<void> saveAccessToken(String token) => _storage.write(key: _keyAccess, value: token);
  Future<void> saveRefreshToken(String token) => _storage.write(key: _keyRefresh, value: token);
  Future<String?> getAccessToken() => _storage.read(key: _keyAccess);
  Future<String?> getRefreshToken() => _storage.read(key: _keyRefresh);

  // Device id
  Future<void> saveDeviceId(String id) => _storage.write(key: _keyDeviceId, value: id);
  Future<String?> getDeviceId() => _storage.read(key: _keyDeviceId);

  // First-launch flag helpers
  Future<bool> hasLaunched() async {
    final val = await _storage.read(key: _keyHasLaunched);
    return val == 'true';
  }

  Future<void> setHasLaunched() => _storage.write(key: _keyHasLaunched, value: 'true');

  // Delete everything (used on logout)
  Future<void> deleteAll() => _storage.deleteAll();
}
