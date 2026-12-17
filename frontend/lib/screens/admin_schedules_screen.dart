import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../core/widgets/responsive_layout.dart';
import '../services/api_service.dart';

class AdminSchedulesScreen extends StatefulWidget {
  const AdminSchedulesScreen({super.key});

  @override
  State<AdminSchedulesScreen> createState() => _AdminSchedulesScreenState();
}

class _AdminSchedulesScreenState extends State<AdminSchedulesScreen> {
  static const _days = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  final _scrollController = ScrollController();
  bool _isLoading = true;
  String? _error;
  List<Map<String, dynamic>> _schedules = [];
  List<Map<String, dynamic>> _users = [];
  int? _selectedUserId;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        ApiService().getScheduleUsers(),
        ApiService().getAdminSchedules(userId: _selectedUserId),
      ]);
      if (!mounted) return;
      setState(() {
        _users = results[0];
        _schedules = results[1];
        _isLoading = false;
      });
    } on DioException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = ApiService.extractErrorMessage(
          e,
          'Could not load schedules.',
        );
        _isLoading = false;
      });
    }
  }

  String _shortTime(dynamic value, String fallback) {
    final s = value?.toString() ?? '';
    if (s.isEmpty) return fallback;
    return s.length >= 5 ? s.substring(0, 5) : s;
  }

  Future<void> _showScheduleDialog({Map<String, dynamic>? existing}) async {
    if (_users.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Create a student user first.')),
      );
      return;
    }

    final formKey = GlobalKey<FormState>();
    var userId = existing?['user_id'] as int? ??
        _selectedUserId ??
        (_users.first['id'] as int);
    if (!_users.any((u) => u['id'] == userId)) {
      userId = _users.first['id'] as int;
    }
    final codeCtrl = TextEditingController(
      text: existing?['subject_code'] as String? ?? '',
    );
    final nameCtrl = TextEditingController(
      text: existing?['subject_name'] as String? ?? '',
    );
    final instrCtrl = TextEditingController(
      text: existing?['instructor'] as String? ?? '',
    );
    final roomCtrl = TextEditingController(
      text: existing?['room'] as String? ?? '',
    );
    final startCtrl = TextEditingController(
      text: _shortTime(existing?['time_start'], '08:00'),
    );
    final endCtrl = TextEditingController(
      text: _shortTime(existing?['time_end'], '09:30'),
    );
    final unitsCtrl = TextEditingController(
      text: (existing?['units'] ?? 3).toString(),
    );
    var day = existing?['day'] as String? ?? 'Monday';
    var isSaving = false;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Add Class Schedule' : 'Edit Schedule'),
          content: SizedBox(
            width: responsiveDialogWidth(ctx),
            child: SingleChildScrollView(
              primary: false,
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<int>(
                      initialValue: userId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Student / User *',
                        border: OutlineInputBorder(),
                      ),
                      items: _users
                          .map(
                            (u) => DropdownMenuItem<int>(
                              value: u['id'] as int,
                              child: Text(
                                '${u['name']} (${u['role']})',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setDialogState(() => userId = v);
                      },
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: TextFormField(
                            controller: codeCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Code *',
                              hintText: 'CS101',
                              border: OutlineInputBorder(),
                            ),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Required'
                                : null,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            controller: unitsCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Units *',
                              border: OutlineInputBorder(),
                            ),
                            validator: (v) {
                              final n = int.tryParse(v ?? '');
                              return (n == null || n < 1 || n > 12)
                                  ? '1-12'
                                  : null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Subject Name *',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Subject name is required'
                          : null,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: instrCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Instructor *',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Instructor is required'
                          : null,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: day,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Day *',
                              border: OutlineInputBorder(),
                            ),
                            items: _days
                                .map(
                                  (d) => DropdownMenuItem(
                                    value: d,
                                    child: Text(d),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) {
                              if (v != null) setDialogState(() => day = v);
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            controller: roomCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Room *',
                              border: OutlineInputBorder(),
                            ),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Required'
                                : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: startCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Start (HH:MM) *',
                              border: OutlineInputBorder(),
                            ),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Required'
                                : null,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            controller: endCtrl,
                            decoration: const InputDecoration(
                              labelText: 'End (HH:MM) *',
                              border: OutlineInputBorder(),
                            ),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Required'
                                : null,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      if (!(formKey.currentState?.validate() ?? false)) return;
                      setDialogState(() => isSaving = true);
                      final payload = <String, dynamic>{
                        'user_id': userId,
                        'subject_code': codeCtrl.text.trim(),
                        'subject_name': nameCtrl.text.trim(),
                        'instructor': instrCtrl.text.trim(),
                        'day': day,
                        'time_start': startCtrl.text.trim(),
                        'time_end': endCtrl.text.trim(),
                        'room': roomCtrl.text.trim(),
                        'units': int.parse(unitsCtrl.text.trim()),
                        'semester': '1st',
                        'school_year': '2025-2026',
                      };
                      try {
                        if (existing == null) {
                          await ApiService().createSchedule(payload);
                        } else {
                          await ApiService().updateSchedule(
                            existing['id'] as int,
                            payload,
                          );
                        }
                        if (ctx.mounted) Navigator.pop(ctx, true);
                      } on DioException catch (e) {
                        setDialogState(() => isSaving = false);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                ApiService.extractErrorMessage(
                                  e,
                                  'Failed to save schedule.',
                                ),
                              ),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      }
                    },
              child: isSaving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(existing == null ? 'Create' : 'Save'),
            ),
          ],
        ),
      ),
    );

    for (final c in [
      codeCtrl,
      nameCtrl,
      instrCtrl,
      roomCtrl,
      startCtrl,
      endCtrl,
      unitsCtrl,
    ]) {
      c.dispose();
    }

    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            existing == null ? 'Schedule created.' : 'Schedule updated.',
          ),
        ),
      );
      _loadAll();
    }
  }

  Future<void> _deleteSchedule(Map<String, dynamic> schedule) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Schedule?'),
        content: Text(
          'Delete ${schedule['subject_code']} (${schedule['day']})?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ApiService().deleteSchedule(schedule['id'] as int);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Schedule deleted.')),
      );
      _loadAll();
    } on DioException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ApiService.extractErrorMessage(e, 'Failed to delete schedule.'),
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final pad = pageHorizontalPadding(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Manage Schedules')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showScheduleDialog(),
        icon: const Icon(Icons.add),
        label: const Text('Add Class'),
      ),
      body: Column(
        children: [
          if (_users.isNotEmpty)
            Padding(
              padding: EdgeInsets.fromLTRB(pad, 10, pad, 6),
              child: DropdownButtonFormField<int?>(
                initialValue: _selectedUserId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Filter by Student / User',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text('All Users'),
                  ),
                  ..._users.map(
                    (u) => DropdownMenuItem<int?>(
                      value: u['id'] as int,
                      child: Text(
                        '${u['name']} (${u['email']})',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
                onChanged: (v) {
                  setState(() => _selectedUserId = v);
                  _loadAll();
                },
              ),
            ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(_error!, textAlign: TextAlign.center),
                            TextButton(
                              onPressed: _loadAll,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadAll,
                        child: _schedules.isEmpty
                            ? ListView(
                                primary: false,
                                physics: const AlwaysScrollableScrollPhysics(),
                                children: const [
                                  SizedBox(height: 120),
                                  Center(child: Text('No schedules found.')),
                                ],
                              )
                            : ListView.builder(
                                controller: _scrollController,
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: EdgeInsets.fromLTRB(
                                  pad,
                                  4,
                                  pad,
                                  80,
                                ),
                                itemCount: _schedules.length,
                                itemBuilder: (ctx, i) {
                                  final s = _schedules[i];
                                  final owner =
                                      s['user'] as Map<String, dynamic>?;
                                  final code =
                                      s['subject_code']?.toString() ?? 'NA';
                                  return Card(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 10,
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 3,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: Colors.blue.shade50,
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                child: Text(
                                                  code,
                                                  style: TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 11.5,
                                                    color: Colors.blue.shade900,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                  '${s['subject_name']}',
                                                  style: const TextStyle(
                                                    fontSize: 14.5,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ),
                                              IconButton(
                                                tooltip: 'Edit schedule',
                                                visualDensity:
                                                    VisualDensity.compact,
                                                icon: const Icon(
                                                  Icons.edit_outlined,
                                                  size: 18,
                                                ),
                                                onPressed: () =>
                                                    _showScheduleDialog(
                                                  existing: s,
                                                ),
                                              ),
                                              IconButton(
                                                tooltip: 'Delete schedule',
                                                visualDensity:
                                                    VisualDensity.compact,
                                                icon: const Icon(
                                                  Icons.delete_outline,
                                                  size: 18,
                                                  color: Colors.red,
                                                ),
                                                onPressed: () =>
                                                    _deleteSchedule(s),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            'Student: ${owner?['name'] ?? 'User #${s['user_id']}'}',
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w500,
                                              color: Colors.grey.shade800,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Wrap(
                                            spacing: 12,
                                            runSpacing: 4,
                                            children: [
                                              Text(
                                                '${s['day']} • ${_shortTime(s['time_start'], '')}-${_shortTime(s['time_end'], '')}',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.grey.shade700,
                                                ),
                                              ),
                                              Text(
                                                'Room: ${s['room']}',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.grey.shade700,
                                                ),
                                              ),
                                              Text(
                                                '${s['instructor']}',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.grey.shade700,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
          ),
        ],
      ),
    );
  }
}
