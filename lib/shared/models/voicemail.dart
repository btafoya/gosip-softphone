import 'package:equatable/equatable.dart';

/// Voicemail message
class Voicemail extends Equatable {
  const Voicemail({
    required this.id,
    required this.callerNumber,
    required this.timestamp,
    required this.duration,
    this.callerName,
    this.transcript,
    this.audioUrl,
    this.isRead = false,
    this.isUrgent = false,
  });

  /// Unique voicemail identifier
  final String id;

  /// Caller's phone number
  final String callerNumber;

  /// When the voicemail was left
  final DateTime timestamp;

  /// Duration in seconds
  final int duration;

  /// Caller's name if available
  final String? callerName;

  /// Transcription text if available
  final String? transcript;

  /// URL to download audio
  final String? audioUrl;

  /// Whether voicemail has been listened to
  final bool isRead;

  /// Whether marked as urgent
  final bool isUrgent;

  /// Get display name (contact name or formatted number)
  String get displayName => callerName ?? callerNumber;

  /// Get duration as Duration object
  Duration get durationObj => Duration(seconds: duration);

  /// Format duration as mm:ss
  String get formattedDuration {
    final minutes = duration ~/ 60;
    final seconds = duration % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  /// Create a copy with updated fields
  Voicemail copyWith({
    String? id,
    String? callerNumber,
    DateTime? timestamp,
    int? duration,
    String? callerName,
    String? transcript,
    String? audioUrl,
    bool? isRead,
    bool? isUrgent,
  }) {
    return Voicemail(
      id: id ?? this.id,
      callerNumber: callerNumber ?? this.callerNumber,
      timestamp: timestamp ?? this.timestamp,
      duration: duration ?? this.duration,
      callerName: callerName ?? this.callerName,
      transcript: transcript ?? this.transcript,
      audioUrl: audioUrl ?? this.audioUrl,
      isRead: isRead ?? this.isRead,
      isUrgent: isUrgent ?? this.isUrgent,
    );
  }

  factory Voicemail.fromJson(Map<String, dynamic> json) {
    return Voicemail(
      id: json['id'] as String,
      callerNumber: json['caller_number'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
      duration: json['duration'] as int,
      callerName: json['caller_name'] as String?,
      transcript: json['transcript'] as String?,
      audioUrl: json['audio_url'] as String?,
      isRead: json['is_read'] as bool? ?? false,
      isUrgent: json['is_urgent'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'caller_number': callerNumber,
      'timestamp': timestamp.toIso8601String(),
      'duration': duration,
      'caller_name': callerName,
      'transcript': transcript,
      'audio_url': audioUrl,
      'is_read': isRead,
      'is_urgent': isUrgent,
    };
  }

  @override
  List<Object?> get props => [
        id,
        callerNumber,
        timestamp,
        duration,
        callerName,
        transcript,
        audioUrl,
        isRead,
        isUrgent,
      ];
}

/// MWI (Message Waiting Indicator) status
class MwiStatus extends Equatable {
  const MwiStatus({
    this.hasMessages = false,
    this.newMessages = 0,
    this.oldMessages = 0,
    this.urgentMessages = 0,
  });

  /// Whether there are waiting messages
  final bool hasMessages;

  /// Count of new (unread) messages
  final int newMessages;

  /// Count of old (read) messages
  final int oldMessages;

  /// Count of urgent messages
  final int urgentMessages;

  /// Total messages
  int get totalMessages => newMessages + oldMessages;

  factory MwiStatus.fromJson(Map<String, dynamic> json) {
    return MwiStatus(
      hasMessages: json['has_messages'] as bool? ?? false,
      newMessages: json['new_messages'] as int? ?? 0,
      oldMessages: json['old_messages'] as int? ?? 0,
      urgentMessages: json['urgent_messages'] as int? ?? 0,
    );
  }

  @override
  List<Object?> get props => [hasMessages, newMessages, oldMessages, urgentMessages];
}
