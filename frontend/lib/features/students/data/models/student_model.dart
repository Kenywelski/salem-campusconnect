import 'package:hive/hive.dart';

import '../../domain/entities/student.dart';

part 'student_model.g.dart';

@HiveType(typeId: 1)
class StudentModel extends HiveObject {
  StudentModel({
    required this.id,
    required this.name,
    required this.email,
    required this.course,
    required this.yearLevel,
    required this.createdAt,
    this.studentNumber,
  });

  @HiveField(0)
  final int id;

  @HiveField(1)
  final String name;

  @HiveField(2)
  final String email;

  @HiveField(3)
  final String course;

  @HiveField(4)
  final int yearLevel;

  @HiveField(5)
  final String? studentNumber;

  @HiveField(6)
  final DateTime createdAt;

  factory StudentModel.fromJson(Map<String, dynamic> json) {
    return StudentModel(
      id: json['id'] as int,
      name: json['name'] as String,
      email: json['email'] as String,
      course: json['course'] as String,
      yearLevel: json['year_level'] as int,
      studentNumber: json['student_number'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  factory StudentModel.fromEntity(Student student) {
    return StudentModel(
      id: student.id,
      name: student.name,
      email: student.email,
      course: student.course,
      yearLevel: student.yearLevel,
      studentNumber: student.studentNumber,
      createdAt: student.createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'course': course,
      'year_level': yearLevel,
      'student_number': studentNumber,
      'created_at': createdAt.toIso8601String(),
    };
  }

  Student toEntity() {
    return Student(
      id: id,
      name: name,
      email: email,
      course: course,
      yearLevel: yearLevel,
      studentNumber: studentNumber,
      createdAt: createdAt,
    );
  }
}
