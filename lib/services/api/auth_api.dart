import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/models/user.dart';
import '../storage/storage_service.dart';
import 'api_client.dart';

/// Auth API provider
final authApiProvider = Provider<AuthApi>((ref) {
  return AuthApi(ref.watch(apiClientProvider));
});

/// Authentication API service
class AuthApi {
  AuthApi(this._client);

  final ApiClient _client;

  /// Login with username and password
  Future<AuthResult> login(String username, String password) async {
    final response = await _client.post<Map<String, dynamic>>(
      '/api/auth/login',
      data: {
        'username': username,
        'password': password,
      },
    );

    final token = response['token'] as String;
    final expiresIn = response['expires_in'] as int? ?? 3600;
    final expiry = DateTime.now().add(Duration(seconds: expiresIn));
    final userData = response['user'] as Map<String, dynamic>?;

    // Save token
    await StorageService.saveApiToken(token, expiry);
    _client.setAuthToken(token);

    return AuthResult(
      token: token,
      expiry: expiry,
      user: userData != null ? User.fromJson(userData) : null,
    );
  }

  /// Logout and invalidate token
  Future<void> logout() async {
    try {
      await _client.post('/api/auth/logout');
    } finally {
      await StorageService.clearApiToken();
      _client.clearAuthToken();
    }
  }

  /// Get current user info
  Future<User> getCurrentUser() async {
    final response = await _client.get<Map<String, dynamic>>('/api/auth/me');
    return User.fromJson(response);
  }

  /// Refresh authentication token
  Future<AuthResult> refreshToken() async {
    final response = await _client.post<Map<String, dynamic>>(
      '/api/auth/refresh',
    );

    final token = response['token'] as String;
    final expiresIn = response['expires_in'] as int? ?? 3600;
    final expiry = DateTime.now().add(Duration(seconds: expiresIn));

    await StorageService.saveApiToken(token, expiry);
    _client.setAuthToken(token);

    return AuthResult(
      token: token,
      expiry: expiry,
    );
  }

  /// Check if user has valid session
  Future<bool> isAuthenticated() async {
    try {
      final token = await StorageService.getApiToken();
      if (token == null) return false;

      _client.setAuthToken(token);
      await getCurrentUser();
      return true;
    } catch (e) {
      return false;
    }
  }
}

/// Authentication result
class AuthResult {
  const AuthResult({
    required this.token,
    required this.expiry,
    this.user,
  });

  final String token;
  final DateTime expiry;
  final User? user;
}
