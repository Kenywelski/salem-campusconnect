import '../entities/student.dart';
import '../repositories/student_repository.dart';

class GetStudentsUseCase {
  const GetStudentsUseCase(this._repository);

  final StudentRepository _repository;

  Future<({List<Student> students, int total, int lastPage, bool isFromCache})>
  call({int page = 1, String? search}) {
    return _repository.getStudents(page: page, search: search);
  }
}
