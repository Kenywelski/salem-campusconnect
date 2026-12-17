import 'package:flutter/material.dart';

import 'router.dart';

class CampusConnectApp extends StatelessWidget {
  const CampusConnectApp({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF1565C0),
    );

    return MaterialApp.router(
      title: 'CampusConnect',
      debugShowCheckedModeBanner: false,
      scrollBehavior: const _CampusScrollBehavior(),
      theme: ThemeData(
        colorScheme: colorScheme,
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF6F8FC),
        appBarTheme: AppBarTheme(
          centerTitle: false,
          toolbarHeight: 52,
          backgroundColor: colorScheme.surface,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 1,
          titleTextStyle: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: colorScheme.onSurface,
          ),
        ),
        cardTheme: CardThemeData(
          elevation: 0.5,
          margin: const EdgeInsets.symmetric(vertical: 4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: colorScheme.outlineVariant.withAlpha(110)),
          ),
          color: colorScheme.surface,
        ),
        dialogTheme: const DialogThemeData(
          insetPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        ),
        scrollbarTheme: ScrollbarThemeData(
          interactive: true,
          thickness: WidgetStateProperty.all(6),
          radius: const Radius.circular(6),
          crossAxisMargin: 2,
          mainAxisMargin: 4,
        ),
        navigationBarTheme: NavigationBarThemeData(
          height: 62,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            final selected = states.contains(WidgetState.selected);
            return TextStyle(
              fontSize: 11,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              overflow: TextOverflow.ellipsis,
            );
          }),
        ),
      ),
      routerConfig: appRouter,
    );
  }
}

class _CampusScrollBehavior extends MaterialScrollBehavior {
  const _CampusScrollBehavior();

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    if (axisDirectionToAxis(details.direction) == Axis.horizontal) {
      return child;
    }
    final platform = getPlatform(context);
    final isDesktop = platform == TargetPlatform.windows ||
        platform == TargetPlatform.macOS ||
        platform == TargetPlatform.linux;
    return Scrollbar(
      controller: details.controller,
      thumbVisibility: isDesktop,
      interactive: true,
      child: child,
    );
  }
}
