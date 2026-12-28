import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

enum AppSnackBarType { info, success, warning, error }

class AppSnackBar {
  AppSnackBar._();

  static SnackBar build(
    BuildContext context, {
    required String message,
    AppSnackBarType type = AppSnackBarType.info,
    Duration duration = const Duration(seconds: 3),
  }) {
    final mq = MediaQuery.maybeOf(context);
    final width = mq?.size.width ?? 390.0;
    final bottomPad = mq?.padding.bottom ?? 0.0;

    final hMargin = width < 360 ? 12.0 : 16.0;
    final bottomMargin = (bottomPad > 0 ? bottomPad : 8.0) + 8.0;
    final fontSize = width < 360 ? 12.5 : 13.5;

    final List<Color> gradientColors;
    final Color borderColor;
    final Color shadowColor;
    final IconData icon;

    switch (type) {
      case AppSnackBarType.success:
        gradientColors = const [AppColors.success, AppColors.emerald];
        borderColor = AppColors.successBorder;
        shadowColor = const Color(0x33047857);
        icon = Icons.check_circle_outline_rounded;
        break;
      case AppSnackBarType.warning:
        gradientColors = const [AppColors.terracottaDark, AppColors.amber];
        borderColor = AppColors.badgeBorder;
        shadowColor = const Color(0x33D97706);
        icon = Icons.warning_amber_rounded;
        break;
      case AppSnackBarType.error:
        gradientColors = const [AppColors.error, AppColors.terracottaDark];
        borderColor = AppColors.errorBorder;
        shadowColor = const Color(0x33DC2626);
        icon = Icons.error_outline_rounded;
        break;
      case AppSnackBarType.info:
        gradientColors = const [AppColors.terracottaDark, AppColors.primary];
        borderColor = AppColors.badgeBorder;
        shadowColor = const Color(0x33C4431D);
        icon = Icons.info_outline_rounded;
        break;
    }

    return SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Colors.transparent,
      elevation: 0,
      padding: EdgeInsets.zero,
      margin: EdgeInsets.fromLTRB(hMargin, 0, hMargin, bottomMargin),
      duration: duration,
      content: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: gradientColors,
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor, width: 0.9),
          boxShadow: [
            BoxShadow(
              color: shadowColor,
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  fontFamily: AppTheme.fontBody,
                  fontSize: fontSize,
                  fontWeight: FontWeight.w600,
                  color: AppColors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static void show(
    BuildContext context, {
    required String message,
    AppSnackBarType type = AppSnackBarType.info,
    Duration duration = const Duration(seconds: 3),
    ScaffoldMessengerState? messenger,
  }) {
    if (message.trim().isEmpty) return;
    final targetMessenger = messenger ?? ScaffoldMessenger.of(context);
    targetMessenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        build(
          context,
          message: message,
          type: type,
          duration: duration,
        ),
      );
  }
}
