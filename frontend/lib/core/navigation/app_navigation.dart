import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>();

void redirectToLogin() {
  final context = rootNavigatorKey.currentContext;
  if (context != null) {
    GoRouter.of(context).go('/login');
  }
}
