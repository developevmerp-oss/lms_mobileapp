import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/api/endpoints.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/level_helper.dart';
import '../../core/utils/responsive.dart';
import '../../models/community_win_model.dart';
import '../../models/course_model.dart';
import '../../models/student_stats_model.dart';
import '../../providers/class_provider.dart';
import '../../providers/community_provider.dart';
import '../../providers/course_provider.dart';
import '../../providers/stats_provider.dart';
import '../classes/classes_screen.dart';
import '../common/app_shimmer.dart';
import '../common/course_purchase_sheet.dart';
import '../common/dashboard_shared_widgets.dart';
import '../common/global_search_bar.dart';
import '../common/tier_purchase_dialog.dart';
import '../community/community_screen.dart';
import '../community/win_status_viewer_screen.dart';
import '../main_navigation_screen.dart';
import '../webinar/webinar_screen.dart';

class GeneralDashboardScreen extends StatefulWidget {
  final StatsProvider statsProvider;
  final CourseProvider courseProvider;
  final Future<void> Function() onRefresh;
  final Animation<double> pulseAnimation;

  const GeneralDashboardScreen({
    super.key,
    required this.statsProvider,
    required this.courseProvider,
    required this.onRefresh,
    required this.pulseAnimation,
  });

  @override
  State<GeneralDashboardScreen> createState() => _GeneralDashboardScreenState();
}

class _GeneralDashboardScreenState extends State<GeneralDashboardScreen> {
  late final PageController _heroController;
  Timer? _autoSlideTimer;
  int _currentSlide = 0;
  bool _isDraggingHero = false;
  int _latestSlideCount = 3;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _dashboardFilter = 'ALL'; // 'ALL' | 'MEMBERSHIP' | 'INDIVIDUAL'
  String _selectedCategory = 'ALL'; // 'ALL' | 'L0' | 'L1' | ... | 'INDIVIDUAL'

