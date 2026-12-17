import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../core/widgets/responsive_layout.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  final _searchCtrl = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _debounce;
  bool _isLoading = true;
  String? _error;
  String? _roleFilter;
  int? _currentUserId;
  List<Map<String, dynamic>> _users = [];

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    final me = await AuthService().getCachedUser();
    if (mounted) {
      setState(() => _currentUserId = me?['id'] as int?);
    }
    await _loadUsers();
  }

  Future<void> _loadUsers() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final list = await ApiService().getUsers(
        role: _roleFilter,
        search: _searchCtrl.text.trim(),
      );
      if (!mounted) return;
      setState(() {
        _users = list;
        _isLoading = false;
      });
    } on DioException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = ApiService.extractErrorMessage(e, 'Could not load users.');
        _isLoading = false;
      });
    }
  }

  void _onSearchChanged(String _) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _loadUsers);
  }

  Color _roleColor(String role) {
    switch (role) {
      case 'admin':
        return Colors.deepPurple;
      case 'faculty':
        return Colors.teal;
      default:
        return Colors.blue;
    }
  }

  Future<void> _showUserDialog({Map<String, dynamic>? existing}) async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(
      text: existing?['name'] as String? ?? '',
    );
    final emailCtrl = TextEditingController(
      text: existing?['email'] as String? ?? '',
    );
    final studentIdCtrl = TextEditingController(
      text: existing?['student_id'] as String? ?? '',
    );
    final passwordCtrl = TextEditingController();
    var role = existing?['role'] as String? ?? 'student';
    var isSaving = false;
    final isSelf = existing != null && existing['id'] == _currentUserId;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Create User' : 'Edit User'),
          content: SizedBox(
            width: responsiveDialogWidth(ctx),
            child: SingleChildScrollView(
              primary: false,
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Full Name *',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Name is required'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Email *',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'Email is required';
                        }
                        if (!v.contains('@')) return 'Enter a valid email';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: role,
                      decoration: const InputDecoration(
                        labelText: 'Role *',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'student',
                          child: Text('Student'),
                        ),
                        DropdownMenuItem(
                          value: 'faculty',
                          child: Text('Faculty'),
                        ),
                        DropdownMenuItem(value: 'admin', child: Text('Admin')),
                      ],
                      onChanged: isSelf
                          ? null
                          : (v) {
                              if (v != null) setDialogState(() => role = v);
                            },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: studentIdCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Student ID (optional)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: passwordCtrl,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: existing == null
                            ? 'Password (min 8 chars) *'
                            : 'New Password (optional)',
                        border: const OutlineInputBorder(),
                      ),
                      validator: (v) {
                        if (existing == null && (v == null || v.length < 8)) {
                          return 'Minimum 8 characters';
                        }
                        if (existing != null &&
                            v != null &&
                            v.isNotEmpty &&
                            v.length < 8) {
                          return 'Minimum 8 characters';
                        }
                        return null;
                      },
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
                      try {
                        if (existing == null) {
                          await ApiService().createUser(
                            name: nameCtrl.text.trim(),
                            email: emailCtrl.text.trim(),
                            password: passwordCtrl.text,
                            role: role,
                            studentId: studentIdCtrl.text.trim().isEmpty
                                ? null
                                : studentIdCtrl.text.trim(),
                          );
                        } else {
                          final payload = <String, dynamic>{
                            'name': nameCtrl.text.trim(),
                            'email': emailCtrl.text.trim(),
                            'role': role,
                            'student_id': studentIdCtrl.text.trim().isEmpty
                                ? null
                                : studentIdCtrl.text.trim(),
                          };
                          if (passwordCtrl.text.isNotEmpty) {
                            payload['password'] = passwordCtrl.text;
                            payload['password_confirmation'] =
                                passwordCtrl.text;
                          }
                          await ApiService().updateUser(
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
                                  'Failed to save user.',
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

    nameCtrl.dispose();
    emailCtrl.dispose();
    studentIdCtrl.dispose();
    passwordCtrl.dispose();

    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(existing == null ? 'User created.' : 'User updated.'),
        ),
      );
      _loadUsers();
    }
  }

  Future<void> _deleteUser(Map<String, dynamic> user) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete User Account?'),
        content: Text(
          'Permanently delete ${user['name']} (${user['email']}) from users?',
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
      await ApiService().deleteUser(user['id'] as int);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Deleted ${user['name']}.')),
      );
      _loadUsers();
    } on DioException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ApiService.extractErrorMessage(e, 'Failed to delete user.'),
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
      appBar: AppBar(title: const Text('Manage Users')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showUserDialog(),
        icon: const Icon(Icons.person_add),
        label: const Text('Add User'),
      ),
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(pad, 10, pad, 4),
            child: TextField(
              controller: _searchCtrl,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Search name, email, or student ID',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchCtrl.clear();
                          _loadUsers();
                        },
                      )
                    : null,
                border: const OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: pad, vertical: 4),
              child: Row(
                children: [
                  for (final entry in <String?, String>{
                    null: 'All',
                    'student': 'Students',
                    'faculty': 'Faculty',
                    'admin': 'Admins',
                  }.entries)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        visualDensity: VisualDensity.compact,
                        label: Text(entry.value),
                        selected: _roleFilter == entry.key,
                        onSelected: (_) {
                          setState(() => _roleFilter = entry.key);
                          _loadUsers();
                        },
                      ),
                    ),
                ],
              ),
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
                              onPressed: _loadUsers,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadUsers,
                        child: _users.isEmpty
                            ? ListView(
                                primary: false,
                                physics: const AlwaysScrollableScrollPhysics(),
                                children: const [
                                  SizedBox(height: 120),
                                  Center(child: Text('No users found.')),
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
                                itemCount: _users.length,
                                itemBuilder: (ctx, i) {
                                  final u = _users[i];
                                  final role =
                                      (u['role'] as String? ?? 'student');
                                  final name =
                                      (u['name'] as String? ?? 'User');
                                  final studentId = u['student_id'] as String?;
                                  final isSelf = u['id'] == _currentUserId;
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
                                            children: [
                                              CircleAvatar(
                                                radius: 15,
                                                backgroundColor:
                                                    _roleColor(role)
                                                        .withAlpha(35),
                                                child: Text(
                                                  name.isNotEmpty
                                                      ? name[0].toUpperCase()
                                                      : '?',
                                                  style: TextStyle(
                                                    fontSize: 13,
                                                    color: _roleColor(role),
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: Text(
                                                  name,
                                                  style: const TextStyle(
                                                    fontSize: 14.5,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 2,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: _roleColor(role)
                                                      .withAlpha(30),
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                ),
                                                child: Text(
                                                  role.toUpperCase(),
                                                  style: TextStyle(
                                                    fontSize: 10.5,
                                                    fontWeight: FontWeight.bold,
                                                    color: _roleColor(role),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  studentId != null &&
                                                          studentId.isNotEmpty
                                                      ? '${u['email']} • ID: $studentId'
                                                      : '${u['email']}',
                                                  style: TextStyle(
                                                    fontSize: 12.5,
                                                    color: Colors.grey.shade700,
                                                  ),
                                                ),
                                              ),
                                              IconButton(
                                                tooltip: 'Edit user',
                                                visualDensity:
                                                    VisualDensity.compact,
                                                icon: const Icon(
                                                  Icons.edit_outlined,
                                                  size: 18,
                                                ),
                                                onPressed: () =>
                                                    _showUserDialog(
                                                  existing: u,
                                                ),
                                              ),
                                              if (!isSelf)
                                                IconButton(
                                                  tooltip: 'Delete user',
                                                  visualDensity:
                                                      VisualDensity.compact,
                                                  icon: const Icon(
                                                    Icons.delete_outline,
                                                    size: 18,
                                                    color: Colors.red,
                                                  ),
                                                  onPressed: () =>
                                                      _deleteUser(u),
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
