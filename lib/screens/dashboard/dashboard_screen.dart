import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/api/endpoints.dart';
import '../../core/services/razorpay_payment_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/level_helper.dart';
import '../../core/utils/responsive.dart';
import '../../models/community_win_model.dart';
import '../../models/course_model.dart';
import '../../models/student_stats_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/class_provider.dart';
import '../../providers/community_provider.dart';
import '../../providers/course_provider.dart';
import '../../providers/stats_provider.dart';
import '../classes/classes_screen.dart';
import '../common/app_shimmer.dart';
import '../common/app_snackbar.dart';
import '../common/course_purchase_sheet.dart';
import '../common/dashboard_shared_widgets.dart';
import '../common/global_search_bar.dart';
import '../common/tier_purchase_dialog.dart';
import '../community/community_screen.dart';
import '../community/win_status_viewer_screen.dart';
import '../courses/course_detail_screen.dart';
import '../courses/courses_screen.dart';
import '../leaderboard/leaderboard_screen.dart';
import '../main_navigation_screen.dart';
import '../webinar/webinar_screen.dart';
import 'general_dashboard_screen.dart';

// =============================================================================
// MODEL / VIEW-DATA LAYER (API FIELD & CONDITION RESOLUTION)
// =============================================================================

class _DashboardCourseViewModel {
  final dynamic raw;
  final String title;
  final String imageUrl;
  final String levelCode;
  final String levelBadge;
  final bool isUnlocked;
  final String lessonsBadge;
  final String statusText;
  final Color statusBg;
  final Color statusFg;
  final String ctaLabel;

  const _DashboardCourseViewModel({
    required this.raw,
    required this.title,
    required this.imageUrl,
    required this.levelCode,
    required this.levelBadge,
    required this.isUnlocked,
    required this.lessonsBadge,
    required this.statusText,
    required this.statusBg,
    required this.statusFg,
    required this.ctaLabel,
  });

  static dynamic _readProp(dynamic obj, List<String> keys) {
    if (obj == null) return null;

    if (obj is Map) {
      for (final k in keys) {
        if (obj.containsKey(k) && obj[k] != null) return obj[k];
      }
      final nestedData = obj['course'] ?? obj['data'] ?? obj['item'];
      if (nestedData is Map) {
        for (final k in keys) {
          if (nestedData.containsKey(k) && nestedData[k] != null) {
            return nestedData[k];
          }
        }
      }
      return null;
    }

    for (final k in keys) {
      try {
        switch (k) {
          case 'id':
            return obj.id;
          case 'title':
            return obj.title;
          case 'name':
            return obj.name;
          case 'subtitle':
            return obj.subtitle;
          case 'description':
            return obj.description;
          case 'category':
            return obj.category;
          case 'lessonsCount':
            return obj.lessonsCount;
          case 'totalLessons':
            return obj.totalLessons;
          case 'lessons':
            return obj.lessons;
          case 'chapters':
            return obj.chapters;
          case 'thumbnail':
            return obj.thumbnail;
          case 'thumbnailUrl':
            return obj.thumbnailUrl;
          case 'imageUrl':
            return obj.imageUrl;
          case 'image':
            return obj.image;
          case 'flyerImage':
            return obj.flyerImage;
          case 'coverImage':
            return obj.coverImage;
          case 'bannerUrl':
            return obj.bannerUrl;
          case 'photoUrl':
            return obj.photoUrl;
          case 'levelCode':
            return obj.levelCode;
          case 'level':
            return obj.level;
          case 'tier':
            return obj.tier;
          case 'requiredLevel':
            return obj.requiredLevel;
          case 'membershipLevel':
            return obj.membershipLevel;
          case 'isLocked':
            return obj.isLocked;
          case 'locked':
            return obj.locked;
          case 'UserCourse':
            return obj.userCourse;
          case 'userCourse':
            return obj.userCourse;
        }
      } catch (_) {}
    }
    return null;
  }

  static String _normalizeImageUrl(dynamic rawValue) {
    if (rawValue == null) return '';
    final String url;
    if (rawValue is Map) {
      url = (rawValue['url'] ??
              rawValue['secure_url'] ??
              rawValue['src'] ??
              rawValue['path'] ??
              '')
          .toString()
          .trim();
    } else {
      url = rawValue.toString().trim();
    }
    if (url.isEmpty) return '';
    if (url.startsWith('http://') || url.startsWith('https://')) return url;
    if (url.startsWith('//')) return 'https:$url';
    if (url.startsWith('/')) return 'https://www.ravishingarthub.com$url';
    return '';
  }

  static String _resolveImageUrl(dynamic course) {
    final direct = _readProp(course, [
      'thumbnail',
      'thumbnailUrl',
      'imageUrl',
      'image',
      'flyerImage',
      'coverImage',
      'bannerUrl',
      'photoUrl',
    ]);
    final normalizedDirect = _normalizeImageUrl(direct);
    if (normalizedDirect.isNotEmpty) return normalizedDirect;

    final userCourse = _readProp(course, ['UserCourse', 'userCourse']);
    final nested = _readProp(userCourse, [
      'thumbnail',
      'thumbnailUrl',
      'imageUrl',
      'image',
      'flyerImage',
      'coverImage',
      'bannerUrl',
      'photoUrl',
    ]);
    return _normalizeImageUrl(nested);
  }

  static String _resolveLevelCode(dynamic course) {
    final rawLevel = _readProp(course, [
      'levelCode',
      'requiredLevel',
      'level',
      'tier',
      'membershipLevel',
    ])?.toString().trim();

    if (rawLevel == null || rawLevel.isEmpty) return 'L0';
    final upper = rawLevel.toUpperCase();
    if (upper == 'NONE' || upper == 'STANDALONE') return 'INDIVIDUAL';
    if (upper == 'GENERAL') return 'L0';

    final mapped = LevelHelper.getLevelCode(rawLevel).toUpperCase();
    if (mapped == 'L0' ||
        mapped == 'L1' ||
        mapped == 'L2' ||
        mapped == 'L3' ||
        mapped == 'L3+') {
      return mapped;
    }
    return 'L0';
  }

  static bool _isUnlocked(dynamic course, String studentLevelCode) {
    final explicitLocked = _readProp(course, ['isLocked', 'locked']);
    if (explicitLocked == true) return false;

    final rawReq = _readProp(
      course,
      ['requiredLevel', 'levelCode', 'level', 'tier', 'membershipLevel'],
    )?.toString();
    if (rawReq == null ||
        rawReq.trim().isEmpty ||
        rawReq.trim().toUpperCase() == 'NONE' ||
        rawReq.trim().toUpperCase() == 'STANDALONE') {
      return false;
    }

    final userRank = LevelHelper.getLevelOrder(
      LevelHelper.getLevelCode(studentLevelCode),
    );
    if (userRank < 0) return false;

    final reqCode = LevelHelper.getLevelCode(rawReq);
    final reqRank = LevelHelper.getLevelOrder(reqCode);
    if (reqRank < 0) return false;

    return userRank >= reqRank;
  }

  static String _resolveLessonsBadge(dynamic course) {
    final totalRaw = _readProp(course, ['lessonsCount', 'totalLessons']);
    if (totalRaw is num && totalRaw > 0) {
      return '${totalRaw.toInt()} Lessons';
    }

    final chaptersList = _readProp(course, ['chapters', 'lessons']);
    if (chaptersList is List && chaptersList.isNotEmpty) {
      return '${chaptersList.length} Lessons';
    }

    return 'Self-Paced';
  }

  factory _DashboardCourseViewModel.fromCourse(
    dynamic course,
    String studentLevelCode, {
    bool? unlockedOverride,
  }) {
    final title = (_readProp(course, ['title', 'name']) ?? 'Course').toString();
    final imageUrl = _resolveImageUrl(course);
    final levelCode = _resolveLevelCode(course);
    final isUnlocked =
        unlockedOverride ?? _isUnlocked(course, studentLevelCode);

    final statusText = isUnlocked ? 'Available' : 'Locked';
    final statusBg = isUnlocked ? AppColors.successBg : AppColors.errorBg;
    final statusFg = isUnlocked ? AppColors.success : AppColors.terracottaDark;

    return _DashboardCourseViewModel(
      raw: course,
      title: title,
      imageUrl: imageUrl,
      levelCode: levelCode,
      levelBadge: '$levelCode · $statusText',
      isUnlocked: isUnlocked,
      lessonsBadge: _resolveLessonsBadge(course),
      statusText: statusText,
      statusBg: statusBg,
      statusFg: statusFg,
      ctaLabel: isUnlocked ? 'View Course' : 'Enroll & Purchase ($levelCode)',
    );
  }
}

