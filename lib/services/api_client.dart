import 'dart:io';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';

enum ApiErrorType { offline, timeout, server, empty, unknown }

class ApiException implements Exception {
  final ApiErrorType type;
  final String message;
  const ApiException(this.type, this.message);

  String get userMessage {
    switch (type) {
      case ApiErrorType.offline:
        return "You're offline. Check your connection and try again.";
      case ApiErrorType.timeout:
        return 'The server took too long to answer.';
      case ApiErrorType.empty:
        return 'Nothing found.';
      default:
        return message;
    }
  }

  @override
  String toString() => 'ApiException($type): $message';
}

/// Thin Dio wrapper: connectivity pre-check, timeouts and error mapping.
class ApiClient {
  final Dio _dio;

  ApiClient(String baseUrl)
      : _dio = Dio(BaseOptions(
          baseUrl: baseUrl,
          connectTimeout: const Duration(seconds: 8),
          sendTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
          responseType: ResponseType.json,
        ));

  static Future<bool> isOnline() async {
    final r = await Connectivity().checkConnectivity();
    return !r.every((e) => e == ConnectivityResult.none);
  }

  Future<Map<String, dynamic>> getJson(String path, {Map<String, dynamic>? query}) async {
    if (!await isOnline()) {
      throw const ApiException(ApiErrorType.offline, 'offline');
    }
    try {
      final res = await _dio.get<dynamic>(path, queryParameters: query);
      final data = res.data;
      if (data is Map) return data.cast<String, dynamic>();
      throw const ApiException(ApiErrorType.unknown, 'Unexpected server response.');
    } on DioException catch (e) {
      throw _map(e);
    } on TypeError {
      throw const ApiException(ApiErrorType.unknown, 'Could not read the server response.');
    }
  }

  ApiException _map(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const ApiException(ApiErrorType.timeout, 'timeout');
      case DioExceptionType.connectionError:
        return const ApiException(ApiErrorType.offline, 'offline');
      case DioExceptionType.badResponse:
        final code = e.response?.statusCode ?? 0;
        if (code == 429) {
          return const ApiException(ApiErrorType.server, 'Too many requests. Try again in a moment.');
        }
        if (code == 401 || code == 403) {
          return const ApiException(ApiErrorType.server, 'The API key is missing or invalid.');
        }
        return ApiException(ApiErrorType.server, 'Server error ($code).');
      default:
        if (e.error is SocketException) {
          return const ApiException(ApiErrorType.offline, 'offline');
        }
        return const ApiException(ApiErrorType.unknown, 'Something went wrong.');
    }
  }
}
