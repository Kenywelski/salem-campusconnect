import 'package:campus_connect/core/errors/app_exception.dart';
import 'package:campus_connect/features/students/data/datasources/student_local_ds.dart';
import 'package:campus_connect/features/students/data/datasources/student_remote_ds.dart';
import 'package:campus_connect/features/students/data/models/student_model.dart';
import 'package:campus_connect/features/students/data/repositories/student_repository_impl.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final cachedStudent = StudentModel(
    id: 1,
    name: 'Jordan Santos',
    email: 'jordan@example.edu',
    course: 'BSCS',
    yearLevel: 2,
    studentNumber: '2026-00001',
    createdAt: DateTime(2026, 1, 15),
  );

  test('refreshes the cache after a successful unfiltered request', () async {
    final local = _FakeStudentLocalDataSource();
    final remote = _FakeStudentRemoteDataSource(
      result: (students: [cachedStudent], total: 1, lastPage: 1),
    );
    final repository = StudentRepositoryImpl(remote: remote, local: local);

    final result = await repository.getStudents();

    expect(result.students.single.name, 'Jordan Santos');
    expect(result.isFromCache, isFalse);
    expect(local.cachedStudents, [cachedStudent]);
  });

  test(
    'returns cached students when the unfiltered first page is offline',
    () async {
      final local = _FakeStudentLocalDataSource(
        cachedStudents: [cachedStudent],
      );
      final remote = _FakeStudentRemoteDataSource(
        failure: const NetworkException('No internet connection.'),
      );
      final repository = StudentRepositoryImpl(remote: remote, local: local);

      final result = await repository.getStudents();

      expect(result.students.single.email, 'jordan@example.edu');
      expect(result.isFromCache, isTrue);
      expect(result.lastPage, 1);
    },
  );

  test('does not use an unfiltered cache for an offline search', () async {
    final local = _FakeStudentLocalDataSource(cachedStudents: [cachedStudent]);
    final remote = _FakeStudentRemoteDataSource(
      failure: const NetworkException('No internet connection.'),
    );
    final repository = StudentRepositoryImpl(remote: remote, local: local);

    await expectLater(
      repository.getStudents(search: 'Unknown'),
      throwsA(isA<NetworkException>()),
    );
  });
}

class _FakeStudentRemoteDataSource extends StudentRemoteDataSource {
  _FakeStudentRemoteDataSource({
    this.result = (students: const [], total: 0, lastPage: 1),
    this.failure,
  }) : super(dio: Dio());

  final ({List<StudentModel> students, int total, int lastPage}) result;
  final Object? failure;

  @override
  Future<({List<StudentModel> students, int total, int lastPage})> getStudents({
    int page = 1,
    String? search,
  }) async {
    if (failure != null) {
      throw failure!;
    }

    return result;
  }
}

class _FakeStudentLocalDataSource extends StudentLocalDataSource {
  _FakeStudentLocalDataSource({this.cachedStudents = const []});

  List<StudentModel> cachedStudents;

  @override
  Future<List<StudentModel>> getCachedStudents() async {
    return cachedStudents;
  }

  @override
  Future<void> cacheStudents(List<StudentModel> students) async {
    cachedStudents = students;
  }
}
