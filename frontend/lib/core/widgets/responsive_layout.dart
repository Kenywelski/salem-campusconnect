import 'package:flutter/material.dart';

class ResponsiveBreakpoints {
  static const double mobile = 600;
  static const double desktop = 840;
  static const double wide = 1120;
}

bool isCompactScreen(BuildContext context) =>
    MediaQuery.sizeOf(context).width < ResponsiveBreakpoints.mobile;

bool isDesktopScreen(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= ResponsiveBreakpoints.desktop;

double pageHorizontalPadding(BuildContext context) =>
    MediaQuery.sizeOf(context).width < ResponsiveBreakpoints.mobile
        ? 12.0
        : 16.0;

double responsiveDialogWidth(BuildContext context, {double maxWidth = 480}) {
  final width = MediaQuery.sizeOf(context).width;
  return (width - 64).clamp(260.0, maxWidth);
}
