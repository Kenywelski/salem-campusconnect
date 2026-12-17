import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/student_repository_impl.dart';
import '../../domain/entities/student.dart';
import '../../domain/repositories/student_repository.dart';
import '../../domain/usecases/create_student_usecase.dart';
import '../../domain/usecases/delete_student_usecase.dart';
import '../../domain/usecases/get_students_usecase.dart';
import '../../domain/usecases/update_student_usecase.dart';

final studentRepositoryProvider = Provider<StudentRepository>((ref) {
  return StudentRepositoryImpl();
});

final getStudentsUseCaseProvider = Provider<GetStudentsUseCase>((ref) {
  return GetStudentsUseCase(ref.watch(studentRepositoryProvider));
});

final createStudentUseCaseProvider = Provider<CreateStudentUseCase>((ref) {
  return CreateStudentUseCase(ref.watch(studentRepositoryProvider));
});

final updateStudentUseCaseProvider = Provider<UpdateStudentUseCase>((ref) {
  return UpdateStudentUseCase(ref.watch(studentRepositoryProvider));
});

final deleteStudentUseCaseProvider = Provider<DeleteStudentUseCase>((ref) {
  return DeleteStudentUseCase(ref.watch(studentRepositoryProvider));
});

final studentSearchProvider = StateProvider.autoDispose<String>((ref) => '');

final studentListProvider =
    StateNotifierProvider.autoDispose<StudentListNotifier, StudentListState>((
      ref,
    ) {
      return StudentListNotifier(
        ref.watch(getStudentsUseCaseProvider),
        ref.watch(createStudentUseCaseProvider),
        ref.watch(updateStudentUseCaseProvider),
        ref.watch(deleteStudentUseCaseProvider),
      );
    });

final studentDetailsProvider = FutureProvider.family<Student, int>((
  ref,
  id,
) async {
  final students = ref.watch(
    studentListProvider.select((state) => state.students),
  );
  for (final student in students) {
    if (student.id == id) {
      return student;
    }
  }

  return ref.read(studentRepositoryProvider).getStudent(id);
});

class StudentListState {
  const StudentListState({
    this.students = const [],
    this.isLoading = false,
    this.isLoadingMore = false,
    this.currentPage = 0,
    this.lastPage = 1,
    this.total = 0,
    this.error,
    this.isFromCache = false,
  });

  final List<Student> students;
  final bool isLoading;
  final bool isLoadingMore;
  final int currentPage;
  final int lastPage;
  final int total;
  final String? error;
  final bool isFromCache;

  bool get hasMore => currentPage < lastPage;

  StudentListState copyWith({
    List<Student>? students,
    bool? isLoading,
    bool? isLoadingMore,
    int? currentPage,
    int? lastPage,
    int? total,
    String? error,
    bool clearError = false,
    bool? isFromCache,
  }) {
    return StudentListState(
      students: students ?? this.students,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      currentPage: currentPage ?? this.currentPage,
      lastPage: lastPage ?? this.lastPage,
      total: total ?? this.total,
      error: clearError ? null : error ?? this.error,
      isFromCache: isFromCache ?? this.isFromCache,
    );
  }
}

class StudentListNotifier extends StateNotifier<StudentListState> {
  StudentListNotifier(
    this._getStudents,
    this._createStudent,
    this._updateStudent,
    this._deleteStudent,
  ) : super(const StudentListState());

  final GetStudentsUseCase _getStudents;
  final CreateStudentUseCase _createStudent;
  final UpdateStudentUseCase _updateStudent;
  final DeleteStudentUseCase _deleteStudent;
  String? _currentSearch;
  int _requestGeneration = 0;

  Future<void> fetchStudents({String? search}) async {
    _currentSearch = search;
    final requestGeneration = ++_requestGeneration;
    state = state.copyWith(
      isLoading: true,
      isLoadingMore: false,
      clearError: true,
      isFromCache: false,
    );

    try {
      final result = await _getStudents(page: 1, search: search);
      if (requestGeneration != _requestGeneration) {
        return;
      }

      state = state.copyWith(
        students: result.students,
        isLoading: false,
        currentPage: 1,
        lastPage: result.lastPage,
        total: result.total,
        isFromCache: result.isFromCache,
      );
    } catch (error) {
      if (requestGeneration != _requestGeneration) {
        return;
      }

      state = state.copyWith(isLoading: false, error: error.toString());
    }
  }

  Future<void> loadMore() async {
    if (!state.hasMore || state.isLoading || state.isLoadingMore) {
      return;
    }

    final requestGeneration = _requestGeneration;
    state = state.copyWith(isLoadingMore: true, clearError: true);
    try {
      final result = await _getStudents(
        page: state.currentPage + 1,
        search: _currentSearch,
      );
      if (requestGeneration != _requestGeneration) {
        return;
      }

      state = state.copyWith(
        students: [...state.students, ...result.students],
        isLoadingMore: false,
        currentPage: state.currentPage + 1,
        lastPage: result.lastPage,
        total: result.total,
      );
    } catch (error) {
      if (requestGeneration != _requestGeneration) {
        return;
      }

      state = state.copyWith(isLoadingMore: false, error: error.toString());
    }
  }

  Future<void> createStudent(Map<String, dynamic> data) async {
    final student = await _createStudent(data);
    state = state.copyWith(
      students: [student, ...state.students],
      total: state.total + 1,
      clearError: true,
    );
  }

  Future<void> updateStudent(int id, Map<String, dynamic> data) async {
    final updatedStudent = await _updateStudent(id, data);
    state = state.copyWith(
      students: state.students
          .map((student) => student.id == id ? updatedStudent : student)
          .toList(),
      clearError: true,
    );
  }

  Future<void> deleteStudent(int id) async {
    final previousState = state;
    state = state.copyWith(
      students: state.students.where((student) => student.id != id).toList(),
      total: state.total > 0 ? state.total - 1 : 0,
      clearError: true,
    );

    try {
      await _deleteStudent(id);
    } catch (error) {
      state = previousState.copyWith(error: error.toString());
      rethrow;
    }
  }
}
