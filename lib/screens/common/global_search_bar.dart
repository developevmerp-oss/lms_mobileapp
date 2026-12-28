import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/level_helper.dart';
import '../../models/course_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/class_provider.dart';
import '../../providers/community_provider.dart';
import '../../providers/course_provider.dart';
import '../../providers/stats_provider.dart';
import '../../providers/task_provider.dart';
import '../affiliate/affiliate_screen.dart';
import '../certificates/certificates_screen.dart';
import '../classes/classes_screen.dart';
import '../community/community_screen.dart';
import '../courses/course_detail_screen.dart';
import '../courses/courses_screen.dart';
import '../leaderboard/leaderboard_screen.dart';
import '../main_navigation_screen.dart';
import '../northstar/northstar_screen.dart';
import '../portfolio/portfolio_screen.dart';
import '../profile/profile_screen.dart';
import '../rewards/rewards_screen.dart';
import '../tasks/tasks_screen.dart';
import '../webinar/webinar_screen.dart';
import 'course_purchase_sheet.dart';
import 'tier_purchase_dialog.dart';

class _SearchResultItem {
  final String title;
  final String subtitle;
  final String category;
  final IconData icon;
  final Color accentColor;
  final VoidCallback onTap;

  const _SearchResultItem({
    required this.title,
    required this.subtitle,
    required this.category,
    required this.icon,
    required this.accentColor,
    required this.onTap,
  });
}

class GlobalSearchBar extends StatefulWidget {
  final TextEditingController controller;
  final ValueChanged<String>? onQueryChanged;
  final Widget? trailing;
  final String hintText;

  const GlobalSearchBar({
    super.key,
    required this.controller,
    this.onQueryChanged,
    this.trailing,
    this.hintText = 'Search courses, classes, modules...',
  });

  @override
  State<GlobalSearchBar> createState() => _GlobalSearchBarState();
}

class _GlobalSearchBarState extends State<GlobalSearchBar> {
  final FocusNode _focusNode = FocusNode();
  bool _showResults = false;

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  void _dismissSearch({bool clearQuery = false}) {
    FocusManager.instance.primaryFocus?.unfocus();
    if (clearQuery) {
      widget.controller.clear();
      widget.onQueryChanged?.call('');
    }
    if (_showResults) {
      setState(() => _showResults = false);
    }
  }

