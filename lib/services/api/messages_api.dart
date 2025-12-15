import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/constants.dart';
import '../../shared/models/message.dart';
import 'api_client.dart';

/// Messages API provider
final messagesApiProvider = Provider<MessagesApi>((ref) {
  return MessagesApi(ref.watch(apiClientProvider));
});

/// Messages (SMS/MMS) API service
class MessagesApi {
  MessagesApi(this._client);

  final ApiClient _client;

  /// Get list of conversations
  Future<PaginatedResponse<Conversation>> getConversations({
    int page = 1,
    int perPage = AppConstants.defaultPageSize,
  }) async {
    final response = await _client.get<Map<String, dynamic>>(
      '/api/messages',
      queryParameters: {
        'page': page,
        'per_page': perPage,
      },
    );

    final items = (response['data'] as List<dynamic>)
        .map((e) => Conversation.fromJson(e as Map<String, dynamic>))
        .toList();

    return PaginatedResponse(
      items: items,
      page: response['page'] as int? ?? page,
      perPage: response['per_page'] as int? ?? perPage,
      total: response['total'] as int? ?? items.length,
      hasMore: response['has_more'] as bool? ?? false,
    );
  }

  /// Get messages for a specific conversation
  Future<PaginatedResponse<Message>> getMessages(
    String conversationId, {
    int page = 1,
    int perPage = AppConstants.defaultPageSize,
  }) async {
    final response = await _client.get<Map<String, dynamic>>(
      '/api/messages/$conversationId',
      queryParameters: {
        'page': page,
        'per_page': perPage,
      },
    );

    final items = (response['data'] as List<dynamic>)
        .map((e) => Message.fromJson(e as Map<String, dynamic>))
        .toList();

    return PaginatedResponse(
      items: items,
      page: response['page'] as int? ?? page,
      perPage: response['per_page'] as int? ?? perPage,
      total: response['total'] as int? ?? items.length,
      hasMore: response['has_more'] as bool? ?? false,
    );
  }

  /// Send a new message
  Future<Message> sendMessage({
    required String to,
    required String body,
    List<String>? mediaUrls,
  }) async {
    final response = await _client.post<Map<String, dynamic>>(
      '/api/messages',
      data: {
        'to': to,
        'body': body,
        if (mediaUrls != null && mediaUrls.isNotEmpty) 'media_urls': mediaUrls,
      },
    );

    return Message.fromJson(response);
  }

  /// Mark a message as read
  Future<void> markAsRead(String messageId) async {
    await _client.put('/api/messages/$messageId/read');
  }

  /// Mark all messages in a conversation as read
  Future<void> markConversationAsRead(String conversationId) async {
    await _client.put('/api/messages/$conversationId/read-all');
  }

  /// Delete a message
  Future<void> deleteMessage(String messageId) async {
    await _client.delete('/api/messages/$messageId');
  }

  /// Delete a conversation
  Future<void> deleteConversation(String conversationId) async {
    await _client.delete('/api/messages/conversations/$conversationId');
  }

  /// Get unread message count
  Future<int> getUnreadCount() async {
    final response = await _client.get<Map<String, dynamic>>(
      '/api/messages/unread-count',
    );
    return response['count'] as int? ?? 0;
  }
}

/// Paginated response wrapper
class PaginatedResponse<T> {
  const PaginatedResponse({
    required this.items,
    required this.page,
    required this.perPage,
    required this.total,
    required this.hasMore,
  });

  final List<T> items;
  final int page;
  final int perPage;
  final int total;
  final bool hasMore;

  int get totalPages => (total / perPage).ceil();
}
