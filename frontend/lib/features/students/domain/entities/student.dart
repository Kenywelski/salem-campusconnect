class Student {
  const Student({
    required this.id,
    required this.name,
    required this.email,
    required this.course,
    required this.yearLevel,
    required this.createdAt,
    this.studentNumber,
  });

  final int id;
  final String name;
  final String email;
  final String course;
  final int yearLevel;
  final String? studentNumber;
  final DateTime createdAt;
}
