import '../entities/student.dart';

abstract interface class StudentRepository {
  Future<({List<Student> students, int total, int lastPage, bool isFromCache})>
  getStudents({int page = 1, String? search});

  Future<Student> getStudent(int id);

  Future<Student> createStudent(Map<String, dynamic> data);

  Future<Student> updateStudent(int id, Map<String, dynamic> data);

  Future<void> deleteStudent(int id);
}
