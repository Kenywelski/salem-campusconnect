import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/api_constants.dart';
import '../errors/app_exception.dart';
import '../navigation/app_navigation.dart';

class DioClient {
  DioClient._internal() {
    _dio = Dio(
      BaseOptions(
        baseUrl: ApiConstants.baseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
        headers: const {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ),
    )..interceptors.add(_AuthInterceptor());
  }

  static final DioClient instance = DioClient._internal();

  late final Dio _dio;

  Dio get dio => _dio;

  static AppException mapException(DioException exception) {
    switch (exception.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.connectionError:
        return const NetworkException(
          'Connection failed. Check your network and try again.',
        );
      case DioExceptionType.badResponse:
        final statusCode = exception.response?.statusCode ?? 0;
        final responseData = exception.response?.data;
        final message = responseData is Map
            ? responseData['message'] as String? ?? 'The request failed.'
            : 'The request failed.';
        final rawErrors = responseData is Map ? responseData['errors'] : null;
        final errors = rawErrors is Map
            ? rawErrors.map<String, dynamic>(
                (key, value) => MapEntry(key.toString(), value),
              )
            : null;

        if (statusCode >= 500) {
          return ServerException(message);
        }

        return ClientException(message, statusCode, errors: errors);
      default:
        return UnknownException(
          exception.message ?? 'An unexpected error occurred.',
        );
    }
  }
}

class _AuthInterceptor extends Interceptor {
  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final preferences = await SharedPreferences.getInstance();
    final token = preferences.getString('auth_token');

    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }

    handler.next(options);
  }

  @override
  void onError(DioException exception, ErrorInterceptorHandler handler) async {
    if (exception.response?.statusCode == 401 &&
        !exception.requestOptions.path.endsWith('/auth/login')) {
      final preferences = await SharedPreferences.getInstance();
      await preferences.remove('auth_token');
      await preferences.remove('user_data');
      redirectToLogin();
    }

    handler.next(exception);
  }
}
