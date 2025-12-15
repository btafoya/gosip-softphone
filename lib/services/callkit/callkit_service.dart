import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../sip/sip_service.dart';

/// CallKit service provider
final callkitServiceProvider = Provider<CallKitService>((ref) {
  final sipService = ref.watch(sipServiceProvider);
  return CallKitService(sipService: sipService);
});

/// CallKit event types
enum CallKitEventType {
  didReceiveStartCallAction,
  performAnswerCallAction,
  performEndCallAction,
  didActivateAudioSession,
  didDeactivateAudioSession,
  didPerformSetMutedCallAction,
  didPerformSetHeldCallAction,
  didPerformDTMFAction,
  providerDidBegin,
  providerDidReset,
}

/// CallKit event
class CallKitEvent {
  const CallKitEvent({
    required this.type,
    required this.callId,
    this.callerName,
    this.callerNumber,
    this.fromPushKit = false,
    this.dtmf,
    this.muted,
    this.held,
  });

  final CallKitEventType type;
  final String callId;
  final String? callerName;
  final String? callerNumber;
  final bool fromPushKit;
  final String? dtmf;
  final bool? muted;
  final bool? held;
}

/// CallKit service for iOS CallKit and Android ConnectionService integration
class CallKitService {
  CallKitService({required this.sipService});

  final SipService sipService;
  final _uuid = const Uuid();

  final _eventController = StreamController<CallKitEvent>.broadcast();
  Stream<CallKitEvent> get events => _eventController.stream;

  /// Active call UUIDs mapped to SIP call IDs
  final Map<String, String> _activeCallUuids = {};

  /// Initialize CallKit/ConnectionService
  Future<void> initialize() async {
    if (kIsWeb) {
      debugPrint('CallKit not supported on web');
      return;
    }

    if (Platform.isIOS) {
      await _initializeIosCallKit();
    } else if (Platform.isAndroid) {
      await _initializeAndroidConnectionService();
    }

    // Listen for SIP call events to update CallKit
    sipService.callEvents.listen(_handleSipCallEvent);
  }

  /// Initialize iOS CallKit
  Future<void> _initializeIosCallKit() async {
    debugPrint('Initializing iOS CallKit');

    // flutter_callkit_incoming configuration
    // final params = CallKitParams(
    //   id: uuid,
    //   nameCaller: 'GoSip',
    //   appName: 'GoSip',
    //   avatar: 'assets/images/logo.png',
    //   handle: '',
    //   type: 0,
    //   textAccept: 'Accept',
    //   textDecline: 'Decline',
    //   missedCallNotification: NotificationParams(
    //     showNotification: true,
    //     isShowCallback: true,
    //     subtitle: 'Missed call',
    //   ),
    //   duration: 30000,
    //   extra: <String, dynamic>{'userId': '1a2b3c4d'},
    //   headers: <String, dynamic>{'apiKey': 'Abc@123!', 'platform': 'flutter'},
    //   android: AndroidParams(
    //     isCustomNotification: true,
    //     isShowLogo: false,
    //     ringtonePath: 'system_ringtone_default',
    //     backgroundColor: '#0955fa',
    //     actionColor: '#4CAF50',
    //     incomingCallNotificationChannelName: 'Incoming Call',
    //     missedCallNotificationChannelName: 'Missed Call',
    //   ),
    //   ios: IOSParams(
    //     iconName: 'CallKitLogo',
    //     handleType: 'generic',
    //     supportsVideo: false,
    //     maximumCallGroups: 2,
    //     maximumCallsPerCallGroup: 1,
    //     audioSessionMode: 'default',
    //     audioSessionActive: true,
    //     audioSessionPreferredSampleRate: 44100.0,
    //     audioSessionPreferredIOBufferDuration: 0.005,
    //     supportsDTMF: true,
    //     supportsHolding: true,
    //     supportsGrouping: false,
    //     supportsUngrouping: false,
    //     ringtonePath: 'system_ringtone_default',
    //   ),
    // );

    // Listen for CallKit events
    // FlutterCallkitIncoming.onEvent.listen(_handleCallKitEvent);
  }

  /// Initialize Android ConnectionService
  Future<void> _initializeAndroidConnectionService() async {
    debugPrint('Initializing Android ConnectionService');

    // flutter_callkit_incoming also handles Android via ConnectionService
    // Similar setup as iOS
  }

  /// Display incoming call UI
  Future<void> displayIncomingCall({
    required String callId,
    required String callerNumber,
    String? callerName,
    bool hasVideo = false,
  }) async {
    final uuid = _uuid.v4();
    _activeCallUuids[uuid] = callId;

    debugPrint('Displaying incoming call: $callerNumber ($callerName)');

    if (!Platform.isIOS && !Platform.isAndroid) {
      // Desktop: Use custom notification/UI
      _showDesktopIncomingCall(
        callId: callId,
        callerNumber: callerNumber,
        callerName: callerName,
      );
      return;
    }

    // Mobile: Use flutter_callkit_incoming
    // final params = CallKitParams(
    //   id: uuid,
    //   nameCaller: callerName ?? callerNumber,
    //   handle: callerNumber,
    //   type: hasVideo ? 1 : 0,
    //   extra: {'callId': callId},
    // );
    // await FlutterCallkitIncoming.showCallkitIncoming(params);
  }

