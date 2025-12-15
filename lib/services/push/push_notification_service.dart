import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../storage/storage_service.dart';

/// Push notification service provider
final pushNotificationServiceProvider = Provider<PushNotificationService>((ref) {
  return PushNotificationService();
});

/// Push token state provider
final pushTokenProvider = StateProvider<String?>((ref) => null);

/// Push notification types
enum PushNotificationType {
  incomingCall,
  missedCall,
  newMessage,
  newVoicemail,
  generic,
}

/// Push notification payload
class PushNotificationPayload {
  const PushNotificationPayload({
    required this.type,
    required this.title,
    required this.body,
    this.data = const {},
  });

  final PushNotificationType type;
  final String title;
  final String body;
  final Map<String, dynamic> data;

  factory PushNotificationPayload.fromJson(Map<String, dynamic> json) {
    return PushNotificationPayload(
      type: _parseType(json['type'] as String?),
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      data: json['data'] as Map<String, dynamic>? ?? {},
    );
  }

  static PushNotificationType _parseType(String? type) {
    switch (type) {
      case 'incoming_call':
        return PushNotificationType.incomingCall;
      case 'missed_call':
        return PushNotificationType.missedCall;
      case 'new_message':
        return PushNotificationType.newMessage;
      case 'new_voicemail':
        return PushNotificationType.newVoicemail;
      default:
        return PushNotificationType.generic;
    }
  }
}

/// Push notification service for handling FCM/APNs
class PushNotificationService {
  PushNotificationService();

  final _notificationController = StreamController<PushNotificationPayload>.broadcast();

  /// Stream of incoming push notifications
  Stream<PushNotificationPayload> get notifications => _notificationController.stream;

  /// Current push token
  String? _token;
  String? get token => _token;

  /// Initialize push notification service
  Future<void> initialize() async {
    if (kIsWeb) {
      debugPrint('Push notifications not supported on web');
      return;
    }

    try {
      if (Platform.isAndroid || Platform.isIOS) {
        await _initializeMobile();
      } else if (Platform.isLinux || Platform.isWindows || Platform.isMacOS) {
        await _initializeDesktop();
      }
    } catch (e) {
      debugPrint('Failed to initialize push notifications: $e');
    }
  }

  /// Initialize mobile push (FCM/APNs)
  Future<void> _initializeMobile() async {
    // Firebase Messaging initialization would go here
    // This is a placeholder for when firebase_messaging is properly configured

    // For now, we'll use local notifications as fallback
    debugPrint('Mobile push notifications: Using local notifications fallback');

    // Request permissions
    await _requestPermissions();

    // Get token (placeholder)
    // In real implementation:
    // final messaging = FirebaseMessaging.instance;
    // _token = await messaging.getToken();

    _token = 'placeholder-fcm-token';

    // Save token locally
    if (_token != null) {
      await StorageService.setString('push_token', _token!);
    }
  }

  /// Initialize desktop push (Gotify or WebSocket-based)
  Future<void> _initializeDesktop() async {
    // Desktop uses either:
    // 1. Gotify push service (if configured)
    // 2. WebSocket connection for real-time events
    // 3. Polling as fallback

    debugPrint('Desktop push notifications: Using polling/WebSocket fallback');

    // For MVP, desktop relies on SIP MWI and REST API polling
    _token = null;
  }

  /// Request notification permissions
  Future<bool> _requestPermissions() async {
    if (Platform.isIOS) {
      // iOS requires explicit permission request
      // final messaging = FirebaseMessaging.instance;
      // final settings = await messaging.requestPermission(
      //   alert: true,
      //   badge: true,
      //   sound: true,
      //   provisional: false,
      // );
      // return settings.authorizationStatus == AuthorizationStatus.authorized;
      return true;
    }

    // Android 13+ requires POST_NOTIFICATIONS permission
    if (Platform.isAndroid) {
      // Permission is requested via AndroidManifest.xml
      // Runtime permission request would go here for Android 13+
      return true;
    }

    return true;
  }

  /// Register push token with GoSip server
  Future<void> registerTokenWithServer(String deviceId) async {
    if (_token == null) {
      debugPrint('No push token available to register');
      return;
    }

    // This would call: POST /api/devices/:id/push-token
    // When GoSip server implements this endpoint
    debugPrint('Would register push token with server for device: $deviceId');
  }

  /// Unregister push token from GoSip server
  Future<void> unregisterTokenFromServer(String deviceId) async {
    if (_token == null) return;

    // This would call: DELETE /api/devices/:id/push-token
    // When GoSip server implements this endpoint
    debugPrint('Would unregister push token from server for device: $deviceId');
  }

  /// Handle incoming push notification
  void handleNotification(Map<String, dynamic> message) {
    final payload = PushNotificationPayload.fromJson(message);
    _notificationController.add(payload);

    // Route notification based on type
    switch (payload.type) {
      case PushNotificationType.incomingCall:
        _handleIncomingCallPush(payload);
        break;
      case PushNotificationType.missedCall:
        _handleMissedCallPush(payload);
        break;
      case PushNotificationType.newMessage:
        _handleNewMessagePush(payload);
        break;
      case PushNotificationType.newVoicemail:
        _handleNewVoicemailPush(payload);
        break;
      case PushNotificationType.generic:
        _handleGenericPush(payload);
        break;
    }
  }

  void _handleIncomingCallPush(PushNotificationPayload payload) {
    // Trigger CallKit/ConnectionService for incoming call
    final caller = payload.data['caller'] as String?;
    final callId = payload.data['call_id'] as String?;

    debugPrint('Incoming call push: $caller (call_id: $callId)');

    // This would trigger the call UI via flutter_callkit_incoming
    // FlutterCallkitIncoming.showCallkitIncoming(CallKitParams(...));
  }

  void _handleMissedCallPush(PushNotificationPayload payload) {
    // Show missed call notification
    debugPrint('Missed call push: ${payload.title}');
  }

  void _handleNewMessagePush(PushNotificationPayload payload) {
    // Show new message notification and refresh messages
    debugPrint('New message push: ${payload.title}');
  }

  void _handleNewVoicemailPush(PushNotificationPayload payload) {
    // Show new voicemail notification
    debugPrint('New voicemail push: ${payload.title}');
  }

  void _handleGenericPush(PushNotificationPayload payload) {
    // Show generic notification
    debugPrint('Generic push: ${payload.title}');
  }

  /// Show local notification
  Future<void> showLocalNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    // Using flutter_local_notifications
    // final notification = FlutterLocalNotificationsPlugin();
    // await notification.show(
    //   id,
    //   title,
    //   body,
    //   notificationDetails,
    //   payload: payload,
    // );

    debugPrint('Local notification: $title - $body');
  }

  /// Dispose resources
  void dispose() {
    _notificationController.close();
  }
}
