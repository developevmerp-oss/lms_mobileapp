import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/level_helper.dart';
import '../../core/utils/responsive.dart';
import '../../models/course_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/course_provider.dart';
import '../../providers/stats_provider.dart';
import '../common/app_shimmer.dart';
import '../common/app_snackbar.dart';
import '../common/course_purchase_sheet.dart';
import '../common/tier_purchase_dialog.dart';
import '../main_navigation_screen.dart';
import 'course_detail_screen.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  String _selectedLevelFilter = 'ALL';
  String _accessFilter = 'ALL'; // 'ALL' | 'UNLOCKED' | 'LOCKED'

  // Ravishing Art Hub Warm Artisan Palette

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CourseProvider>().fetchCourses();
      context.read<StatsProvider>().fetchLevelsAndOffers();
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final statsProvider = context.watch<StatsProvider>();
    final courseProvider = context.watch<CourseProvider>();
    final stats = statsProvider.stats;
    final user = auth.user;
    final liveTiers = statsProvider.liveTiers;

    final effectiveLevel = LevelHelper.resolveEffectiveLevel(
      stats: stats,
      userLevel: user?.membershipLevel,
      userRank: user?.rank,
    );
    final studentLevel = LevelHelper.getLevelCode(effectiveLevel);
    final studentRank = LevelHelper.getLevelOrder(studentLevel);

    // Show all courses (topics-only preview) when student is on GENERAL level
    final isGeneralLevel = LevelHelper.isGeneral(effectiveLevel);

    // Filter level chips dynamically from liveTiers (/api/dashboard/levels)
    final tierCodes = liveTiers.isNotEmpty
        ? (liveTiers
            .where((t) =>
                t.isPublished ||
                studentRank >=
                    LevelHelper.getLevelOrder(LevelHelper.getLevelCode(t.code)))
            .map((t) => LevelHelper.getLevelCode(t.code))
            .where((c) => c != 'GENERAL')
            .toSet()
            .toList()
          ..sort((a, b) => LevelHelper.getLevelOrder(a)
              .compareTo(LevelHelper.getLevelOrder(b))))
        : ['L0', 'L1', 'L2', 'L3'];
    final filterOptions = ['ALL', ...tierCodes, 'INDIVIDUAL'];

    // Sort all courses sequentially by level: L0 -> L1 -> L2 -> L3 -> L3+ -> INDIVIDUAL
    int courseSeqRank(Course c) {
      final lvl = (c.levelCode ?? '').trim().toUpperCase();
      if (lvl.isEmpty || lvl == 'NONE' || lvl == 'STANDALONE') return 99;
      final ord = LevelHelper.getLevelOrder(lvl);
      return ord >= 0 ? ord : 99;
    }

    bool isCourseUnlockedForLevel(Course c) {
      if (isGeneralLevel || studentRank < 0 || stats?.isExpired == true) {
        return false;
      }
      final rawLvl = (c.levelCode ?? '').trim().toUpperCase();
      final isStandalone = rawLvl.isEmpty ||
          rawLvl == 'NONE' ||
          rawLvl == 'STANDALONE' ||
          rawLvl == 'INDIVIDUAL';
      if (isStandalone) {
        return courseProvider.isCourseUnlocked(c, stats, user?.membershipLevel);
      }
      final requiredCode = LevelHelper.getLevelCode(rawLvl);
      final requiredRank = LevelHelper.getLevelOrder(requiredCode);
      if (requiredRank < 0) return false;
      // L0 = 0 unlocks only L0; L1 = 1, L2 = 2, L3 = 3 stay locked
      if (studentRank < requiredRank) return false;
      return true;
    }

    // All visible courses (published or already unlocked)
    final visibleCourses = courseProvider.courses.where((c) {
      final isUnlocked = isCourseUnlockedForLevel(c);
      return c.isPublished || isUnlocked;
    }).toList()
      ..sort((a, b) {
        final cmp = courseSeqRank(a).compareTo(courseSeqRank(b));
        return cmp != 0 ? cmp : a.order.compareTo(b.order);
      });

    // Filtered by selected level chip & access status
    final filteredCourses = visibleCourses.where((c) {
      if (_accessFilter != 'ALL') {
        final unlocked = isCourseUnlockedForLevel(c);
        if (_accessFilter == 'UNLOCKED' && !unlocked) return false;
        if (_accessFilter == 'LOCKED' && unlocked) return false;
      }
      if (_selectedLevelFilter == 'ALL') return true;
      final lvl = (c.levelCode ?? '').trim().toUpperCase();
      final isStandalone = lvl.isEmpty || lvl == 'NONE' || lvl == 'STANDALONE';
      if (_selectedLevelFilter == 'INDIVIDUAL') {
        return isStandalone;
      }
      if (isStandalone) return false;
      return LevelHelper.getLevelCode(lvl) == _selectedLevelFilter;
    }).toList();

    // Featured banner courses (courses with flyers/images)
    final featuredCourses = visibleCourses
        .where((c) =>
            (c.flyerImage != null && c.flyerImage!.isNotEmpty) ||
            (c.image != null && c.image!.isNotEmpty))
        .take(5)
        .toList();

    return Scaffold(
      backgroundColor: AppColors.creamWarm,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () async {
            await Future.wait([
              courseProvider.fetchCourses(
                level: _selectedLevelFilter,
                access: _accessFilter,
                forceRefresh: true,
              ),
              statsProvider.fetchLevelsAndOffers(),
            ]);
          },
          color: AppTheme.primaryOrange,
          backgroundColor: AppColors.white,
          child: courseProvider.isLoading
              ? const ShimmerListSkeleton(showHeaderChips: true)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top Bar: Level & Track Filter Pills
                    Container(
                      width: double.infinity,
                      color: AppColors.white,
                      padding: const EdgeInsets.only(top: 10, bottom: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'Browse by level & track',
                                    style: TextStyle(
                                      color: AppColors.inkEspresso,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -0.2,
                                    ),
                                  ),
                                ),
                                Builder(
                                  builder: (ctx) {
                                    final hasFilter =
                                        _selectedLevelFilter != 'ALL' ||
                                            _accessFilter != 'ALL';
                                    return InkWell(
                                      onTap: () => _showCourseFilterSheet(
                                        ctx,
                                        filterOptions: filterOptions,
                                        visibleCourses: visibleCourses,
                                        liveTiers: liveTiers,
                                        isGeneralLevel: isGeneralLevel,
                                        studentRank: studentRank,
                                      ),
                                      borderRadius: BorderRadius.circular(12),
                                      child: AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 180),
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          color: hasFilter
                                              ? AppTheme.primaryOrange
                                              : AppColors.creamWarm,
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          border: Border.all(
                                            color: hasFilter
                                                ? AppTheme.primaryOrange
                                                : AppColors.borderWarmSand,
                                          ),
                                        ),
                                        child: Icon(
                                          Icons.filter_alt_outlined,
                                          size: 18,
                                          color: hasFilter
                                              ? Colors.white
                                              : AppColors.inkEspresso,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const Divider(height: 1, color: AppColors.borderWarmSand),

                    // Main Scrollable Content
                    Expanded(
                      child: ListView(
                        padding: Responsive.pagePadding(context, top: 14),
                        children: [
                          // 1. Compact Featured Banners
                          if (featuredCourses.isNotEmpty) ...[
                            SizedBox(
                              height: Responsive.value(
                                context,
                                small: 136.0,
                                regular: 144.0,
                                large: 154.0,
                                tablet: 168.0,
                              ),
                              child: ListView.builder(
                                scrollDirection: Axis.horizontal,
                                itemCount: featuredCourses.length,
                                itemBuilder: (ctx, index) {
                                  final bannerCourse = featuredCourses[index];
                                  final isUnlocked =
                                      isCourseUnlockedForLevel(bannerCourse);
                                  return _buildPromoBannerCard(
                                    context,
                                    bannerCourse,
                                    isUnlocked,
                                    index,
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: 18),
                          ],

                          // 2. Clean Section Heading
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _selectedLevelFilter == 'ALL'
                                    ? 'All Courses'
                                    : _selectedLevelFilter == 'INDIVIDUAL'
                                        ? 'Individual Courses'
                                        : '$_selectedLevelFilter Courses',
                                style: const TextStyle(
                                  color: AppColors.inkEspresso,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              Text(
                                '${filteredCourses.length} courses',
                                style: const TextStyle(
                                  color: AppColors.mutedWarm,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // 3. Clean 2-Column Course Grid (Course Name + Cover + Level)
                          if (filteredCourses.isEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(vertical: 36),
                              decoration: BoxDecoration(
                                color: AppColors.white,
                                borderRadius: BorderRadius.circular(18),
                                border:
                                    Border.all(color: AppColors.borderWarmSand),
                              ),
                              child: const Center(
                                child: Text(
                                  'No courses found in this category.',
                                  style: TextStyle(
                                    color: AppColors.mutedWarm,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            )
                          else
                            GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: filteredCourses.length,
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: Responsive.gridColumns(context),
                                mainAxisSpacing: 12,
                                crossAxisSpacing: 12,
                                childAspectRatio:
                                    Responsive.courseCardAspectRatio(context),
                              ),
                              itemBuilder: (ctx, idx) {
                                final course = filteredCourses[idx];
                                final isUnlocked =
                                    isCourseUnlockedForLevel(course);
                                return _buildCompactCourseGridCard(
                                  context,
                                  course,
                                  isGeneralLevel: isGeneralLevel,
                                  isUnlocked: isUnlocked,
                                  liveTiers: liveTiers,
                                );
                              },
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Future<void> _showCourseFilterSheet(
    BuildContext context, {
    required List<String> filterOptions,
    required List<Course> visibleCourses,
    required List<dynamic> liveTiers,
    required bool isGeneralLevel,
    required int studentRank,
  }) async {
    String tempLevel = _selectedLevelFilter;
    String tempAccess = _accessFilter;

    final restoreBottomBar = MainNavigationScreen.hideBottomBar(context);
    try {
      await showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Container(
              padding: EdgeInsets.fromLTRB(
                20,
                14,
                20,
                20 + MediaQuery.of(ctx).padding.bottom,
              ),
              decoration: const BoxDecoration(
                color: AppColors.creamWarm,
                borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
                border: Border(
                  top: BorderSide(color: AppColors.borderWarmSand, width: 1.2),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.borderWarmSand,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      const Icon(
                        Icons.filter_alt_outlined,
                        color: AppTheme.primaryOrange,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Filter Courses',
                          style: TextStyle(
                            color: AppColors.inkEspresso,
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          setSheetState(() {
                            tempLevel = 'ALL';
                            tempAccess = 'ALL';
                          });
                        },
                        child: const Text(
                          'Reset',
                          style: TextStyle(
                            color: AppTheme.primaryOrange,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Course Level',
                    style: TextStyle(
                      color: AppColors.inkEspresso,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: filterOptions.map((f) {
                      final selected = tempLevel == f;
                      String label;
                      if (f == 'ALL') {
                        label = 'All Levels';
                      } else if (f == 'INDIVIDUAL') {
                        label = 'Individual';
                      } else {
                        final tierMatch = liveTiers
                            .where((t) => LevelHelper.getLevelCode(t.code) == f)
                            .firstOrNull;
                        label = (tierMatch != null &&
                                tierMatch.name.trim().isNotEmpty)
                            ? '$f · ${tierMatch.name.trim()}'
                            : f;
                      }
                      return ChoiceChip(
                        label: Text(label),
                        selected: selected,
                        selectedColor: AppTheme.primaryOrange,
                        backgroundColor: AppColors.white,
                        labelStyle: TextStyle(
                          color:
                              selected ? Colors.white : AppColors.inkEspresso,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                        side: BorderSide(
                          color: selected
                              ? AppTheme.primaryOrange
                              : AppColors.borderWarmSand,
                        ),
                        onSelected: (_) => setSheetState(() => tempLevel = f),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Access Status',
                    style: TextStyle(
                      color: AppColors.inkEspresso,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      ('ALL', 'All Courses'),
                      ('UNLOCKED', 'Unlocked'),
                      ('LOCKED', 'Locked'),
                    ].map((item) {
                      final selected = tempAccess == item.$1;
                      return ChoiceChip(
                        label: Text(item.$2),
                        selected: selected,
                        selectedColor: AppTheme.primaryOrange,
                        backgroundColor: AppColors.white,
                        labelStyle: TextStyle(
                          color:
                              selected ? Colors.white : AppColors.inkEspresso,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                        side: BorderSide(
                          color: selected
                              ? AppTheme.primaryOrange
                              : AppColors.borderWarmSand,
                        ),
                        onSelected: (_) =>
                            setSheetState(() => tempAccess = item.$1),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () {
                        setState(() {
                          _selectedLevelFilter = tempLevel;
                          _accessFilter = tempAccess;
                        });
                        Navigator.pop(ctx);
                        context.read<CourseProvider>().fetchCourses(
                              level: tempLevel,
                              access: tempAccess,
                              forceRefresh: true,
                            );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryOrange,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Apply Filter',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      );
    } finally {
      restoreBottomBar?.call();
    }
  }

  Widget _buildCompactCourseGridCard(
    BuildContext context,
    Course course, {
    required bool isGeneralLevel,
    required bool isUnlocked,
    required List<dynamic> liveTiers,
  }) {
    final rawLvl = (course.levelCode ?? '').trim().toUpperCase();
    final isStandalone = rawLvl.isEmpty ||
        rawLvl == 'NONE' ||
        rawLvl == 'STANDALONE' ||
        rawLvl == 'INDIVIDUAL';
    final badgeText = isStandalone ? 'INDIVIDUAL' : rawLvl;
    final imgUrl = course.displayImageUrl;

    void handleTap() {
      if (isUnlocked) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => CourseDetailScreen(course: course),
          ),
        );
        return;
      }
      if (isStandalone) {
        CoursePurchaseSheet.show(
          context,
          course: course,
          tiers: liveTiers.cast(),
        );
      } else {
        TierPurchaseDialog.show(
          context,
          preselectedTier: rawLvl,
          tiers: liveTiers.cast(),
        );
      }
    }

    return InkWell(
      onTap: handleTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.borderWarmSand),
          boxShadow: [
            BoxShadow(
              color: AppColors.inkEspresso.withValues(alpha: 0.045),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 108,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (imgUrl.isNotEmpty)
                    Image.network(
                      imgUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: AppColors.accentPeach,
                        child: const Icon(
                          Icons.menu_book_rounded,
                          color: AppColors.primary,
                          size: 28,
                        ),
                      ),
                    )
                  else
                    Container(
                      color: AppColors.accentPeach,
                      child: const Icon(
                        Icons.menu_book_rounded,
                        color: AppColors.primary,
                        size: 28,
                      ),
                    ),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.terracottaDark,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        badgeText,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.92),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isUnlocked
                            ? Icons.play_arrow_rounded
                            : Icons.lock_outline_rounded,
                        size: 15,
                        color:
                            isUnlocked ? AppColors.emerald : AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      course.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.inkEspresso,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        height: 1.25,
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          isUnlocked
                              ? 'Open'
                              : (isStandalone &&
                                      (course.price?.trim().isNotEmpty == true)
                                  ? '₹${course.price!.replaceAll(RegExp(r'[^0-9.]'), '')}'
                                  : 'View details'),
                          style: TextStyle(
                            color: isUnlocked
                                ? AppColors.emerald
                                : AppColors.primary,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward_rounded,
                          size: 14,
                          color: isUnlocked
                              ? AppColors.emerald
                              : AppColors.primary,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showGeneralCourseDetailsSheet(
    BuildContext context,
    Course course,
    String targetTier,
    List<dynamic> liveTiers,
  ) async {
    final imgUrl = course.displayImageUrl;
    final restoreBottomBar = MainNavigationScreen.hideBottomBar(context);
    try {
      await showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (ctx) => Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.84,
          ),
          decoration: const BoxDecoration(
            color: AppColors.cream,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            border:
                Border(top: BorderSide(color: AppColors.border, width: 1.2)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.inputBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 16, 10),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.accentPeach,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '$targetTier COURSE',
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (imgUrl.isNotEmpty) ...[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Image.network(
                            imgUrl,
                            height: 160,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                const SizedBox.shrink(),
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      Text(
                        course.title,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      if (course.description.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          course.description,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                            height: 1.45,
                          ),
                        ),
                      ],
                      if (course.chapters.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Text(
                          'Course Topics (${course.chapters.length})',
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.cardSurface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            children: course.chapters
                                .map(
                                  (ch) => Padding(
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 5),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.lock_outline_rounded,
                                          size: 15,
                                          color: AppColors.textMuted,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            ch.title,
                                            style: const TextStyle(
                                              color: AppColors.textPrimary,
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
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
                    ],
                  ),
                ),
              ),
              Container(
                padding: EdgeInsets.fromLTRB(
                  16,
                  12,
                  16,
                  14 + MediaQuery.of(ctx).padding.bottom,
                ),
                decoration: const BoxDecoration(
                  color: AppColors.cardSurface,
                  border: Border(top: BorderSide(color: AppColors.divider)),
                ),
                child: SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      TierPurchaseDialog.show(
                        context,
                        preselectedTier: targetTier,
                        tiers: liveTiers.cast(),
                      );
                    },
                    icon: const Icon(Icons.lock_open_rounded, size: 18),
                    label: Text(
                      'Enroll & Purchase ($targetTier)',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    } finally {
      restoreBottomBar?.call();
    }
  }

  Widget _buildPromoBannerCard(
    BuildContext context,
    Course course,
    bool isUnlocked,
    int index,
  ) {
    final List<Color> bannerColors = [
      AppColors.espressoDeep, // Rich espresso bronze
      AppColors.plumDeep, // Deep resin berry-plum
      AppColors.resinSlate, // Deep charcoal resin slate
    ];
    final bgColor = bannerColors[index % bannerColors.length];
    final imgUrl = (course.image != null && course.image!.isNotEmpty)
        ? course.image!
        : course.flyerImage!;

    final bannerWidth = (Responsive.width(context) * 0.76).clamp(230.0, 320.0);

    return GestureDetector(
      onTap: () => _handleCourseAction(context, course, isUnlocked),
      child: Container(
        width: bannerWidth,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.primaryOrange.withOpacity(0.35)),
          boxShadow: [
            BoxShadow(
              color: bgColor.withOpacity(0.18),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Opacity(
                  opacity: 0.32,
                  child: Image.network(
                    imgUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryOrange,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      (course.levelCode == null ||
                              course.levelCode == 'NONE' ||
                              course.levelCode!.isEmpty)
                          ? 'FEATURED MASTERCLASS'
                          : 'LEVEL ${course.levelCode}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 10,
                      ),
                    ),
                  ),
                  Text(
                    course.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      height: 1.25,
                    ),
                  ),
                  Text(
                    isUnlocked ? 'Continue Learning →' : 'Explore Course →',
                    style: const TextStyle(
                      color: AppColors.peachGold,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCourseraStyleCourseCard(
    BuildContext context,
    Course course,
    bool isUnlocked,
  ) {
    final lvl = course.levelCode ?? 'NONE';
    final isStandalone = lvl == 'NONE' || lvl.isEmpty;

    bool isExpired = false;
    bool isUpcoming = false;
    if (isStandalone) {
      final now = DateTime.now();
      if (course.validityEndDate != null &&
          course.validityEndDate!.isNotEmpty) {
        final end = DateTime.tryParse(course.validityEndDate!);
        if (end != null && now.isAfter(end)) isExpired = true;
      }
      if (course.validityStartDate != null &&
          course.validityStartDate!.isNotEmpty) {
        final start = DateTime.tryParse(course.validityStartDate!);
        if (start != null && now.isBefore(start)) isUpcoming = true;
      }
    }

    final thumbUrl = (course.image != null && course.image!.isNotEmpty)
        ? course.image!
        : (course.flyerImage != null && course.flyerImage!.isNotEmpty
            ? course.flyerImage!
            : null);

    return GestureDetector(
      onTap: () => _handleCourseAction(
        context,
        course,
        isUnlocked,
        isExpired: isExpired,
        isUpcoming: isUpcoming,
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isExpired
                ? Colors.red.withOpacity(0.35)
                : AppColors.borderWarmSand,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.inkEspresso.withOpacity(0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onTap: () {
                final flyer = course.flyerImage ?? course.image;
                if (flyer != null && flyer.isNotEmpty) {
                  _showFlyerPreview(context, flyer, course.title);
                }
              },
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: thumbUrl != null
                        ? Image.network(
                            thumbUrl,
                            width: 78,
                            height: 78,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                _buildSquarePlaceholder(),
                          )
                        : _buildSquarePlaceholder(),
                  ),
                  if (thumbUrl != null)
                    Positioned(
                      bottom: 4,
                      right: 4,
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: AppColors.inkEspresso.withOpacity(0.72),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: const Icon(
                          Icons.fullscreen_rounded,
                          color: Colors.white,
                          size: 12,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        isStandalone
                            ? Icons.auto_awesome_rounded
                            : Icons.verified_rounded,
                        size: 13,
                        color: isStandalone
                            ? AppColors.accentPlum
                            : AppColors.accentRoseTerracotta,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          isStandalone
                              ? 'Ravishing Masterclass'
                              : 'Level $lvl Track',
                          style: const TextStyle(
                            color: AppColors.mutedWarm,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: isUnlocked
                              ? Colors.green.withOpacity(0.12)
                              : isExpired
                                  ? Colors.red.withOpacity(0.12)
                                  : isUpcoming
                                      ? Colors.blue.withOpacity(0.12)
                                      : AppTheme.primaryOrange
                                          .withOpacity(0.14),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isUnlocked
                                  ? Icons.lock_open_rounded
                                  : isExpired
                                      ? Icons.error_outline_rounded
                                      : isUpcoming
                                          ? Icons.schedule_rounded
                                          : Icons.lock_rounded,
                              size: 11,
                              color: isUnlocked
                                  ? Colors.green.shade800
                                  : isExpired
                                      ? Colors.red.shade700
                                      : isUpcoming
                                          ? Colors.blue.shade700
                                          : AppColors.accentRoseTerracotta,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              isUnlocked
                                  ? 'Unlocked'
                                  : isExpired
                                      ? 'Expired'
                                      : isUpcoming
                                          ? 'Upcoming'
                                          : (course.price != null &&
                                                  course.price!.isNotEmpty
                                              ? course.price!
                                              : 'Locked'),
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: isUnlocked
                                    ? Colors.green.shade800
                                    : isExpired
                                        ? Colors.red.shade700
                                        : isUpcoming
                                            ? Colors.blue.shade700
                                            : AppColors.accentRoseTerracotta,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    course.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.inkEspresso,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '${course.chapters.length} Lessons • ${course.validityDurationLabel}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.mutedWarm,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        isUnlocked
                            ? 'Start →'
                            : isExpired
                                ? 'Renew →'
                                : isUpcoming
                                    ? 'Soon'
                                    : 'Enroll & Purchase →',
                        style: TextStyle(
                          color: isUnlocked
                              ? AppColors.accentRoseTerracotta
                              : isExpired
                                  ? Colors.orange.shade800
                                  : isUpcoming
                                      ? Colors.blue.shade700
                                      : AppTheme.primaryOrange,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handleCourseAction(
    BuildContext context,
    Course course,
    bool isUnlocked, {
    bool isExpired = false,
    bool isUpcoming = false,
  }) {
    final lvl = course.levelCode ?? 'NONE';
    final isStandalone = lvl == 'NONE' || lvl.isEmpty;

    if (isUnlocked) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => CourseDetailScreen(course: course)),
      );
    } else if (isStandalone && isExpired) {
      AppSnackBar.show(
        context,
        message: 'Enrollment for this course has closed.',
        type: AppSnackBarType.error,
      );
    } else if (isStandalone && isUpcoming) {
      AppSnackBar.show(
        context,
        message: 'Enrollment for this course will open soon.',
        type: AppSnackBarType.info,
      );
    } else if (isStandalone) {
      CoursePurchaseSheet.show(context, course: course);
    } else {
      TierPurchaseDialog.show(
        context,
        preselectedTier: (lvl == 'NONE' || lvl.isEmpty) ? 'L0' : lvl,
      );
    }
  }

  Widget _buildSquarePlaceholder() {
    return Container(
      width: 78,
      height: 78,
      color: AppColors.sectionTint,
      child: const Center(
        child: Icon(Icons.palette_rounded,
            color: AppColors.accentRoseTerracotta, size: 30),
      ),
    );
  }

  void _showFlyerPreview(BuildContext context, String imageUrl, String title) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          alignment: Alignment.center,
          children: [
            InteractiveViewer(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.network(
                  imageUrl,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => Container(
                    padding: const EdgeInsets.all(24),
                    color: AppColors.white,
                    child: const Text(
                      'Failed to load flyer',
                      style: TextStyle(color: AppColors.inkEspresso),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white, size: 28),
                onPressed: () => Navigator.of(ctx).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
