import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sip_ua/sip_ua.dart';

import '../../core/config/app_config.dart';
import '../../core/config/constants.dart';
import '../../core/utils/logger.dart';
import '../../shared/models/call.dart';
import '../../shared/models/sip_credentials.dart';
import '../../shared/models/voicemail.dart';

/// SIP service provider
final sipServiceProvider = Provider<SipService>((ref) {
  return SipService();
});

/// SIP registration state provider
final sipRegistrationStateProvider =
    StreamProvider<SipRegistrationState>((ref) {
  final sipService = ref.watch(sipServiceProvider);
  return sipService.registrationStateStream;
});

/// Current call provider
final currentCallProvider = StateProvider<Call?>((ref) => null);

/// SIP registration states
enum SipRegistrationState {
  unregistered,
  registering,
  registered,
  registrationFailed,
  unregistering,
}

/// SIP service for managing SIP operations
class SipService implements SipUaHelperListener {
  SipService() {
    _sipUaHelper.addSipUaHelperListener(this);
  }

  final SipUAHelper _sipUaHelper = SipUAHelper();

  final _registrationStateController =
      StreamController<SipRegistrationState>.broadcast();
  final _callEventController = StreamController<CallEvent>.broadcast();
  final _mwiStatusController = StreamController<MwiStatus>.broadcast();

  SipRegistrationState _currentState = SipRegistrationState.unregistered;
  SipCredentials? _credentials;
  sip_call.Call? _activeCall;

  /// Stream of registration state changes
  Stream<SipRegistrationState> get registrationStateStream =>
      _registrationStateController.stream;

  /// Stream of call events
  Stream<CallEvent> get callEventStream => _callEventController.stream;

  /// Stream of MWI status updates
  Stream<MwiStatus> get mwiStatusStream => _mwiStatusController.stream;

  /// Current registration state
  SipRegistrationState get registrationState => _currentState;

  /// Whether currently registered
  bool get isRegistered => _currentState == SipRegistrationState.registered;

  /// Register with SIP server
  Future<void> register(SipCredentials credentials) async {
    _credentials = credentials;
    _updateState(SipRegistrationState.registering);

    AppLogger.sip('Registering ${credentials.username}@${credentials.domain}');

    final config = AppConfig.instance;

    final settings = UaSettings();
    settings.userAgent = 'GoSip/${AppConstants.appVersion}';
    settings.transportType = _mapTransportType(credentials.transportType);
    settings.webSocketSettings = WebSocketSettings()
      ..allowBadCertificate = config.isDebug;

    settings.webSocketUrl = 'wss://${credentials.domain}:${config.sipPort}/ws';
    settings.uri = credentials.sipUri;
    settings.authorizationUser = credentials.authUser;
    settings.password = credentials.password;
    settings.displayName = credentials.displayName ?? credentials.username;
    settings.register = true;
    settings.registerExpires = config.registrationRefresh;

    // Configure codecs
    settings.dtmfMode = DtmfMode.INFO;

    try {
      await _sipUaHelper.start(settings);
    } catch (e) {
      AppLogger.error('SIP registration failed', tag: 'SIP', error: e);
      _updateState(SipRegistrationState.registrationFailed);
      rethrow;
    }
  }

  /// Unregister from SIP server
  Future<void> unregister() async {
    if (_currentState == SipRegistrationState.unregistered) return;

    AppLogger.sip('Unregistering from SIP server');
    _updateState(SipRegistrationState.unregistering);

    try {
      await _sipUaHelper.stop();
      _updateState(SipRegistrationState.unregistered);
    } catch (e) {
      AppLogger.error('SIP unregister failed', tag: 'SIP', error: e);
      _updateState(SipRegistrationState.unregistered);
    }
  }

  /// Make an outbound call
  Future<Call> makeCall(String destination) async {
    if (!isRegistered) {
      throw StateError('Not registered with SIP server');
    }

    AppLogger.call('Making call to: ${destination.substring(0, destination.length > 4 ? 4 : destination.length)}...');

    // Format destination as SIP URI
    final sipUri = destination.startsWith('sip:')
        ? destination
        : 'sip:$destination@${_credentials!.domain}';

    final call = await _sipUaHelper.call(sipUri, voiceonly: true);
    _activeCall = call;

    final callModel = Call(
      id: call.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      remoteUri: sipUri,
      direction: CallDirection.outbound,
      state: CallState.trying,
      startTime: DateTime.now(),
    );

    _callEventController.add(CallEvent(CallEventType.initiated, callModel));
    return callModel;
  }