  @override
  void initState() {
    super.initState();
    _heroController = PageController(viewportFraction: 1.0);
    _startAutoSlide();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final cp = context.read<CommunityProvider>();
      if (cp.wins.isEmpty && !cp.isLoading) {
        cp.fetchWins();
      }
      final classProvider = context.read<ClassProvider>();
      if (!classProvider.isLoading) {
        classProvider.fetchClassesAndWebinars();
      }
      widget.statsProvider.fetchOffers();
    });
  }

  void _startAutoSlide() {
    _autoSlideTimer?.cancel();
    _autoSlideTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted ||
          _isDraggingHero ||
          !_heroController.hasClients ||
          _latestSlideCount <= 1) {
        return;
      }
      final next = (_currentSlide + 1) % _latestSlideCount;
      _heroController.animateToPage(
        next,
        duration: const Duration(milliseconds: 480),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  String _formatSchedule(String rawDate) {
    try {
      final dt = DateTime.parse(rawDate).toLocal();
      return DateFormat('EEE, MMM d · h:mm a').format(dt);
    } catch (_) {
      return 'Upcoming Session';
    }
  }

  @override
  void dispose() {
    _autoSlideTimer?.cancel();
    _heroController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _showDashboardFilterSheet(BuildContext context) async {
    String tempFilter = _dashboardFilter;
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
                color: AppColors.cardSurface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
                border: Border(
                  top: BorderSide(color: AppColors.border, width: 1.2),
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
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      const Icon(
                        Icons.filter_alt_outlined,
                        color: AppColors.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Filter Dashboard',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () =>
                            setSheetState(() => tempFilter = 'ALL'),
                        child: const Text(
                          'Reset',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Show Section',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ('ALL', 'All Courses & Plans'),
                      ('MEMBERSHIP', 'Membership Plans'),
                      ('INDIVIDUAL', 'Individual Courses'),
                    ].map((item) {
                      final selected = tempFilter == item.$1;
                      return ChoiceChip(
                        label: Text(item.$2),
                        selected: selected,
                        selectedColor: AppColors.primary,
                        backgroundColor: AppColors.inputBg,
                        labelStyle: TextStyle(
                          color:
                              selected ? Colors.white : AppColors.textPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                        side: BorderSide(
                          color:
                              selected ? AppColors.primary : AppColors.border,
                        ),
                        onSelected: (_) =>
                            setSheetState(() => tempFilter = item.$1),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () {
                        setState(() => _dashboardFilter = tempFilter);
                        Navigator.pop(ctx);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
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

  Widget _buildTopSearchFilterBar(BuildContext context) {
    final hasFilter = _dashboardFilter != 'ALL';
    return GlobalSearchBar(
      controller: _searchController,
      hintText: 'Search courses, plans, modules...',
      onQueryChanged: (v) =>
          setState(() => _searchQuery = v.trim().toLowerCase()),
      trailing: InkWell(
        onTap: () => _showDashboardFilterSheet(context),
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: hasFilter ? AppColors.primary : AppColors.inputBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: hasFilter ? AppColors.primary : AppColors.border,
            ),
          ),
          child: Icon(
            Icons.filter_alt_outlined,
            size: 20,
            color: hasFilter ? Colors.white : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }

  Widget _buildDynamicCategoryChips(
    BuildContext context,
    List<LevelTier> tiers,
  ) {
    final chips = <({String code, String label})>[
      (code: 'ALL', label: 'All'),
      ...tiers.map(
        (t) => (
          code: LevelHelper.getLevelCode(t.code),
          label: t.name.trim().isNotEmpty
              ? t.name.trim()
              : LevelHelper.getLevelCode(t.code),
        ),
      ),
      (code: 'INDIVIDUAL', label: 'Individual'),
    ];

    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: chips.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, idx) {
          final chip = chips[idx];
          final isSelected = _selectedCategory == chip.code;
          return GestureDetector(
            onTap: () {
              if (_selectedCategory == chip.code) return;
              setState(() => _selectedCategory = chip.code);
              context.read<CourseProvider>().fetchCourses(
                    level: chip.code,
                    forceRefresh: true,
                  );
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color:
                    isSelected ? AppColors.terracottaDark : AppColors.inputBg,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color:
                      isSelected ? AppColors.terracottaDark : AppColors.border,
                ),
              ),
              child: Text(
                chip.label,
                style: TextStyle(
                  color: isSelected ? Colors.white : AppColors.textPrimary,
                  fontSize: 12.5,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildDynamicCourseGrid(
    BuildContext context,
    List<Course> courses, {
    required bool isLoading,
    required void Function(Course course) onCourseTap,
  }) {
    if (isLoading) {
      return const ShimmerListSkeleton(
        itemCount: 3,
        padding: EdgeInsets.symmetric(vertical: 8),
        shrinkWrap: true,
        physics: NeverScrollableScrollPhysics(),
      );
    }
    if (courses.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.cardSurface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        child: const Center(
          child: Text(
            'No courses found for this category.',
            style: TextStyle(
              color: AppColors.textMuted,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
    }
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: courses.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: Responsive.gridColumns(context),
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: Responsive.courseCardAspectRatio(context),
      ),
      itemBuilder: (ctx, idx) {
        final c = courses[idx];
        final resolvedUrl = _resolveImageUrl(c.displayImageUrl);
        final price = (c.price != null && c.price!.trim().isNotEmpty)
            ? (c.price!.contains('₹') ? c.price! : '₹${c.price}')
            : '₹499';
        return InkWell(
          onTap: () => onCourseTap(c),
          borderRadius: BorderRadius.circular(18),
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: AppColors.cardSurface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border, width: 1.15),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 108,
                  width: double.infinity,
                  child: _buildCoverImage(
                    imageUrl: resolvedUrl,
                    fallbackLabel: c.title,
                    compact: true,
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(11),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          c.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            height: 1.2,
                          ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              price,
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const Icon(
                              Icons.arrow_forward_rounded,
                              size: 15,
                              color: AppColors.primary,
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
      },
    );
  }

  String _resolveImageUrl(String? rawUrl) {
    return Endpoints.resolveMediaUrl(rawUrl);
  }

  dynamic _safeBadgeProp(dynamic badge, String prop) {
    try {
      switch (prop) {
        case 'name':
          return badge.name;
        case 'icon':
          return badge.icon;
      }
    } catch (_) {}
    return null;
  }

  Color _tierBadgeBg(String code) {
    switch (code.toUpperCase()) {
      case 'L0':
        return AppColors.terracottaDark;
      case 'L1':
        return AppColors.sageTeal;
      case 'L2':
        return AppColors.amber;
      case 'L3':
      case 'L3+':
        return AppColors.info;
      default:
        return AppColors.primary;
    }
  }

  Color _tierPillBg(String code) {
    switch (code.toUpperCase()) {
      case 'L0':
        return AppColors.accentPeach;
      case 'L1':
        return AppColors.infoBgSoft;
      case 'L2':
        return AppColors.amberBg;
      case 'L3':
      case 'L3+':
        return AppColors.infoBgSoft;
      default:
        return AppColors.accentPeach;
    }
  }

  Color _tierPillFg(String code) {
    switch (code.toUpperCase()) {
      case 'L0':
        return AppColors.primary;
      case 'L1':
        return AppColors.sageTeal;
      case 'L2':
        return AppColors.amber;
      case 'L3':
      case 'L3+':
        return AppColors.info;
      default:
        return AppColors.primary;
    }
  }

  Color _rankMedalColor(int index) {
    switch (index) {
      case 0:
        return AppColors.amber;
      case 1:
        return AppColors.sageTeal;
      case 2:
        return AppColors.primary;
      default:
        return AppColors.divider;
    }
  }

  @override
  Widget build(BuildContext context) {
    final statsProvider = widget.statsProvider;
    final courseProvider = widget.courseProvider;
    final communityProvider = context.watch<CommunityProvider>();
    final classProvider = context.watch<ClassProvider>();
    final liveTiers = statsProvider.liveTiers;

    void openUnlock([String? tierCode]) {
      TierPurchaseDialog.show(
        context,
        preselectedTier: tierCode ?? statsProvider.defaultTierCode,
        tiers: liveTiers,
      );
    }

    final allPublishedTiers = liveTiers.where((t) => t.isPublished).toList()
      ..sort((a, b) => a.order.compareTo(b.order));
    final publishedTiers = _dashboardFilter == 'INDIVIDUAL'
        ? <LevelTier>[]
        : allPublishedTiers.where((t) {
            if (_searchQuery.isEmpty) return true;
            return t.name.toLowerCase().contains(_searchQuery) ||
                t.description.toLowerCase().contains(_searchQuery);
          }).toList();

    final l0Tier = allPublishedTiers
        .where((t) => LevelHelper.getLevelCode(t.code) == 'L0')
        .firstOrNull;
    final l0Price =
        (l0Tier != null && l0Tier.price.isNotEmpty) ? l0Tier.price : '₹499';

    final allCourses = courseProvider.courses;
    final categoryFilteredCourses = allCourses.where((c) {
      if (_searchQuery.isNotEmpty) {
        final match = c.title.toLowerCase().contains(_searchQuery) ||
            c.description.toLowerCase().contains(_searchQuery);
        if (!match) return false;
      }
      if (_selectedCategory == 'ALL') return true;
      final lvl = (c.levelCode ?? '').trim().toUpperCase();
      final isStandalone = lvl.isEmpty ||
          lvl == 'NONE' ||
          lvl == 'STANDALONE' ||
          lvl == 'INDIVIDUAL';
      if (_selectedCategory == 'INDIVIDUAL') return isStandalone;
      if (isStandalone) return false;
      return LevelHelper.getLevelCode(lvl) == _selectedCategory;
    }).toList();
    final showDynamicCategoryGrid =
        _selectedCategory != 'ALL' || _searchQuery.isNotEmpty;

    final standaloneCourses = allCourses.where((c) {
      final lvl = (c.levelCode ?? '').trim().toUpperCase();
      return lvl.isEmpty || lvl == 'NONE' || lvl == 'STANDALONE';
    }).toList();
    final baseIndividualCourses =
        standaloneCourses.isNotEmpty ? standaloneCourses : allCourses;
    final individualCourses = _dashboardFilter == 'MEMBERSHIP'
        ? <Course>[]
        : baseIndividualCourses.where((c) {
            if (_searchQuery.isEmpty) return true;
            return c.title.toLowerCase().contains(_searchQuery) ||
                c.description.toLowerCase().contains(_searchQuery);
          }).toList();

    final apiLeaderboard =
        statsProvider.leaderboardPreview.whereType().take(5).toList();

    final List<CommunityWin> feedItems = communityProvider.wins.isNotEmpty
        ? communityProvider.wins
        : (statsProvider.stats?.communityWins ?? const <dynamic>[])
            .whereType<Map>()
            .map((m) => CommunityWin.fromJson(Map<String, dynamic>.from(m)))
            .toList();

    final upcomingClasses = (classProvider.upcomingClasses.isNotEmpty
            ? classProvider.upcomingClasses
            : classProvider.classes
                .where((c) => c.status.toLowerCase() != 'completed'))
        .take(2)
        .toList();
    final upcomingWebinars = (classProvider.upcomingWebinars.isNotEmpty
            ? classProvider.upcomingWebinars
            : classProvider.webinars
                .where((w) => w.status.toLowerCase() != 'completed'))
        .take(2)
        .toList();

    final heroSlides = <({
      String title,
      String subtitle,
      String cta,
      String imageUrl,
      VoidCallback onTap,
    })>[];

    for (final web in upcomingWebinars) {
      heroSlides.add((
        title: web.title,
        subtitle:
            '${web.status.toLowerCase() == 'live' ? 'WEBINAR LIVE NOW' : 'UPCOMING WEBINAR'} · ${_formatSchedule(web.scheduledAt)}',
        cta: 'Attend Webinar',
        imageUrl: _resolveImageUrl(web.imageUrl),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const WebinarScreen()),
          );
        },
      ));
    }

    for (final cls in upcomingClasses) {
      final rawLvl = cls.targetLevel.trim().toUpperCase();
      final resolvedCode = LevelHelper.getLevelCode(rawLvl);
      final targetTier =
          (resolvedCode == 'GENERAL' || rawLvl == 'ALL' || rawLvl.isEmpty)
              ? statsProvider.defaultTierCode
              : resolvedCode;
      heroSlides.add((
        title: cls.title,
        subtitle:
            '${cls.status.toLowerCase() == 'live' ? 'LIVE CLASS NOW' : 'UPCOMING LIVE CLASS'} · ${_formatSchedule(cls.scheduledAt)}',
        cta: 'Unlock Membership',
        imageUrl: _resolveImageUrl(cls.imageUrl),
        onTap: () => openUnlock(targetTier),
      ));
    }

    if (heroSlides.isEmpty) {
      heroSlides.add((
        title: 'Upcoming Live Classes\n& Webinars',
        subtitle: 'Unlock membership to join live studio sessions & workshops.',
        cta: 'Get Membership',
        imageUrl: '',
        onTap: () => openUnlock(),
      ));
    }

    _latestSlideCount = heroSlides.length;
    if (_currentSlide >= _latestSlideCount) {
      _currentSlide = 0;
    }

    return Container(
      color: AppColors.cream,
      child: RefreshIndicator(
        onRefresh: () async {
          await Future.wait([
            widget.onRefresh(),
            context.read<CommunityProvider>().fetchWins(),
            context.read<ClassProvider>().fetchClassesAndWebinars(),
          ]);
        },
        color: AppColors.primary,
        backgroundColor: AppColors.cardSurface,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          padding: Responsive.pagePadding(context),
          children: [
            _buildTopSearchFilterBar(context),
            const SizedBox(height: 14),
            if (showDynamicCategoryGrid) ...[
              _buildDynamicCourseGrid(
                context,
                categoryFilteredCourses,
                isLoading: courseProvider.isLoading,
                onCourseTap: (course) {
                  final lvl = (course.levelCode ?? '').trim().toUpperCase();
                  final isStandalone = lvl.isEmpty ||
                      lvl == 'NONE' ||
                      lvl == 'STANDALONE' ||
                      lvl == 'INDIVIDUAL';
                  if (isStandalone) {
                    CoursePurchaseSheet.show(
                      context,
                      course: course,
                      tiers: liveTiers,
                    );
                  } else {
                    openUnlock(LevelHelper.getLevelCode(lvl));
                  }
                },
              ),
            ] else ...[
              if (_dashboardFilter == 'ALL') ...[
                // 1. Top Hero Banner
                _AnimatedSection(
                  index: 0,
                  child: Column(
                    children: [
                      Listener(
                        onPointerDown: (_) => _isDraggingHero = true,
                        onPointerUp: (_) {
                          _isDraggingHero = false;
                          _startAutoSlide();
                        },
                        onPointerCancel: (_) {
                          _isDraggingHero = false;
                          _startAutoSlide();
                        },
                        child: SizedBox(
                          height: 186,
                          child: PageView.builder(
                            controller: _heroController,
                            physics: const BouncingScrollPhysics(),
                            itemCount: heroSlides.length,
                            onPageChanged: (idx) {
                              if (mounted) setState(() => _currentSlide = idx);
                            },
                            itemBuilder: (context, idx) {
                              final slide = heroSlides[idx];
                              return Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 2),
                                child: _PressBounceCard(
                                  onTap: slide.onTap,
                                  borderRadius: BorderRadius.circular(18),
                                  child: Container(
                                    clipBehavior: Clip.antiAlias,
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [
                                          Color(0xFF6B7370),
                                          Color(0xFF8C9491),
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(18),
                                    ),
                                    child: Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        if (slide.imageUrl.isNotEmpty)
                                          _buildCoverImage(
                                            imageUrl: slide.imageUrl,
                                            fallbackLabel: slide.title,
                                          ),
                                        DecoratedBox(
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              begin: Alignment.centerLeft,
                                              end: Alignment.centerRight,
                                              colors: [
                                                const Color(0xFF3B4240)
                                                    .withValues(alpha: 0.78),
                                                const Color(0xFF3B4240)
                                                    .withValues(alpha: 0.35),
                                                Colors.transparent,
                                              ],
                                            ),
                                          ),
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.fromLTRB(
                                            20,
                                            18,
                                            20,
                                            18,
                                          ),
                                          child: FractionallySizedBox(
                                            alignment: Alignment.centerLeft,
                                            widthFactor: 0.74,
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Text(
                                                      slide.title,
                                                      maxLines: 2,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: const TextStyle(
                                                        fontFamily: AppTheme
                                                            .fontDisplay,
                                                        color: Colors.white,
                                                        fontSize: 20,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        height: 1.15,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 6),
                                                    Text(
                                                      slide.subtitle,
                                                      maxLines: 2,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        color: Colors.white
                                                            .withValues(
                                                          alpha: 0.88,
                                                        ),
                                                        fontSize: 12,
                                                        height: 1.35,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 16,
                                                    vertical: 9,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: Colors.white,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            999),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      Text(
                                                        slide.cta,
                                                        style: const TextStyle(
                                                          color: AppColors
                                                              .textPrimary,
                                                          fontWeight:
                                                              FontWeight.w800,
                                                          fontSize: 12,
                                                        ),
                                                      ),
                                                      const SizedBox(width: 6),
                                                      const Icon(
                                                        Icons
                                                            .arrow_forward_rounded,
                                                        size: 14,
                                                        color: AppColors
                                                            .textPrimary,
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(heroSlides.length, (i) {
                          final active = i == _currentSlide;
                          return GestureDetector(
                            onTap: () {
                              _heroController.animateToPage(
                                i,
                                duration: const Duration(milliseconds: 350),
                                curve: Curves.easeOutCubic,
                              );
                              _startAutoSlide();
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 240),
                              curve: Curves.easeOutCubic,
                              margin:
                                  const EdgeInsets.symmetric(horizontal: 3.5),
                              width: active ? 7 : 5.5,
                              height: active ? 7 : 5.5,
                              decoration: BoxDecoration(
                                color: active
                                    ? AppColors.textPrimary
                                    : AppColors.inputBorder,
                                shape: BoxShape.circle,
                              ),
                            ),
                          );
                        }),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // 2. Community Stories Block (right after Hero Slider)
                _buildCommunityFeedSection(communityProvider, feedItems),
                const SizedBox(height: 18),
                OfferBannerCard(
                  offer: statsProvider.latestActiveOffer,
                  defaultTier: statsProvider.defaultTierCode,
                  bottomSpacing: 20,
                  onClaim: (tier) => openUnlock(tier),
                ),

                // 3. Student Leaderboard
                _AnimatedSection(
                  index: 2,
                  child: LeaderboardChartCard(
                    apiLeaderboard: apiLeaderboard,
                    actionLabel: 'Top Artists',
                    onActionTap: () => openUnlock(),
                  ),
                ),
                const SizedBox(height: 20),
              ],

              // 4. Courses (filtered to selected section only when filter active)
              _AnimatedSection(
                index: 4,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_dashboardFilter != 'INDIVIDUAL') ...[
                      Row(
                        children: [
                          const Icon(
                            Icons.card_membership_rounded,
                            color: AppColors.primary,
                            size: 19,
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Membership Tiers',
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
                          if (_dashboardFilter == 'MEMBERSHIP')
                            TextButton.icon(
                              onPressed: () =>
                                  setState(() => _dashboardFilter = 'ALL'),
                              icon: const Icon(Icons.close_rounded, size: 16),
                              label: const Text('Clear'),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.primary,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                              ),
                            ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.accentPeach,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: AppColors.badgeBorder),
                            ),
                            child: Text(
                              '${publishedTiers.length}',
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (publishedTiers.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.cardSurface,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: const Center(
                            child: Text(
                              'No membership tiers available yet.',
                              style: TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        )
                      else
                        SizedBox(
                          height: 204,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            physics: const BouncingScrollPhysics(),
                            itemCount: publishedTiers.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 14),
                            itemBuilder: (context, idx) {
                              final tier = publishedTiers[idx];
                              final tierCourses = allCourses.where((c) {
                                return LevelHelper.getLevelCode(c.levelCode) ==
                                    LevelHelper.getLevelCode(tier.code);
                              }).toList();
                              final coverCourse = tierCourses.firstWhere(
                                (c) => _resolveImageUrl(c.displayImageUrl)
                                    .isNotEmpty,
                                orElse: () => Course(
                                  id: '',
                                  title: tier.name,
                                  description: '',
                                ),
                              );
                              return _AnimatedHorizontalItem(
                                index: idx,
                                child: _buildMembershipCard(
                                  tier: tier,
                                  coverImageUrl: _resolveImageUrl(
                                      coverCourse.displayImageUrl),
                                  moduleCount: tierCourses.length,
                                  onUnlock: () => openUnlock(tier.code),
                                ),
                              );
                            },
                          ),
                        ),
                    ],
                    if (_dashboardFilter == 'ALL') const SizedBox(height: 20),
                    if (_dashboardFilter != 'MEMBERSHIP') ...[
                      Row(
                        children: [
                          const Icon(
                            Icons.auto_stories_rounded,
                            color: AppColors.primary,
                            size: 19,
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Individual Courses',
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
                          if (_dashboardFilter == 'INDIVIDUAL')
                            TextButton.icon(
                              onPressed: () =>
                                  setState(() => _dashboardFilter = 'ALL'),
                              icon: const Icon(Icons.close_rounded, size: 16),
                              label: const Text('Clear'),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.primary,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                              ),
                            ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.accentPeach,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: AppColors.badgeBorder),
                            ),
                            child: Text(
                              '${individualCourses.length}',
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (individualCourses.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.cardSurface,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: const Center(
                            child: Text(
                              'No individual courses available yet.',
                              style: TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        )
                      else
                        SizedBox(
                          height: 204,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            physics: const BouncingScrollPhysics(),
                            itemCount: individualCourses.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 14),
                            itemBuilder: (context, idx) {
                              final course = individualCourses[idx];
                              return _AnimatedHorizontalItem(
                                index: idx,
                                child: _buildIndividualCourseCard(
                                  course: course,
                                  onTap: () {
                                    final lvl = (course.levelCode ?? '')
                                        .trim()
                                        .toUpperCase();
                                    if (lvl.isEmpty ||
                                        lvl == 'NONE' ||
                                        lvl == 'STANDALONE') {
                                      CoursePurchaseSheet.show(
                                        context,
                                        course: course,
                                        tiers: liveTiers,
                                      );
                                    } else {
                                      openUnlock(lvl);
                                    }
                                  },
                                ),
                              );
                            },
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildOfferBannerAfterStories(
    BuildContext context,
    CampaignOffer? offer, {
    required void Function(String tier) onClaim,
  }) {
    if (offer == null) {
      return const SizedBox.shrink();
    }

    final String kicker = offer.kickerText;
    final String discountHeadline = offer.headlineText;
    final String subtitle = offer.subtitleText;
    final String ctaText = offer.ctaText;
    final targetCode = LevelHelper.getLevelCode(offer.levelCode);
    final targetTier = targetCode == 'GENERAL' ? 'L0' : targetCode;

    final String imageUrl = Endpoints.resolveMediaUrl(offer.imageUrl);
    final bool isDataImage =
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
            color: const Color(0xFFE7D7C4),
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
            color: const Color(0xFFE7D7C4),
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

    final bool hasImage = offerImageWidget != null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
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
                  Color(0xFFF7EFE6),
                  Color(0xFFEDE0D0),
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
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              kicker,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: hasImage
                                    ? const Color(0xFFF6D9B8)
                                    : AppColors.terracottaDark,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.9,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              discountHeadline,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: AppTheme.fontDisplay,
                                color: hasImage
                                    ? Colors.white
                                    : AppColors.textPrimary,
                                fontSize: 25,
                                fontWeight: FontWeight.w900,
                                height: 1.1,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              subtitle,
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
                                    ctaText.isEmpty ? 'CLAIM NOW' : ctaText,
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
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCommunityFeedSection(
    CommunityProvider communityProvider,
    List<CommunityWin> feedItems,
  ) {
    final visibleItems = feedItems.take(12).toList();

    void openCommunityFeed() {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const CommunityScreen()),
      );
    }

    Widget buildStoryAvatar(CommunityWin win) {
      final imgUrl = _resolveImageUrl(win.imageUrl);
      final initials = win.studentName.trim().isNotEmpty
          ? win.studentName
              .trim()
              .split(RegExp(r'\s+'))
              .take(2)
              .map((p) => p[0].toUpperCase())
              .join()
          : 'A';

      Widget fallback() => Container(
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

      if (imgUrl.startsWith('data:image/') && imgUrl.contains('base64,')) {
        try {
          final bytes = base64Decode(imgUrl.split('base64,').last);
          return Image.memory(
            bytes,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => fallback(),
          );
        } catch (_) {
          return fallback();
        }
      }
      if (imgUrl.isNotEmpty) {
        return Image.network(
          imgUrl,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => fallback(),
        );
      }
      return fallback();
    }

    return _AnimatedSection(
      index: 1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Community Stories',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: AppTheme.fontDisplay,
                        color: AppColors.textPrimary,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Real wins from fellow artists',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: openCommunityFeed,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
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
                        Icons.check_circle_outline_rounded,
                        size: 13,
                        color: AppColors.emerald,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Verified Wins',
                        style: TextStyle(
                          color: AppColors.emerald,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (communityProvider.isLoading && feedItems.isEmpty)
            const SizedBox(
              height: 92,
              child: Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: AppColors.primary,
                  ),
                ),
              ),
            )
          else if (visibleItems.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.cardSurface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
              ),
              child: const Center(
                child: Text(
                  'No community stories yet.',
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            )
          else
            SizedBox(
              height: 94,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: visibleItems.length,
                separatorBuilder: (_, __) => const SizedBox(width: 14),
                itemBuilder: (context, index) {
                  final win = visibleItems[index];
                  return GestureDetector(
                    onTap: () {
                      final studentNameKey =
                          win.studentName.trim().toLowerCase();
                      final studentWins = feedItems
                          .where(
                            (w) =>
                                w.studentName.trim().toLowerCase() ==
                                studentNameKey,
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
                                  AppColors.emerald,
                                  AppColors.amber,
                                ],
                              ),
                            ),
                            child: Container(
                              padding: const EdgeInsets.all(2),
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: ClipOval(
                                child: buildStoryAvatar(win),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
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
            ),
        ],
      ),
    );
  }

  Widget _buildMembershipCard({
    required LevelTier tier,
    required String coverImageUrl,
    required int moduleCount,
    required VoidCallback onUnlock,
  }) {
    final hasOriginalPrice = tier.originalPrice != null &&
        tier.originalPrice!.trim().isNotEmpty &&
        tier.originalPrice!.trim() != tier.price.trim();
    final displayPrice = tier.price.isNotEmpty ? tier.price : '₹499';

    return _PressBounceCard(
      onTap: onUnlock,
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        width: 158,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 124,
              width: double.infinity,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: AppColors.inputBg,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.borderSoft),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _buildCoverImage(
                    imageUrl: coverImageUrl,
                    fallbackLabel: tier.name,
                    compact: true,
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.workspace_premium_rounded,
                        size: 15,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tier.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        displayPrice,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      if (hasOriginalPrice) ...[
                        const SizedBox(width: 5),
                        Text(
                          tier.originalPrice!,
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 11,
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      const Icon(
                        Icons.star_rounded,
                        size: 14,
                        color: AppColors.amber,
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          '$moduleCount Modules',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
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

  Widget _buildIndividualCourseCard({
    required Course course,
    required VoidCallback onTap,
  }) {
    final price = (course.price != null && course.price!.trim().isNotEmpty)
        ? (course.price!.contains('₹') ? course.price! : '₹${course.price}')
        : '₹499';
    final resolvedUrl = _resolveImageUrl(course.displayImageUrl);

    return _PressBounceCard(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        width: 158,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 124,
              width: double.infinity,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: AppColors.inputBg,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.borderSoft),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _buildCoverImage(
                    imageUrl: resolvedUrl,
                    fallbackLabel: course.title,
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.lock_outline_rounded,
                        size: 15,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    course.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    price,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      const Icon(
                        Icons.star_rounded,
                        size: 14,
                        color: AppColors.amber,
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          '${course.chapters.length} Lessons',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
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

  Widget _buildCoverImage({
    required String imageUrl,
    required String fallbackLabel,
    bool compact = false,
  }) {
    if (imageUrl.isEmpty) {
      return _buildEditorialCoverFallback(fallbackLabel, compact: compact);
    }

    return Image.network(
      imageUrl,
      fit: BoxFit.cover,
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;
        return Container(
          color: AppColors.cream,
          alignment: Alignment.center,
          child: const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.primary,
            ),
          ),
        );
      },
      errorBuilder: (_, __, ___) =>
          _buildEditorialCoverFallback(fallbackLabel, compact: compact),
    );
  }

  Widget _buildEditorialCoverFallback(
    String label, {
    bool compact = false,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 14,
        vertical: compact ? 6 : 8,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.divider, AppColors.cream],
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.menu_book_outlined,
            size: compact ? 20 : 24,
            color: AppColors.primary,
          ),
          SizedBox(height: compact ? 3 : 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textBody,
              fontSize: compact ? 11 : 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCheckLine(String text, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          const Icon(
            Icons.check_circle_outline_rounded,
            size: 13.5,
            color: AppColors.primary,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: bold ? AppColors.textPrimary : AppColors.textSecondary,
                fontSize: 11.5,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAttractiveLeaderboardPodium(
    List<dynamic> apiLeaderboard,
    VoidCallback onTap,
  ) {
    final rows = apiLeaderboard.whereType<Map>().take(5).toList();
    if (rows.isEmpty) return const SizedBox.shrink();

    int readXp(Map row) {
      final rawXp = row['points'] ?? row['xp'] ?? row['xpPoints'] ?? 0;
      return rawXp is int ? rawXp : int.tryParse(rawXp.toString()) ?? 0;
    }

    int maxXp = 1;
    for (final r in rows) {
      final xp = readXp(r);
      if (xp > maxXp) maxXp = xp;
    }

    Color barColorForRank(int idx) {
      if (idx == 0) return AppColors.amber;
      if (idx == 1) return AppColors.primary;
      if (idx == 2) return AppColors.terracottaDark;
      return AppColors.roseGold;
    }

    return Column(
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
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(
                    3,
                    (_) => Container(
                      height: 1,
                      color: AppColors.border.withValues(alpha: 0.35),
                    ),
                  ),
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (int i = 0; i < rows.length; i++)
                    Expanded(
                      child: Builder(
                        builder: (context) {
                          final row = rows[i];
                          final xp = readXp(row);
                          final ratio = (xp / maxXp).clamp(0.22, 1.0);
                          final targetBarHeight = ratio * 90.0;
                          final color = barColorForRank(i);
                          final fullName =
                              (row['name'] ?? row['studentName'] ?? 'Artist')
                                  .toString()
                                  .trim();
                          final firstName = fullName.isNotEmpty
                              ? fullName.split(RegExp(r'\s+')).first
                              : 'Artist';
                          final initials = fullName.isNotEmpty
                              ? fullName
                                  .split(RegExp(r'\s+'))
                                  .take(2)
                                  .map((p) => p[0].toUpperCase())
                                  .join()
                              : 'A';

                          return GestureDetector(
                            onTap: onTap,
                            behavior: HitTestBehavior.opaque,
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 4),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Text(
                                    '$xp',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: i < 3
                                          ? color
                                          : AppColors.textSecondary,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  CircleAvatar(
                                    radius: 13,
                                    backgroundColor:
                                        color.withValues(alpha: 0.18),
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
                                    tween: Tween<double>(
                                      begin: 0.0,
                                      end: targetBarHeight,
                                    ),
                                    duration:
                                        Duration(milliseconds: 550 + (i * 90)),
                                    curve: Curves.easeOutCubic,
                                    builder: (context, h, _) {
                                      return Container(
                                        width: double.infinity,
                                        height: h,
                                        alignment: Alignment.bottomCenter,
                                        padding:
                                            const EdgeInsets.only(bottom: 4),
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [
                                              color,
                                              color.withValues(alpha: 0.72),
                                            ],
                                          ),
                                          borderRadius:
                                              const BorderRadius.vertical(
                                            top: Radius.circular(10),
                                            bottom: Radius.circular(4),
                                          ),
                                        ),
                                        child: h >= 20
                                            ? Text(
                                                '#${i + 1}',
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
                        },
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPodiumTile({
    required int rankIndex,
    required dynamic row,
    required bool isCenterChampion,
    required VoidCallback onTap,
  }) {
    final medalColor = _rankMedalColor(rankIndex);
    final name = (row['name'] ?? row['studentName'] ?? 'Artist').toString();
    final initials = name.trim().isNotEmpty
        ? name
            .trim()
            .split(RegExp(r'\s+'))
            .take(2)
            .map((p) => p[0].toUpperCase())
            .join()
        : 'A';
    final rawXp = row['points'] ?? row['xp'] ?? row['xpPoints'] ?? 0;
    final xpInt = rawXp is int ? rawXp : int.tryParse(rawXp.toString()) ?? 0;
    final rawLevel =
        (row['membershipLevel'] ?? row['level'] ?? '').toString().trim();

    return _AnimatedSection(
      index: rankIndex + 2,
      child: _PressBounceCard(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: EdgeInsets.fromLTRB(
            8,
            isCenterChampion ? 14 : 10,
            8,
            isCenterChampion ? 14 : 10,
          ),
          decoration: BoxDecoration(
            gradient: isCenterChampion
                ? LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      AppColors.accentPeach,
                      AppColors.cream,
                    ],
                  )
                : null,
            color: isCenterChampion ? null : AppColors.cream,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isCenterChampion
                  ? AppColors.amber.withValues(alpha: 0.75)
                  : medalColor.withValues(alpha: 0.4),
              width: isCenterChampion ? 1.5 : 1.0,
            ),
            boxShadow: isCenterChampion
                ? [
                    BoxShadow(
                      color: AppColors.amber.withValues(alpha: 0.16),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Crown / Rank Pill
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: medalColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: medalColor.withValues(alpha: 0.45),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isCenterChampion)
                      const Icon(
                        Icons.military_tech_rounded,
                        size: 13,
                        color: AppColors.amber,
                      )
                    else
                      Text(
                        '#${rankIndex + 1}',
                        style: TextStyle(
                          color: medalColor,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    if (isCenterChampion) ...[
                      const SizedBox(width: 2),
                      const Text(
                        '#1',
                        style: TextStyle(
                          color: AppColors.amber,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              SizedBox(height: isCenterChampion ? 10 : 8),
              // Avatar with colored ring
              Container(
                padding: const EdgeInsets.all(2.5),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      medalColor,
                      medalColor.withValues(alpha: 0.5),
                    ],
                  ),
                ),
                child: CircleAvatar(
                  radius: isCenterChampion ? 24 : 19,
                  backgroundColor: medalColor,
                  child: Text(
                    initials,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: isCenterChampion ? 14 : 12,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: isCenterChampion ? 12.5 : 11.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (rawLevel.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  rawLevel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 8),
              // Animated XP pill
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.cardSurface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isCenterChampion
                        ? AppColors.badgeBorder
                        : AppColors.border,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.bolt_rounded,
                      size: 12.5,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 2),
                    TweenAnimationBuilder<int>(
                      tween: IntTween(begin: 0, end: xpInt),
                      duration: const Duration(milliseconds: 850),
                      curve: Curves.easeOutCubic,
                      builder: (context, val, _) {
                        return Text(
                          '$val XP',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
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
      ),
    );
  }
}

class _AnimatedSection extends StatelessWidget {
  final int index;
  final Widget child;

  const _AnimatedSection({
    required this.index,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final ms = (340 + (index * 80)).clamp(340, 900);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: ms),
      curve: Curves.easeOutCubic,
      builder: (context, value, childWidget) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, (1.0 - value) * 18),
            child: Transform.scale(
              scale: 0.97 + (0.03 * value),
              child: childWidget,
            ),
          ),
        );
      },
      child: child,
    );
  }
}

class _AnimatedHorizontalItem extends StatelessWidget {
  final int index;
  final Widget child;

  const _AnimatedHorizontalItem({
    required this.index,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final ms = (320 + (index * 70)).clamp(320, 820);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: ms),
      curve: Curves.easeOutCubic,
      builder: (context, value, childWidget) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset((1.0 - value) * 26, 0),
            child: Transform.scale(
              scale: 0.95 + (0.05 * value),
              child: childWidget,
            ),
          ),
        );
      },
      child: child,
    );
  }
}

class _PressBounceCard extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final BorderRadius borderRadius;

  const _PressBounceCard({
    required this.child,
    this.onTap,
    required this.borderRadius,
  });

  @override
  State<_PressBounceCard> createState() => _PressBounceCardState();
}

class _PressBounceCardState extends State<_PressBounceCard> {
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
        scale: _pressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}
