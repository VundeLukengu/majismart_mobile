import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageService {
  static const _storage = FlutterSecureStorage();
  static final Map<String, String> _inMemoryFallback = {};

  static const String _keyToken = 'auth_token';
  static const String _keyUser = 'user_data';
  static const String _keyMeter = 'meter_data';
  static const String _keyWaterUnit = 'water_unit';

  static Future<void> saveToken(String token) async {
    try {
      await _storage.write(key: _keyToken, value: token);
    } catch (_) {
      _inMemoryFallback[_keyToken] = token;
    }
  }

  static Future<String?> getToken() async {
    try {
      return await _storage.read(key: _keyToken) ?? _inMemoryFallback[_keyToken];
    } catch (_) {
      return _inMemoryFallback[_keyToken];
    }
  }

  static Future<void> saveUserData(String userDataJson) async {
    try {
      await _storage.write(key: _keyUser, value: userDataJson);
    } catch (_) {
      _inMemoryFallback[_keyUser] = userDataJson;
    }
  }

  static Future<String?> getUserData() async {
    try {
      return await _storage.read(key: _keyUser) ?? _inMemoryFallback[_keyUser];
    } catch (_) {
      return _inMemoryFallback[_keyUser];
    }
  }

  static Future<void> saveMeterData(String meterDataJson) async {
    try {
      await _storage.write(key: _keyMeter, value: meterDataJson);
    } catch (_) {
      _inMemoryFallback[_keyMeter] = meterDataJson;
    }
  }

  static Future<String?> getMeterData() async {
    try {
      return await _storage.read(key: _keyMeter) ?? _inMemoryFallback[_keyMeter];
    } catch (_) {
      return _inMemoryFallback[_keyMeter];
    }
  }

  static Future<void> saveWaterUnit(String unit) async {
    try {
      await _storage.write(key: _keyWaterUnit, value: unit);
    } catch (_) {
      _inMemoryFallback[_keyWaterUnit] = unit;
    }
  }

  static Future<String?> getWaterUnit() async {
    try {
      return await _storage.read(key: _keyWaterUnit) ?? _inMemoryFallback[_keyWaterUnit];
    } catch (_) {
      return _inMemoryFallback[_keyWaterUnit];
    }
  }

  static Future<void> clearAll() async {
    try {
      await _storage.deleteAll();
    } catch (_) {}
    _inMemoryFallback.clear();
  }
}
