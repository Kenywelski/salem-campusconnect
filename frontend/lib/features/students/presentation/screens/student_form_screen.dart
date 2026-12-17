import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/widgets/responsive_layout.dart';
import '../../domain/entities/student.dart';
import '../providers/student_provider.dart';

class StudentFormScreen extends ConsumerStatefulWidget {
  const StudentFormScreen({this.student, super.key});

  final Student? student;

  @override
  ConsumerState<StudentFormScreen> createState() => _StudentFormScreenState();
}

class StudentEditRouteScreen extends ConsumerWidget {
  const StudentEditRouteScreen({required this.studentId, super.key});

  final int studentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(studentDetailsProvider(studentId))
        .when(
          loading: () => Scaffold(
            appBar: AppBar(),
            body: const Center(child: CircularProgressIndicator()),
          ),
          error: (error, stackTrace) => Scaffold(
            appBar: AppBar(),
            body: Center(child: Text('Could not load student: $error')),
          ),
          data: (student) => StudentFormScreen(student: student),
        );
  }
}

class _StudentFormScreenState extends ConsumerState<StudentFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _nameController = TextEditingController(
    text: widget.student?.name ?? '',
  );
  late final _emailController = TextEditingController(
    text: widget.student?.email ?? '',
  );
  late final _courseController = TextEditingController(
    text: widget.student?.course ?? '',
  );
  late final _studentNumberController = TextEditingController(
    text: widget.student?.studentNumber ?? '',
  );
  late int _yearLevel = widget.student?.yearLevel ?? 1;
  bool _isSaving = false;

  bool get _isEditing => widget.student != null;

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() => _isSaving = true);
    final data = {
      'name': _nameController.text.trim(),
      'email': _emailController.text.trim(),
      'course': _courseController.text.trim(),
      'year_level': _yearLevel,
      'student_number': _studentNumberController.text.trim().isEmpty
          ? null
          : _studentNumberController.text.trim(),
    };

    try {
      final notifier = ref.read(studentListProvider.notifier);
      if (_isEditing) {
        await notifier.updateStudent(widget.student!.id, data);
      } else {
        await notifier.createStudent(data);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isEditing
                  ? 'Student updated successfully.'
                  : 'Student created successfully.',
            ),
          ),
        );
        context.pop();
      }
    } on ClientException catch (exception) {
      _showError(exception.message, exception.errors);
    } on AppException catch (exception) {
      _showError(exception.message);
    } catch (error) {
      _showError(error.toString());
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  void _showError(String message, [Map<String, dynamic>? errors]) {
    final validationMessages = errors?.entries
        .map((entry) {
          final value = entry.value;
          final detail = value is List ? value.join(', ') : value.toString();
          return '${entry.key}: $detail';
        })
        .join('\n');

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          validationMessages == null || validationMessages.isEmpty
              ? message
              : validationMessages,
        ),
        backgroundColor: Theme.of(context).colorScheme.error,
        duration: const Duration(seconds: 5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pad = pageHorizontalPadding(context);
    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Edit Student' : 'New Student')),
      body: SafeArea(
        child: SingleChildScrollView(
          primary: false,
          padding: EdgeInsets.symmetric(horizontal: pad, vertical: 12),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _nameController,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Full name *',
                        prefixIcon: Icon(Icons.person_outline),
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                              ? 'Name is required.'
                              : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Email address *',
                        prefixIcon: Icon(Icons.email_outlined),
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Email is required.';
                        }
                        if (!RegExp(r'^[\w.+-]+@[\w-]+\.[\w.-]+$')
                            .hasMatch(value.trim())) {
                          return 'Enter a valid email address.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _courseController,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'Course *',
                        prefixIcon: Icon(Icons.school_outlined),
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                              ? 'Course is required.'
                              : null,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      initialValue: _yearLevel,
                      decoration: const InputDecoration(
                        labelText: 'Year level *',
                        prefixIcon: Icon(Icons.format_list_numbered),
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: List.generate(
                        5,
                        (index) => DropdownMenuItem(
                          value: index + 1,
                          child: Text('Year ${index + 1}'),
                        ),
                      ),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _yearLevel = value);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _studentNumberController,
                      decoration: const InputDecoration(
                        labelText: 'Student number (optional)',
                        prefixIcon: Icon(Icons.badge_outlined),
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 18),
                    FilledButton.icon(
                      onPressed: _isSaving ? null : _submit,
                      icon: _isSaving
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Icon(_isEditing ? Icons.save_outlined : Icons.add),
                      label: Text(
                        _isEditing ? 'Save changes' : 'Create student',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _courseController.dispose();
    _studentNumberController.dispose();
    super.dispose();
  }
}
