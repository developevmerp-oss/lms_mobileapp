import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/responsive.dart';

class AccessLockDialog extends StatelessWidget {
  final String featureName;
  final String requiredLevel;
  final int requiredPoints;
  final String currentLevel;
  final int currentPoints;
  final String description;
  final VoidCallback? onUpgrade;

  const AccessLockDialog({
    super.key,
    required this.featureName,
    required this.requiredLevel,
    required this.requiredPoints,
    required this.currentLevel,
    required this.currentPoints,
    required this.description,
    this.onUpgrade,
  });

  static void show(
    BuildContext context, {
    required String featureName,
    required String requiredLevel,
    required int requiredPoints,
    required String currentLevel,
    required int currentPoints,
    required String description,
    VoidCallback? onUpgrade,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => AccessLockDialog(
        featureName: featureName,
        requiredLevel: requiredLevel,
        requiredPoints: requiredPoints,
        currentLevel: currentLevel,
        currentPoints: currentPoints,
        description: description,
        onUpgrade: onUpgrade,
      ),
    );
  }

  /// Maps raw tier codes (e.g. L0, L1, L2, L3, GENERAL) to clean level names
  /// so code prefixes like L0/L1/L2/L3 are never shown in the UI.
  static String _formatLevelName(String raw) {
    final upper = raw.trim().toUpperCase();
    if (upper.isEmpty || upper == 'GENERAL' || upper.contains('GENERAL')) {
      return 'General Member';
    }
    if (upper == 'L0' ||
        upper == 'LEVEL 0' ||
        upper.contains('FAST TRACK') ||
        upper.contains('L0')) {
      return 'Fast Track';
    }
    if (upper == 'L1' ||
        upper == 'LEVEL 1' ||
        upper.contains('SILVER') ||
        upper.contains('L1')) {
      return 'Silver Membership';
    }
    if (upper == 'L2' ||
        upper == 'LEVEL 2' ||
        upper.contains('GOLD') ||
        upper.contains('L2')) {
      return 'Gold Membership';
    }
    if (upper == 'L3' ||
        upper == 'LEVEL 3' ||
        upper.contains('DIAMOND') ||
        upper.contains('L3')) {
      return 'Diamond Membership';
    }
    return raw
        .replaceAll(RegExp(r'\b(L[0-4]|Level\s*[0-4])\b', caseSensitive: false), '')
        .replaceAll(RegExp(r'[()]'), '')
        .trim();
  }

  @override
  Widget build(BuildContext context) {
    final displayRequiredLevel = _formatLevelName(requiredLevel);
    final displayCurrentLevel = _formatLevelName(currentLevel);
    final double xpProgress = requiredPoints > 0
        ? (currentPoints / requiredPoints).clamp(0.0, 1.0)
        : 1.0;

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: EdgeInsets.symmetric(
        horizontal: Responsive.horizontalPadding(context),
        vertical: 24,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: Responsive.maxDialogWidth),
        child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppColors.cardSurface,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: AppColors.border, width: 1.2),
          boxShadow: AppColors.cardShadow,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Warm Gradient Header Banner
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(18, 16, 14, 18),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.lightPeachBanner,
                      AppColors.cream,
                    ],
                  ),
                  border: Border(
                    bottom: BorderSide(color: AppColors.badgeBorder, width: 1),
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.cardSurface,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: AppColors.badgeBorder),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.workspace_premium_rounded,
                                size: 13,
                                color: AppColors.primary,
                              ),
                              SizedBox(width: 5),
                              Text(
                                'MEMBERSHIP ACCESS',
                                style: TextStyle(
                                  color: AppColors.terracottaDark,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        InkWell(
                          onTap: () => Navigator.of(context).pop(),
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: AppColors.cardSurface,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: const Icon(
                              Icons.close_rounded,
                              color: AppColors.textMuted,
                              size: 17,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryGradient,
                        shape: BoxShape.circle,
                        boxShadow: AppColors.smallShadow,
                      ),
                      child: const Icon(
                        Icons.lock_rounded,
                        color: AppColors.white,
                        size: 28,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Unlock $featureName',
                      style: const TextStyle(
                        fontFamily: AppTheme.fontDisplay,
                        color: AppColors.textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.3,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      description,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                        height: 1.45,
                        fontWeight: FontWeight.w500,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),

                    // Membership & XP Comparison Card
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.cream,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.border, width: 1.15),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Required Level',
                                style: TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.accentPeach,
                                    borderRadius: BorderRadius.circular(999),
                                    border:
                                        Border.all(color: AppColors.badgeBorder),
                                  ),
                                  child: Text(
                                    displayRequiredLevel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: AppColors.terracottaDark,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const Divider(color: AppColors.divider, height: 18),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Your Plan',
                                style: TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  '$displayCurrentLevel · $currentPoints XP',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.end,
                                  style: const TextStyle(
                                    color: AppColors.textBody,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (requiredPoints > 0) ...[
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'XP Progress',
                                  style: TextStyle(
                                    color: AppColors.textMuted,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  '$currentPoints / $requiredPoints XP',
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: xpProgress,
                                minHeight: 6,
                                backgroundColor: AppColors.border,
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                  AppColors.primary,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Gradient Upgrade Button
                    Container(
                      width: double.infinity,
                      height: 48,
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryGradient,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: AppColors.smallShadow,
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () {
                            Navigator.of(context).pop();
                            onUpgrade?.call();
                          },
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.flash_on_rounded,
                                color: AppColors.white,
                                size: 18,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Enroll & Purchase',
                                style: TextStyle(
                                  color: AppColors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),

                    SizedBox(
                      width: double.infinity,
                      child: TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.textMuted,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Maybe Later',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        ),
      ),
    );
  }
}
