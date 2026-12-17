import 'dart:io';

import 'package:campus_connect/features/students/data/datasources/student_local_ds.dart';
import 'package:campus_connect/features/students/data/models/student_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  late Directory temporaryDirectory;

  setUpAll(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'campus-connect-hive-',
    );
    Hive.init(temporaryDirectory.path);
    Hive.registerAdapter(StudentModelAdapter());
  });

  tearDownAll(() async {
    await Hive.close();
    await temporaryDirectory.delete(recursive: true);
  });

  test('caches and removes student records from Hive', () async {
    final dataSource = StudentLocalDataSource();
    final student = StudentModel(
      id: 1,
      name: 'Jordan Santos',
      email: 'jordan@example.edu',
      course: 'BSCS',
      yearLevel: 2,
      studentNumber: '2026-00001',
      createdAt: DateTime(2026, 1, 15),
    );

    await dataSource.cacheStudents([student]);
    final cachedStudents = await dataSource.getCachedStudents();

    expect(cachedStudents.single.toJson(), student.toJson());

    await dataSource.removeStudent(student.id);

    expect(await dataSource.getCachedStudents(), isEmpty);
  });
}
