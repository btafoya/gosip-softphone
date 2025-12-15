import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../services/api/auth_api.dart';
import '../../../../services/sip/sip_service.dart';
import '../../../../services/storage/storage_service.dart';
import '../../../../shared/models/sip_credentials.dart';
import '../../../../shared/models/user.dart';
import '../../domain/auth_state.dart';

/// Auth state provider
final authStateProvider =
    StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(
    ref.watch(authApiProvider),
    ref.watch(sipServiceProvider),
  );
});

/// Current user provider
final currentUserProvider = Provider<User?>((ref) {
  return ref.watch(authStateProvider).user;
});

/// Is authenticated provider
final isAuthenticatedProvider = Provider<bool>((ref) {
  return ref.watch(authStateProvider).isAuthenticated;
});

/// Authentication notifier
class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier(this._authApi, this._sipService) : super(const AuthState()) {
    _checkAuthStatus();
  }

  final AuthApi _authApi;
  final SipService _sipService;

  /// Check if user is already authenticated
  Future<void> _checkAuthStatus() async {
    state = state.copyWith(status: AuthStatus.loading);

    try {
      final isAuthenticated = await _authApi.isAuthenticated();
      if (isAuthenticated) {
        final user = await _authApi.getCurrentUser();

        // Also check for saved SIP credentials
        final sipCredentials = await StorageService.getSipCredentials();
        if (sipCredentials != null) {
          await _sipService.register(sipCredentials);
        }

        state = state.copyWith(
          status: AuthStatus.authenticated,
          user: user,
        );
      } else {
        state = state.copyWith(status: AuthStatus.unauthenticated);
      }
    } catch (e) {
      state = state.copyWith(status: AuthStatus.unauthenticated);
    }
  }

  /// Login with credentials
  Future<void> login({
    required String username,
    required String password,
    required String sipDomain,
  }) async {
    state = state.copyWith(status: AuthStatus.loading, error: null);

    try {
      // First authenticate with REST API
      final authResult = await _authApi.login(username, password);

      // Then register with SIP server
      final sipCredentials = SipCredentials(
        username: username,
        password: password,
        domain: sipDomain,
      );

      await StorageService.saveSipCredentials(sipCredentials);
      await _sipService.register(sipCredentials);

      state = state.copyWith(
        status: AuthStatus.authenticated,
        user: authResult.user,
      );
    } catch (e) {
      state = state.copyWith(
        status: AuthStatus.error,
        error: e.toString(),
      );
    }
  }

  /// Logout
  Future<void> logout() async {
    state = state.copyWith(status: AuthStatus.loading);

    try {
      // Unregister from SIP
      await _sipService.unregister();

      // Logout from API
      await _authApi.logout();

      // Clear stored credentials
      await StorageService.clearAll();

      state = const AuthState(status: AuthStatus.unauthenticated);
    } catch (e) {
      // Even if logout fails, clear local state
      await StorageService.clearAll();
      state = const AuthState(status: AuthStatus.unauthenticated);
    }
  }

  /// Clear error
  void clearError() {
    state = state.copyWith(error: null);
  }
}
