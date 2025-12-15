import 'package:equatable/equatable.dart';

/// SMS/MMS message
class Message extends Equatable {
  const Message({
    required this.id,
    required this.conversationId,
    required this.from,
    required this.to,
    required this.body,
    required this.timestamp,
    required this.direction,
    this.status = MessageStatus.sent,
    this.mediaUrls = const [],
    this.isRead = false,
  });

  /// Unique message identifier
  final String id;

  /// Conversation this message belongs to
  final String conversationId;

  /// Sender phone number
  final String from;

  /// Recipient phone number
  final String to;

  /// Message text body
  final String body;

  /// Message timestamp
  final DateTime timestamp;

  /// Message direction (inbound/outbound)
  final MessageDirection direction;

  /// Delivery status
  final MessageStatus status;

  /// Media attachment URLs (for MMS)
  final List<String> mediaUrls;

  /// Whether message has been read
  final bool isRead;

  /// Check if this is an MMS (has media)
  bool get isMms => mediaUrls.isNotEmpty;

  /// Get the other party's number
  String get otherParty => direction == MessageDirection.inbound ? from : to;

  /// Create a copy with updated fields
  Message copyWith({
    String? id,
    String? conversationId,
    String? from,
    String? to,
    String? body,
    DateTime? timestamp,
    MessageDirection? direction,
    MessageStatus? status,
    List<String>? mediaUrls,
    bool? isRead,
  }) {
    return Message(
      id: id ?? this.id,
      conversationId: conversationId ?? this.conversationId,
      from: from ?? this.from,
      to: to ?? this.to,
      body: body ?? this.body,
      timestamp: timestamp ?? this.timestamp,
      direction: direction ?? this.direction,
      status: status ?? this.status,
      mediaUrls: mediaUrls ?? this.mediaUrls,
      isRead: isRead ?? this.isRead,
    );
  }

  factory Message.fromJson(Map<String, dynamic> json) {
    return Message(
      id: json['id'] as String,
      conversationId: json['conversation_id'] as String,
      from: json['from'] as String,
      to: json['to'] as String,
      body: json['body'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
      direction: json['direction'] == 'inbound'
          ? MessageDirection.inbound
          : MessageDirection.outbound,
      status: _parseStatus(json['status'] as String?),
      mediaUrls: (json['media_urls'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      isRead: json['is_read'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'conversation_id': conversationId,
      'from': from,
      'to': to,
      'body': body,
      'timestamp': timestamp.toIso8601String(),
      'direction': direction == MessageDirection.inbound ? 'inbound' : 'outbound',
      'status': status.name,
      'media_urls': mediaUrls,
      'is_read': isRead,
    };
  }

  static MessageStatus _parseStatus(String? status) {
    switch (status) {
      case 'pending':
        return MessageStatus.pending;
      case 'sent':
        return MessageStatus.sent;
      case 'delivered':
        return MessageStatus.delivered;
      case 'read':
        return MessageStatus.read;
      case 'failed':
        return MessageStatus.failed;
      default:
        return MessageStatus.sent;
    }
  }

  @override
  List<Object?> get props => [
        id,
        conversationId,
        from,
        to,
        body,
        timestamp,
        direction,
        status,
        mediaUrls,
        isRead,
      ];
}

/// Conversation (message thread)
class Conversation extends Equatable {
  const Conversation({
    required this.id,
    required this.phoneNumber,
    this.contactName,
    this.lastMessage,
    this.lastMessageTime,
    this.unreadCount = 0,
  });

  /// Unique conversation identifier
  final String id;

  /// Other party's phone number
  final String phoneNumber;

  /// Contact name if available
  final String? contactName;

  /// Preview of last message
  final String? lastMessage;

  /// Timestamp of last message
  final DateTime? lastMessageTime;

  /// Number of unread messages
  final int unreadCount;

  /// Get display name (contact name or formatted number)
  String get displayName => contactName ?? phoneNumber;

  /// Check if has unread messages
  bool get hasUnread => unreadCount > 0;

  factory Conversation.fromJson(Map<String, dynamic> json) {
    return Conversation(
      id: json['id'] as String,
      phoneNumber: json['phone_number'] as String,
      contactName: json['contact_name'] as String?,
      lastMessage: json['last_message'] as String?,
      lastMessageTime: json['last_message_time'] != null
          ? DateTime.parse(json['last_message_time'] as String)
          : null,
      unreadCount: json['unread_count'] as int? ?? 0,
    );
  }

  @override
  List<Object?> get props => [
        id,
        phoneNumber,
        contactName,
        lastMessage,
        lastMessageTime,
        unreadCount,
      ];
}

/// Message direction
enum MessageDirection {
  inbound,
  outbound,
}

/// Message delivery status
enum MessageStatus {
  pending,
  sent,
  delivered,
  read,
  failed,
}
