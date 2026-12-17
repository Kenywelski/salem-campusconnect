import 'package:dio/dio.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../models/student_model.dart';

class StudentRemoteDataSource {
  StudentRemoteDataSource({Dio? dio}) : _dio = dio ?? DioClient.instance.dio;

  final Dio _dio;

  Future<({List<StudentModel> students, int total, int lastPage})> getStudents({
    int page = 1,
    String? search,
  }) {
    return _withMappedErrors(() async {
      final response = await _dio.get(
        ApiConstants.students,
        queryParameters: {
          'page': page,
          'per_page': ApiConstants.defaultPerPage,
          if (search != null && search.isNotEmpty) 'search': search,
        },
      );
      final envelope = Map<String, dynamic>.from(response.data as Map);
      final metadata = Map<String, dynamic>.from(envelope['meta'] as Map);
      final students = (envelope['data'] as List)
          .map(
            (item) =>
                StudentModel.fromJson(Map<String, dynamic>.from(item as Map)),
          )
          .toList();

      return (
        students: students,
        total: metadata['total'] as int,
        lastPage: metadata['last_page'] as int,
      );
    });
  }

  Future<StudentModel> getStudent(int id) {
    return _withMappedErrors(() async {
      final response = await _dio.get(ApiConstants.student(id));
      final envelope = Map<String, dynamic>.from(response.data as Map);
      return StudentModel.fromJson(
        Map<String, dynamic>.from(envelope['data'] as Map),
      );
    });
  }

  Future<StudentModel> createStudent(Map<String, dynamic> data) {
    return _withMappedErrors(() async {
      final response = await _dio.post(ApiConstants.students, data: data);
      final envelope = Map<String, dynamic>.from(response.data as Map);
      return StudentModel.fromJson(
        Map<String, dynamic>.from(envelope['data'] as Map),
      );
    });
  }

  Future<StudentModel> updateStudent(int id, Map<String, dynamic> data) {
    return _withMappedErrors(() async {
      final response = await _dio.put(ApiConstants.student(id), data: data);
      final envelope = Map<String, dynamic>.from(response.data as Map);
      return StudentModel.fromJson(
        Map<String, dynamic>.from(envelope['data'] as Map),
      );
    });
  }

  Future<void> deleteStudent(int id) {
    return _withMappedErrors(() async {
      await _dio.delete(ApiConstants.student(id));
    });
  }

  Future<T> _withMappedErrors<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (exception) {
      throw DioClient.mapException(exception);
    }
  }
}
