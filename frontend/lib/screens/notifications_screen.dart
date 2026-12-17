import "package:dio/dio.dart";
import "package:flutter/material.dart";

import "../core/widgets/responsive_layout.dart";
import "../models/notification.dart";
import "../services/api_service.dart";

class NotificationsScreen extends StatefulWidget {
  final VoidCallback? onNotificationRead;
  const NotificationsScreen({super.key, this.onNotificationRead});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _isLoading = true;
  String? _error;
  List<AppNotification> _notifications = [];
  int _unreadCount = 0;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final result = await ApiService().getNotifications();
      final list = (result["notifications"] as List)
          .map((j) => AppNotification.fromJson(j as Map<String, dynamic>))
          .toList();
      if (!mounted) return;
      setState(() {
        _notifications = list;
        _unreadCount = result["unread_count"] as int;
        _isLoading = false;
      });
    } on DioException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = ApiService.extractErrorMessage(
          e,
          "Could not load notifications.",
        );
        _isLoading = false;
      });
    }
  }

  Future<void> _markAsRead(AppNotification n) async {
    if (n.isRead) return;
    try {
      await ApiService().markNotificationRead(n.id);
      if (!mounted) return;
      setState(() {
        final idx = _notifications.indexWhere((x) => x.id == n.id);
        if (idx != -1) {
          _notifications[idx] = AppNotification(
            id: n.id,
            title: n.title,
            message: n.message,
            type: n.type,
            isRead: true,
            readAt: DateTime.now().toIso8601String(),
            createdAt: n.createdAt,
          );
        }
        _unreadCount = (_unreadCount - 1).clamp(0, 999);
      });
      widget.onNotificationRead?.call();
    } on DioException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ApiService.extractErrorMessage(e, "Failed to mark as read."),
          ),
        ),
      );
    }
  }

  Future<void> _deleteNotification(AppNotification n) async {
    try {
      await ApiService().deleteNotification(n.id);
      if (!mounted) return;
      setState(() {
        _notifications.removeWhere((x) => x.id == n.id);
        if (!n.isRead) {
          _unreadCount = (_unreadCount - 1).clamp(0, 999);
        }
      });
      if (!n.isRead) widget.onNotificationRead?.call();
    } on DioException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ApiService.extractErrorMessage(e, "Failed to delete notification."),
          ),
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
        appBar: AppBar(title: const Text("Notifications")),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_error!, textAlign: TextAlign.center),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _loadNotifications,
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
      appBar: AppBar(title: Text("Notifications ($_unreadCount unread)")),
      body: RefreshIndicator(
        onRefresh: _loadNotifications,
        child: _notifications.isEmpty
            ? ListView(
                primary: false,
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 140),
                  Center(child: Text("No notifications.")),
                ],
              )
            : ListView.builder(
                primary: false,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.symmetric(horizontal: pad, vertical: 6),
                itemCount: _notifications.length,
                itemBuilder: (ctx, i) {
                  final n = _notifications[i];
                  return Card(
                    color: n.isRead ? null : Colors.blue.shade50,
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => _markAsRead(n),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Icon(
                                n.isRead
                                    ? Icons.notifications_none
                                    : Icons.notifications_active,
                                size: 19,
                                color: n.isRead ? Colors.grey : Colors.blue,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      if (!n.isRead) ...[
                                        const Icon(
                                          Icons.circle,
                                          color: Colors.blue,
                                          size: 7,
                                        ),
                                        const SizedBox(width: 6),
                                      ],
                                      Expanded(
                                        child: Text(
                                          n.title,
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: n.isRead
                                                ? FontWeight.w500
                                                : FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    n.message,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: Colors.grey.shade800,
                                      height: 1.3,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: "Delete",
                              visualDensity: VisualDensity.compact,
                              icon: Icon(
                                Icons.close,
                                size: 17,
                                color: Colors.grey.shade600,
                              ),
                              onPressed: () => _deleteNotification(n),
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
