import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../core/config/constants.dart';
import '../../shared/models/sip_credentials.dart';

/// Storage service for local persistence
class StorageService {
  StorageService._();

  static const _secureStorage = FlutterSecureStorage(
    aOptions: AndroidOptions(
      encryptedSharedPreferences: true,
    ),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );

  static late Box<dynamic> _settingsBox;
  static late Box<dynamic> _cacheBox;

  /// Initialize storage service
  static Future<void> initialize() async {
    _settingsBox = await Hive.openBox('settings');
    _cacheBox = await Hive.openBox('cache');
  }

  // Secure Storage (for credentials)

  /// Save SIP credentials securely
  static Future<void> saveSipCredentials(SipCredentials credentials) async {
    await _secureStorage.write(
      key: StorageKeys.sipUsername,
      value: credentials.username,
    );
    await _secureStorage.write(
      key: StorageKeys.sipPassword,
      value: credentials.password,
    );
    await _secureStorage.write(
      key: StorageKeys.sipDomain,
      value: credentials.domain,
    );
  }

  /// Get saved SIP credentials
  static Future<SipCredentials?> getSipCredentials() async {
    final username = await _secureStorage.read(key: StorageKeys.sipUsername);
    final password = await _secureStorage.read(key: StorageKeys.sipPassword);
    final domain = await _secureStorage.read(key: StorageKeys.sipDomain);

    if (username == null || password == null || domain == null) {
      return null;
    }

    return SipCredentials(
      username: username,
      password: password,
      domain: domain,
    );
  }

  /// Clear SIP credentials
  static Future<void> clearSipCredentials() async {
    await _secureStorage.delete(key: StorageKeys.sipUsername);
    await _secureStorage.delete(key: StorageKeys.sipPassword);
    await _secureStorage.delete(key: StorageKeys.sipDomain);
  }

  /// Save API token securely
  static Future<void> saveApiToken(String token, DateTime expiry) async {
    await _secureStorage.write(key: StorageKeys.apiToken, value: token);
    await _secureStorage.write(
      key: StorageKeys.apiTokenExpiry,
      value: expiry.toIso8601String(),
    );
  }

  /// Get saved API token
  static Future<String?> getApiToken() async {
    final token = await _secureStorage.read(key: StorageKeys.apiToken);
    final expiryStr = await _secureStorage.read(key: StorageKeys.apiTokenExpiry);

    if (token == null || expiryStr == null) return null;

    final expiry = DateTime.tryParse(expiryStr);
    if (expiry == null || expiry.isBefore(DateTime.now())) {
      // Token expired, clear it
      await clearApiToken();
      return null;
    }

    return token;
  }

  /// Clear API token
  static Future<void> clearApiToken() async {
    await _secureStorage.delete(key: StorageKeys.apiToken);
    await _secureStorage.delete(key: StorageKeys.apiTokenExpiry);
  }

  /// Clear all secure storage
  static Future<void> clearSecureStorage() async {
    await _secureStorage.deleteAll();
  }

  // Settings Storage (Hive)

  /// Get theme mode setting
  static String? getThemeMode() {
    return _settingsBox.get(StorageKeys.themeMode) as String?;
  }

  /// Set theme mode setting
  static Future<void> setThemeMode(String mode) async {
    await _settingsBox.put(StorageKeys.themeMode, mode);
  }

  /// Get audio output preference
  static String getAudioOutput() {
    return _settingsBox.get(StorageKeys.audioOutput, defaultValue: 'earpiece')
        as String;
  }

  /// Set audio output preference
  static Future<void> setAudioOutput(String output) async {
    await _settingsBox.put(StorageKeys.audioOutput, output);
  }

  /// Get notifications enabled setting
  static bool getNotificationsEnabled() {
    return _settingsBox.get(StorageKeys.notificationsEnabled, defaultValue: true)
        as bool;
  }

  /// Set notifications enabled setting
  static Future<void> setNotificationsEnabled(bool enabled) async {
    await _settingsBox.put(StorageKeys.notificationsEnabled, enabled);
  }

  /// Get biometric authentication setting
  static bool getBiometricEnabled() {
    return _settingsBox.get(StorageKeys.biometricEnabled, defaultValue: false)
        as bool;
  }

  /// Set biometric authentication setting
  static Future<void> setBiometricEnabled(bool enabled) async {
    await _settingsBox.put(StorageKeys.biometricEnabled, enabled);
  }

  /// Get a generic setting
  static T? getSetting<T>(String key, {T? defaultValue}) {
    return _settingsBox.get(key, defaultValue: defaultValue) as T?;
  }

  /// Set a generic setting
  static Future<void> setSetting<T>(String key, T value) async {
    await _settingsBox.put(key, value);
  }

  // Cache Storage

  /// Cache data with optional expiry
  static Future<void> cacheData(
    String key,
    dynamic data, {
    Duration? expiry,
  }) async {
    final cacheEntry = {
      'data': data,
      'timestamp': DateTime.now().toIso8601String(),
      'expiry': expiry?.inMilliseconds,
    };
    await _cacheBox.put(key, cacheEntry);
  }

  /// Get cached data
  static T? getCachedData<T>(String key) {
    final entry = _cacheBox.get(key) as Map<dynamic, dynamic>?;
    if (entry == null) return null;

    // Check expiry
    final expiryMs = entry['expiry'] as int?;
    if (expiryMs != null) {
      final timestamp = DateTime.parse(entry['timestamp'] as String);
      final expiry = timestamp.add(Duration(milliseconds: expiryMs));
      if (DateTime.now().isAfter(expiry)) {
        // Cache expired
        _cacheBox.delete(key);
        return null;
      }
    }

    return entry['data'] as T?;
  }

  /// Clear specific cache entry
  static Future<void> clearCache(String key) async {
    await _cacheBox.delete(key);
  }

  /// Clear all cache
  static Future<void> clearAllCache() async {
    await _cacheBox.clear();
  }

  /// Clear all data (for logout)
  static Future<void> clearAll() async {
    await clearSecureStorage();
    await _settingsBox.clear();
    await _cacheBox.clear();
  }
}
