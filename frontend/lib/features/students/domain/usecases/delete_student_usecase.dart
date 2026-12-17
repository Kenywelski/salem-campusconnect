import '../repositories/student_repository.dart';

class DeleteStudentUseCase {
  const DeleteStudentUseCase(this._repository);

  final StudentRepository _repository;

  Future<void> call(int id) {
    return _repository.deleteStudent(id);
  }
}
