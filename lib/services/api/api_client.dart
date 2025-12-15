import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/config/constants.dart';
import '../../core/utils/logger.dart';
import '../storage/storage_service.dart';
import 'circuit_breaker.dart';

/// API client provider
final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient();
});

/// REST API client for GoSip server
class ApiClient {
  late final Dio _dio;
  final CircuitBreaker _circuitBreaker = CircuitBreaker(
    failureThreshold: AppConstants.circuitBreakerFailureThreshold,
    successThreshold: AppConstants.circuitBreakerSuccessThreshold,
    timeout: Duration(seconds: AppConstants.circuitBreakerTimeoutSeconds),
  );

  String? _authToken;

  ApiClient() {
    _dio = Dio(BaseOptions(
      baseUrl: AppConfig.instance.apiBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 30),
      sendTimeout: const Duration(seconds: 30),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ));

    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: _onRequest,
      onResponse: _onResponse,
      onError: _onError,
    ));

    _loadToken();
  }

  Future<void> _loadToken() async {
    _authToken = await StorageService.getApiToken();
  }

  void _onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    AppLogger.api('${options.method} ${options.path}');

    if (_authToken != null) {
      options.headers['Authorization'] = 'Bearer $_authToken';
    }

    handler.next(options);
  }

  void _onResponse(Response response, ResponseInterceptorHandler handler) {
    AppLogger.api('Response ${response.statusCode}: ${response.requestOptions.path}');
    _circuitBreaker.recordSuccess();
    handler.next(response);
  }

  void _onError(DioException error, ErrorInterceptorHandler handler) {
    AppLogger.error(
      'API Error: ${error.message}',
      tag: 'API',
      error: error,
    );

    _circuitBreaker.recordFailure();

    // Handle specific error codes
    if (error.response?.statusCode == 401) {
      // Token expired, clear it
      _authToken = null;
      StorageService.clearApiToken();
    }

    handler.next(error);
  }

  /// Check if circuit breaker is open
  bool get isCircuitOpen => _circuitBreaker.isOpen;

  /// Set authentication token
  void setAuthToken(String token) {
    _authToken = token;
  }

  /// Clear authentication token
  void clearAuthToken() {
    _authToken = null;
  }

  /// Generic GET request
  Future<T> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    T Function(dynamic)? fromJson,
  }) async {
    if (_circuitBreaker.isOpen) {
      throw ApiException('Service temporarily unavailable', 503);
    }

    try {
      final response = await _dio.get(
        path,
        queryParameters: queryParameters,
      );

      if (fromJson != null) {
        return fromJson(response.data);
      }
      return response.data as T;
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  /// Generic POST request
  Future<T> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    T Function(dynamic)? fromJson,
  }) async {
    if (_circuitBreaker.isOpen) {
      throw ApiException('Service temporarily unavailable', 503);
    }

    try {
      final response = await _dio.post(
        path,
        data: data,
        queryParameters: queryParameters,
      );

      if (fromJson != null) {
        return fromJson(response.data);
      }
      return response.data as T;
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  /// Generic PUT request
  Future<T> put<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    T Function(dynamic)? fromJson,
  }) async {
    if (_circuitBreaker.isOpen) {
      throw ApiException('Service temporarily unavailable', 503);
    }

    try {
      final response = await _dio.put(
        path,
        data: data,
        queryParameters: queryParameters,
      );

      if (fromJson != null) {
        return fromJson(response.data);
      }
      return response.data as T;
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  /// Generic DELETE request
  Future<T> delete<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    T Function(dynamic)? fromJson,
  }) async {
    if (_circuitBreaker.isOpen) {
      throw ApiException('Service temporarily unavailable', 503);
    }

    try {
      final response = await _dio.delete(
        path,
        data: data,
        queryParameters: queryParameters,
      );

      if (fromJson != null) {
        return fromJson(response.data);
      }
      return response.data as T;
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  /// Download file as stream
  Future<Stream<List<int>>> downloadStream(String path) async {
    if (_circuitBreaker.isOpen) {
      throw ApiException('Service temporarily unavailable', 503);
    }

    try {
      final response = await _dio.get<ResponseBody>(
        path,
        options: Options(responseType: ResponseType.stream),
      );

      return response.data!.stream;
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  /// Download file to path
  Future<void> downloadFile(String url, String savePath) async {
    if (_circuitBreaker.isOpen) {
      throw ApiException('Service temporarily unavailable', 503);
    }

    try {
      await _dio.download(url, savePath);
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  ApiException _mapDioError(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return ApiException('Connection timeout', 408);
      case DioExceptionType.connectionError:
        return ApiException('Connection error', 0);
      case DioExceptionType.badResponse:
        final statusCode = e.response?.statusCode ?? 500;
        final message = _getErrorMessage(e.response?.data) ?? e.message ?? 'Unknown error';
        return ApiException(message, statusCode);
      case DioExceptionType.cancel:
        return ApiException('Request cancelled', 0);
      default:
        return ApiException(e.message ?? 'Unknown error', 0);
    }
  }

  String? _getErrorMessage(dynamic data) {
    if (data is Map) {
      return data['message'] as String? ??
          data['error'] as String? ??
          data['detail'] as String?;
    }
    return null;
  }
}

/// API exception
class ApiException implements Exception {
  const ApiException(this.message, this.statusCode);

  final String message;
  final int statusCode;

  bool get isUnauthorized => statusCode == 401;
  bool get isForbidden => statusCode == 403;
  bool get isNotFound => statusCode == 404;
  bool get isServerError => statusCode >= 500;

  @override
  String toString() => 'ApiException: $message (status: $statusCode)';
}