  /// Answer an incoming call
  Future<void> answerCall() async {
    if (_activeCall == null) {
      throw StateError('No incoming call to answer');
    }

    AppLogger.call('Answering call');
    _activeCall!.answer(_sipUaHelper.buildCallOptions(true));
  }

  /// End the current call
  Future<void> endCall() async {
    if (_activeCall == null) return;

    AppLogger.call('Ending call');
    _activeCall!.hangup();
    _activeCall = null;
  }

  /// Toggle call hold
  Future<void> toggleHold() async {
    if (_activeCall == null) return;

    final isOnHold = _activeCall!.state == CallStateEnum.HOLD;
    AppLogger.call(isOnHold ? 'Resuming call' : 'Holding call');

    if (isOnHold) {
      _activeCall!.unhold();
    } else {
      _activeCall!.hold();
    }
  }

  /// Toggle mute
  Future<void> toggleMute() async {
    if (_activeCall == null) return;

    final isMuted = _activeCall!.muted;
    AppLogger.call(isMuted ? 'Unmuting call' : 'Muting call');

    if (isMuted) {
      _activeCall!.unmute();
    } else {
      _activeCall!.mute();
    }
  }

  /// Send DTMF digit
  Future<void> sendDtmf(String digit) async {
    if (_activeCall == null) return;

    AppLogger.call('Sending DTMF: $digit');
    _activeCall!.sendDTMF(digit);
  }

  /// Transfer call to destination
  Future<void> transferCall(String destination) async {
    if (_activeCall == null) {
      throw StateError('No active call to transfer');
    }

    AppLogger.call('Transferring call to: $destination');
    _activeCall!.refer(destination);
  }

  /// Subscribe to MWI (Message Waiting Indicator)
  Future<void> subscribeMwi() async {
    if (!isRegistered) return;

    AppLogger.sip('Subscribing to MWI');
    // MWI subscription is handled by the SIP UA library
    // The onNewNotify callback will receive MWI notifications
  }

  // SipUaHelperListener callbacks

  @override
  void registrationStateChanged(RegistrationState state) {
    AppLogger.sip('Registration state: ${state.state}');

    switch (state.state) {
      case RegistrationStateEnum.REGISTERED:
        _updateState(SipRegistrationState.registered);
        // Subscribe to MWI after registration
        subscribeMwi();
        break;
      case RegistrationStateEnum.UNREGISTERED:
        _updateState(SipRegistrationState.unregistered);
        break;
      case RegistrationStateEnum.REGISTRATION_FAILED:
        _updateState(SipRegistrationState.registrationFailed);
        break;
      case RegistrationStateEnum.NONE:
        _updateState(SipRegistrationState.unregistered);
        break;
    }
  }

  @override
  void callStateChanged(sip_call.Call call, CallState sipCallState) {
    AppLogger.call('Call state: ${sipCallState.state}');

    _activeCall = call;
    final callState = _mapCallState(sipCallState.state);
    final direction = call.direction == 'INCOMING'
        ? CallDirection.inbound
        : CallDirection.outbound;

    final callModel = Call(
      id: call.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      remoteUri: call.remote_identity ?? '',
      direction: direction,
      state: callState,
      remoteName: call.remote_display_name,
      startTime: DateTime.now(),
      connectTime: callState == CallState.confirmed ? DateTime.now() : null,
      isOnHold: sipCallState.state == CallStateEnum.HOLD,
      isMuted: call.muted,
    );

    CallEventType eventType;
    switch (callState) {
      case CallState.ringing:
        eventType = direction == CallDirection.inbound
            ? CallEventType.incoming
            : CallEventType.ringing;
        break;
      case CallState.confirmed:
        eventType = CallEventType.connected;
        break;
      case CallState.ended:
        eventType = CallEventType.ended;
        _activeCall = null;
        break;
      case CallState.failed:
        eventType = CallEventType.failed;
        _activeCall = null;
        break;
      case CallState.held:
        eventType = CallEventType.held;
        break;
      default:
        eventType = CallEventType.stateChanged;
    }

    _callEventController.add(CallEvent(eventType, callModel));
  }

