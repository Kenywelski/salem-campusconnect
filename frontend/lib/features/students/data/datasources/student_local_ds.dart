import 'package:hive_flutter/hive_flutter.dart';

import '../models/student_model.dart';

class StudentLocalDataSource {
  static const _boxName = 'students_cache';

  Future<Box<StudentModel>> _box() async {
    if (Hive.isBoxOpen(_boxName)) {
      return Hive.box<StudentModel>(_boxName);
    }

    return Hive.openBox<StudentModel>(_boxName);
  }

  Future<List<StudentModel>> getCachedStudents() async {
    final box = await _box();
    return box.values.toList();
  }

  Future<void> cacheStudents(List<StudentModel> students) async {
    final box = await _box();
    await box.clear();
    await box.putAll({for (final student in students) student.id: student});
  }

  Future<void> putStudent(StudentModel student) async {
    final box = await _box();
    await box.put(student.id, student);
  }

  Future<void> removeStudent(int id) async {
    final box = await _box();
    await box.delete(id);
  }
}
