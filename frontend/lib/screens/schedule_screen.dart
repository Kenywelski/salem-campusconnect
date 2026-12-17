import "package:dio/dio.dart";
import "package:flutter/material.dart";
import "package:go_router/go_router.dart";

import "../core/widgets/responsive_layout.dart";
import "../models/schedule.dart";
import "../services/api_service.dart";
import "../services/auth_service.dart";

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen>
    with SingleTickerProviderStateMixin {
  bool _isLoading = true;
  bool _canManageSchedules = false;
  String? _error;
  ScheduleData? _schedule;
  TabController? _tabController;

  @override
  void initState() {
    super.initState();
    _loadRole();
    _loadSchedule();
  }

  Future<void> _loadRole() async {
    var user = await AuthService().getCachedUser();
    user ??= await AuthService().getMe().catchError((_) => <String, dynamic>{});
    if (!mounted) return;
    final role = user['role'];
    setState(() => _canManageSchedules = role == 'faculty');
  }

  Future<void> _loadSchedule() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final data = await ApiService().getSchedule();
      if (!mounted) return;
      setState(() {
        _schedule = data;
        _isLoading = false;
        _tabController?.dispose();
        _tabController = TabController(
          length: data.weeklySchedule.length,
          vsync: this,
          initialIndex: _getTodayIndex(data.weeklySchedule),
        );
      });
    } on DioException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = ApiService.extractErrorMessage(e, "Could not load schedule.");
        _isLoading = false;
      });
    }
  }

  int _getTodayIndex(List<DaySchedule> days) {
    if (days.isEmpty) return 0;
    final today = [
      "Monday",
      "Tuesday",
      "Wednesday",
      "Thursday",
      "Friday",
      "Saturday",
      "Sunday",
    ][DateTime.now().weekday - 1];
    final idx = days.indexWhere((d) => d.day == today);
    return idx == -1 ? 0 : idx;
  }

  String _shortTime(dynamic value) {
    final s = value?.toString() ?? "";
    return s.length >= 5 ? s.substring(0, 5) : s;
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
        appBar: AppBar(title: const Text("Schedule")),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_error!, textAlign: TextAlign.center),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _loadSchedule,
                  child: const Text("Retry"),
                ),
              ],
            ),
          ),
        ),
      );
    }
    if (_schedule == null) {
      return const Scaffold(
        body: Center(child: Text("No schedule data.")),
      );
    }

    final days = _schedule!.weeklySchedule;
    final summary = _schedule!.summary;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          "Schedule - ${_schedule!.student["name"]}",
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (_canManageSchedules)
            TextButton.icon(
              onPressed: () async {
                await context.push('/admin/schedules');
                if (mounted) _loadSchedule();
              },
              icon: const Icon(Icons.edit_calendar_outlined, size: 18),
              label: const Text('Manage'),
            ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: days.map((d) => Tab(text: d.day.substring(0, 3))).toList(),
        ),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            color: Colors.blue.shade50,
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              runSpacing: 4,
              children: [
                Text(
                  "${summary["total_subjects"]} subjects",
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text("${summary["total_units"]} units"),
                Text("${summary["school_year"]} • ${summary["semester"]} Sem"),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: days.map(_buildDayView).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDayView(DaySchedule day) {
    if (day.classes.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadSchedule,
        child: ListView(
          key: PageStorageKey('empty_${day.day}'),
          primary: false,
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: 120),
            Center(child: Text("No classes on this day.")),
          ],
        ),
      );
    }
    final pad = pageHorizontalPadding(context);
    return RefreshIndicator(
      onRefresh: _loadSchedule,
      child: ListView.builder(
        key: PageStorageKey('day_${day.day}'),
        primary: false,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.symmetric(horizontal: pad, vertical: 6),
        itemCount: day.classes.length,
        itemBuilder: (ctx, i) {
          final c = day.classes[i];
          final subjectCode = (c["subject_code"] ?? "NA").toString();
          final timeStart = _shortTime(c["time_start"]);
          final timeEnd = _shortTime(c["time_end"]);
          return Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          subjectCode,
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
                          (c["subject_name"] ?? subjectCode).toString(),
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      _ScheduleMeta(
                        icon: Icons.access_time,
                        text: "$timeStart - $timeEnd",
                      ),
                      _ScheduleMeta(
                        icon: Icons.room_outlined,
                        text: (c["room"] ?? "TBA").toString(),
                      ),
                      if ((c["instructor"] ?? "").toString().isNotEmpty)
                        _ScheduleMeta(
                          icon: Icons.person_outline,
                          text: c["instructor"].toString(),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _tabController?.dispose();
    super.dispose();
  }
}

class _ScheduleMeta extends StatelessWidget {
  const _ScheduleMeta({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: Colors.grey.shade600),
        const SizedBox(width: 4),
        Text(
          text,
          style: TextStyle(fontSize: 13, color: Colors.grey.shade800),
        ),
      ],
    );
  }
}