  @override
  void transportStateChanged(TransportState state) {
    AppLogger.sip('Transport state: ${state.state}');
  }

  @override
  void onNewMessage(SIPMessageRequest msg) {
    AppLogger.sip('New SIP message received');
  }

  @override
  void onNewNotify(Notify ntf) {
    AppLogger.sip('New SIP NOTIFY: ${ntf.event}');

    // Handle MWI notifications
    if (ntf.event?.toLowerCase().contains('message-waiting') == true) {
      _parseMwiNotify(ntf);
    }
  }

  void _parseMwiNotify(Notify ntf) {
    // Parse MWI notification body
    // Format: Messages-Waiting: yes/no
    //         Voice-Message: new/old (urgent/not-urgent)
    final body = ntf.request?.body ?? '';
    final hasMessages = body.toLowerCase().contains('messages-waiting: yes');

    int newMessages = 0;
    int oldMessages = 0;
    int urgentMessages = 0;

    final voiceMessageMatch =
        RegExp(r'Voice-Message:\s*(\d+)/(\d+)').firstMatch(body);
    if (voiceMessageMatch != null) {
      newMessages = int.tryParse(voiceMessageMatch.group(1) ?? '0') ?? 0;
      oldMessages = int.tryParse(voiceMessageMatch.group(2) ?? '0') ?? 0;
    }

    final urgentMatch =
        RegExp(r'\((\d+)/\d+\)').firstMatch(body);
    if (urgentMatch != null) {
      urgentMessages = int.tryParse(urgentMatch.group(1) ?? '0') ?? 0;
    }

    final mwiStatus = MwiStatus(
      hasMessages: hasMessages,
      newMessages: newMessages,
      oldMessages: oldMessages,
      urgentMessages: urgentMessages,
    );

    _mwiStatusController.add(mwiStatus);
    AppLogger.sip('MWI: $newMessages new, $oldMessages old voicemails');
  }

  void _updateState(SipRegistrationState state) {
    _currentState = state;
    _registrationStateController.add(state);
  }

  TransportType _mapTransportType(sip_credentials.TransportType type) {
    switch (type) {
      case sip_credentials.TransportType.udp:
        return TransportType.UDP;
      case sip_credentials.TransportType.tcp:
        return TransportType.TCP;
      case sip_credentials.TransportType.tls:
        return TransportType.TLS;
      case sip_credentials.TransportType.ws:
        return TransportType.WS;
      case sip_credentials.TransportType.wss:
        return TransportType.WSS;
    }
  }

  CallState _mapCallState(CallStateEnum state) {
    switch (state) {
      case CallStateEnum.NONE:
        return CallState.initial;
      case CallStateEnum.STREAM:
        return CallState.trying;
      case CallStateEnum.UNMUTED:
      case CallStateEnum.MUTED:
        return CallState.confirmed;
      case CallStateEnum.CONNECTING:
        return CallState.trying;
      case CallStateEnum.PROGRESS:
        return CallState.progress;
      case CallStateEnum.FAILED:
        return CallState.failed;
      case CallStateEnum.ENDED:
        return CallState.ended;
      case CallStateEnum.ACCEPTED:
        return CallState.confirmed;
      case CallStateEnum.CONFIRMED:
        return CallState.confirmed;
      case CallStateEnum.HOLD:
        return CallState.held;
      case CallStateEnum.UNHOLD:
        return CallState.confirmed;
      case CallStateEnum.REFER:
        return CallState.confirmed;
      case CallStateEnum.CALL_INITIATION:
        return CallState.trying;
    }
  }

  /// Dispose resources
  void dispose() {
    _registrationStateController.close();
    _callEventController.close();
    _mwiStatusController.close();
    _sipUaHelper.removeSipUaHelperListener(this);
  }
}

/// Call event types
enum CallEventType {
  initiated,
  incoming,
  ringing,
  connected,
  held,
  resumed,
  ended,
  failed,
  stateChanged,
  transferred,
}

/// Call event
class CallEvent {
  const CallEvent(this.type, this.call);

  final CallEventType type;
  final Call call;
}

// Type aliases for namespace clarity
typedef sip_call = sip_ua;
typedef sip_credentials = SipCredentials;
