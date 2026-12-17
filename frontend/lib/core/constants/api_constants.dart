import 'package:flutter/foundation.dart';

class ApiConstants {
  static const students = '/students';
  static const defaultPerPage = 10;

  static const _configuredBaseUrl = String.fromEnvironment('BASE_URL');

  static String get baseUrl {
    if (_configuredBaseUrl.isNotEmpty) {
      return _configuredBaseUrl.replaceFirst(RegExp(r'/+$'), '');
    }

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000/api/v1';
    }

    return 'http://127.0.0.1:8000/api/v1';
  }

  static String student(int id) => '$students/$id';
}