  /// Start outgoing call
  Future<void> startOutgoingCall({
    required String callId,
    required String calleeNumber,
    String? calleeName,
    bool hasVideo = false,
  }) async {
    final uuid = _uuid.v4();
    _activeCallUuids[uuid] = callId;

    debugPrint('Starting outgoing call: $calleeNumber');

    if (!Platform.isIOS && !Platform.isAndroid) {
      // Desktop doesn't need CallKit for outgoing calls
      return;
    }

    // Mobile: Report outgoing call to system
    // final params = CallKitParams(
    //   id: uuid,
    //   nameCaller: calleeName ?? calleeNumber,
    //   handle: calleeNumber,
    //   type: hasVideo ? 1 : 0,
    //   extra: {'callId': callId},
    // );
    // await FlutterCallkitIncoming.startCall(params);
  }

  /// Update call to connected state
  Future<void> reportCallConnected(String callId) async {
    final uuid = _findUuidByCallId(callId);
    if (uuid == null) return;

    debugPrint('Reporting call connected: $callId');

    // await FlutterCallkitIncoming.setCallConnected(uuid);
  }

  /// End call
  Future<void> endCall(String callId) async {
    final uuid = _findUuidByCallId(callId);
    if (uuid == null) return;

    debugPrint('Ending call: $callId');

    _activeCallUuids.remove(uuid);

    // await FlutterCallkitIncoming.endCall(uuid);
  }

  /// End all calls
  Future<void> endAllCalls() async {
    debugPrint('Ending all calls');

    _activeCallUuids.clear();

    // await FlutterCallkitIncoming.endAllCalls();
  }

  /// Update call mute state
  Future<void> setCallMuted(String callId, bool muted) async {
    final uuid = _findUuidByCallId(callId);
    if (uuid == null) return;

    debugPrint('Setting call muted: $muted');

    // CallKit will update UI automatically on iOS
  }

  /// Update call hold state
  Future<void> setCallHeld(String callId, bool held) async {
    final uuid = _findUuidByCallId(callId);
    if (uuid == null) return;

    debugPrint('Setting call held: $held');

    // await FlutterCallkitIncoming.setCallHeld(uuid, held);
  }

  /// Handle SIP call events
  void _handleSipCallEvent(CallEvent event) {
    switch (event.state) {
      case CallEventType.ringing:
        // Incoming call
        if (event.call != null && !event.call!.isOutgoing) {
          displayIncomingCall(
            callId: event.call!.id,
            callerNumber: event.call!.remoteUri,
            callerName: event.call!.remoteName,
          );
        }
        break;

      case CallEventType.answered:
      case CallEventType.confirmed:
        if (event.call != null) {
          reportCallConnected(event.call!.id);
        }
        break;

      case CallEventType.ended:
      case CallEventType.failed:
        if (event.call != null) {
          endCall(event.call!.id);
        }
        break;

      default:
        break;
    }
  }

  /// Handle CallKit events (from flutter_callkit_incoming)
  // void _handleCallKitEvent(CallEvent? event) {
  //   if (event == null) return;
  //
  //   switch (event.event) {
  //     case Event.ACTION_CALL_ACCEPT:
  //       _handleCallAccepted(event);
  //       break;
  //     case Event.ACTION_CALL_DECLINE:
  //       _handleCallDeclined(event);
  //       break;
  //     case Event.ACTION_CALL_ENDED:
  //       _handleCallEnded(event);
  //       break;
  //     case Event.ACTION_CALL_CALLBACK:
  //       _handleCallCallback(event);
  //       break;
  //   }
  // }

  void _handleCallAccepted(dynamic event) async {
    final uuid = event.body['id'] as String?;
    final callId = _activeCallUuids[uuid];

    if (callId != null) {
      debugPrint('CallKit: Call accepted - $callId');
      await sipService.answerCall();
    }
  }

  void _handleCallDeclined(dynamic event) async {
    final uuid = event.body['id'] as String?;
    final callId = _activeCallUuids[uuid];

    if (callId != null) {
      debugPrint('CallKit: Call declined - $callId');
      await sipService.endCall();
    }

    if (uuid != null) {
      _activeCallUuids.remove(uuid);
    }
  }

  void _handleCallEnded(dynamic event) async {
    final uuid = event.body['id'] as String?;
    final callId = _activeCallUuids[uuid];

    if (callId != null) {
      debugPrint('CallKit: Call ended - $callId');
      await sipService.endCall();
    }

    if (uuid != null) {
      _activeCallUuids.remove(uuid);
    }
  }

  void _handleCallCallback(dynamic event) async {
    final number = event.body['number'] as String?;

    if (number != null) {
      debugPrint('CallKit: Call callback - $number');
      await sipService.makeCall(number);
    }
  }

  /// Show desktop incoming call notification
  void _showDesktopIncomingCall({
    required String callId,
    required String callerNumber,
    String? callerName,
  }) {
    // On desktop, we show a custom notification/window
    // This could use:
    // - flutter_local_notifications for system notifications
    // - A custom overlay window
    // - System tray notification

    debugPrint('Desktop incoming call: $callerNumber ($callerName)');

    // The main app UI will handle this via the call events stream
  }

  /// Find UUID by SIP call ID
  String? _findUuidByCallId(String callId) {
    for (final entry in _activeCallUuids.entries) {
      if (entry.value == callId) {
        return entry.key;
      }
    }
    return null;
  }

  /// Dispose resources
  void dispose() {
    _eventController.close();
    _activeCallUuids.clear();
  }
}