class _SliderBannerItem {
  final String? badge;
  final String title;
  final String subtitle;
  final String ctaText;
  final String imageUrl;
  final IconData? icon;
  final _DashboardCourseViewModel? courseItem;
  final VoidCallback? onTap;

  const _SliderBannerItem({
    this.badge,
    required this.title,
    required this.subtitle,
    required this.ctaText,
    required this.imageUrl,
    this.icon,
    this.courseItem,
    this.onTap,
  });
}

// =============================================================================
// VIEW & CONTROLLER LAYER (DASHBOARD SCREEN)
// =============================================================================

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;
  late final PageController _bannerPageController;
  Timer? _bannerAutoSlideTimer;

  String? _togglingHabitId;
  bool _isCompletingAll = false;
  final RazorpayPaymentService _paymentService = RazorpayPaymentService();
  String? _payingPlanId;
  bool _isUserDraggingBanner = false;
  int _currentBannerPage = 0;
  int _latestSlideCount = 2;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _courseAccessFilter = 'ALL'; // 'ALL' | 'UNLOCKED' | 'LOCKED'
  String _selectedCategory = 'ALL'; // 'ALL' | 'L0' | 'L1' | ... | 'INDIVIDUAL'

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.94, end: 1.08).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _bannerPageController = PageController(viewportFraction: 1.0);
    _restartBannerAutoSlide();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchDashboardAndCourses(silent: false);
    });
  }

  void _restartBannerAutoSlide() {
    _bannerAutoSlideTimer?.cancel();
    _bannerAutoSlideTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted ||
          _isUserDraggingBanner ||
          !_bannerPageController.hasClients ||
          _latestSlideCount <= 1) {
        return;
      }
      final current = _bannerPageController.page?.round() ?? _currentBannerPage;
      final nextPage = (current + 1) % _latestSlideCount;
      _bannerPageController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      context.read<StatsProvider>().refreshIfNewDay();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _bannerAutoSlideTimer?.cancel();
    _bannerPageController.dispose();
    _pulseController.dispose();
    _searchController.dispose();
    _paymentService.dispose();
    super.dispose();
  }

  Future<void> _showStudentFilterSheet(BuildContext context) async {
    String tempFilter = _courseAccessFilter;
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
                          'Filter Courses',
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
                    'Access Status',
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
                      ('ALL', 'All Courses'),
                      ('UNLOCKED', 'Unlocked'),
                      ('LOCKED', 'Locked'),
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
                        setState(() => _courseAccessFilter = tempFilter);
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
    final hasFilter = _courseAccessFilter != 'ALL';
    return GlobalSearchBar(
      controller: _searchController,
      hintText: 'Search courses, classes, modules...',
      onQueryChanged: (v) =>
          setState(() => _searchQuery = v.trim().toLowerCase()),
      trailing: InkWell(
        onTap: () => _showStudentFilterSheet(context),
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
    List<dynamic> liveTiers,
  ) {
    final chips = <({String code, String label})>[
      (code: 'ALL', label: 'All'),
      ...liveTiers.where((t) => t.isPublished == true).map(
        (t) {
          final code = LevelHelper.getLevelCode(t.code?.toString());
          final name = (t.name?.toString() ?? '').trim();
          return (code: code, label: name.isNotEmpty ? name : code);
        },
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

  // --- Controller Actions ---

  Future<void> _fetchDashboardAndCourses({bool silent = false}) async {
    if (!mounted) return;
    final statsP = context.read<StatsProvider>();
    final courseP = context.read<CourseProvider>();
    final communityP = context.read<CommunityProvider>();
    final classP = context.read<ClassProvider>();
    final tasks = <Future<bool>>[];

    if (!silent || statsP.stats == null) {
      if (!statsP.isLoading) {
        tasks.add(_runSafeTask(() => statsP.fetchStudentDashboard()));
      }
    } else {
      tasks.add(_runSafeTask(() => statsP.fetchOffers()));
    }
    if (!silent || courseP.courses.isEmpty) {
      if (!courseP.isLoading) {
        tasks.add(_runSafeTask(() => courseP.fetchCourses()));
      }
    }
    if (!silent || communityP.wins.isEmpty) {
      if (!communityP.isLoading) {
        tasks.add(_runSafeTask(() => communityP.fetchWins()));
      }
    }
    if (!classP.isLoading) {
      tasks.add(_runSafeTask(() => classP.fetchClassesAndWebinars()));
    }

    if (tasks.isNotEmpty) {
      final results = await Future.wait(tasks);
      final anyFailed = results.any((ok) => !ok);
      if (mounted && !silent && anyFailed) {
        _showHabitSnackBar(
          context,
          'Unable to sync dashboard data. Pull down to retry.',
          isError: true,
        );
      }
    }
  }

  Future<bool> _runSafeTask(Future<void> Function() action) async {
    try {
      await action();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _refreshAll(
    StatsProvider statsProvider,
    CourseProvider courseProvider,
  ) async {
    final communityProvider = context.read<CommunityProvider>();
    final classProvider = context.read<ClassProvider>();
    final results = await Future.wait([
      _runSafeTask(() => statsProvider.fetchStudentDashboard()),
      _runSafeTask(() => courseProvider.fetchCourses()),
      _runSafeTask(() => communityProvider.fetchWins()),
      _runSafeTask(() => classProvider.fetchClassesAndWebinars()),
    ]);
    if (mounted && _bannerPageController.hasClients) {
      _bannerPageController.jumpToPage(0);
      setState(() => _currentBannerPage = 0);
      _restartBannerAutoSlide();
    }
    if (mounted && results.any((ok) => !ok)) {
      _showHabitSnackBar(
        context,
        'Refresh failed. Please check your connection.',
        isError: true,
      );
    }
  }

  void _openCourseOrPurchase(
    BuildContext context,
    _DashboardCourseViewModel item,
  ) {
    if (!item.isUnlocked) {
      if (item.levelCode == 'INDIVIDUAL' && item.raw is Course) {
        CoursePurchaseSheet.show(
          context,
          course: item.raw as Course,
          tiers: context.read<StatsProvider>().liveTiers,
        );
      } else {
        TierPurchaseDialog.show(
          context,
          preselectedTier: item.levelCode,
          tiers: context.read<StatsProvider>().liveTiers,
        );
      }
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CourseDetailScreen(course: item.raw),
      ),
    );
  }

  void _showHabitSnackBar(
    BuildContext context,
    String message, {
    bool isError = false,
  }) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(
                isError
                    ? Icons.info_outline_rounded
                    : Icons.check_circle_rounded,
                color: isError ? Colors.white : Colors.amber,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          backgroundColor:
              isError ? AppColors.terracottaDark : AppColors.success,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  String _formatSessionDate(String rawDate) {
    try {
      final dt = DateTime.parse(rawDate).toLocal();
      return DateFormat('EEE, MMM d · h:mm a').format(dt);
    } catch (_) {
      return 'Upcoming Session';
    }
  }

  List<_SliderBannerItem> _buildBannerSlides(
    List<_DashboardCourseViewModel> courses, {
    required StatsProvider statsProvider,
    required ClassProvider classProvider,
  }) {
    final slides = <_SliderBannerItem>[];

    // 1. Upcoming Webinars
    final upcomingWebinars = (classProvider.upcomingWebinars.isNotEmpty
            ? classProvider.upcomingWebinars
            : classProvider.webinars
                .where((w) => w.status.toLowerCase() != 'completed'))
        .take(3);
    for (final web in upcomingWebinars) {
      slides.add(
        _SliderBannerItem(
          badge: web.status.toLowerCase() == 'live'
              ? 'WEBINAR LIVE NOW'
              : 'UPCOMING WEBINAR',
          title: web.title,
          subtitle: '${_formatSessionDate(web.scheduledAt)} · Live Webinar',
          ctaText: 'View Webinar',
          imageUrl: _DashboardCourseViewModel._normalizeImageUrl(web.imageUrl),
          icon: Icons.live_tv_rounded,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const WebinarScreen()),
            );
          },
        ),
      );
    }

    // 2. Upcoming Live Classes
    final upcomingClasses = (classProvider.upcomingClasses.isNotEmpty
            ? classProvider.upcomingClasses
            : classProvider.classes
                .where((c) => c.status.toLowerCase() != 'completed'))
        .take(3);
    for (final cls in upcomingClasses) {
      slides.add(
        _SliderBannerItem(
          badge: cls.status.toLowerCase() == 'live'
              ? 'LIVE CLASS NOW'
              : 'UPCOMING LIVE CLASS',
          title: cls.title,
          subtitle:
              '${_formatSessionDate(cls.scheduledAt)} · ${cls.instructor ?? 'Vrajangna Patel'}',
          ctaText: 'Join Live Class',
          imageUrl: _DashboardCourseViewModel._normalizeImageUrl(cls.imageUrl),
          icon: Icons.videocam_rounded,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ClassesScreen()),
            );
          },
        ),
      );
    }

    if (slides.isEmpty) {
      slides.add(
        const _SliderBannerItem(
          badge: 'STUDIO GUIDE',
          title: 'Pour glossy resin art\nwhenever you create',
          subtitle: 'Explore masterclasses & studio guides',
          ctaText: 'Explore Art',
          imageUrl: '',
          icon: Icons.auto_awesome_rounded,
        ),
      );
    }

    return slides;
  }

  // --- Shared Style & Animation Helpers ---

  BoxDecoration _elevatedCardDecoration({
    Color color = AppColors.cardSurface,
    Color border = AppColors.border,
    double radius = 22,
    Color? glowColor,
  }) {
    return BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: border, width: 1.25),
      boxShadow: [
        BoxShadow(
          color: (glowColor ?? AppColors.textPrimary).withValues(alpha: 0.065),
          blurRadius: 18,
          offset: const Offset(0, 6),
        ),
        BoxShadow(
          color: AppColors.roseGold.withValues(alpha: 0.06),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ],
    );
  }

  Widget _animatedBlock({
    required int index,
    required Widget child,
  }) {
    final clampedMs = (360 + (index * 75)).clamp(360, 860);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: clampedMs),
      curve: Curves.easeOutCubic,
      builder: (context, value, childWidget) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, (1.0 - value) * 20),
            child: Transform.scale(
              scale: 0.98 + (0.02 * value),
              child: childWidget,
            ),
          ),
        );
      },
      child: child,
    );
  }

  // --- Main View Build ---

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final statsProvider = context.watch<StatsProvider>();
    final courseProvider = context.watch<CourseProvider>();
    final communityProvider = context.watch<CommunityProvider>();
    final stats = statsProvider.stats;

    final user = auth.user;
    final effectiveLevel = LevelHelper.resolveEffectiveLevel(
      stats: stats,
      userLevel: user?.membershipLevel,
      userRank: user?.rank,
    );
    final studentLevelCode = LevelHelper.getLevelCode(effectiveLevel);
    final isGeneral = LevelHelper.isGeneral(effectiveLevel);

    if (statsProvider.isLoading &&
        stats == null &&
        courseProvider.courses.isEmpty) {
      return const ShimmerDashboardSkeleton();
    }

    if (isGeneral) {
      return GeneralDashboardScreen(
        statsProvider: statsProvider,
        courseProvider: courseProvider,
        onRefresh: () => _refreshAll(statsProvider, courseProvider),
        pulseAnimation: _pulseAnimation,
      );
    }

    final points = stats?.points ?? user?.points ?? 0;
    final streak = stats?.streak ?? 0;
    final weekStatus = stats?.weekStatus ?? [];
    final installmentPlans = statsProvider.installmentPlans;

    final List<dynamic> rawCourses = courseProvider.courses.isNotEmpty
        ? courseProvider.courses
        : (stats?.courses ?? const <dynamic>[]);

    final studentRank = LevelHelper.getLevelOrder(studentLevelCode);

    bool isDashboardCourseUnlocked(Course c) {
      if (isGeneral || studentRank < 0 || stats?.isExpired == true) {
        return false;
      }
      final rawLvl = (c.levelCode ?? '').trim().toUpperCase();
      final isStandalone =
          rawLvl.isEmpty || rawLvl == 'NONE' || rawLvl == 'STANDALONE';
      if (isStandalone) {
        return courseProvider.isCourseUnlocked(c, stats, user?.membershipLevel);
      }
      final requiredCode = LevelHelper.getLevelCode(rawLvl);
      final requiredRank = LevelHelper.getLevelOrder(requiredCode);
      if (requiredRank < 0) return false;
      // L0 = 0 unlocks only L0; L1 = 1, L2 = 2, L3 = 3 stay locked
      return studentRank >= requiredRank;
    }

    int modelSeqRank(_DashboardCourseViewModel m) {
      if (m.levelCode == 'INDIVIDUAL') return 99;
      final ord = LevelHelper.getLevelOrder(m.levelCode);
      return ord >= 0 ? ord : 99;
    }

    final courseModels = rawCourses
        .map(
          (c) => _DashboardCourseViewModel.fromCourse(
            c,
            studentLevelCode,
            unlockedOverride: c is Course ? isDashboardCourseUnlocked(c) : null,
          ),
        )
        .toList()
      ..sort((a, b) {
        if (a.isUnlocked != b.isUnlocked) return a.isUnlocked ? -1 : 1;
        return modelSeqRank(a).compareTo(modelSeqRank(b));
      });

    final filteredCourseModels = courseModels.where((m) {
      if (_courseAccessFilter == 'UNLOCKED' && !m.isUnlocked) return false;
      if (_courseAccessFilter == 'LOCKED' && m.isUnlocked) return false;
      if (_selectedCategory != 'ALL') {
        if (_selectedCategory == 'INDIVIDUAL') {
          if (m.levelCode != 'INDIVIDUAL') return false;
        } else {
          if (LevelHelper.getLevelCode(m.levelCode) != _selectedCategory) {
            return false;
          }
        }
      }
      if (_searchQuery.isNotEmpty) {
        return m.title.toLowerCase().contains(_searchQuery) ||
            m.levelBadge.toLowerCase().contains(_searchQuery);
      }
      return true;
    }).toList();

    final classProvider = context.watch<ClassProvider>();
    final bannerSlides = _buildBannerSlides(
      courseModels,
      statsProvider: statsProvider,
      classProvider: classProvider,
    );
    _latestSlideCount = bannerSlides.length;

    final List<CommunityWin> feedItems = communityProvider.wins.isNotEmpty
        ? communityProvider.wins
        : (stats?.communityWins ?? const <dynamic>[])
            .whereType<Map>()
            .map((m) => CommunityWin.fromJson(Map<String, dynamic>.from(m)))
            .toList();

    int blockIndex = 0;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.cream, AppColors.cream],
        ),
      ),
      child: RefreshIndicator(
        onRefresh: () => _refreshAll(statsProvider, courseProvider),
        color: AppColors.primary,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: Responsive.pagePadding(context),
          children: [
            _buildTopSearchFilterBar(context),
            const SizedBox(height: 14),
            if (_searchQuery.isEmpty &&
                _courseAccessFilter == 'ALL' &&
                _selectedCategory == 'ALL') ...[
              _animatedBlock(
                index: blockIndex++,
                child: _buildResinArtBannerSlider(
                  context: context,
                  slides: bannerSlides,
                ),
              ),
              const SizedBox(height: 16),
              _animatedBlock(
                index: blockIndex++,
                child: _buildCommunityFeedBlock(
                  context,
                  communityProvider,
                  feedItems,
                ),
              ),
              const SizedBox(height: 16),
              _animatedBlock(
                index: blockIndex++,
                child: OfferBannerCard(
                  offer: statsProvider.latestActiveOffer,
                  defaultTier: statsProvider.defaultTierCode,
                  bottomSpacing: 16,
                  onClaim: (tier) => TierPurchaseDialog.show(
                    context,
                    preselectedTier: tier,
                    tiers: statsProvider.liveTiers,
                  ),
                ),
              ),
              if (installmentPlans.isNotEmpty) ...[
                ...installmentPlans.map(
                  (plan) => _animatedBlock(
                    index: blockIndex++,
                    child: _buildInstallmentBanner(plan),
                  ),
                ),
              ],
              _animatedBlock(
                index: blockIndex++,
                child: _buildLevelAndXpBlock(
                  levelCode: studentLevelCode,
                  points: points,
                  isSyncing: statsProvider.isLoading,
                ),
              ),
              const SizedBox(height: 16),
              _animatedBlock(
                index: blockIndex++,
                child: LeaderboardChartCard(
                  apiLeaderboard: statsProvider.leaderboardPreview,
                  actionLabel: 'View All',
                  onActionTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const LeaderboardScreen()),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              _animatedBlock(
                index: blockIndex++,
                child: _buildStreakDayProgressCard(
                  streak: streak,
                  weekStatus: weekStatus,
                ),
              ),
              const SizedBox(height: 16),
              _animatedBlock(
                index: blockIndex++,
                child: _buildDailyRoutineCard(
                  context,
                  statsProvider,
                  streak: streak,
                ),
              ),
              const SizedBox(height: 16),
            ],
            _animatedBlock(
              index: blockIndex++,
              child: _buildLevelCoursesSection(
                context,
                filteredCourseModels,
                isLoading: courseProvider.isLoading,
                activeFilter: _courseAccessFilter,
                onClearFilter: () =>
                    setState(() => _courseAccessFilter = 'ALL'),
              ),
            ),
            if (_searchQuery.isEmpty &&
                _courseAccessFilter == 'ALL' &&
                _selectedCategory == 'ALL') ...[
              const SizedBox(height: 16),
              _animatedBlock(
                index: blockIndex++,
                child: _buildSkillMasteryCard(context, stats?.skills),
              ),
              if (stats?.milestones.isNotEmpty == true) ...[
                const SizedBox(height: 16),
                _animatedBlock(
                  index: blockIndex++,
                  child: _buildMilestonesCard(stats!.milestones),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  // --- Slider Banner Block ---

  Widget _buildResinArtBannerSlider({
    required BuildContext context,
    required List<_SliderBannerItem> slides,
  }) {
    final safeCurrent =
        slides.isEmpty ? 0 : _currentBannerPage.clamp(0, slides.length - 1);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Listener(
          onPointerDown: (_) => _isUserDraggingBanner = true,
          onPointerUp: (_) {
            _isUserDraggingBanner = false;
            _restartBannerAutoSlide();
          },
          onPointerCancel: (_) {
            _isUserDraggingBanner = false;
            _restartBannerAutoSlide();
          },
          child: SizedBox(
            height: Responsive.value(
              context,
              small: 184.0,
              regular: 180.0,
              large: 192.0,
              tablet: 216.0,
            ),
            child: PageView.builder(
              controller: _bannerPageController,
              physics: const BouncingScrollPhysics(),
              itemCount: slides.length,
              onPageChanged: (idx) {
                if (!mounted) return;
                setState(() => _currentBannerPage = idx);
              },
              itemBuilder: (context, index) {
                final slide = slides[index];
                return Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
                  child: _CreativePressCard(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () {
                      if (slide.onTap != null) {
                        slide.onTap!();
                      } else if (slide.courseItem != null) {
                        _openCourseOrPurchase(context, slide.courseItem!);
                      } else {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const CoursesScreen(),
                          ),
                        );
                      }
                    },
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
                            Image.network(
                              slide.imageUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) =>
                                  _buildResinBannerArtFallback(
                                icon: slide.icon,
                              ),
                            )
                          else
                            _buildResinBannerArtFallback(
                              icon: slide.icon,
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
                            padding: EdgeInsets.all(
                              Responsive.isSmallPhone(context) ? 14 : 18,
                            ),
                            child: FractionallySizedBox(
                              alignment: Alignment.centerLeft,
                              widthFactor: Responsive.isSmallPhone(context)
                                  ? 0.88
                                  : 0.76,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Flexible(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          slide.title,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontFamily: AppTheme.fontDisplay,
                                            color: Colors.white,
                                            fontSize:
                                                Responsive.sp(context, 18.5),
                                            fontWeight: FontWeight.w800,
                                            height: 1.15,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          slide.subtitle,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: Colors.white
                                                .withValues(alpha: 0.88),
                                            fontSize:
                                                Responsive.sp(context, 11.5),
                                            height: 1.35,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 9,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          slide.ctaText,
                                          style: const TextStyle(
                                            color: AppColors.textPrimary,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        const Icon(
                                          Icons.arrow_forward_rounded,
                                          size: 14,
                                          color: AppColors.textPrimary,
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
        if (slides.length > 1) ...[
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(slides.length, (i) {
              final active = i == safeCurrent;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  if (_bannerPageController.hasClients) {
                    _bannerPageController.animateToPage(
                      i,
                      duration: const Duration(milliseconds: 320),
                      curve: Curves.easeOutCubic,
                    );
                    _restartBannerAutoSlide();
                  }
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    margin: const EdgeInsets.symmetric(horizontal: 3.5),
                    width: active ? 7 : 5.5,
                    height: active ? 7 : 5.5,
                    decoration: BoxDecoration(
                      color: active
                          ? AppColors.textPrimary
                          : AppColors.inputBorder,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ],
    );
  }

  Widget _buildResinBannerArtFallback({IconData? icon}) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            AppColors.roseGold,
            AppColors.espressoMedium,
          ],
        ),
      ),
      alignment: Alignment.center,
      child: ScaleTransition(
        scale: _pulseAnimation,
        child: Container(
          width: 68,
          height: 68,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.2),
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.45),
              width: 1.5,
            ),
          ),
          child: Icon(
            icon ?? Icons.auto_awesome_rounded,
            color: Colors.white,
            size: 32,
          ),
        ),
      ),
    );
  }

  // --- Current Level & API XP Block ---

  Widget _buildOfferBannerAfterStories(
    BuildContext context,
    CampaignOffer? offer, {
    required List<dynamic> liveTiers,
  }) {
    if (offer == null) {
      return const SizedBox.shrink();
    }

    final String kicker = offer.kickerText;
    final String discountHeadline = offer.headlineText;
    final String subtitle = offer.subtitleText;
    final String ctaText = offer.ctaText;
    final targetCode = LevelHelper.getLevelCode(offer.levelCode);
    final targetTier = targetCode == 'GENERAL' ? 'L1' : targetCode;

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
      padding: const EdgeInsets.only(bottom: 16),
      child: GestureDetector(
        onTap: () {
          TierPurchaseDialog.show(
            context,
            preselectedTier: targetTier,
            tiers: liveTiers.cast(),
          );
        },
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

  Widget _buildCommunityFeedBlock(
    BuildContext context,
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
      final imgUrl = _DashboardCourseViewModel._normalizeImageUrl(win.imageUrl);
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

    return Column(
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
                      color: AppColors.textPrimary,
                      fontSize: 17.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.25,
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
                  strokeWidth: 2,
                  color: AppColors.primary,
                ),
              ),
            ),
          )
        else if (visibleItems.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: _elevatedCardDecoration(radius: 18),
            child: const Center(
              child: Text(
                'No community stories yet.',
                style: TextStyle(color: AppColors.textMuted, fontSize: 12.5),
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
                    final studentNameKey = win.studentName.trim().toLowerCase();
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
    );
  }

  Widget _buildLevelAndXpBlock({
    required String levelCode,
    required int points,
    required bool isSyncing,
  }) {
    final String displayLevel =
        (levelCode.isNotEmpty && levelCode != 'GENERAL') ? levelCode : 'L0';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _elevatedCardDecoration(radius: 22),
      child: Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.surfaceIvory,
                borderRadius: BorderRadius.circular(16),
                border:
                    Border.all(color: AppColors.border.withValues(alpha: 0.8)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.accentRoseGold.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.military_tech_rounded,
                      color: AppColors.primary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Current Level',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          displayLevel,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.surfaceIvory,
                borderRadius: BorderRadius.circular(16),
                border:
                    Border.all(color: AppColors.border.withValues(alpha: 0.8)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.amberBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.bolt_rounded,
                      color: AppColors.amberDark,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Total XP',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        isSyncing && points == 0
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.primary,
                                ),
                              )
                            : Text(
                                '$points XP',
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.3,
                                ),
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
    );
  }

  // --- Streak Day Progress Block ---

  Widget _buildStreakDayProgressCard({
    required int streak,
    required List<dynamic> weekStatus,
  }) {
    final int safeStreak = streak > 0 ? streak : 0;
    final int cycleDay = safeStreak == 0 ? 0 : (((safeStreak - 1) % 7) + 1);
    final double dayProgress = (cycleDay / 7.0).clamp(0.0, 1.0);
    final dayChecks = _resolveWeekChecks(weekStatus, safeStreak);
    const dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _elevatedCardDecoration(radius: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    ScaleTransition(
                      scale: _pulseAnimation,
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color:
                              AppColors.accentRoseGold.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Icon(
                          Icons.local_fire_department_rounded,
                          color: AppColors.primary,
                          size: 20,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Streak Day Progress',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 15.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.25,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.amberBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$safeStreak ${safeStreak == 1 ? 'Day' : 'Days'}',
                  style: const TextStyle(
                    color: AppColors.terracottaDark,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: dayProgress,
              minHeight: 7,
              backgroundColor: AppColors.surfaceMuted,
              valueColor:
                  const AlwaysStoppedAnimation<Color>(AppColors.primary),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(7, (idx) {
              final done = idx < dayChecks.length && dayChecks[idx];
              return Column(
                children: [
                  Text(
                    dayNames[idx],
                    style: TextStyle(
                      color: done ? AppColors.textPrimary : AppColors.textMuted,
                      fontSize: 10.5,
                      fontWeight: done ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: done ? AppColors.primary : AppColors.surfaceMuted,
                      border: Border.all(
                        color: done ? AppColors.primary : AppColors.border,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: done
                        ? const Icon(
                            Icons.check_rounded,
                            size: 15,
                            color: Colors.white,
                          )
                        : Text(
                            '${idx + 1}',
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }

  // --- Sub-Views ---

  Future<void> _handlePayNextInstallment(dynamic plan) async {
    final planId = plan.id?.toString() ?? '';
    if (planId.isEmpty || _payingPlanId != null) return;

    final statsProvider = context.read<StatsProvider>();
    final user = context.read<AuthProvider>().user;
    final email = (user?.email ?? '').trim();
    if (email.isEmpty) {
      AppSnackBar.show(
        context,
        message: 'Please log in with a valid email before paying.',
        type: AppSnackBarType.error,
      );
      return;
    }

    setState(() => _payingPlanId = planId);

    final num instAmount = plan.installmentAmount is num
        ? plan.installmentAmount as num
        : (num.tryParse(plan.installmentAmount.toString()) ?? 0);
    final int totalInst = plan.totalInstallments is int
        ? plan.totalInstallments as int
        : (int.tryParse(plan.totalInstallments.toString()) ?? 3);
    final String tierCode = plan.tierCode?.toString() ?? 'L3';
    final String tierName = plan.tierName?.toString() ?? 'Diamond Club';

    final result = await _paymentService.startPayment(
      amount: instAmount,
      tierCode: tierCode,
      tierName: tierName,
      customerEmail: email,
      customerName: user?.name ?? 'Art Student',
      customerPhone: user?.phone,
      isInstallment: true,
      existingPlanId: planId,
      installmentAmount: instAmount,
      totalInstallments: totalInst,
      description: '$tierName ($tierCode) Installment',
    );

    if (!mounted) return;
    setState(() => _payingPlanId = null);

    final messenger = ScaffoldMessenger.of(context);
    if (result.isSuccess) {
      try {
        await statsProvider.fetchInstallments();
        await statsProvider.fetchDashboardStats();
      } catch (_) {}
      if (!mounted) return;
      AppSnackBar.show(
        context,
        messenger: messenger,
        message: result.message,
        type: AppSnackBarType.success,
      );
    } else {
      AppSnackBar.show(
        context,
        messenger: messenger,
        message: result.message,
        type: result.isCancelled
            ? AppSnackBarType.warning
            : AppSnackBarType.error,
      );
    }
  }

  Widget _buildInstallmentBanner(dynamic plan) {
    final isOverdue = plan.status == 'overdue';
    final isPayingThis = _payingPlanId == plan.id?.toString();
    final isCompact = MediaQuery.sizeOf(context).width < 360;

    final payButton = ElevatedButton(
      onPressed:
          _payingPlanId != null ? null : () => _handlePayNextInstallment(plan),
      style: ElevatedButton.styleFrom(
        backgroundColor: isOverdue ? AppColors.error : AppColors.primary,
        foregroundColor: AppColors.white,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        elevation: 0,
      ),
      child: isPayingThis
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.white,
              ),
            )
          : const Text(
              'Pay Now',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
            ),
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isOverdue
              ? [AppColors.errorBg, AppColors.errorBgLight]
              : [AppColors.surfaceIvory, AppColors.accentPeach],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isOverdue
              ? AppColors.errorBorder
              : AppColors.roseGold.withValues(alpha: 0.72),
          width: 1.25,
        ),
        boxShadow: [
          BoxShadow(
            color: (isOverdue ? AppColors.error : AppColors.terracottaDark)
                .withValues(alpha: 0.09),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ScaleTransition(
                scale: _pulseAnimation,
                child: Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: isOverdue
                        ? AppColors.errorBgLight
                        : AppColors.amberBgWarm,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isOverdue
                        ? Icons.error_outline_rounded
                        : Icons.calendar_month_rounded,
                    color:
                        isOverdue ? AppColors.error : AppColors.terracottaDark,
                    size: 22,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isOverdue
                          ? 'Overdue Installment Alert'
                          : 'Active Installment Plan',
                      style: TextStyle(
                        color: isOverdue
                            ? AppColors.error
                            : AppColors.terracottaDark,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Pay Installment #${plan.paidInstallments + 1} of ${plan.totalInstallments} · ₹${plan.installmentAmount}',
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              if (!isCompact) ...[
                const SizedBox(width: 10),
                payButton,
              ],
            ],
          ),
          if (isCompact) ...[
            const SizedBox(height: 12),
            payButton,
          ],
        ],
      ),
    );
  }

  List<bool> _resolveWeekChecks(List<dynamic> weekStatus, int streak) {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    if (weekStatus.isNotEmpty) {
      final byDay = <String, bool>{};
      for (final item in weekStatus) {
        if (item is WeekStatusItem) {
          final key = item.dayName.trim().toLowerCase();
          final done = item.status.trim().toLowerCase() == 'completed';
          if (key.isNotEmpty) {
            byDay[key.length >= 3 ? key.substring(0, 3) : key] = done;
          }
        } else if (item is Map) {
          final key = (item['dayName'] ??
                  item['day'] ??
                  item['label'] ??
                  item['name'] ??
                  '')
              .toString()
              .trim()
              .toLowerCase();
          final status = (item['status'] ?? '').toString().trim().toLowerCase();
          final done = status == 'completed' ||
              item['completed'] == true ||
              item['active'] == true ||
              item['done'] == true;
          if (key.isNotEmpty) {
            byDay[key.length >= 3 ? key.substring(0, 3) : key] = done;
          }
        }
      }
      if (byDay.isNotEmpty) {
        return days
            .map((d) => byDay[d.toLowerCase()] ?? false)
            .toList(growable: false);
      }
    }

    final int activeCount = streak.clamp(0, 7);
    return List.generate(7, (index) => index < activeCount);
  }

  Widget _buildDailyRoutineCard(
    BuildContext context,
    StatsProvider provider, {
    required int streak,
  }) {
    final habitsConfig = [
      {
        'id': 'mindset',
        'title': 'Mindset\nMastery',
        'icon': Icons.headphones_rounded
      },
      {
        'id': 'goal_card',
        'title': 'Goal Card\nIntention',
        'icon': Icons.track_changes_rounded
      },
      {
        'id': 'affirmations',
        'title': 'Voice\nAffirmations',
        'icon': Icons.mic_rounded
      },
      {
        'id': 'write_goals',
        'title': 'Write 20\nGoals Daily',
        'icon': Icons.edit_note_rounded
      },
      {
        'id': 'social_media',
        'title': 'Social Media\nAction',
        'icon': Icons.share_rounded
      },
      {
        'id': 'connect_within',
        'title': 'Connect\nWithin',
        'icon': Icons.self_improvement_rounded
      },
    ];

    final completed = provider.todayCompletedHabits;
    final completedCount = completed.length;
    final totalCount = habitsConfig.length;
    final allCompleted =
        provider.isTodayRoutineCompleted || completedCount >= totalCount;
    const int dailyBundleXp = 10;

    int activeIndex = 0;
    for (int i = 0; i < habitsConfig.length; i++) {
      final hId = habitsConfig[i]['id'] as String;
      if (!completed.contains(hId)) {
        activeIndex = i;
        break;
      }
      if (i == habitsConfig.length - 1) {
        activeIndex = i;
      }
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _elevatedCardDecoration(radius: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'Daily Routine',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(width: 8),
                        ScaleTransition(
                          scale: _pulseAnimation,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.accentRoseGold
                                  .withValues(alpha: 0.75),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.local_fire_department_rounded,
                                  size: 12,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: 2),
                                Text(
                                  '${streak}d',
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: allCompleted
                                ? AppColors.successBg
                                : AppColors.amberBg,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '+$dailyBundleXp XP',
                            style: TextStyle(
                              color: allCompleted
                                  ? AppColors.success
                                  : AppColors.terracottaDark,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _CreativePressCard(
                borderRadius: BorderRadius.circular(12),
                onTap: _isCompletingAll || allCompleted
                    ? null
                    : () async {
                        setState(() => _isCompletingAll = true);
                        try {
                          final msg = await provider.completeAllHabits();
                          if (context.mounted) {
                            final isErr = msg != null &&
                                msg.toLowerCase().contains('could not sync');
                            _showHabitSnackBar(
                              context,
                              (msg != null && msg.isNotEmpty)
                                  ? msg
                                  : 'All 6 daily routines completed! +10 XP earned!',
                              isError: isErr,
                            );
                          }
                        } catch (_) {
                          if (context.mounted) {
                            _showHabitSnackBar(
                              context,
                              'Unable to complete daily routine right now.',
                              isError: true,
                            );
                          }
                        } finally {
                          if (mounted) setState(() => _isCompletingAll = false);
                        }
                      },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: allCompleted
                        ? AppColors.successBg
                        : AppColors.sageTealLight,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: allCompleted
                          ? AppColors.successLight.withValues(alpha: 0.45)
                          : AppColors.sageTeal.withValues(alpha: 0.28),
                    ),
                  ),
                  child: _isCompletingAll
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.sageTeal,
                          ),
                        )
                      : Text(
                          allCompleted ? 'DONE' : 'TASK ${activeIndex + 1}',
                          style: TextStyle(
                            color: allCompleted
                                ? AppColors.success
                                : AppColors.sageTeal,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.4,
                          ),
                        ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 92,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: habitsConfig.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final h = habitsConfig[index];
                final id = h['id'] as String;
                final title = h['title'] as String;
                final iconData = h['icon'] as IconData;
                final isChecked = completed.contains(id);
                final isCurrent = !isChecked && index == activeIndex;
                final isBusy = _togglingHabitId == id;

                return _CreativePressCard(
                  borderRadius: BorderRadius.circular(17),
                  onTap: isBusy || _isCompletingAll || allCompleted
                      ? null
                      : () async {
                          setState(() => _togglingHabitId = id);
                          try {
                            final msg = await provider.toggleHabit(id);
                            if (!context.mounted) return;
                            final updatedCount =
                                provider.todayCompletedHabits.length;
                            if (msg != null && msg.isNotEmpty) {
                              final isErr =
                                  msg.toLowerCase().contains('could not sync');
                              _showHabitSnackBar(context, msg, isError: isErr);
                            } else if (updatedCount >= totalCount) {
                              _showHabitSnackBar(
                                context,
                                'All 6 daily routines completed! +10 XP earned!',
                              );
                            } else {
                              _showHabitSnackBar(
                                context,
                                '$updatedCount/$totalCount tasks done — complete all 6 for +10 XP.',
                              );
                            }
                          } catch (_) {
                            if (context.mounted) {
                              _showHabitSnackBar(
                                context,
                                'Could not save task status.',
                                isError: true,
                              );
                            }
                          } finally {
                            if (mounted)
                              setState(() => _togglingHabitId = null);
                          }
                        },
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 240),
                            curve: Curves.easeOutCubic,
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              color: isChecked
                                  ? AppColors.successBgSoft
                                  : (isCurrent
                                      ? AppColors.cardSurface
                                      : AppColors.surfaceMuted),
                              borderRadius: BorderRadius.circular(17),
                              border: Border.all(
                                color: isChecked
                                    ? AppColors.successLight
                                    : (isCurrent
                                        ? AppColors.primary
                                        : AppColors.border
                                            .withValues(alpha: 0.75)),
                                width: isCurrent || isChecked ? 1.8 : 1.0,
                              ),
                              boxShadow: isCurrent
                                  ? [
                                      BoxShadow(
                                        color: AppColors.primary
                                            .withValues(alpha: 0.2),
                                        blurRadius: 12,
                                        offset: const Offset(0, 4),
                                      ),
                                    ]
                                  : null,
                            ),
                            child: isBusy
                                ? const Padding(
                                    padding: EdgeInsets.all(18),
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.primary,
                                    ),
                                  )
                                : AnimatedScale(
                                    scale: isChecked || isCurrent ? 1.07 : 1.0,
                                    duration: const Duration(milliseconds: 220),
                                    curve: Curves.easeOutBack,
                                    child: Icon(
                                      iconData,
                                      size: 24,
                                      color: isChecked
                                          ? AppColors.success
                                          : (isCurrent
                                              ? AppColors.primary
                                              : AppColors.textMuted),
                                    ),
                                  ),
                          ),
                          Positioned(
                            right: -3,
                            bottom: -3,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              width: 20,
                              height: 20,
                              decoration: BoxDecoration(
                                color: isChecked
                                    ? AppColors.successLight
                                    : (isCurrent
                                        ? AppColors.primary
                                        : AppColors.textMuted),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.cardSurface,
                                  width: 1.5,
                                ),
                              ),
                              child: Icon(
                                isChecked
                                    ? Icons.check_rounded
                                    : (isCurrent
                                        ? Icons.play_arrow_rounded
                                        : Icons.lock_rounded),
                                size: 11,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      SizedBox(
                        width: 64,
                        child: Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: isChecked || isCurrent
                                ? AppColors.textPrimary
                                : AppColors.textMuted,
                            fontSize: 9.5,
                            fontWeight: isChecked || isCurrent
                                ? FontWeight.w800
                                : FontWeight.w600,
                            height: 1.1,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // --- Level Courses Section ---

  Widget _buildLevelCoursesSection(
    BuildContext context,
    List<_DashboardCourseViewModel> courses, {
    required bool isLoading,
    String activeFilter = 'ALL',
    VoidCallback? onClearFilter,
  }) {
    final isFiltered = activeFilter != 'ALL';
    final sectionTitle = activeFilter == 'UNLOCKED'
        ? 'Unlocked Courses'
        : (activeFilter == 'LOCKED' ? 'Locked Courses' : 'Level Courses');
    final sectionSubtitle = isFiltered
        ? 'Showing ${courses.length} matching course${courses.length == 1 ? '' : 's'}'
        : 'Available courses by membership level';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    sectionTitle,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    sectionSubtitle,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            if (isFiltered && onClearFilter != null)
              TextButton.icon(
                onPressed: onClearFilter,
                icon: const Icon(Icons.close_rounded, size: 16),
                label: const Text('Clear'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                ),
              )
            else
              InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const CoursesScreen()),
                  );
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Text(
                  'View All (${courses.length})',
                  style: const TextStyle(
                    color: AppColors.terracottaDark,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (isLoading && courses.isEmpty)
          Container(
            height: 230,
            decoration: _elevatedCardDecoration(radius: 22),
            child: const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          )
        else if (courses.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: _elevatedCardDecoration(radius: 22),
            child: const Text(
              'No level courses available right now.',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
          )
        else
          SizedBox(
            height: 240,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: courses.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final item = courses[index];
                return _CreativePressCard(
                  borderRadius: BorderRadius.circular(22),
                  onTap: () => _openCourseOrPurchase(context, item),
                  child: Container(
                    width: 268,
                    decoration: _elevatedCardDecoration(radius: 22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(22),
                          ),
                          child: SizedBox(
                            height: 126,
                            width: double.infinity,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                if (item.imageUrl.isNotEmpty)
                                  Image.network(
                                    item.imageUrl,
                                    fit: BoxFit.cover,
                                    loadingBuilder:
                                        (_, child, loadingProgress) {
                                      if (loadingProgress == null) return child;
                                      return _buildStackedFallbackImage(
                                        isUnlocked: item.isUnlocked,
                                        isLoading: true,
                                      );
                                    },
                                    errorBuilder: (_, __, ___) =>
                                        _buildStackedFallbackImage(
                                      isUnlocked: item.isUnlocked,
                                      isLoading: false,
                                    ),
                                  )
                                else
                                  _buildStackedFallbackImage(
                                    isUnlocked: item.isUnlocked,
                                    isLoading: false,
                                  ),
                                Positioned(
                                  top: 10,
                                  left: 10,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 9,
                                          vertical: 4.5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.textDark
                                              .withValues(alpha: 0.84),
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                        child: Text(
                                          item.levelCode,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4.5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: item.statusBg,
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                        child: Text(
                                          item.statusText,
                                          style: TextStyle(
                                            color: item.statusFg,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Positioned(
                                  right: 10,
                                  bottom: 10,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.textDark
                                          .withValues(alpha: 0.72),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      item.lessonsBadge,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  item.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.25,
                                  ),
                                ),
                                SizedBox(
                                  width: double.infinity,
                                  height: 38,
                                  child: ElevatedButton(
                                    onPressed: () =>
                                        _openCourseOrPurchase(context, item),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: item.isUnlocked
                                          ? AppColors.terracottaDark
                                          : AppColors.primary,
                                      foregroundColor: Colors.white,
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          item.ctaLabel,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Icon(
                                          item.isUnlocked
                                              ? Icons.arrow_forward_rounded
                                              : Icons.lock_open_rounded,
                                          size: 15,
                                        ),
                                      ],
                                    ),
                                  ),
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
            ),
          ),
      ],
    );
  }

  Widget _buildStackedFallbackImage({
    required bool isUnlocked,
    required bool isLoading,
  }) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.espressoMedium,
            AppColors.espressoDark,
          ],
        ),
      ),
      alignment: Alignment.center,
      child: isLoading
          ? const CircularProgressIndicator(color: Colors.white)
          : Icon(
              isUnlocked ? Icons.palette_rounded : Icons.lock_rounded,
              size: 42,
              color: Colors.white.withValues(alpha: 0.75),
            ),
    );
  }

  Widget _buildSkillMasteryCard(BuildContext context, dynamic skills) {
    final int skillVal = skills?.skillMastery ?? 85;
    final int creativityVal = skills?.creativeExcellence ?? 78;
    final int identityVal = skills?.consistency ?? 60;
    final int businessVal = skills?.businessProgress ?? 54;
    final int impactVal = skills?.communityLeadership ?? 65;
    final int growthVal = skills?.implementationGrowth ?? 90;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '6 Dimension Mastery',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.4,
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    'Your evolution beyond basic crafting',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            _CreativePressCard(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _showAuditDetailModal(context, {
                'Skill': {
                  'val': skillVal,
                  'sub': 'Professional Quality',
                  'desc':
                      'Mastery over resin pouring ratios, bubble dissipation, flame torching, level curing, and crystal clear glossy finishes.'
                },
                'Creativity': {
                  'val': creativityVal,
                  'sub': 'Artistic Expression',
                  'desc':
                      'Originality in color palette selection, cell lacing techniques, layered mica pigments, and custom bespoke aesthetics.'
                },
                'Identity': {
                  'val': identityVal,
                  'sub': 'Recognized Brand',
                  'desc':
                      'Signature artistic voice, recognizable studio brand presence, distinct packaging, and social proof credibility.'
                },
                'Business': {
                  'val': businessVal,
                  'sub': 'Commercial Income',
                  'desc':
                      'Client invoicing, cost-of-goods calculations, custom commission quotes, wholesale pricing, and monthly recurring revenue.'
                },
                'Impact': {
                  'val': impactVal,
                  'sub': 'Customer Value',
                  'desc':
                      'Client satisfaction, customer word-of-mouth referrals, custom gifting emotional resonance, and lasting heirloom quality.'
                },
                'Growth': {
                  'val': growthVal,
                  'sub': 'Confidence & Pride',
                  'desc':
                      'Personal artistic self-assurance, speed of completing complex artworks, community mentorship, and taking on higher-ticket commissions.'
                },
              }),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.accentRoseGold.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Audit Detail',
                      style: TextStyle(
                        color: AppColors.terracottaDark,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(width: 2),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.terracottaDark,
                      size: 17,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _buildDimensionCard(
                icon: Icons.construction_rounded,
                iconColor: AppColors.brandBrown,
                title: 'Skill',
                value: skillVal,
                subtitle: 'Professional Quality',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildDimensionCard(
                icon: Icons.palette_rounded,
                iconColor: AppColors.amber,
                title: 'Creativity',
                value: creativityVal,
                subtitle: 'Artistic Expression',
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildDimensionCard(
                icon: Icons.fingerprint_rounded,
                iconColor: AppColors.cocoaDark,
                title: 'Identity',
                value: identityVal,
                subtitle: 'Recognized Brand',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildDimensionCard(
                icon: Icons.storefront_rounded,
                iconColor: AppColors.sageTealMedium,
                title: 'Business',
                value: businessVal,
                subtitle: 'Commercial Income',
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildDimensionCard(
                icon: Icons.favorite_border_rounded,
                iconColor: AppColors.terracottaDark,
                title: 'Impact',
                value: impactVal,
                subtitle: 'Customer Value',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildDimensionCard(
                icon: Icons.psychology_rounded,
                iconColor: AppColors.amberDark,
                title: 'Growth',
                value: growthVal,
                subtitle: 'Confidence & Pride',
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDimensionCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required int value,
    required String subtitle,
  }) {
    final clampedFraction = (value / 100.0).clamp(0.0, 1.0);

    return _CreativePressCard(
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: _elevatedCardDecoration(
          radius: 20,
          border: AppColors.borderLight,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppColors.surfaceIvory,
                        AppColors.accentRoseGold.withValues(alpha: 0.7),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.border.withValues(alpha: 0.65),
                    ),
                  ),
                  child: Icon(icon, color: iconColor, size: 22),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              title,
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.2,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          TweenAnimationBuilder<int>(
                            tween: IntTween(begin: 0, end: value),
                            duration: const Duration(milliseconds: 600),
                            curve: Curves.easeOutCubic,
                            builder: (context, animatedVal, _) {
                              return Text(
                                '$animatedVal%',
                                style: const TextStyle(
                                  color: AppColors.terracottaDark,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w900,
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: clampedFraction),
              duration: const Duration(milliseconds: 650),
              curve: Curves.easeOutCubic,
              builder: (context, animatedFrac, _) {
                return ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: animatedFrac,
                    minHeight: 4,
                    backgroundColor: AppColors.surfaceMuted,
                    valueColor: AlwaysStoppedAnimation<Color>(iconColor),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showAuditDetailModal(
    BuildContext context,
    Map<String, Map<String, dynamic>> auditData,
  ) {
    final restoreBottomBar = MainNavigationScreen.hideBottomBar(context);
    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => SafeArea(
        top: false,
        child: Center(
          heightFactor: 1.0,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: Responsive.maxSheetWidth,
              maxHeight: MediaQuery.sizeOf(ctx).height * 0.86,
            ),
            child: Container(
              padding: EdgeInsets.fromLTRB(
                Responsive.horizontalPadding(ctx) + 4,
                16,
                Responsive.horizontalPadding(ctx) + 4,
                20,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Text(
                          '6-Dimension Audit Breakdown',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.4,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(
                          Icons.close_rounded,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                  const Text(
                    'Your comprehensive evaluation beyond basic crafting across core artist-entrepreneur pillars.',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                  ),
                  const SizedBox(height: 16),
                  Flexible(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: auditData.entries.map((entry) {
                          final name = entry.key;
                          final val = entry.value['val'] as int;
                          final sub = entry.value['sub'] as String;
                          final desc = entry.value['desc'] as String;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.cream,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color:
                                      AppColors.border.withValues(alpha: 0.6),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '$name ($sub)',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: AppColors.textPrimary,
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '$val%',
                                        style: const TextStyle(
                                          color: AppColors.terracottaDark,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    desc,
                                    style: const TextStyle(
                                      color: AppColors.textMuted,
                                      fontSize: 11.5,
                                      height: 1.3,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ).whenComplete(() => restoreBottomBar?.call());
  }

  Widget _buildMilestonesCard(List<dynamic> milestones) {
    return _CreativePressCard(
      borderRadius: BorderRadius.circular(26),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: _elevatedCardDecoration(radius: 26),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.flag_rounded, color: AppColors.roseGold, size: 20),
                SizedBox(width: 8),
                Text(
                  'Business Roadmap Milestones',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.3,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ...milestones.map((m) {
              final name =
                  (m is Map ? m['name'] : m.name)?.toString() ?? 'Milestone';
              final isCompleted =
                  (m is Map ? m['completed'] == true : m.completed == true);
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      child: Icon(
                        key: ValueKey<bool>(isCompleted),
                        isCompleted
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        color: isCompleted
                            ? AppColors.sageTeal
                            : AppColors.textMuted.withValues(alpha: 0.6),
                        size: 19,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        name,
                        style: TextStyle(
                          color: isCompleted
                              ? AppColors.textPrimary.withValues(alpha: 0.6)
                              : AppColors.textPrimary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          decoration:
                              isCompleted ? TextDecoration.lineThrough : null,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildBadgesCard(List<dynamic> badges) {
    return _CreativePressCard(
      borderRadius: BorderRadius.circular(26),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: _elevatedCardDecoration(radius: 26),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(
                  Icons.emoji_events_rounded,
                  color: AppColors.roseGold,
                  size: 20,
                ),
                SizedBox(width: 8),
                Text(
                  'Earned Badges',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.3,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: badges.map((b) {
                final name =
                    (b is Map ? b['name'] : b.name)?.toString() ?? 'Badge';
                final icon =
                    (b is Map ? b['icon'] : b.icon)?.toString() ?? 'ðŸ†';
                return Tooltip(
                  message: name,
                  child: _CreativePressCard(
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      width: 52,
                      height: 52,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppColors.cream,
                            AppColors.accentRoseGold.withValues(alpha: 0.5),
                          ],
                        ),
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.border),
                        boxShadow: [
                          BoxShadow(
                            color:
                                AppColors.textPrimary.withValues(alpha: 0.03),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Text(
                        icon,
                        style: const TextStyle(fontSize: 22),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Color _dashboardRankMedalColor(int index) {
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

  Widget _buildStudentLeaderboardBlock(
    BuildContext context,
    List<dynamic> apiLeaderboard,
  ) {
    void openLeaderboard() {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const LeaderboardScreen()),
      );
    }

    final top = apiLeaderboard.whereType<Map>().take(5).toList();
    int readXp(Map row) {
      final rawXp = row['points'] ?? row['xp'] ?? row['xpPoints'] ?? 0;
      return rawXp is int ? rawXp : int.tryParse(rawXp.toString()) ?? 0;
    }

    int maxXp = 1;
    for (final r in top) {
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
              onTap: openLeaderboard,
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
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'View All',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(width: 3),
                    Icon(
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
          child: top.isEmpty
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
                            'TOP ${top.length} ARTISTS',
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
                                    color: AppColors.border
                                        .withValues(alpha: 0.35),
                                  ),
                                ),
                              ),
                            ),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                for (int i = 0; i < top.length; i++)
                                  Expanded(
                                    child: Builder(
                                      builder: (context) {
                                        final row = top[i];
                                        final xp = readXp(row);
                                        final ratio =
                                            (xp / maxXp).clamp(0.22, 1.0);
                                        final targetBarHeight = ratio * 90.0;
                                        final color = barColorForRank(i);
                                        final fullName = (row['name'] ??
                                                row['studentName'] ??
                                                'Artist')
                                            .toString()
                                            .trim();
                                        final firstName = fullName.isNotEmpty
                                            ? fullName
                                                .split(RegExp(r'\s+'))
                                                .first
                                            : 'Artist';
                                        final initials = fullName.isNotEmpty
                                            ? fullName
                                                .split(RegExp(r'\s+'))
                                                .take(2)
                                                .map((p) => p[0].toUpperCase())
                                                .join()
                                            : 'A';

                                        return GestureDetector(
                                          onTap: openLeaderboard,
                                          behavior: HitTestBehavior.opaque,
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 4),
                                            child: Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.end,
                                              children: [
                                                Text(
                                                  '$xp',
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    color: i < 3
                                                        ? color
                                                        : AppColors
                                                            .textSecondary,
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                                ),
                                                const SizedBox(height: 4),
                                                CircleAvatar(
                                                  radius: 13,
                                                  backgroundColor: color
                                                      .withValues(alpha: 0.18),
                                                  child: Text(
                                                    initials,
                                                    style: TextStyle(
                                                      color: color,
                                                      fontSize: 10,
                                                      fontWeight:
                                                          FontWeight.w900,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(height: 6),
                                                TweenAnimationBuilder<double>(
                                                  tween: Tween<double>(
                                                    begin: 0.0,
                                                    end: targetBarHeight,
                                                  ),
                                                  duration: Duration(
                                                      milliseconds:
                                                          550 + (i * 90)),
                                                  curve: Curves.easeOutCubic,
                                                  builder: (context, h, _) {
                                                    return Container(
                                                      width: double.infinity,
                                                      height: h,
                                                      alignment: Alignment
                                                          .bottomCenter,
                                                      padding:
                                                          const EdgeInsets.only(
                                                              bottom: 4),
                                                      decoration: BoxDecoration(
                                                        gradient:
                                                            LinearGradient(
                                                          begin: Alignment
                                                              .topCenter,
                                                          end: Alignment
                                                              .bottomCenter,
                                                          colors: [
                                                            color,
                                                            color.withValues(
                                                                alpha: 0.72),
                                                          ],
                                                        ),
                                                        borderRadius:
                                                            const BorderRadius
                                                                .vertical(
                                                          top: Radius.circular(
                                                              10),
                                                          bottom:
                                                              Radius.circular(
                                                                  4),
                                                        ),
                                                      ),
                                                      child: h >= 20
                                                          ? Text(
                                                              '#${i + 1}',
                                                              style:
                                                                  const TextStyle(
                                                                color: Colors
                                                                    .white,
                                                                fontSize: 10,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w900,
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
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  textAlign: TextAlign.center,
                                                  style: const TextStyle(
                                                    color:
                                                        AppColors.textPrimary,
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
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildDashboardPodiumTile({
    required int rankIndex,
    required Map row,
    required bool isCenterChampion,
    required VoidCallback onTap,
  }) {
    final medalColor = _dashboardRankMedalColor(rankIndex);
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

    return _CreativePressCard(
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
              ? const LinearGradient(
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
                  if (isCenterChampion) ...[
                    const Icon(
                      Icons.military_tech_rounded,
                      size: 13,
                      color: AppColors.amber,
                    ),
                    const SizedBox(width: 2),
                    const Text(
                      '#1',
                      style: TextStyle(
                        color: AppColors.amber,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ] else
                    Text(
                      '#${rankIndex + 1}',
                      style: TextStyle(
                        color: medalColor,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(height: isCenterChampion ? 10 : 8),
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
    );
  }
}

// =============================================================================
// INTERACTIVE PRESS WIDGET
// =============================================================================

class _CreativePressCard extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final BorderRadius borderRadius;

  const _CreativePressCard({
    super.key,
    required this.child,
    this.onTap,
    required this.borderRadius,
  });

  @override
  State<_CreativePressCard> createState() => _CreativePressCardState();
}

class _CreativePressCardState extends State<_CreativePressCard> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTapDown: widget.onTap != null
          ? (_) => setState(() => _isPressed = true)
          : null,
      onTapUp: widget.onTap != null
          ? (_) {
              setState(() => _isPressed = false);
              widget.onTap?.call();
            }
          : null,
      onTapCancel: widget.onTap != null
          ? () => setState(() => _isPressed = false)
          : null,
      child: AnimatedScale(
        scale: _isPressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}
