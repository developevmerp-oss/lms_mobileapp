import 'dart:convert';
import 'package:flutter/material.dart';
import '../../core/api/endpoints.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/level_helper.dart';
import '../../models/student_stats_model.dart';

/// Shared offer banner card driven by [CampaignOffer] from [StatsProvider].
class OfferBannerCard extends StatelessWidget {
  final CampaignOffer? offer;
  final String defaultTier;
  final double bottomSpacing;
  final void Function(String tier) onClaim;

  const OfferBannerCard({
    super.key,
    required this.offer,
    required this.defaultTier,
    this.bottomSpacing = 16,
    required this.onClaim,
  });

  @override
  Widget build(BuildContext context) {
    final current = offer;
    if (current == null) {
      return const SizedBox.shrink();
    }

    final targetCode = LevelHelper.getLevelCode(current.levelCode);
    final targetTier = targetCode == 'GENERAL' ? defaultTier : targetCode;
    final imageUrl = Endpoints.resolveMediaUrl(current.imageUrl);
    final isDataImage =
        imageUrl.startsWith('data:image/') && imageUrl.contains('base64,');

    Widget? offerImageWidget;
    if (isDataImage) {
      try {
        final bytes = base64Decode(imageUrl.split('base64,').last);
        offerImageWidget = Image.memory(
          bytes,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
        );
      } catch (_) {}
    } else if (imageUrl.isNotEmpty) {
      offerImageWidget = Image.network(
        imageUrl,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return Container(
            color: AppColors.cream,
            alignment: Alignment.center,
            child: const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.terracottaDark,
              ),
            ),
          );
        },
        errorBuilder: (_, error, ___) {
          debugPrint('[OfferBanner] Image load failed ($imageUrl): $error');
          return Container(
            color: AppColors.cream,
            alignment: Alignment.center,
            child: const Icon(
              Icons.local_offer_rounded,
              color: AppColors.terracottaDark,
              size: 34,
            ),
          );
        },
      );
    }

    final hasImage = offerImageWidget != null;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomSpacing),
      child: GestureDetector(
        onTap: () => onClaim(targetTier),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Container(
            constraints: const BoxConstraints(minHeight: 148),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  AppColors.accentPeach,
                  AppColors.cream,
                ],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: Stack(
              children: [
                if (hasImage)
                  Positioned.fill(
                    child: offerImageWidget,
                  ),
                if (hasImage)
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          stops: const [0.0, 0.58, 1.0],
                          colors: [
                            Colors.black.withValues(alpha: 0.70),
                            Colors.black.withValues(alpha: 0.38),
                            Colors.black.withValues(alpha: 0.14),
                          ],
                        ),
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        current.kickerText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: hasImage
                              ? AppColors.accentPeach
                              : AppColors.terracottaDark,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.9,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        current.headlineText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: AppTheme.fontDisplay,
                          color: hasImage ? Colors.white : AppColors.textPrimary,
                          fontSize: 25,
                          fontWeight: FontWeight.w900,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        current.subtitleText,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: hasImage
                              ? Colors.white.withValues(alpha: 0.90)
                              : AppColors.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: hasImage
                              ? Colors.white
                              : AppColors.terracottaDark,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              current.ctaText.isEmpty
                                  ? 'CLAIM NOW'
                                  : current.ctaText,
                              style: TextStyle(
                                color: hasImage
                                    ? AppColors.terracottaDark
                                    : Colors.white,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.4,
                              ),
                            ),
                            const SizedBox(width: 6),
                            CircleAvatar(
                              radius: 8,
                              backgroundColor: hasImage
                                  ? AppColors.terracottaDark
                                  : Colors.white,
                              child: Icon(
                                Icons.arrow_forward_rounded,
                                size: 11,
                                color: hasImage
                                    ? Colors.white
                                    : AppColors.terracottaDark,
                              ),
                            ),
                          ],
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

/// Shared vertical bar chart leaderboard card driven by API leaderboard rows.
class LeaderboardChartCard extends StatelessWidget {
  final List<dynamic> apiLeaderboard;
  final String actionLabel;
  final VoidCallback onActionTap;

