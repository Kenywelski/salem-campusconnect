import 'package:flutter/material.dart';

import '../core/widgets/responsive_layout.dart';
import '../services/api_service.dart';
import 'announcements_screen.dart';
import 'events_screen.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';
import 'schedule_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  int _unreadCount = 0;

  @override
  void initState() {
    super.initState();
    _loadUnreadCount();
  }

  Future<void> _loadUnreadCount() async {
    try {
      final result = await ApiService().getNotifications();
      if (!mounted) return;
      setState(() => _unreadCount = result["unread_count"] as int);
    } catch (_) {
      // Silently fail: badge shows 0
    }
  }

  void _onSelect(int idx) {
    setState(() => _currentIndex = idx);
    if (idx == 3) _loadUnreadCount();
  }

  Widget _notifIcon({required bool selected}) {
    return Badge(
      isLabelVisible: _unreadCount > 0,
      label: Text("$_unreadCount"),
      child: Icon(
        selected ? Icons.notifications : Icons.notifications_outlined,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      const AnnouncementsScreen(),
      const EventsScreen(),
      const ScheduleScreen(),
      NotificationsScreen(
        onNotificationRead: () {
          setState(() => _unreadCount = (_unreadCount - 1).clamp(0, 999));
        },
      ),
      const ProfileScreen(),
    ];

    final width = MediaQuery.sizeOf(context).width;
    final useRail = width >= ResponsiveBreakpoints.desktop;
    final extendedRail = width >= ResponsiveBreakpoints.wide;

    if (useRail) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: _currentIndex,
              extended: extendedRail,
              minWidth: 68,
              minExtendedWidth: 196,
              labelType: extendedRail
                  ? NavigationRailLabelType.none
                  : NavigationRailLabelType.all,
              leading: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.school,
                      size: 24,
                      color: Color(0xFF1565C0),
                    ),
                    if (extendedRail) ...[
                      const SizedBox(width: 8),
                      const Text(
                        'CampusConnect',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1565C0),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              onDestinationSelected: _onSelect,
              destinations: [
                const NavigationRailDestination(
                  icon: Icon(Icons.campaign_outlined),
                  selectedIcon: Icon(Icons.campaign),
                  label: Text('Announcements'),
                ),
                const NavigationRailDestination(
                  icon: Icon(Icons.event_outlined),
                  selectedIcon: Icon(Icons.event),
                  label: Text('Events'),
                ),
                const NavigationRailDestination(
                  icon: Icon(Icons.calendar_month_outlined),
                  selectedIcon: Icon(Icons.calendar_month),
                  label: Text('Schedule'),
                ),
                NavigationRailDestination(
                  icon: _notifIcon(selected: false),
                  selectedIcon: _notifIcon(selected: true),
                  label: const Text('Notifications'),
                ),
                const NavigationRailDestination(
                  icon: Icon(Icons.person_outline),
                  selectedIcon: Icon(Icons.person),
                  label: Text('Profile'),
                ),
              ],
            ),
            const VerticalDivider(width: 1, thickness: 1),
            Expanded(child: screens[_currentIndex]),
          ],
        ),
      );
    }

    return Scaffold(
      body: screens[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: _onSelect,
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.campaign_outlined),
            selectedIcon: Icon(Icons.campaign),
            label: 'Notices',
            tooltip: 'Announcements',
          ),
          const NavigationDestination(
            icon: Icon(Icons.event_outlined),
            selectedIcon: Icon(Icons.event),
            label: 'Events',
          ),
          const NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: 'Schedule',
          ),
          NavigationDestination(
            icon: _notifIcon(selected: false),
            selectedIcon: _notifIcon(selected: true),
            label: 'Alerts',
            tooltip: 'Notifications',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
