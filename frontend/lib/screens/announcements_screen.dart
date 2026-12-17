import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../core/widgets/responsive_layout.dart';
import '../models/announcement.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';

class AnnouncementsScreen extends StatefulWidget {
  const AnnouncementsScreen({super.key});

  @override
  State<AnnouncementsScreen> createState() => _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends State<AnnouncementsScreen> {
  bool _isLoading = true;
  bool _canManageAnnouncements = false;
  String? _error;
  List<Announcement> _announcements = [];

  @override
  void initState() {
    super.initState();
    _loadRole();
    _loadAnnouncements();
  }

  Future<void> _loadRole() async {
    var user = await AuthService().getCachedUser();
    user ??= await AuthService().getMe().catchError((_) => <String, dynamic>{});
    if (!mounted) return;
    final role = user['role'];
    setState(() => _canManageAnnouncements = role == 'admin' || role == 'faculty');
  }

  Future<void> _loadAnnouncements() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final data = await ApiService().getAnnouncements();
      if (!mounted) return;
      setState(() {
        _announcements = data;
        _isLoading = false;
      });
    } on DioException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = ApiService.extractErrorMessage(
          e,
          "Could not load announcements.",
        );
        _isLoading = false;
      });
    }
  }

  void _showAnnouncementDetail(Announcement a) {
    final dateText = a.createdAt.length >= 10
        ? a.createdAt.substring(0, 10)
        : a.createdAt;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 20),
        child: SingleChildScrollView(
          primary: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _BadgePill(label: a.category, color: Colors.blue),
                  if (a.isPinned)
                    const _BadgePill(label: 'Pinned', color: Colors.amber),
                  if (a.priority == 'high')
                    const _BadgePill(label: 'High Priority', color: Colors.red),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                a.title,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${a.user?['name'] ?? 'Campus Admin'} • $dateText',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.grey.shade600,
                ),
              ),
              const Divider(height: 24),
              Text(
                a.body,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showAnnouncementDialog({Announcement? existing}) async {
    final formKey = GlobalKey<FormState>();
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final bodyCtrl = TextEditingController(text: existing?.body ?? '');
    final categoryCtrl = TextEditingController(
      text: existing?.category ?? 'Academic',
    );
    var priority = existing?.priority ?? 'medium';
    var isPinned = existing?.isPinned ?? false;
    var isSaving = false;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            existing == null ? 'New Announcement' : 'Edit Announcement',
          ),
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
                      controller: titleCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Title *',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Title is required'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: bodyCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Body *',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Body is required'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: categoryCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Category *',
                        hintText: 'Academic, IT Services, Events',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Category is required'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: priority,
                      decoration: const InputDecoration(
                        labelText: 'Priority',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'low', child: Text('Low')),
                        DropdownMenuItem(
                          value: 'medium',
                          child: Text('Medium'),
                        ),
                        DropdownMenuItem(value: 'high', child: Text('High')),
                      ],
                      onChanged: (v) {
                        if (v != null) setDialogState(() => priority = v);
                      },
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Pin announcement'),
                      value: isPinned,
                      onChanged: (v) => setDialogState(() => isPinned = v),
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
                          await ApiService().createAnnouncement(
                            title: titleCtrl.text.trim(),
                            body: bodyCtrl.text.trim(),
                            category: categoryCtrl.text.trim(),
                            priority: priority,
                            isPinned: isPinned,
                          );
                        } else {
                          await ApiService().updateAnnouncement(existing.id, {
                            'title': titleCtrl.text.trim(),
                            'body': bodyCtrl.text.trim(),
                            'category': categoryCtrl.text.trim(),
                            'priority': priority,
                            'is_pinned': isPinned,
                          });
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
                                  'Failed to save announcement.',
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

    titleCtrl.dispose();
    bodyCtrl.dispose();
    categoryCtrl.dispose();

    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            existing == null
                ? 'Announcement created.'
                : 'Announcement updated.',
          ),
        ),
      );
      _loadAnnouncements();
    }
  }

  Future<void> _deleteAnnouncement(Announcement a) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Announcement?'),
        content: Text('Delete "${a.title}" permanently?'),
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
      await ApiService().deleteAnnouncement(a.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Announcement deleted.')),
      );
      _loadAnnouncements();
    } on DioException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ApiService.extractErrorMessage(e, 'Failed to delete announcement.'),
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Announcements')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_error!, textAlign: TextAlign.center),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _loadAnnouncements,
                  child: const Text("Retry"),
                ),
              ],
            ),
          ),
        ),
      );
    }
    final pad = pageHorizontalPadding(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Announcements')),
      floatingActionButton: _canManageAnnouncements
          ? FloatingActionButton.extended(
              onPressed: () => _showAnnouncementDialog(),
              icon: const Icon(Icons.add),
              label: const Text('New'),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: _loadAnnouncements,
        child: _announcements.isEmpty
            ? ListView(
                primary: false,
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 140),
                  Center(child: Text('No announcements available.')),
                ],
              )
            : ListView.builder(
                primary: false,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(pad, 6, pad, 80),
                itemCount: _announcements.length,
                itemBuilder: (ctx, i) {
                  final a = _announcements[i];
                  final isHigh = a.priority == 'high';
                  final dateText = a.createdAt.length >= 10
                      ? a.createdAt.substring(0, 10)
                      : a.createdAt;
                  return Card(
                    elevation: a.isPinned ? 1.5 : 0.5,
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => _showAnnouncementDetail(a),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                CircleAvatar(
                                  radius: 15,
                                  backgroundColor: isHigh
                                      ? Colors.red.shade100
                                      : Colors.blue.shade100,
                                  child: Icon(
                                    a.isPinned
                                        ? Icons.push_pin
                                        : Icons.announcement,
                                    size: 15,
                                    color: isHigh ? Colors.red : Colors.blue,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        a.title,
                                        style: const TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.bold,
                                          height: 1.2,
                                        ),
                                      ),
                                      const SizedBox(height: 1),
                                      Text(
                                        dateText,
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: Colors.grey.shade600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 5),
                            Text(
                              a.body,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey.shade800,
                                height: 1.3,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Expanded(
                                  child: Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    children: [
                                      _BadgePill(
                                        label: a.category,
                                        color: Colors.blue,
                                      ),
                                      if (a.isPinned)
                                        const _BadgePill(
                                          label: 'Pinned',
                                          color: Colors.amber,
                                        ),
                                    ],
                                  ),
                                ),
                                if (_canManageAnnouncements) ...[
                                  IconButton(
                                    tooltip: 'Edit',
                                    visualDensity: VisualDensity.compact,
                                    icon: const Icon(
                                      Icons.edit_outlined,
                                      size: 18,
                                    ),
                                    onPressed: () =>
                                        _showAnnouncementDialog(existing: a),
                                  ),
                                  IconButton(
                                    tooltip: 'Delete',
                                    visualDensity: VisualDensity.compact,
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      size: 18,
                                      color: Colors.red,
                                    ),
                                    onPressed: () => _deleteAnnouncement(a),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class _BadgePill extends StatelessWidget {
  const _BadgePill({required this.label, required this.color});

  final String label;
  final MaterialColor color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.shade200),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w500,
          color: color.shade900,
        ),
      ),
    );
  }
}
