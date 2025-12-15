import 'package:equatable/equatable.dart';

/// Call Detail Record (CDR)
class CallRecord extends Equatable {
  const CallRecord({
    required this.id,
    required this.phoneNumber,
    required this.direction,
    required this.timestamp,
    required this.duration,
    required this.disposition,
    this.contactName,
    this.recordingUrl,
  });

  /// Unique CDR identifier
  final String id;

  /// Other party's phone number
  final String phoneNumber;

  /// Call direction (inbound/outbound/missed)
  final CallRecordDirection direction;

  /// When the call occurred
  final DateTime timestamp;

  /// Call duration in seconds
  final int duration;

  /// Call disposition/result
  final CallDisposition disposition;

  /// Contact name if available
  final String? contactName;

  /// URL to download call recording
  final String? recordingUrl;

  /// Get display name (contact name or formatted number)
  String get displayName => contactName ?? phoneNumber;

  /// Get duration as Duration object
  Duration get durationObj => Duration(seconds: duration);

  /// Format duration as mm:ss
  String get formattedDuration {
    if (duration == 0) return '0:00';
    final minutes = duration ~/ 60;
    final seconds = duration % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  /// Check if call was answered
  bool get wasAnswered => disposition == CallDisposition.answered;

  /// Check if call was missed
  bool get wasMissed =>
      disposition == CallDisposition.noAnswer ||
      disposition == CallDisposition.cancelled;

  /// Check if has recording
  bool get hasRecording => recordingUrl != null && recordingUrl!.isNotEmpty;

  factory CallRecord.fromJson(Map<String, dynamic> json) {
    return CallRecord(
      id: json['id'] as String,
      phoneNumber: json['phone_number'] as String,
      direction: _parseDirection(json['direction'] as String),
      timestamp: DateTime.parse(json['timestamp'] as String),
      duration: json['duration'] as int? ?? 0,
      disposition: _parseDisposition(json['disposition'] as String),
      contactName: json['contact_name'] as String?,
      recordingUrl: json['recording_url'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'phone_number': phoneNumber,
      'direction': direction.name,
      'timestamp': timestamp.toIso8601String(),
      'duration': duration,
      'disposition': disposition.name,
      'contact_name': contactName,
      'recording_url': recordingUrl,
    };
  }

  static CallRecordDirection _parseDirection(String direction) {
    switch (direction.toLowerCase()) {
      case 'inbound':
        return CallRecordDirection.inbound;
      case 'outbound':
        return CallRecordDirection.outbound;
      case 'missed':
        return CallRecordDirection.missed;
      default:
        return CallRecordDirection.inbound;
    }
  }

  static CallDisposition _parseDisposition(String disposition) {
    switch (disposition.toLowerCase()) {
      case 'answered':
        return CallDisposition.answered;
      case 'no_answer':
      case 'noanswer':
        return CallDisposition.noAnswer;
      case 'busy':
        return CallDisposition.busy;
      case 'cancelled':
        return CallDisposition.cancelled;
      case 'failed':
        return CallDisposition.failed;
      case 'voicemail':
        return CallDisposition.voicemail;
      default:
        return CallDisposition.answered;
    }
  }

  @override
  List<Object?> get props => [
        id,
        phoneNumber,
        direction,
        timestamp,
        duration,
        disposition,
        contactName,
        recordingUrl,
      ];
}

/// Call direction for CDR
enum CallRecordDirection {
  inbound,
  outbound,
  missed,
}

/// Call disposition/result
enum CallDisposition {
  answered,
  noAnswer,
  busy,
  cancelled,
  failed,
  voicemail,
}