  const LeaderboardChartCard({
    super.key,
    required this.apiLeaderboard,
    required this.actionLabel,
    required this.onActionTap,
  });

  int _readXp(Map row) {
    final rawXp = row['points'] ?? row['xp'] ?? row['xpPoints'] ?? 0;
    return rawXp is int ? rawXp : int.tryParse(rawXp.toString()) ?? 0;
  }

  Color _barColorForRank(int idx) {
    if (idx == 0) return AppColors.amber;
    if (idx == 1) return AppColors.primary;
    if (idx == 2) return AppColors.terracottaDark;
    return AppColors.roseGold;
  }

  @override
  Widget build(BuildContext context) {
    final rows = apiLeaderboard.whereType<Map>().take(5).toList();
    int maxXp = 1;
    for (final r in rows) {
      final xp = _readXp(r);
      if (xp > maxXp) maxXp = xp;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.emoji_events_rounded,
              color: AppColors.amber,
              size: 20,
            ),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Student Leaderboard',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: AppTheme.fontDisplay,
                  color: AppColors.textPrimary,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            GestureDetector(
              onTap: onActionTap,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4.5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.accentPeach,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: AppColors.badgeBorder),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      actionLabel,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 3),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      size: 12,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: AppColors.cardSurface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: AppColors.roseGold.withValues(alpha: 0.55),
              width: 1.25,
            ),
            boxShadow: AppColors.cardShadow,
          ),
          child: rows.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 22),
                  child: Center(
                    child: Text(
                      'No rankings available yet.',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                )
              : Padding(
                  padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          const Text(
                            'XP STANDINGS CHART',
                            style: TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            'TOP ${rows.length} ARTISTS',
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Divider(
                        height: 1,
                        color: AppColors.border.withValues(alpha: 0.7),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        height: 176,
                        child: Stack(
                          children: [
                            Positioned.fill(
                              bottom: 24,
                              top: 26,
                              child: Column(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: List.generate(
                                  3,
                                  (_) => Container(
                                    height: 1,
                                    color:
                                        AppColors.border.withValues(alpha: 0.35),
                                  ),
                                ),
                              ),
                            ),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                for (int i = 0; i < rows.length; i++)
                                  Expanded(
                                    child: _buildBarColumn(rows[i], i, maxXp),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildBarColumn(Map row, int index, int maxXp) {
    final xp = _readXp(row);
    final ratio = (xp / maxXp).clamp(0.22, 1.0);
    final targetBarHeight = ratio * 90.0;
    final color = _barColorForRank(index);
    final fullName =
        (row['name'] ?? row['studentName'] ?? 'Artist').toString().trim();
    final firstName =
        fullName.isNotEmpty ? fullName.split(RegExp(r'\s+')).first : 'Artist';
    final initials = fullName.isNotEmpty
        ? fullName
            .split(RegExp(r'\s+'))
            .take(2)
            .map((p) => p[0].toUpperCase())
            .join()
        : 'A';

    return GestureDetector(
      onTap: onActionTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
              '$xp',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: index < 3 ? color : AppColors.textSecondary,
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            CircleAvatar(
              radius: 13,
              backgroundColor: color.withValues(alpha: 0.18),
              child: Text(
                initials,
                style: TextStyle(
                  color: color,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const SizedBox(height: 6),
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0.0, end: targetBarHeight),
              duration: Duration(milliseconds: 550 + (index * 90)),
              curve: Curves.easeOutCubic,
              builder: (context, h, _) {
                return Container(
                  width: double.infinity,
                  height: h,
                  alignment: Alignment.bottomCenter,
                  padding: const EdgeInsets.only(bottom: 4),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        color,
                        color.withValues(alpha: 0.72),
                      ],
                    ),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(10),
                      bottom: Radius.circular(4),
                    ),
                  ),
                  child: h >= 20
                      ? Text(
                          '#${index + 1}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                          ),
                        )
                      : null,
                );
              },
            ),
            const SizedBox(height: 6),
            Text(
              firstName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
