import '../entities/student.dart';
import '../repositories/student_repository.dart';

class CreateStudentUseCase {
  const CreateStudentUseCase(this._repository);

  final StudentRepository _repository;

  Future<Student> call(Map<String, dynamic> data) {
    return _repository.createStudent(data);
  }
}
