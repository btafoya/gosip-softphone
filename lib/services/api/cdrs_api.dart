import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/constants.dart';
import '../../shared/models/call_record.dart';
import 'api_client.dart';
import 'messages_api.dart';

/// CDRs API provider
final cdrsApiProvider = Provider<CdrsApi>((ref) {
  return CdrsApi(ref.watch(apiClientProvider));
});

/// Call Detail Records (CDRs) API service
class CdrsApi {
  CdrsApi(this._client);

  final ApiClient _client;

  /// Get list of call records
  Future<PaginatedResponse<CallRecord>> getCallHistory({
    int page = 1,
    int perPage = AppConstants.defaultPageSize,
    CallRecordDirection? direction,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final response = await _client.get<Map<String, dynamic>>(
      '/api/cdrs',
      queryParameters: {
        'page': page,
        'per_page': perPage,
        if (direction != null) 'direction': direction.name,
        if (startDate != null) 'start_date': startDate.toIso8601String(),
        if (endDate != null) 'end_date': endDate.toIso8601String(),
      },
    );

    final items = (response['data'] as List<dynamic>)
        .map((e) => CallRecord.fromJson(e as Map<String, dynamic>))
        .toList();

    return PaginatedResponse(
      items: items,
      page: response['page'] as int? ?? page,
      perPage: response['per_page'] as int? ?? perPage,
      total: response['total'] as int? ?? items.length,
      hasMore: response['has_more'] as bool? ?? false,
    );
  }

  /// Get a specific call record
  Future<CallRecord> getCallRecord(String id) async {
    final response = await _client.get<Map<String, dynamic>>(
      '/api/cdrs/$id',
    );
    return CallRecord.fromJson(response);
  }

  /// Get call recording audio stream
  Future<Stream<List<int>>?> getRecording(String cdrId) async {
    try {
      return _client.downloadStream('/api/cdrs/$cdrId/recording');
    } on ApiException catch (e) {
      if (e.isNotFound) {
        return null; // No recording available
      }
      rethrow;
    }
  }

  /// Get call recording URL
  String? getRecordingUrl(String cdrId) {
    return '${_client._dio.options.baseUrl}/api/cdrs/$cdrId/recording';
  }

  /// Get missed calls count
  Future<int> getMissedCallsCount() async {
    final response = await _client.get<Map<String, dynamic>>(
      '/api/cdrs/missed-count',
    );
    return response['count'] as int? ?? 0;
  }

  /// Get call statistics for a period
  Future<CallStatistics> getStatistics({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final response = await _client.get<Map<String, dynamic>>(
      '/api/cdrs/statistics',
      queryParameters: {
        if (startDate != null) 'start_date': startDate.toIso8601String(),
        if (endDate != null) 'end_date': endDate.toIso8601String(),
      },
    );

    return CallStatistics.fromJson(response);
  }
}

/// Call statistics summary
class CallStatistics {
  const CallStatistics({
    required this.totalCalls,
    required this.inboundCalls,
    required this.outboundCalls,
    required this.missedCalls,
    required this.totalDuration,
    required this.averageDuration,
  });

  final int totalCalls;
  final int inboundCalls;
  final int outboundCalls;
  final int missedCalls;
  final int totalDuration; // in seconds
  final int averageDuration; // in seconds

  factory CallStatistics.fromJson(Map<String, dynamic> json) {
    return CallStatistics(
      totalCalls: json['total_calls'] as int? ?? 0,
      inboundCalls: json['inbound_calls'] as int? ?? 0,
      outboundCalls: json['outbound_calls'] as int? ?? 0,
      missedCalls: json['missed_calls'] as int? ?? 0,
      totalDuration: json['total_duration'] as int? ?? 0,
      averageDuration: json['average_duration'] as int? ?? 0,
    );
  }
}
