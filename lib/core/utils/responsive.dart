import 'package:flutter/material.dart';

/// Shared responsive layout helpers for mobile phones & tablets.
class Responsive {
  Responsive._();

  static double width(BuildContext context) => MediaQuery.sizeOf(context).width;

  static double height(BuildContext context) =>
      MediaQuery.sizeOf(context).height;

  static bool isSmallPhone(BuildContext context) => width(context) < 360;

  static bool isTablet(BuildContext context) => width(context) >= 600;

  /// Standard horizontal screen padding scaled by device width.
  static double horizontalPadding(BuildContext context) {
    final w = width(context);
    if (w < 360) return 12;
    if (w >= 600) return 24;
    return 16;
  }

  /// Standard vertical section spacing.
  static double sectionSpacing(BuildContext context) =>
      isSmallPhone(context) ? 12 : 16;

  /// Standard scrollable page padding with clean bottom breathing room.
  static EdgeInsets pagePadding(BuildContext context, {double top = 16}) {
    final h = horizontalPadding(context);
    return EdgeInsets.fromLTRB(h, top, h, 24);
  }

  /// Adaptive grid column count for phone / tablet layouts.
  static int gridColumns(BuildContext context, {int phoneColumns = 2}) {
    final w = width(context);
    if (w >= 900) return phoneColumns + 2;
    if (w >= 600) return phoneColumns + 1;
    return phoneColumns;
  }

  /// Adaptive card aspect ratio so small phones don't overflow vertically.
  static double courseCardAspectRatio(BuildContext context) {
    final w = width(context);
    if (w < 350) return 0.76;
    if (w < 380) return 0.81;
    if (w >= 600) return 0.90;
    return 0.86;
  }

  /// Maximum width for centered dialogs and bottom sheets on wide screens.
  static const double maxDialogWidth = 480;
  static const double maxSheetWidth = 540;
}
