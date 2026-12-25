import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/form_validators.dart';
import '../../core/utils/level_helper.dart';
import '../../core/utils/responsive.dart';
import '../../models/community_win_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/community_provider.dart';
import '../../providers/stats_provider.dart';
import '../common/app_shimmer.dart';
import '../common/tier_purchase_dialog.dart';
import '../main_navigation_screen.dart';
import 'win_status_viewer_screen.dart';

class CommunityScreen extends StatefulWidget {
  const CommunityScreen({super.key});

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen> {
  // Ravishing Art Hub Brand Palette (https://www.ravishingarthub.com/)

  final Map<String, TextEditingController> _commentControllers = {};
  final Map<String, FocusNode> _commentFocusNodes = {};
  final Set<String> _expandedCommentWinIds = <String>{};
  final Set<String> _bookmarkedWinIds = <String>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<CommunityProvider>().fetchWins();
    });
  }

  @override
  void dispose() {
    for (final c in _commentControllers.values) {
      c.dispose();
    }
    for (final f in _commentFocusNodes.values) {
      f.dispose();
    }
    super.dispose();
  }

  InputDecoration _modalInputDecoration({
    required String labelText,
    required String hintText,
  }) {
    return InputDecoration(
      labelText: labelText,
      hintText: hintText,
      labelStyle: const TextStyle(
        color: AppColors.textMuted,
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
      ),
      hintStyle: TextStyle(
        color: AppColors.textMuted.withValues(alpha: 0.7),
        fontSize: 12,
      ),
      filled: true,
      fillColor: AppColors.cream,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
    );
  }

  Future<void> _openCreateWinModal(BuildContext context, bool canPost) async {
    if (!canPost) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'General and Level 0 members have view-only access. Upgrade to Level 1 or above to share wins.',
          ),
          backgroundColor: Colors.amber,
        ),
      );
      TierPurchaseDialog.show(context, preselectedTier: 'L1');
      return;
    }

    final restoreBottomBar = MainNavigationScreen.hideBottomBar(context);
    try {
      await showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => _CreateWinSheet(
          inputDecorationBuilder: _modalInputDecoration,
          onSubmitted: (payload) async {
            final communityProv = context.read<CommunityProvider>();
            final statsProv = context.read<StatsProvider>();

            final success = await communityProv.postWin(
              title: payload['title']!,
              achievement: payload['achievement']!,
              salesAmount: payload['salesAmount'],
              technique: payload['technique'],
              imageUrl: payload['imageUrl'],
            );
            if (success && mounted) {
              statsProv.fetchStudentDashboard(silent: true);
              _showWinPostedPopup(
                context,
                title: payload['title'] ?? 'Artisan Win',
              );
            }
          },
        ),
      );
    } finally {
      restoreBottomBar?.call();
    }
  }

  void _showWinPostedPopup(BuildContext context, {required String title}) {
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Win Posted',
      barrierColor: Colors.black.withValues(alpha: 0.45),
      transitionDuration: const Duration(milliseconds: 360),
      pageBuilder: (ctx, anim, secondaryAnim) => const SizedBox.shrink(),
      transitionBuilder: (ctx, anim, secondaryAnim, _) {
        final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutBack);
        return FadeTransition(
          opacity: anim,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.78, end: 1.0).animate(curved),
            child: Center(
              child: Material(
                color: Colors.transparent,
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 28),
                  padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
                  decoration: BoxDecoration(
                    color: AppColors.cream,
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(
                      color: AppColors.roseGold.withValues(alpha: 0.8),
                      width: 1.4,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.22),
                        blurRadius: 28,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TweenAnimationBuilder<double>(
                        tween: Tween<double>(begin: 0.4, end: 1.0),
                        duration: const Duration(milliseconds: 520),
                        curve: Curves.elasticOut,
                        builder: (_, val, child) => Transform.scale(
                          scale: val,
                          child: child,
                        ),
                        child: Container(
                          width: 68,
                          height: 68,
                          decoration: BoxDecoration(
                            gradient: AppColors.primaryGradient,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primary.withValues(alpha: 0.35),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.auto_awesome_rounded,
                            color: Colors.white,
                            size: 34,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Win Shared on Feed!',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.successBg,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: AppColors.successBorder),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.bolt_rounded,
                              color: AppColors.success,
                              size: 16,
                            ),
                            SizedBox(width: 4),
                            Text(
                              '+100 XP Earned!',
                              style: TextStyle(
                                color: AppColors.success,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: ElevatedButton(
                          onPressed: () => Navigator.of(ctx).pop(),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Text(
                            'Awesome!',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14.5,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  String _formatPostBody(CommunityWin win) {
    if (win.achievement.trim().isNotEmpty) {
      return win.achievement.trim();
    }
    final buffer = StringBuffer(win.title.trim());
    if (win.amount != null && win.amount!.trim().isNotEmpty) {
      buffer.write(' (₹${win.amount!.trim()} sale!)');
    }
    return buffer.toString();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final statsProvider = context.watch<StatsProvider>();
    final stats = statsProvider.stats;
    final community = context.watch<CommunityProvider>();

    final user = auth.user;
    final effectiveLevel = LevelHelper.resolveEffectiveLevel(
      stats: stats,
      userLevel: user?.membershipLevel,
      userRank: user?.rank,
    );
    final studentLevelCode = LevelHelper.getLevelCode(effectiveLevel);
    final canPost = LevelHelper.canPostCommunityWin(effectiveLevel);
    final totalWins = community.wins.length;

    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        backgroundColor: AppColors.cream,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: Navigator.of(context).canPop()
            ? IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: AppColors.textPrimary,
                  size: 19,
                ),
              )
            : null,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Community Feed',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.3,
              ),
            ),
            Text(
              'Ravishing Art Hub · Student Wins & Showcase',
              style: TextStyle(
                color: AppColors.textMuted,
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton.icon(
              onPressed: () => _openCreateWinModal(context, canPost),
              style: TextButton.styleFrom(
                backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                foregroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text(
                'Post',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await community.fetchWins();
          await statsProvider.fetchStudentDashboard(silent: true);
        },
        color: AppColors.primary,
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: Responsive.pagePadding(context),
          children: [
            // First-Screen Showcase Header Banner
            _StaggeredEntrance(
              index: 0,
              child: Container(
                clipBehavior: Clip.antiAlias,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.cardSurface,
                      AppColors.accentRoseGold.withValues(alpha: canPost ? 0.55 : 0.28),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: AppColors.roseGold.withValues(alpha: 0.65),
                    width: 1.25,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.08),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4.5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.cream,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: AppColors.roseGold.withValues(alpha: 0.5),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.auto_awesome_rounded,
                                  size: 13,
                                  color: AppColors.terracottaDark,
                                ),
                                const SizedBox(width: 5),
                                Flexible(
                                  child: Text(
                                    totalWins > 0
                                        ? '$totalWins Artisan Wins'
                                        : 'Artisan Showcase',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: AppColors.terracottaDark,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: canPost
                                ? AppColors.successBg
                                : AppColors.surfaceMuted,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            canPost ? '$studentLevelCode • +100 XP' : studentLevelCode,
                            style: TextStyle(
                              color: canPost ? AppColors.success : AppColors.textMuted,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                canPost
                                    ? 'Community Win Wall'
                                    : 'Win Wall Showcase',
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.35,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                canPost
                                    ? 'Celebrate resin sales, custom pours & milestones with fellow artists.'
                                    : 'Explore fellow artists\' wins. Upgrade to L1+ to post wins & earn +100 XP.',
                                style: const TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 12,
                                  height: 1.38,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        _PressScaleWrapper(
                          borderRadius: BorderRadius.circular(14),
                          onTap: canPost
                              ? () => _openCreateWinModal(context, true)
                              : () => TierPurchaseDialog.show(
                            context,
                            preselectedTier: 'L1',
                          ),
                          child: canPost
                              ? Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  AppColors.primaryLight,
                                  AppColors.primary,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: [
                                BoxShadow(
                                  color:
                                  AppColors.primary.withValues(alpha: 0.3),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.add_rounded,
                                  size: 17,
                                  color: Colors.white,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Post',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          )
                              : Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.cardSurface,
                              borderRadius: BorderRadius.circular(13),
                              border: Border.all(
                                color: AppColors.primary,
                                width: 1.2,
                              ),
                            ),
                            child: const Text(
                              'Enroll & Purchase',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            if (community.wins.isNotEmpty) ...[
              _buildInstagramStoriesRow(context, community.wins),
              const SizedBox(height: 16),
            ],

            if (community.isLoading && community.wins.isEmpty)
              const ShimmerListSkeleton(
                itemCount: 3,
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                physics: NeverScrollableScrollPhysics(),
              )
            else if (community.wins.isEmpty)
              _StaggeredEntrance(
                index: 1,
                child: Container(
                  padding: const EdgeInsets.all(36),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.cardSurface,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.celebration_outlined,
                        size: 52,
                        color: AppColors.roseGold.withValues(alpha: 0.75),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'No community wins shared yet.',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Be the first artisan to celebrate a milestone!',
                        style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              )
            else
              ...community.wins.asMap().entries.map(
                    (entry) => _StaggeredEntrance(
                  index: entry.key + 1,
                  child: _buildFeedPostCard(
                    context,
                    entry.value,
                    canPost,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildInstagramStoriesRow(
    BuildContext context,
    List<CommunityWin> wins,
  ) {
    final stories = wins.take(15).toList();
    return SizedBox(
      height: 92,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: stories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 14),
        itemBuilder: (context, idx) {
          final win = stories[idx];
          final initials = win.studentName.trim().isNotEmpty
              ? win.studentName
                  .trim()
                  .split(RegExp(r'\s+'))
                  .take(2)
                  .map((p) => p[0].toUpperCase())
                  .join()
              : 'A';
          final url = (win.imageUrl ?? '').trim();

          Widget avatarFallback() => Container(
                color: AppColors.accentPeach,
                alignment: Alignment.center,
                child: Text(
                  initials,
                  style: const TextStyle(
                    color: AppColors.terracottaDark,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              );

          Widget thumb;
          if (url.startsWith('data:image/') && url.contains('base64,')) {
            try {
              thumb = Image.memory(
                base64Decode(url.split('base64,').last),
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => avatarFallback(),
              );
            } catch (_) {
              thumb = avatarFallback();
            }
          } else if (url.isNotEmpty) {
            thumb = Image.network(
              url,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => avatarFallback(),
            );
          } else {
            thumb = avatarFallback();
          }

          return GestureDetector(
            onTap: () {
              final studentNameKey = win.studentName.trim().toLowerCase();
              final studentWins = wins
                  .where(
                    (w) => w.studentName.trim().toLowerCase() == studentNameKey,
                  )
                  .toList();
              final storiesToShow =
                  studentWins.isNotEmpty ? studentWins : [win];
              final startIdx = storiesToShow.indexWhere(
                (w) => w.id == win.id && win.id.isNotEmpty,
              );
              Navigator.of(context, rootNavigator: true).push(
                MaterialPageRoute(
                  builder: (_) => WinStatusViewerScreen(
                    wins: storiesToShow,
                    initialIndex: startIdx >= 0 ? startIdx : 0,
                  ),
                ),
              );
            },
            child: SizedBox(
              width: 68,
              child: Column(
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    padding: const EdgeInsets.all(2.5),
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppColors.primaryOrange,
                          AppColors.terracottaDark,
                          AppColors.roseGold,
                        ],
                      ),
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: ClipOval(child: thumb),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    win.studentName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildWinImage(String url) {
    final trimmed = url.trim();
    if (trimmed.startsWith('data:image/') && trimmed.contains('base64,')) {
      try {
        final bytes = base64Decode(trimmed.split('base64,').last);
        return Image.memory(
          bytes,
          width: double.infinity,
          height: 280,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
        );
      } catch (_) {
        return const SizedBox.shrink();
      }
    }
    return Image.network(
      trimmed,
      width: double.infinity,
      height: 280,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
    );
  }

  Widget _buildFeedPostCard(
      BuildContext context,
      CommunityWin win,
      bool canInteract,
      ) {
    final community = context.read<CommunityProvider>();
    final controller = _commentControllers.putIfAbsent(
      win.id,
          () => TextEditingController(),
    );
    final focusNode =
    _commentFocusNodes.putIfAbsent(win.id, () => FocusNode());
    final isBookmarked = _bookmarkedWinIds.contains(win.id);
    final showComments =
        _expandedCommentWinIds.contains(win.id) || win.comments.isNotEmpty;
    final initialChar =
    win.studentName.isNotEmpty ? win.studentName[0].toUpperCase() : 'A';

    return _PressScaleWrapper(
      borderRadius: BorderRadius.circular(22),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
        decoration: BoxDecoration(
          color: AppColors.cardSurface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.border, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: AppColors.textPrimary.withValues(alpha: 0.045),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: Circular Avatar + Name/Badge & Timestamp + `...` Menu[cite: 4]
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.roseGold.withValues(alpha: 0.65),
                      width: 1.2,
                    ),
                  ),
                  child: CircleAvatar(
                    radius: 20,
                    backgroundColor: AppColors.accentRoseGold.withValues(alpha: 0.65),
                    child: Text(
                      initialChar,
                      style: const TextStyle(
                        color: AppColors.terracottaDark,
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              win.studentName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.2,
                              ),
                            ),
                          ),
                          const SizedBox(width: 5),
                          const Icon(
                            Icons.verified_rounded,
                            size: 15,
                            color: AppColors.primary,
                          ),
                          if (win.studentLevel != null &&
                              win.studentLevel!.isNotEmpty) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.accentRoseGold.withValues(alpha: 0.55),
                                borderRadius: BorderRadius.circular(7),
                                border: Border.all(
                                  color: AppColors.roseGold.withValues(alpha: 0.45),
                                ),
                              ),
                              child: Text(
                                win.studentLevel!,
                                style: const TextStyle(
                                  color: AppColors.terracottaDark,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        win.timeAgo,
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  padding: EdgeInsets.zero,
                  icon: const Icon(
                    Icons.more_horiz_rounded,
                    color: AppColors.textPrimary,
                    size: 20,
                  ),
                  color: AppColors.cardSurface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  onSelected: (value) {
                    if (value == 'bookmark') {
                      setState(() {
                        if (isBookmarked) {
                          _bookmarkedWinIds.remove(win.id);
                        } else {
                          _bookmarkedWinIds.add(win.id);
                        }
                      });
                    } else if (value == 'share') {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Shared "${win.title}"'),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'bookmark',
                      child: Text(
                        isBookmarked ? 'Remove Bookmark' : 'Save Post',
                        style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'share',
                      child: Text(
                        'Share Win',
                        style: TextStyle(color: AppColors.textPrimary, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Instagram-style Media First (double-tap to like)
            if (win.imageUrl != null && win.imageUrl!.isNotEmpty) ...[
              GestureDetector(
                onDoubleTap: () {
                  if (!win.likedByMe) {
                    community.likeWin(win.id);
                  }
                },
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: _buildWinImage(win.imageUrl!),
                ),
              ),
              const SizedBox(height: 10),
            ],

            // Bottom Engagement Bar (Like, Comment, Share on Left + Bookmark on Right)
            Row(
              children: [
                _AnimatedLikeButton(
                  isLiked: win.likedByMe,
                  count: win.likes,
                  onTap: () => community.likeWin(win.id),
                ),
                const SizedBox(width: 16),
                InkWell(
                  onTap: () {
                    setState(() {
                      _expandedCommentWinIds.add(win.id);
                    });
                    if (canInteract) {
                      focusNode.requestFocus();
                    } else {
                      TierPurchaseDialog.show(context, preselectedTier: 'L1');
                    }
                  },
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 4,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.chat_bubble_outline_rounded,
                          color: AppColors.textMuted,
                          size: 17,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '${win.comments.length}',
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                InkWell(
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Shared ${win.studentName}\'s win!'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(10),
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(
                      Icons.send_outlined,
                      color: AppColors.textMuted,
                      size: 17,
                    ),
                  ),
                ),
                const Spacer(),
                InkWell(
                  onTap: () {
                    setState(() {
                      if (isBookmarked) {
                        _bookmarkedWinIds.remove(win.id);
                      } else {
                        _bookmarkedWinIds.add(win.id);
                      }
                    });
                  },
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 4,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isBookmarked
                              ? Icons.bookmark_rounded
                              : Icons.bookmark_border_rounded,
                          color: isBookmarked ? AppColors.primary : AppColors.textMuted,
                          size: 18,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isBookmarked ? 'Saved' : 'Save',
                          style: TextStyle(
                            color: isBookmarked ? AppColors.primary : AppColors.textMuted,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '${win.studentName} ',
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  TextSpan(
                    text: _formatPostBody(win),
                    style: TextStyle(
                      color: AppColors.textPrimary.withValues(alpha: 0.9),
                      fontSize: 13,
                      height: 1.4,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),

            // Expandable Comments & Inline Comment Input
            if (showComments || canInteract) ...[
              if (win.comments.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: AppColors.cream,
                    borderRadius: BorderRadius.circular(14),
                    border:
                    Border.all(color: AppColors.border.withValues(alpha: 0.7)),
                  ),
                  child: Column(
                    children: win.comments
                        .map(
                          (c) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${c.author}: ',
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                c.text,
                                style: const TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 11.5,
                                  height: 1.3,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                        .toList(),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: controller,
                      focusNode: focusNode,
                      enabled: canInteract,
                      style: const TextStyle(color: AppColors.textPrimary, fontSize: 12.5),
                      decoration: InputDecoration(
                        hintText: canInteract
                            ? 'Write an encouraging comment...'
                            : 'Upgrade to L1+ to comment',
                        hintStyle:
                        const TextStyle(color: AppColors.textMuted, fontSize: 11.5),
                        filled: true,
                        fillColor: AppColors.cream,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 9,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide:
                          const BorderSide(color: AppColors.primary, width: 1.3),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: canInteract
                          ? AppColors.accentRoseGold.withValues(alpha: 0.75)
                          : AppColors.cream,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: IconButton(
                      onPressed: canInteract
                          ? () async {
                        final text = controller.text.trim();
                        if (text.isEmpty) return;
                        controller.clear();
                        await community.commentWin(win.id, text);
                      }
                          : () {
                        TierPurchaseDialog.show(
                          context,
                          preselectedTier: 'L1',
                        );
                      },
                      icon: Icon(
                        Icons.send_rounded,
                        color: canInteract ? AppColors.primary : AppColors.textMuted,
                        size: 19,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StaggeredEntrance extends StatelessWidget {
  final int index;
  final Widget child;

  const _StaggeredEntrance({
    required this.index,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final ms = (320 + (index * 65)).clamp(320, 820);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: ms),
      curve: Curves.easeOutCubic,
      builder: (context, value, childWidget) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, (1.0 - value) * 16),
            child: childWidget,
          ),
        );
      },
      child: child,
    );
  }
}

class _PressScaleWrapper extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final BorderRadius borderRadius;

  const _PressScaleWrapper({
    required this.child,
    this.onTap,
    required this.borderRadius,
  });

  @override
  State<_PressScaleWrapper> createState() => _PressScaleWrapperState();
}

class _PressScaleWrapperState extends State<_PressScaleWrapper> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTapDown:
      widget.onTap != null ? (_) => setState(() => _pressed = true) : null,
      onTapUp: widget.onTap != null
          ? (_) {
        setState(() => _pressed = false);
        widget.onTap?.call();
      }
          : null,
      onTapCancel:
      widget.onTap != null ? () => setState(() => _pressed = false) : null,
      child: AnimatedScale(
        scale: _pressed ? 0.975 : 1.0,
        duration: const Duration(milliseconds: 115),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

class _AnimatedLikeButton extends StatefulWidget {
  final bool isLiked;
  final int count;
  final VoidCallback onTap;

  const _AnimatedLikeButton({
    required this.isLiked,
    required this.count,
    required this.onTap,
  });

  @override
  State<_AnimatedLikeButton> createState() => _AnimatedLikeButtonState();
}

class _AnimatedLikeButtonState extends State<_AnimatedLikeButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
    );
    _scaleAnim = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 1.42)
            .chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 45,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.42, end: 0.90)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 30,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 0.90, end: 1.0)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 25,
      ),
    ]).animate(_controller);
  }

  @override
  void didUpdateWidget(covariant _AnimatedLikeButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isLiked && widget.isLiked) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        _controller.forward(from: 0);
        widget.onTap();
      },
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: widget.isLiked
              ? AppColors.primary.withValues(alpha: 0.10)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ScaleTransition(
              scale: _scaleAnim,
              child: Icon(
                widget.isLiked
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                color: widget.isLiked ? AppColors.primary : AppColors.textMuted,
                size: 19,
              ),
            ),
            const SizedBox(width: 5),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              transitionBuilder: (child, anim) => ScaleTransition(
                scale: anim,
                child: FadeTransition(opacity: anim, child: child),
              ),
              child: Text(
                '${widget.count}',
                key: ValueKey<int>(widget.count),
                style: TextStyle(
                  color: widget.isLiked
                      ? AppColors.primary
                      : AppColors.textPrimary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CreateWinSheet extends StatefulWidget {
  final InputDecoration Function({
    required String labelText,
    required String hintText,
  }) inputDecorationBuilder;
  final Future<void> Function(Map<String, String?> payload) onSubmitted;

  const _CreateWinSheet({
    required this.inputDecorationBuilder,
    required this.onSubmitted,
  });

  @override
  State<_CreateWinSheet> createState() => _CreateWinSheetState();
}

class _CreateWinSheetState extends State<_CreateWinSheet> {
  final _formKey = GlobalKey<FormState>();
  final ImagePicker _picker = ImagePicker();
  late final TextEditingController _titleController;
  late final TextEditingController _achievementController;
  late final TextEditingController _amountController;
  late final TextEditingController _techniqueController;
  Uint8List? _pickedImageBytes;
  String? _pickedImageDataUrl;
  bool _isPickingImage = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _achievementController = TextEditingController();
    _amountController = TextEditingController();
    _techniqueController = TextEditingController();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _achievementController.dispose();
    _amountController.dispose();
    _techniqueController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    if (_isPickingImage) return;
    setState(() => _isPickingImage = true);
    try {
      final XFile? file = await _picker.pickImage(
        source: source,
        imageQuality: 75,
        maxWidth: 1200,
        maxHeight: 1200,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) return;

      final ext = file.name.split('.').last.toLowerCase();
      final mimeExt = ext == 'png' ? 'png' : (ext == 'webp' ? 'webp' : 'jpeg');
      final dataUrl = 'data:image/$mimeExt;base64,${base64Encode(bytes)}';

      if (!mounted) return;
      setState(() {
        _pickedImageBytes = bytes;
        _pickedImageDataUrl = dataUrl;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not pick image from device.'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isPickingImage = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppColors.cardSurface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border.all(color: AppColors.roseGold.withValues(alpha: 0.55)),
        ),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Share Community Win',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded, color: AppColors.textMuted),
                    ),
                  ],
                ),
                const Text(
                  'L1+ members earn +100 XP upon sharing a client sale or resin piece!',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 11.5),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _titleController,
                  validator: (v) => FormValidators.requiredField(
                    v,
                    fieldName: 'Title of Win',
                  ),
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: widget.inputDecorationBuilder(
                    labelText: 'Title of Win *',
                    hintText: 'e.g. First Ocean Coaster Set Sold!',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _amountController,
                  keyboardType: TextInputType.number,
                  validator: (v) => FormValidators.positiveNumber(
                    v,
                    fieldName: 'Sale amount',
                    required: false,
                  ),
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: widget.inputDecorationBuilder(
                    labelText: 'Sale Amount (₹) Optional',
                    hintText: 'e.g. 2500',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _techniqueController,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: widget.inputDecorationBuilder(
                    labelText: 'Technique Used',
                    hintText: 'e.g. Lacing & Cells, UV Topcoat',
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.cream,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Artwork Photo (Optional)',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (_pickedImageBytes != null) ...[
                        Stack(
                          alignment: Alignment.topRight,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.memory(
                                _pickedImageBytes!,
                                height: 150,
                                width: double.infinity,
                                fit: BoxFit.cover,
                                gaplessPlayback: true,
                              ),
                            ),
                            InkWell(
                              onTap: () => setState(() {
                                _pickedImageBytes = null;
                                _pickedImageDataUrl = null;
                              }),
                              child: Container(
                                margin: const EdgeInsets.all(8),
                                padding: const EdgeInsets.all(5),
                                decoration: BoxDecoration(
                                  color: AppColors.textPrimary
                                      .withValues(alpha: 0.78),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.close_rounded,
                                  size: 16,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                      ],
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _isPickingImage
                                  ? null
                                  : () => _pickImage(ImageSource.gallery),
                              icon: const Icon(
                                Icons.photo_library_outlined,
                                size: 17,
                                color: AppColors.primary,
                              ),
                              label: Text(
                                _pickedImageBytes == null
                                    ? 'Upload from Device'
                                    : 'Change Image',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                backgroundColor: AppColors.cardSurface,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                  horizontal: 12,
                                ),
                                side: const BorderSide(color: AppColors.border),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          OutlinedButton.icon(
                            onPressed: _isPickingImage
                                ? null
                                : () => _pickImage(ImageSource.camera),
                            icon: const Icon(
                              Icons.camera_alt_outlined,
                              size: 17,
                              color: AppColors.primary,
                            ),
                            label: const Text(
                              'Camera',
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: AppColors.cardSurface,
                              padding: const EdgeInsets.symmetric(
                                vertical: 12,
                                horizontal: 12,
                              ),
                              side: const BorderSide(color: AppColors.border),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _achievementController,
                  maxLines: 3,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: widget.inputDecorationBuilder(
                    labelText: 'Description / Win Story',
                    hintText: 'Tell the community how you did it...',
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      if (!(_formKey.currentState?.validate() ?? false)) return;
                      final title = _titleController.text.trim();
                      final achievement = _achievementController.text.trim();
                      final amount = _amountController.text.trim();
                      final technique = _techniqueController.text.trim();

                      final payload = <String, String?>{
                        'title': title,
                        'achievement': achievement.isNotEmpty ? achievement : title,
                        'salesAmount': amount.isNotEmpty ? amount : null,
                        'technique': technique.isNotEmpty ? technique : null,
                        'imageUrl': _pickedImageDataUrl,
                      };

                      Navigator.pop(context);
                      widget.onSubmitted(payload);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.send_rounded, size: 18),
                    label: const Text(
                      'Post Win (+100 XP)',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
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