  void _openModule(BuildContext context, Widget screen, {int? tabIndex}) {
    _dismissSearch(clearQuery: true);
    if (tabIndex != null && MainNavigationScreen.switchTab(context, tabIndex)) {
      return;
    }
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  void _openCourse(BuildContext context, Course course) {
    _dismissSearch(clearQuery: true);
    final courseProvider = context.read<CourseProvider>();
    final statsProvider = context.read<StatsProvider>();
    final user = context.read<AuthProvider>().user;
    final effectiveLevel = LevelHelper.resolveEffectiveLevel(
      stats: statsProvider.stats,
      userLevel: user?.membershipLevel,
      userRank: user?.rank,
    );
    final isUnlocked = courseProvider.isCourseUnlocked(
      course,
      statsProvider.stats,
      effectiveLevel,
    );

    if (isUnlocked) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => CourseDetailScreen(course: course)),
      );
      return;
    }

    final lvl = (course.levelCode ?? '').trim().toUpperCase();
    final isStandalone = lvl.isEmpty || lvl == 'NONE';
    if (isStandalone) {
      CoursePurchaseSheet.show(
        context,
        course: course,
        tiers: statsProvider.liveTiers,
      );
    } else {
      TierPurchaseDialog.show(
        context,
        preselectedTier: lvl,
        tiers: statsProvider.liveTiers,
      );
    }
  }

  List<_SearchResultItem> _buildResults(BuildContext context, String rawQuery) {
    final q = rawQuery.trim().toLowerCase();
    if (q.isEmpty) return const [];

    final results = <_SearchResultItem>[];

    // 1. App Modules / Quick Navigation
    final modules = <({
      String title,
      String subtitle,
      List<String> keywords,
      IconData icon,
      Color color,
      Widget screen,
      int? tabIndex,
    })>[
      (
        title: 'Courses Library',
        subtitle: 'Browse all level & standalone courses',
        keywords: ['course', 'courses', 'library', 'video', 'lesson'],
        icon: Icons.menu_book_rounded,
        color: AppColors.primary,
        screen: const CoursesScreen(),
        tabIndex: 1,
      ),
      (
        title: 'Live Classes & Replays',
        subtitle: 'Join upcoming sessions & watch recordings',
        keywords: ['class', 'classes', 'live', 'replay', 'session', 'recording'],
        icon: Icons.videocam_rounded,
        color: AppColors.infoBlue,
        screen: const ClassesScreen(),
        tabIndex: 2,
      ),
      (
        title: 'Webinars & Events',
        subtitle: 'Register for live workshops & events',
        keywords: ['webinar', 'webinars', 'event', 'workshop'],
        icon: Icons.event_available_rounded,
        color: AppColors.terracottaDark,
        screen: const WebinarScreen(),
        tabIndex: null,
      ),
      (
        title: 'Tasks & Artwork Desk',
        subtitle: 'Submit assignments & read mentor critiques',
        keywords: ['task', 'tasks', 'assignment', 'homework', 'artwork', 'submit'],
        icon: Icons.assignment_turned_in_rounded,
        color: AppColors.emerald,
        screen: const TasksScreen(),
        tabIndex: null,
      ),
      (
        title: 'Community Win Wall',
        subtitle: 'Share wins & connect with fellow artists',
        keywords: ['community', 'win', 'wins', 'story', 'stories', 'feed'],
        icon: Icons.groups_rounded,
        color: AppColors.primary,
        screen: const CommunityScreen(),
        tabIndex: null,
      ),
      (
        title: 'Certificates',
        subtitle: 'View & download earned certificates',
        keywords: ['certificate', 'certificates', 'award'],
        icon: Icons.workspace_premium_rounded,
        color: AppColors.amber,
        screen: const CertificatesScreen(),
        tabIndex: null,
      ),
      (
        title: 'Rewards Store',
        subtitle: 'Redeem XP points for perks & gifts',
        keywords: ['reward', 'rewards', 'store', 'xp', 'perk', 'redeem'],
        icon: Icons.card_giftcard_rounded,
        color: AppColors.emerald,
        screen: const RewardsScreen(),
        tabIndex: null,
      ),
      (
        title: 'Leaderboard',
        subtitle: 'Top artists & XP rankings',
        keywords: ['leaderboard', 'rank', 'ranking', 'top'],
        icon: Icons.leaderboard_rounded,
        color: AppColors.amber,
        screen: const LeaderboardScreen(),
        tabIndex: null,
      ),
      (
        title: 'Portfolio',
        subtitle: 'Your resin art gallery & showcase',
        keywords: ['portfolio', 'gallery', 'showcase', 'art'],
        icon: Icons.photo_library_rounded,
        color: AppColors.terracottaDark,
        screen: const PortfolioScreen(),
        tabIndex: null,
      ),
      (
        title: 'Northstar Business Tracker',
        subtitle: 'Track sales, revenue & monthly goals',
        keywords: ['northstar', 'sales', 'revenue', 'business', 'income'],
        icon: Icons.trending_up_rounded,
        color: AppColors.emerald,
        screen: const NorthstarScreen(),
        tabIndex: null,
      ),
      (
        title: 'Refer & Earn (Affiliate)',
        subtitle: 'Share referral link & earn rewards',
        keywords: ['affiliate', 'refer', 'referral', 'earn', 'share'],
        icon: Icons.share_rounded,
        color: AppColors.infoBlue,
        screen: const AffiliateScreen(),
        tabIndex: null,
      ),
      (
        title: 'Profile & Account',
        subtitle: 'Manage profile, level & settings',
        keywords: ['profile', 'account', 'settings', 'logout', 'password'],
        icon: Icons.person_rounded,
        color: AppColors.textPrimary,
        screen: const ProfileScreen(),
        tabIndex: 3,
      ),
    ];

    for (final m in modules) {
      if (m.title.toLowerCase().contains(q) ||
          m.subtitle.toLowerCase().contains(q) ||
          m.keywords.any((k) => k.contains(q) || q.contains(k))) {
        results.add(
          _SearchResultItem(
            title: m.title,
            subtitle: m.subtitle,
            category: 'Module',
            icon: m.icon,
            accentColor: m.color,
            onTap: () => _openModule(context, m.screen, tabIndex: m.tabIndex),
          ),
        );
      }
    }

    // 2. Courses
    try {
      final courses = context.read<CourseProvider>().courses;
      for (final c in courses) {
        final match = c.title.toLowerCase().contains(q) ||
            c.description.toLowerCase().contains(q) ||
            (c.levelCode ?? '').toLowerCase().contains(q);
        if (match) {
          final lvl = (c.levelCode ?? '').trim();
          final badge = (lvl.isEmpty || lvl.toUpperCase() == 'NONE')
              ? 'Standalone Course'
              : 'Level ${LevelHelper.getLevelCode(lvl)}';
          results.add(
            _SearchResultItem(
              title: c.title,
              subtitle: badge,
              category: 'Course',
              icon: Icons.play_circle_outline_rounded,
              accentColor: AppColors.primary,
              onTap: () => _openCourse(context, c),
            ),
          );
        }
      }
    } catch (_) {}

    // 3. Live Classes & Webinars
    try {
      final classProvider = context.read<ClassProvider>();
      for (final cls in classProvider.classes) {
        if (cls.title.toLowerCase().contains(q) ||
            cls.description.toLowerCase().contains(q) ||
            (cls.instructor ?? '').toLowerCase().contains(q)) {
          results.add(
            _SearchResultItem(
              title: cls.title,
              subtitle: cls.instructor?.isNotEmpty == true
                  ? 'Live Class · ${cls.instructor}'
                  : 'Live Class',
              category: 'Class',
              icon: Icons.videocam_rounded,
              accentColor: AppColors.infoBlue,
              onTap: () =>
                  _openModule(context, const ClassesScreen(), tabIndex: 2),
            ),
          );
        }
      }
      for (final w in classProvider.webinars) {
        if (w.title.toLowerCase().contains(q) ||
            w.description.toLowerCase().contains(q)) {
          results.add(
            _SearchResultItem(
              title: w.title,
              subtitle: 'Webinar Event',
              category: 'Webinar',
              icon: Icons.event_available_rounded,
              accentColor: AppColors.terracottaDark,
              onTap: () => _openModule(context, const WebinarScreen()),
            ),
          );
        }
      }
    } catch (_) {}

    // 4. Tasks / Assignments
    try {
      final tasks = context.read<TaskProvider>().assignments;
      for (final t in tasks) {
        if (t.title.toLowerCase().contains(q) ||
            t.description.toLowerCase().contains(q)) {
          results.add(
            _SearchResultItem(
              title: t.title,
              subtitle: 'Assignment · +${t.xpReward} XP',
              category: 'Task',
              icon: Icons.assignment_rounded,
              accentColor: AppColors.emerald,
              onTap: () => _openModule(context, const TasksScreen()),
            ),
          );
        }
      }
    } catch (_) {}

    // 5. Community Wins
    try {
      final wins = context.read<CommunityProvider>().wins;
      for (final w in wins) {
        if (w.title.toLowerCase().contains(q) ||
            w.achievement.toLowerCase().contains(q) ||
            w.studentName.toLowerCase().contains(q)) {
          results.add(
            _SearchResultItem(
              title: w.title,
              subtitle: 'By ${w.studentName}',
              category: 'Community',
              icon: Icons.celebration_rounded,
              accentColor: AppColors.primary,
              onTap: () => _openModule(context, const CommunityScreen()),
            ),
          );
        }
      }
    } catch (_) {}

    // 6. Membership Tiers
    try {
      final tiers = context.read<StatsProvider>().liveTiers;
      for (final tier in tiers) {
        if (!tier.isPublished) continue;
        if (tier.name.toLowerCase().contains(q) ||
            tier.code.toLowerCase().contains(q) ||
            tier.description.toLowerCase().contains(q)) {
          results.add(
            _SearchResultItem(
              title: '${tier.name} (${tier.code})',
              subtitle: '${tier.price} · ${tier.validityLabel}',
              category: 'Membership',
              icon: Icons.workspace_premium_rounded,
              accentColor: AppColors.amber,
              onTap: () {
                _dismissSearch(clearQuery: true);
                TierPurchaseDialog.show(
                  context,
                  preselectedTier: tier.code,
                  tiers: tiers,
                );
              },
            ),
          );
        }
      }
    } catch (_) {}

    return results.take(20).toList();
  }

  @override
  Widget build(BuildContext context) {
    final query = widget.controller.text.trim();
    final results = _showResults && query.isNotEmpty
        ? _buildResults(context, query)
        : const <_SearchResultItem>[];
    final maxDropdownHeight =
        (MediaQuery.sizeOf(context).height * 0.42).clamp(180.0, 340.0);

    return TapRegion(
      onTapOutside: (_) => _dismissSearch(),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 46,
                  child: TextField(
                    controller: widget.controller,
                    focusNode: _focusNode,
                    textInputAction: TextInputAction.search,
                    onTap: () {
                      if (widget.controller.text.trim().isNotEmpty &&
                          !_showResults) {
                        setState(() => _showResults = true);
                      }
                    },
                    onChanged: (v) {
                      setState(() => _showResults = v.trim().isNotEmpty);
                      widget.onQueryChanged?.call(v);
                    },
                    onSubmitted: (_) {
                      FocusManager.instance.primaryFocus?.unfocus();
                    },
                    onTapOutside: (_) {},
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                    decoration: InputDecoration(
                      hintText: widget.hintText,
                      hintStyle: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: AppColors.textMuted,
                        size: 20,
                      ),
                      suffixIcon: query.isNotEmpty
                          ? IconButton(
                              icon: const Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: AppColors.textMuted,
                              ),
                              onPressed: () {
                                widget.controller.clear();
                                setState(() => _showResults = false);
                                widget.onQueryChanged?.call('');
                              },
                            )
                          : null,
                      filled: true,
                      fillColor: AppColors.inputBg,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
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
                        borderSide: const BorderSide(
                          color: AppColors.primary,
                          width: 1.4,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (widget.trailing != null) ...[
                const SizedBox(width: 10),
                widget.trailing!,
              ],
            ],
          ),
          if (_showResults && query.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              constraints: BoxConstraints(maxHeight: maxDropdownHeight),
              decoration: BoxDecoration(
                color: AppColors.cardSurface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border, width: 1.2),
                boxShadow: AppColors.cardShadow,
              ),
              child: results.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 18,
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.search_off_rounded,
                            color: AppColors.textMuted,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'No results found for "$query"',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      itemCount: results.length,
                      separatorBuilder: (_, __) => const Divider(
                        height: 1,
                        color: AppColors.divider,
                      ),
                      itemBuilder: (_, index) {
                        final item = results[index];
                        return InkWell(
                          onTap: item.onTap,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: item.accentColor.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    item.icon,
                                    color: item.accentColor,
                                    size: 19,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: AppColors.textPrimary,
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        item.subtitle,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: AppColors.textMuted,
                                          fontSize: 11.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.cream,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: AppColors.border),
                                  ),
                                  child: Text(
                                    item.category,
                                    style: const TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ],
      ),
    );
  }
}
