/// Application-wide constants
abstract class AppConstants {
  /// App name
  static const String appName = 'GoSip';

  /// App version
  static const String appVersion = '1.0.0';

  /// Default pagination page size
  static const int defaultPageSize = 20;

  /// Maximum retry attempts for network operations
  static const int maxRetryAttempts = 3;

  /// Circuit breaker failure threshold
  static const int circuitBreakerFailureThreshold = 5;

  /// Circuit breaker success threshold to close
  static const int circuitBreakerSuccessThreshold = 2;

  /// Circuit breaker timeout in seconds
  static const int circuitBreakerTimeoutSeconds = 30;

  /// SIP registration timeout in seconds
  static const int sipRegistrationTimeoutSeconds = 32;

  /// Call setup timeout in seconds
  static const int callSetupTimeoutSeconds = 60;

  /// DTMF duration in milliseconds
  static const int dtmfDurationMs = 200;

  /// Audio codecs in priority order
  static const List<String> audioCodecs = [
    'opus',
    'PCMU',
    'PCMA',
    'G722',
  ];
}

/// SIP response codes
abstract class SipResponseCodes {
  static const int trying = 100;
  static const int ringing = 180;
  static const int sessionProgress = 183;
  static const int ok = 200;
  static const int accepted = 202;
  static const int badRequest = 400;
  static const int unauthorized = 401;
  static const int forbidden = 403;
  static const int notFound = 404;
  static const int requestTimeout = 408;
  static const int temporarilyUnavailable = 480;
  static const int busyHere = 486;
  static const int requestTerminated = 487;
  static const int badEvent = 489;
  static const int serverInternalError = 500;
  static const int serviceUnavailable = 503;
  static const int decline = 603;
  static const int doesNotExistAnywhere = 604;
}

/// Storage keys for secure storage
abstract class StorageKeys {
  static const String sipUsername = 'sip_username';
  static const String sipPassword = 'sip_password';
  static const String sipDomain = 'sip_domain';
  static const String apiToken = 'api_token';
  static const String apiTokenExpiry = 'api_token_expiry';
  static const String themeMode = 'theme_mode';
  static const String audioOutput = 'audio_output';
  static const String notificationsEnabled = 'notifications_enabled';
  static const String biometricEnabled = 'biometric_enabled';
}
