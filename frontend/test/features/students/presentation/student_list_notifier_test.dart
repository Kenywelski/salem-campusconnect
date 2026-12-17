import 'package:campus_connect/core/errors/app_exception.dart';
import 'package:campus_connect/features/students/domain/entities/student.dart';
import 'package:campus_connect/features/students/domain/repositories/student_repository.dart';
import 'package:campus_connect/features/students/domain/usecases/create_student_usecase.dart';
import 'package:campus_connect/features/students/domain/usecases/delete_student_usecase.dart';
import 'package:campus_connect/features/students/domain/usecases/get_students_usecase.dart';
import 'package:campus_connect/features/students/domain/usecases/update_student_usecase.dart';
import 'package:campus_connect/features/students/presentation/providers/student_provider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final firstStudent = Student(
    id: 1,
    name: 'Jordan Santos',
    email: 'jordan@example.edu',
    course: 'BSCS',
    yearLevel: 2,
    createdAt: DateTime(2026, 1, 15),
  );
  final secondStudent = Student(
    id: 2,
    name: 'Mika Reyes',
    email: 'mika@example.edu',
    course: 'BSIT',
    yearLevel: 1,
    createdAt: DateTime(2026, 1, 16),
  );

  test('load more appends the next page of students', () async {
    final repository = _FakeStudentRepository(
      firstStudent: firstStudent,
      secondStudent: secondStudent,
    );
    final notifier = _notifier(repository);

    await notifier.fetchStudents();
    await notifier.loadMore();

    expect(notifier.state.students, [firstStudent, secondStudent]);
    expect(notifier.state.currentPage, 2);
    expect(notifier.state.hasMore, isFalse);
    notifier.dispose();
  });

  test('failed optimistic delete restores the student and its total', () async {
    final repository = _FakeStudentRepository(
      firstStudent: firstStudent,
      secondStudent: secondStudent,
      deleteFailure: const ClientException('Delete rejected.', 500),
    );
    final notifier = _notifier(repository);
    await notifier.fetchStudents();

    final delete = expectLater(
      notifier.deleteStudent(firstStudent.id),
      throwsA(isA<ClientException>()),
    );

    expect(notifier.state.students, isEmpty);
    expect(notifier.state.total, 1);
    await delete;

    expect(notifier.state.students, [firstStudent]);
    expect(notifier.state.total, 2);
    expect(notifier.state.error, 'Delete rejected.');
    notifier.dispose();
  });
}

StudentListNotifier _notifier(StudentRepository repository) {
  return StudentListNotifier(
    GetStudentsUseCase(repository),
    CreateStudentUseCase(repository),
    UpdateStudentUseCase(repository),
    DeleteStudentUseCase(repository),
  );
}

class _FakeStudentRepository implements StudentRepository {
  _FakeStudentRepository({
    required this.firstStudent,
    required this.secondStudent,
    this.deleteFailure,
  });

  final Student firstStudent;
  final Student secondStudent;
  final Object? deleteFailure;

  @override
  Future<({List<Student> students, int total, int lastPage, bool isFromCache})>
  getStudents({int page = 1, String? search}) async {
    if (page == 1) {
      return (
        students: [firstStudent],
        total: 2,
        lastPage: 2,
        isFromCache: false,
      );
    }

    return (
      students: [secondStudent],
      total: 2,
      lastPage: 2,
      isFromCache: false,
    );
  }

  @override
  Future<Student> getStudent(int id) async => firstStudent;

  @override
  Future<Student> createStudent(Map<String, dynamic> data) async =>
      secondStudent;

  @override
  Future<Student> updateStudent(int id, Map<String, dynamic> data) async =>
      secondStudent;

  @override
  Future<void> deleteStudent(int id) async {
    if (deleteFailure != null) {
      throw deleteFailure!;
    }
  }
}
