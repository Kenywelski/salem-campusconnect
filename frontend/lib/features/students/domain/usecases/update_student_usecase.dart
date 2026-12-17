import '../entities/student.dart';
import '../repositories/student_repository.dart';

class UpdateStudentUseCase {
  const UpdateStudentUseCase(this._repository);

  final StudentRepository _repository;

  Future<Student> call(int id, Map<String, dynamic> data) {
    return _repository.updateStudent(id, data);
  }
}
