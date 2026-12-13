import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final dynamic details;

  ApiException(this.message, {this.statusCode, this.details});

  @override
  String toString() => message;
}

class ApiClient {
  late final Dio dio;
  void Function()? onUnauthorized;

  ApiClient({String? baseUrl, this.onUnauthorized}) {
    final envUrl = dotenv.env['API_BASE_URL'];
    final finalBaseUrl = baseUrl ??
        (envUrl != null && envUrl.isNotEmpty
            ? envUrl
            : 'http://10.0.2.2:5000/api');

    final options = BaseOptions(
      baseUrl: finalBaseUrl.endsWith('/')
          ? finalBaseUrl.substring(0, finalBaseUrl.length - 1)
          : finalBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      sendTimeout: const Duration(seconds: 10),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    );

    dio = Dio(options);

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final prefs = await SharedPreferences.getInstance();
          final token = prefs.getString('auth_token');
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          return handler.next(options);
        },
        onError: (DioException e, handler) async {
          if (e.response?.statusCode == 401) {
            final prefs = await SharedPreferences.getInstance();
            await prefs.remove('auth_token');
            await prefs.remove('cached_user');
            onUnauthorized?.call();
          }

          final customError = _handleDioError(e);
          return handler.next(
            DioException(
              requestOptions: e.requestOptions,
              response: e.response,
              type: e.type,
              error: customError,
            ),
          );
        },
      ),
    );
  }

  ApiException _handleDioError(DioException error) {
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout) {
      return ApiException(
        'Connection timed out. Please check your internet connection or server availability.',
        statusCode: 408,
      );
    }

    if (error.type == DioExceptionType.connectionError) {
      return ApiException(
        'Unable to connect to Etaxfiler server. Please check your server connection.',
        statusCode: 503,
      );
    }

    if (error.response != null) {
      final status = error.response?.statusCode;
      final data = error.response?.data;

      String serverMsg = 'An unexpected server error occurred.';
      if (data is Map && data.containsKey('message')) {
        serverMsg = data['message'].toString();
      } else if (data is Map && data.containsKey('error')) {
        serverMsg = data['error'].toString();
      } else if (data is String && data.isNotEmpty) {
        serverMsg = data;
      }

      switch (status) {
        case 400:
          return ApiException(
            serverMsg.isNotEmpty ? serverMsg : 'Invalid request data.',
            statusCode: 400,
            details: data,
          );
        case 401:
          return ApiException(
            serverMsg.isNotEmpty ? serverMsg : 'Unauthorized access. Please login.',
            statusCode: 401,
          );
        case 404:
          return ApiException(
            serverMsg.isNotEmpty ? serverMsg : 'Requested resource not found.',
            statusCode: 404,
          );
        case 409:
          return ApiException(
            serverMsg.isNotEmpty
                ? serverMsg
                : 'Conflict: A return for this KRA PIN and month already exists.',
            statusCode: 409,
          );
        case 500:
        default:
          return ApiException(
            serverMsg.isNotEmpty ? serverMsg : 'Server error occurred ($status).',
            statusCode: status,
          );
      }
    }

    return ApiException(
      error.message ?? 'Network error occurred. Please try again.',
    );
  }
}
