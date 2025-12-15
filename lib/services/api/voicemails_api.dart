import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/constants.dart';
import '../../shared/models/voicemail.dart';
import 'api_client.dart';
import 'messages_api.dart';

/// Voicemails API provider
final voicemailsApiProvider = Provider<VoicemailsApi>((ref) {
  return VoicemailsApi(ref.watch(apiClientProvider));
});

/// Voicemails API service
class VoicemailsApi {
  VoicemailsApi(this._client);

  final ApiClient _client;

  /// Get list of voicemails
  Future<PaginatedResponse<Voicemail>> getVoicemails({
    int page = 1,
    int perPage = AppConstants.defaultPageSize,
    bool unreadOnly = false,
  }) async {
    final response = await _client.get<Map<String, dynamic>>(
      '/api/voicemails',
      queryParameters: {
        'page': page,
        'per_page': perPage,
        if (unreadOnly) 'unread': true,
      },
    );

    final items = (response['data'] as List<dynamic>)
        .map((e) => Voicemail.fromJson(e as Map<String, dynamic>))
        .toList();

    return PaginatedResponse(
      items: items,
      page: response['page'] as int? ?? page,
      perPage: response['per_page'] as int? ?? perPage,
      total: response['total'] as int? ?? items.length,
      hasMore: response['has_more'] as bool? ?? false,
    );
  }

  /// Get a specific voicemail
  Future<Voicemail> getVoicemail(String id) async {
    final response = await _client.get<Map<String, dynamic>>(
      '/api/voicemails/$id',
    );
    return Voicemail.fromJson(response);
  }

  /// Get voicemail audio stream
  Future<Stream<List<int>>> getVoicemailAudio(String id) async {
    return _client.downloadStream('/api/voicemails/$id/audio');
  }

  /// Get voicemail audio URL
  String getVoicemailAudioUrl(String id) {
    return '${_client._dio.options.baseUrl}/api/voicemails/$id/audio';
  }

  /// Mark voicemail as read
  Future<void> markAsRead(String id) async {
    await _client.put('/api/voicemails/$id/read');
  }

  /// Delete a voicemail
  Future<void> deleteVoicemail(String id) async {
    await _client.delete('/api/voicemails/$id');
  }

  /// Get MWI status via REST (fallback for SIP MWI)
  Future<MwiStatus> getMwiStatus(String deviceId) async {
    final response = await _client.get<Map<String, dynamic>>(
      '/api/mwi/$deviceId',
    );
    return MwiStatus.fromJson(response);
  }

  /// Get unread voicemail count
  Future<int> getUnreadCount() async {
    final response = await _client.get<Map<String, dynamic>>(
      '/api/voicemails/unread-count',
    );
    return response['count'] as int? ?? 0;
  }
}
