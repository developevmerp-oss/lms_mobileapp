import 'package:flutter/material.dart';

/// Shared responsive layout helpers for all Android & iOS phones (small to big)
/// and tablets.
class Responsive {
  Responsive._();

  static double width(BuildContext context) => MediaQuery.sizeOf(context).width;

  static double height(BuildContext context) =>
      MediaQuery.sizeOf(context).height;

  static EdgeInsets safePadding(BuildContext context) =>
      MediaQuery.paddingOf(context);

  static bool isSmallPhone(BuildContext context) => width(context) < 360;

  static bool isCompactHeight(BuildContext context) => height(context) < 680;

  static bool isLargePhone(BuildContext context) {
    final w = width(context);
    return w >= 412 && w < 600;
  }

  static bool isTablet(BuildContext context) => width(context) >= 600;

  /// Smooth proportional scale factor relative to a 390dp reference width.
  static double scale(BuildContext context) {
    final w = width(context);
    if (w >= 600) return 1.15;
    return (w / 390.0).clamp(0.85, 1.12);
  }

  /// Pick a breakpoint-specific value cleanly.
  static T value<T>(
    BuildContext context, {
    required T small,
    required T regular,
    T? large,
    T? tablet,
  }) {
    final w = width(context);
    if (w >= 600) return tablet ?? large ?? regular;
    if (w >= 412) return large ?? regular;
    if (w < 360) return small;
    return regular;
  }

  /// Responsive font size scaled gently for small vs large phones.
  static double sp(BuildContext context, double base) {
    final w = width(context);
    if (w < 360) return base * 0.92;
    if (w >= 600) return base * 1.08;
    if (w >= 412) return base * 1.04;
    return base;
  }

  /// Responsive spacing/dimension helper.
  static double dp(BuildContext context, double base) => base * scale(context);

  /// Standard horizontal screen padding scaled by device width.
  static double horizontalPadding(BuildContext context) {
    final w = width(context);
    if (w < 360) return 12;
    if (w >= 600) return 24;
    if (w >= 412) return 20;
    return 16;
  }

  /// Standard vertical section spacing.
  static double sectionSpacing(BuildContext context) => value(
        context,
        small: 12.0,
        regular: 16.0,
        large: 18.0,
        tablet: 22.0,
      );

  /// Height of the floating curved bottom navigation bar (excluding system bottom inset).
  static double bottomNavContentHeight(BuildContext context) => value(
        context,
        small: 68.0,
        regular: 74.0,
        large: 78.0,
        tablet: 82.0,
      );

  /// Total bottom clearance needed for scrollable pages above the floating/fixed
  /// bottom navigation bar, accounting for iOS Home Indicator & Android gesture bar.
  static double bottomBarClearance(BuildContext context, {double extra = 18}) {
    return bottomNavContentHeight(context) +
        MediaQuery.paddingOf(context).bottom +
        extra;
  }

  /// Standard scrollable page padding with clean bottom breathing room.
  static EdgeInsets pagePadding(
    BuildContext context, {
    double top = 16,
    double bottom = 24,
    bool includeBottomBar = true,
  }) {
    final h = horizontalPadding(context);
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final effectiveBottom = includeBottomBar
        ? bottomBarClearance(context, extra: bottom - 8)
        : bottom + bottomInset;
    return EdgeInsets.fromLTRB(h, top, h, effectiveBottom);
  }

  /// Adaptive grid column count for phone / tablet layouts.
  static int gridColumns(BuildContext context, {int phoneColumns = 2}) {
    final w = width(context);
    if (w >= 900) return phoneColumns + 2;
    if (w >= 600) return phoneColumns + 1;
    return phoneColumns;
  }

  /// Adaptive card aspect ratio so small phones don't overflow vertically
  /// and large phones don't have excessive empty vertical space.
  static double courseCardAspectRatio(BuildContext context) {
    final w = width(context);
    if (w < 340) return 0.72;
    if (w < 360) return 0.76;
    if (w < 390) return 0.81;
    if (w >= 600) return 0.90;
    if (w >= 412) return 0.88;
    return 0.85;
  }

  /// Wraps content in a centered max-width container on wide screens / tablets.
  static Widget centeredContent(
    BuildContext context, {
    required Widget child,
    double maxWidth = 640,
  }) {
    if (width(context) <= maxWidth) return child;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }

  /// Adaptive dialog constraints that respect both narrow and short screens.
  static BoxConstraints dialogConstraints(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return BoxConstraints(
      maxWidth: maxDialogWidth,
      maxHeight: size.height * 0.86,
    );
  }

  /// Adaptive bottom sheet constraints.
  static BoxConstraints sheetConstraints(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return BoxConstraints(
      maxWidth: maxSheetWidth,
      maxHeight: size.height * 0.90,
    );
  }

  /// Maximum width for centered dialogs and bottom sheets on wide screens.
  static const double maxDialogWidth = 480;
  static const double maxSheetWidth = 540;
}
