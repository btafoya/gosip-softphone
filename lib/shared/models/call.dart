import 'package:equatable/equatable.dart';

/// Represents a voice call
class Call extends Equatable {
  const Call({
    required this.id,
    required this.remoteUri,
    required this.direction,
    required this.state,
    this.remoteName,
    this.startTime,
    this.connectTime,
    this.endTime,
    this.isOnHold = false,
    this.isMuted = false,
    this.isSpeaker = false,
  });

  /// Unique call identifier
  final String id;

  /// Remote party SIP URI
  final String remoteUri;

  /// Call direction (inbound/outbound)
  final CallDirection direction;

  /// Current call state
  final CallState state;

  /// Remote party display name
  final String? remoteName;

  /// Time call was initiated
  final DateTime? startTime;

  /// Time call was connected (answered)
  final DateTime? connectTime;

  /// Time call ended
  final DateTime? endTime;

  /// Whether call is on hold
  final bool isOnHold;

  /// Whether local audio is muted
  final bool isMuted;

  /// Whether speaker is enabled
  final bool isSpeaker;

  /// Get remote phone number from URI
  String get remoteNumber {
    final uri = remoteUri;
    // Extract number from sip:number@domain
    final match = RegExp(r'sip:([^@]+)@').firstMatch(uri);
    return match?.group(1) ?? uri;
  }

  /// Get display name or number
  String get displayName => remoteName ?? remoteNumber;

  /// Get call duration
  Duration? get duration {
    if (connectTime == null) return null;
    final end = endTime ?? DateTime.now();
    return end.difference(connectTime!);
  }

  /// Check if call is active (connected)
  bool get isActive => state == CallState.confirmed;

  /// Check if call is ringing
  bool get isRinging =>
      state == CallState.ringing || state == CallState.progress;

  /// Create a copy with updated fields
  Call copyWith({
    String? id,
    String? remoteUri,
    CallDirection? direction,
    CallState? state,
    String? remoteName,
    DateTime? startTime,
    DateTime? connectTime,
    DateTime? endTime,
    bool? isOnHold,
    bool? isMuted,
    bool? isSpeaker,
  }) {
    return Call(
      id: id ?? this.id,
      remoteUri: remoteUri ?? this.remoteUri,
      direction: direction ?? this.direction,
      state: state ?? this.state,
      remoteName: remoteName ?? this.remoteName,
      startTime: startTime ?? this.startTime,
      connectTime: connectTime ?? this.connectTime,
      endTime: endTime ?? this.endTime,
      isOnHold: isOnHold ?? this.isOnHold,
      isMuted: isMuted ?? this.isMuted,
      isSpeaker: isSpeaker ?? this.isSpeaker,
    );
  }

  @override
  List<Object?> get props => [
        id,
        remoteUri,
        direction,
        state,
        remoteName,
        startTime,
        connectTime,
        endTime,
        isOnHold,
        isMuted,
        isSpeaker,
      ];
}

/// Call direction
enum CallDirection {
  inbound,
  outbound,
}

/// Call state
enum CallState {
  /// Initial state, call being set up
  initial,

  /// Outbound: Trying to connect
  trying,

  /// Outbound: Remote is ringing
  ringing,

  /// Outbound: Early media/progress
  progress,

  /// Call is connected and active
  confirmed,

  /// Call is on hold
  held,

  /// Call is ending
  ending,

  /// Call has ended
  ended,

  /// Call failed
  failed,
}
