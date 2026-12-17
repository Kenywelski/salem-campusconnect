import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../core/widgets/responsive_layout.dart';
import '../models/event.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';

class EventsScreen extends StatefulWidget {
  const EventsScreen({super.key});

  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  bool _isLoading = true;
  bool _canManageEvents = false;
  String? _error;
  List<Event> _events = [];
  final Set<int> _rsvpInProgress = {};

  @override
  void initState() {
    super.initState();
    _loadRole();
    _loadEvents();
  }

  Future<void> _loadRole() async {
    var user = await AuthService().getCachedUser();
    user ??= await AuthService().getMe().catchError((_) => <String, dynamic>{});
    if (!mounted) return;
    final role = user['role'];
    setState(() => _canManageEvents = role == 'admin');
  }

  Future<void> _loadEvents() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final data = await ApiService().getEvents();
      if (!mounted) return;
      setState(() {
        _events = data;
        _isLoading = false;
      });
    } on DioException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = ApiService.extractErrorMessage(e, "Could not load events.");
        _isLoading = false;
      });
    }
  }

  Future<void> _rsvp(Event event) async {
    setState(() => _rsvpInProgress.add(event.id));
    try {
      await ApiService().rsvpToEvent(event.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('RSVP confirmed for ${event.title}')),
      );
      _loadEvents();
    } on DioException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ApiService.extractErrorMessage(e, "RSVP failed.")),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _rsvpInProgress.remove(event.id));
      }
    }
  }

  String _shortTime(String? t, String fallback) {
    if (t == null || t.isEmpty) return fallback;
    return t.length >= 5 ? t.substring(0, 5) : t;
  }

  Future<void> _showEventDialog({Event? existing}) async {
    final formKey = GlobalKey<FormState>();
    final now = DateTime.now().add(const Duration(days: 7));
    final defaultDate =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final locCtrl = TextEditingController(text: existing?.location ?? '');
    final dateCtrl = TextEditingController(
      text: existing != null && existing.date.isNotEmpty
          ? existing.date.substring(
              0,
              existing.date.length >= 10 ? 10 : existing.date.length,
            )
          : defaultDate,
    );
    final startCtrl = TextEditingController(
      text: _shortTime(existing?.timeStart, '09:00'),
    );
    final endCtrl = TextEditingController(
      text: _shortTime(existing?.timeEnd, '12:00'),
    );
    final capacityCtrl = TextEditingController(
      text: (existing?.capacity ?? 50).toString(),
    );
    final categoryCtrl = TextEditingController(
      text: existing?.category ?? 'Academic',
    );
    final contactCtrl = TextEditingController(
      text: existing?.contactEmail ?? '',
    );
    var status = existing?.status ?? 'upcoming';
    var isFree = existing?.isFree ?? true;
    var isSaving = false;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'New Event' : 'Edit Event'),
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
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: descCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Description *',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Description is required'
                          : null,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: locCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Location *',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Location is required'
                          : null,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: dateCtrl,
                      decoration: InputDecoration(
                        labelText: 'Event Date (YYYY-MM-DD) *',
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          icon: const Icon(Icons.calendar_today),
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: ctx,
                              initialDate:
                                  DateTime.tryParse(dateCtrl.text) ?? now,
                              firstDate: DateTime(2024),
                              lastDate: DateTime(2035),
                            );
                            if (picked != null) {
                              dateCtrl.text =
                                  '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
                            }
                          },
                        ),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Date is required'
                          : null,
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
                              labelText: 'End (HH:MM)',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: capacityCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Capacity *',
                              border: OutlineInputBorder(),
                            ),
                            validator: (v) {
                              final n = int.tryParse(v ?? '');
                              return (n == null || n < 1) ? 'Min 1' : null;
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            controller: categoryCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Category *',
                              border: OutlineInputBorder(),
                            ),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Required'
                                : null,
                          ),
                        ),
                      ],
                    ),
                    if (existing != null) ...[
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        initialValue: status,
                        decoration: const InputDecoration(
                          labelText: 'Status',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'upcoming',
                            child: Text('Upcoming'),
                          ),
                          DropdownMenuItem(
                            value: 'ongoing',
                            child: Text('Ongoing'),
                          ),
                          DropdownMenuItem(value: 'past', child: Text('Past')),
                          DropdownMenuItem(
                            value: 'cancelled',
                            child: Text('Cancelled'),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) setDialogState(() => status = v);
                        },
                      ),
                    ],
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: contactCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Contact Email (optional)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Free event'),
                      value: isFree,
                      onChanged: (v) => setDialogState(() => isFree = v),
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
                        'title': titleCtrl.text.trim(),
                        'description': descCtrl.text.trim(),
                        'location': locCtrl.text.trim(),
                        'event_date': dateCtrl.text.trim(),
                        'time_start': startCtrl.text.trim(),
                        if (endCtrl.text.trim().isNotEmpty)
                          'time_end': endCtrl.text.trim(),
                        'capacity': int.parse(capacityCtrl.text.trim()),
                        'category': categoryCtrl.text.trim(),
                        'is_free': isFree,
                        if (contactCtrl.text.trim().isNotEmpty)
                          'contact_email': contactCtrl.text.trim(),
                        if (existing != null) 'status': status,
                      };
                      try {
                        if (existing == null) {
                          await ApiService().createEvent(payload);
                        } else {
                          await ApiService().updateEvent(existing.id, payload);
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
                                  'Failed to save event.',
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
      titleCtrl,
      descCtrl,
      locCtrl,
      dateCtrl,
      startCtrl,
      endCtrl,
      capacityCtrl,
      categoryCtrl,
      contactCtrl,
    ]) {
      c.dispose();
    }

    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(existing == null ? 'Event created.' : 'Event updated.'),
        ),
      );
      _loadEvents();
    }
  }

  Future<void> _deleteEvent(Event event) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Event?'),
        content: Text('Delete "${event.title}" permanently?'),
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
      await ApiService().deleteEvent(event.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Event deleted.')),
      );
      _loadEvents();
    } on DioException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ApiService.extractErrorMessage(e, 'Failed to delete event.'),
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
        appBar: AppBar(title: const Text('Events')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_error!, textAlign: TextAlign.center),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _loadEvents,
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
      appBar: AppBar(title: const Text('Events')),
      floatingActionButton: _canManageEvents
          ? FloatingActionButton.extended(
              onPressed: () => _showEventDialog(),
              icon: const Icon(Icons.add),
              label: const Text('New Event'),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: _loadEvents,
        child: _events.isEmpty
            ? ListView(
                primary: false,
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 140),
                  Center(child: Text('No upcoming events.')),
                ],
              )
            : ListView.builder(
                primary: false,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(pad, 6, pad, 80),
                itemCount: _events.length,
                itemBuilder: (ctx, i) {
                  final e = _events[i];
                  final inProgress = _rsvpInProgress.contains(e.id);
                  final timeRange = e.timeEnd != null && e.timeEnd!.isNotEmpty
                      ? '${_shortTime(e.timeStart, '')}-${_shortTime(e.timeEnd, '')}'
                      : _shortTime(e.timeStart, '');
                  return Card(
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
                              Expanded(
                                child: Text(
                                  e.title,
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.bold,
                                    height: 1.2,
                                  ),
                                ),
                              ),
                              if (_canManageEvents) ...[
                                IconButton(
                                  tooltip: 'Edit Event',
                                  visualDensity: VisualDensity.compact,
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    size: 18,
                                  ),
                                  onPressed: () =>
                                      _showEventDialog(existing: e),
                                ),
                                IconButton(
                                  tooltip: 'Delete Event',
                                  visualDensity: VisualDensity.compact,
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    size: 18,
                                    color: Colors.red,
                                  ),
                                  onPressed: () => _deleteEvent(e),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            e.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey.shade700,
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 12,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              _MetaItem(
                                icon: Icons.calendar_today,
                                text: e.date,
                              ),
                              if (timeRange.isNotEmpty)
                                _MetaItem(
                                  icon: Icons.access_time,
                                  text: timeRange,
                                ),
                              _MetaItem(
                                icon: Icons.location_on_outlined,
                                text: e.location,
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Expanded(
                                child: Wrap(
                                  spacing: 8,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      "${e.rsvpCount}/${e.capacity} RSVPs",
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: Colors.grey.shade700,
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.blue.shade50,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        e.category,
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: Colors.blue.shade900,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              if (e.isFull)
                                const Chip(
                                  label: Text('Full'),
                                  visualDensity: VisualDensity.compact,
                                )
                              else
                                FilledButton.tonal(
                                  style: FilledButton.styleFrom(
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  onPressed: inProgress ? null : () => _rsvp(e),
                                  child: inProgress
                                      ? const SizedBox(
                                          width: 15,
                                          height: 15,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Text("RSVP"),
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
    );
  }
}

class _MetaItem extends StatelessWidget {
  const _MetaItem({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: Colors.grey.shade600),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            text,
            style: TextStyle(fontSize: 13, color: Colors.grey.shade800),
          ),
        ),
      ],
    );
  }
}
