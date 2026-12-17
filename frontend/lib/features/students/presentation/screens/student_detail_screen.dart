import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/widgets/responsive_layout.dart';
import '../../domain/entities/student.dart';
import '../providers/student_provider.dart';
import '../widgets/empty_state.dart';

class StudentDetailScreen extends ConsumerWidget {
  const StudentDetailScreen({required this.studentId, super.key});

  final int studentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final studentState = ref.watch(studentDetailsProvider(studentId));

    return studentState.when(
      loading: () => Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (error, stackTrace) => Scaffold(
        appBar: AppBar(),
        body: EmptyState(
          icon: Icons.cloud_off,
          title: 'Could not load student',
          subtitle: error.toString(),
          action: TextButton(
            onPressed: () => ref.invalidate(studentDetailsProvider(studentId)),
            child: const Text('Retry'),
          ),
        ),
      ),
      data: (student) => _StudentDetails(student: student),
    );
  }
}

class _StudentDetails extends StatelessWidget {
  const _StudentDetails({required this.student});

  final Student student;

  @override
  Widget build(BuildContext context) {
    final pad = pageHorizontalPadding(context);
    final initial = student.name.isNotEmpty
        ? student.name.substring(0, 1).toUpperCase()
        : '?';
    return Scaffold(
      appBar: AppBar(
        title: Text(student.name),
        actions: [
          IconButton(
            tooltip: 'Edit student',
            onPressed: () =>
                context.push('/students/${student.id}/edit', extra: student),
            icon: const Icon(Icons.edit_outlined),
          ),
        ],
      ),
      body: ListView(
        primary: false,
        padding: EdgeInsets.symmetric(horizontal: pad, vertical: 12),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    child: Text(
                      initial,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          student.name,
                          style: const TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${student.course} · Year ${student.yearLevel}',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Column(
                children: [
                  _DetailRow(
                    icon: Icons.person_outline,
                    label: 'Full name',
                    value: student.name,
                  ),
                  _DetailRow(
                    icon: Icons.email_outlined,
                    label: 'Email',
                    value: student.email,
                  ),
                  _DetailRow(
                    icon: Icons.school_outlined,
                    label: 'Course',
                    value: student.course,
                  ),
                  _DetailRow(
                    icon: Icons.format_list_numbered,
                    label: 'Year level',
                    value: 'Year ${student.yearLevel}',
                  ),
                  _DetailRow(
                    icon: Icons.badge_outlined,
                    label: 'Student number',
                    value: student.studentNumber ?? '—',
                  ),
                  _DetailRow(
                    icon: Icons.calendar_today_outlined,
                    label: 'Enrolled',
                    value: DateFormat.yMMMd().format(
                      student.createdAt.toLocal(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: Theme.of(context).textTheme.labelSmall),
                Text(value, style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
