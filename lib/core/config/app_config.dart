import 'package:flutter/foundation.dart';

/// Application configuration loaded from environment
class AppConfig {
  AppConfig._();

  static late final AppConfig _instance;

  /// SIP server hostname
  late final String sipServer;

  /// SIP server port
  late final int sipPort;

  /// REST API base URL
  late final String apiBaseUrl;

  /// Whether running in debug mode
  late final bool isDebug;

  /// Registration refresh interval in seconds
  late final int registrationRefresh;

  /// Message polling interval in seconds
  late final int messagePollingInterval;

  /// Initialize configuration from environment
  static Future<void> initialize() async {
    _instance = AppConfig._();

    _instance.sipServer = const String.fromEnvironment(
      'SIP_SERVER',
      defaultValue: 'localhost',
    );

    _instance.sipPort = const int.fromEnvironment(
      'SIP_PORT',
      defaultValue: 5060,
    );

    _instance.apiBaseUrl = const String.fromEnvironment(
      'API_URL',
      defaultValue: 'http://localhost:8080',
    );

    _instance.isDebug = kDebugMode;

    _instance.registrationRefresh = const int.fromEnvironment(
      'REGISTRATION_REFRESH',
      defaultValue: 300,
    );

    _instance.messagePollingInterval = const int.fromEnvironment(
      'MESSAGE_POLL_INTERVAL',
      defaultValue: 45,
    );
  }

  /// Get the singleton instance
  static AppConfig get instance => _instance;

  /// Full SIP URI for server
  String get sipUri => 'sip:$sipServer:$sipPort';

  /// WebSocket URI for SIP over WebSocket
  String get sipWsUri => 'wss://$sipServer:${sipPort + 1}/ws';
}
