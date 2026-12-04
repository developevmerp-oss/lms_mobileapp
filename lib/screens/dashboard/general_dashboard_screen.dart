import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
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
import '../common/course_purchase_sheet.dart';
import '../common/tier_purchase_dialog.dart';
import '../community/community_screen.dart';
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
  static const String _siteBaseUrl = 'https://ravishingarthub.com';

  late final PageController _heroController;
  Timer? _autoSlideTimer;
  int _currentSlide = 0;
  bool _isDraggingHero = false;
  int _latestSlideCount = 3;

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
      if (classProvider.classes.isEmpty &&
          classProvider.webinars.isEmpty &&
          !classProvider.isLoading) {
        classProvider.fetchClassesAndWebinars();
      }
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
    super.dispose();
  }

  String _resolveImageUrl(String? rawUrl) {
    final trimmed = rawUrl?.trim() ?? '';
    if (trimmed.isEmpty) return '';
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    if (trimmed.startsWith('/')) {
      return '$_siteBaseUrl$trimmed';
    }
    return '$_siteBaseUrl/$trimmed';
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

    void openUnlock([String tierCode = 'L0']) {
      TierPurchaseDialog.show(
        context,
        preselectedTier: tierCode,
        tiers: liveTiers,
      );
    }

    final publishedTiers = liveTiers.where((t) => t.isPublished).toList()
      ..sort((a, b) => a.order.compareTo(b.order));

    final l0Tier = publishedTiers
        .where((t) => LevelHelper.getLevelCode(t.code) == 'L0')
        .firstOrNull;
    final l0Price =
    (l0Tier != null && l0Tier.price.isNotEmpty) ? l0Tier.price : '₹499';

    final allCourses = courseProvider.courses;
    final standaloneCourses = allCourses.where((c) {
      final lvl = (c.levelCode ?? '').trim().toUpperCase();
      return lvl.isEmpty || lvl == 'NONE' || lvl == 'STANDALONE';
    }).toList();
    final individualCourses =
    standaloneCourses.isNotEmpty ? standaloneCourses : allCourses;

    final apiLeaderboard = statsProvider.leaderboardPreview
        .whereType()
        .take(3)
        .toList();

    final apiBadges = statsProvider.allBadges.isNotEmpty
        ? statsProvider.allBadges
        : (statsProvider.stats?.badges ?? const <dynamic>[]);

    final List<CommunityWin> feedItems = communityProvider.wins.isNotEmpty
        ? communityProvider.wins
        : (statsProvider.stats?.communityWins ?? const <dynamic>[])
            .whereType<Map>()
            .map((m) => CommunityWin.fromJson(Map<String, dynamic>.from(m)))
            .toList();

    final activeOffers = statsProvider.campaignOffers.whereType<Map>().where((o) {
      return o['isActive'] != false && o['active'] != false;
    }).toList();

    final upcomingClasses = (classProvider.upcomingClasses.isNotEmpty
            ? classProvider.upcomingClasses
            : classProvider.classes
                .where((c) => c.status.toLowerCase() != 'completed'))
        .take(2)
        .toList();
    final upcomingWebinars = classProvider.webinars
        .where((w) => w.status.toLowerCase() != 'completed')
        .take(2)
        .toList();

    final heroSlides = <({
      String badge,
      String title,
      String subtitle,
      String cta,
      IconData icon,
      VoidCallback onTap,
    })>[];

    for (final offer in activeOffers.take(2)) {
      final offerTitle = (offer['title'] ?? offer['name'] ?? 'Special Offer')
          .toString()
          .trim();
      final offerDesc =
          (offer['description'] ?? offer['subtitle'] ?? 'Limited time studio deal')
              .toString()
              .trim();
      final targetRaw =
          (offer['targetLevel'] ?? offer['levelCode'] ?? offer['level'] ?? 'L0')
              .toString()
              .trim();
      final targetCode = LevelHelper.getLevelCode(targetRaw);
      final targetTier = targetCode == 'GENERAL' ? 'L0' : targetCode;
      final discountVal = offer['discountValue'] ?? offer['discount'];
      final discountType = (offer['discountType'] ?? '').toString().toLowerCase();
      final badgeLabel = discountVal != null
          ? (discountType.contains('percent')
              ? 'OFFER · $discountVal% OFF'
              : 'OFFER · ₹$discountVal OFF')
          : 'LIMITED OFFER';

      heroSlides.add((
        badge: badgeLabel,
        title: offerTitle,
        subtitle: offerDesc,
        cta: 'Claim Offer',
        icon: Icons.local_offer_rounded,
        onTap: () => openUnlock(targetTier),
      ));
    }

    for (final cls in upcomingClasses) {
      heroSlides.add((
        badge: cls.status.toLowerCase() == 'live'
            ? 'LIVE CLASS NOW'
            : 'UPCOMING LIVE CLASS',
        title: cls.title,
        subtitle:
            '${_formatSchedule(cls.scheduledAt)} · ${cls.instructor ?? 'Vrajangna Patel'}',
        cta: 'View Live Classes',
        icon: Icons.videocam_rounded,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ClassesScreen()),
          );
        },
      ));
    }

    for (final web in upcomingWebinars) {
      heroSlides.add((
        badge: web.status.toLowerCase() == 'live'
            ? 'WEBINAR LIVE NOW'
            : 'UPCOMING WEBINAR',
        title: web.title,
        subtitle: '${_formatSchedule(web.scheduledAt)} · Live Webinar',
        cta: 'Explore Webinars',
        icon: Icons.live_tv_rounded,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const WebinarScreen()),
          );
        },
      ));
    }

    if (heroSlides.isEmpty) {
      heroSlides.addAll([
        (
          badge: 'Fast Track',
          title: 'Enroll & Purchase\nFast Track',
          subtitle: 'Start at $l0Price for courses & XP.',
          cta: 'Enroll & Purchase',
          icon: Icons.workspace_premium_rounded,
          onTap: () => openUnlock('L0'),
        ),
        (
          badge: 'Rankings',
          title: 'Earn XP &\nClimb Ranks',
          subtitle: 'Track progress with live cohorts.',
          cta: 'View Plans',
          icon: Icons.emoji_events_rounded,
          onTap: () => openUnlock('L0'),
        ),
        (
          badge: 'Resin Craft',
          title: 'Guided Resin\nLearning',
          subtitle: 'Structured modules & mentor feedback.',
          cta: 'Get Started',
          icon: Icons.palette_rounded,
          onTap: () => openUnlock('L0'),
        ),
      ]);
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
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: _PressBounceCard(
                              onTap: slide.onTap,
                              borderRadius: BorderRadius.circular(24),
                              child: Container(
                                clipBehavior: Clip.antiAlias,
                                decoration: BoxDecoration(
                                  gradient: AppColors.primaryGradient,
                                  borderRadius: BorderRadius.circular(24),
                                ),
                                child: Stack(
                                  children: [
                                    Positioned(
                                      top: -32,
                                      right: -28,
                                      child: ScaleTransition(
                                        scale: widget.pulseAnimation,
                                        child: Container(
                                          width: 128,
                                          height: 128,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: Colors.white
                                                .withValues(alpha: 0.08),
                                          ),
                                        ),
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.all(20),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                              mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                              children: [
                                                Column(
                                                  crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                                  children: [
                                                    Container(
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                        horizontal: 10,
                                                        vertical: 4,
                                                      ),
                                                      decoration: BoxDecoration(
                                                        color: Colors.white
                                                            .withValues(
                                                            alpha: 0.20),
                                                        borderRadius:
                                                        BorderRadius
                                                            .circular(999),
                                                      ),
                                                      child: Text(
                                                        slide.badge,
                                                        style: const TextStyle(
                                                          color: Colors.white,
                                                          fontSize: 10.5,
                                                          fontWeight:
                                                          FontWeight.w700,
                                                        ),
                                                      ),
                                                    ),
                                                    const SizedBox(height: 8),
                                                    Text(
                                                      slide.title,
                                                      maxLines: 2,
                                                      overflow:
                                                      TextOverflow.ellipsis,
                                                      style: const TextStyle(
                                                        fontFamily:
                                                        AppTheme.fontDisplay,
                                                        color: Colors.white,
                                                        fontSize: 20,
                                                        fontWeight:
                                                        FontWeight.w800,
                                                        height: 1.15,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 4),
                                                    Text(
                                                      slide.subtitle,
                                                      maxLines: 1,
                                                      overflow:
                                                      TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        color: Colors.white
                                                            .withValues(
                                                            alpha: 0.90),
                                                        fontSize: 11.5,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 14,
                                                    vertical: 8,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: Colors.white,
                                                    borderRadius:
                                                    BorderRadius.circular(
                                                        12),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize:
                                                    MainAxisSize.min,
                                                    children: [
                                                      Text(
                                                        slide.cta,
                                                        style: const TextStyle(
                                                          color:
                                                          AppColors.primary,
                                                          fontWeight:
                                                          FontWeight.w800,
                                                          fontSize: 12,
                                                        ),
                                                      ),
                                                      const SizedBox(width: 5),
                                                      const Icon(
                                                        Icons
                                                            .arrow_forward_rounded,
                                                        size: 14,
                                                        color:
                                                        AppColors.primary,
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 14),
                                          ScaleTransition(
                                            scale: widget.pulseAnimation,
                                            child: Container(
                                              width: 66,
                                              height: 66,
                                              decoration: BoxDecoration(
                                                color: Colors.white
                                                    .withValues(alpha: 0.16),
                                                borderRadius:
                                                BorderRadius.circular(18),
                                                border: Border.all(
                                                  color: Colors.white
                                                      .withValues(alpha: 0.28),
                                                ),
                                              ),
                                              child: Icon(
                                                slide.icon,
                                                color: Colors.white,
                                                size: 32,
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
                          duration: const Duration(milliseconds: 260),
                          curve: Curves.easeOutCubic,
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: active ? 22 : 6,
                          height: 5.5,
                          decoration: BoxDecoration(
                            color: active
                                ? AppColors.primary
                                : AppColors.divider,
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // 2. Community Feed Block (right after Hero Slider)
            _buildCommunityFeedSection(communityProvider, feedItems),
            const SizedBox(height: 20),

            // 3. Student Leaderboard
            _AnimatedSection(
              index: 2,
              child: Column(
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.emoji_events_rounded,
                        color: AppColors.amber,
                        size: 19,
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
                        onTap: () => openUnlock('L0'),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.accentPeach,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: AppColors.badgeBorder),
                          ),
                          child: const Text(
                            'Top Artists',
                            style: TextStyle(
                              color: AppColors.primary,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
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
                    child: apiLeaderboard.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.symmetric(vertical: 22),
                            child: Center(
                              child: Text(
                                'Pull to refresh.',
                                style: TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          )
                        : Padding(
                            padding: const EdgeInsets.fromLTRB(12, 16, 12, 14),
                            child: _buildAttractiveLeaderboardPodium(
                              apiLeaderboard,
                              () => openUnlock('L0'),
                            ),
                          ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // 3. Studio Badges
            _AnimatedSection(
              index: 3,
              child: Column(
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.workspace_premium_rounded,
                        color: AppColors.primary,
                        size: 19,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Studio Badges',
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
                          '${apiBadges.length}',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (apiBadges.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.cardSurface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.border),
                        boxShadow: AppColors.smallShadow,
                      ),
                      child: const Center(
                        child: Text(
                          'No badges yet.',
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
                      height: 76,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        physics: const BouncingScrollPhysics(),
                        itemCount: apiBadges.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 12),
                        itemBuilder: (context, index) {
                          final b = apiBadges[index];
                          final name = (b is Map
                              ? (b['name'] ?? b['title'])
                              : _safeBadgeProp(b, 'name'))
                              ?.toString() ??
                              'Badge';
                          final icon = (b is Map
                              ? b['icon']
                              : _safeBadgeProp(b, 'icon'))
                              ?.toString() ??
                              '🏆';
                          final unlocked = b is Map
                              ? (b['unlocked'] == true ||
                              b['earned'] == true ||
                              b['isUnlocked'] == true)
                              : true;

                          return _AnimatedHorizontalItem(
                            index: index,
                            child: Tooltip(
                              message: name,
                              child: _PressBounceCard(
                                onTap: () => openUnlock('L0'),
                                borderRadius: BorderRadius.circular(999),
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    Container(
                                      width: 60,
                                      height: 60,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                          colors: unlocked
                                              ? [
                                                  AppColors.accentPeach,
                                                  AppColors.cardSurface,
                                                ]
                                              : [
                                                  AppColors.cardSurface,
                                                  AppColors.cream,
                                                ],
                                        ),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: unlocked
                                              ? AppColors.emeraldBorder
                                              : AppColors.border,
                                          width: unlocked ? 1.5 : 1.1,
                                        ),
                                        boxShadow: AppColors.smallShadow,
                                      ),
                                      child: Text(
                                        icon.isNotEmpty ? icon : '🏆',
                                        style: const TextStyle(fontSize: 24),
                                      ),
                                    ),
                                    Positioned(
                                      right: -2,
                                      bottom: -2,
                                      child: Container(
                                        padding: const EdgeInsets.all(3),
                                        decoration: BoxDecoration(
                                          color: unlocked
                                              ? AppColors.successBg
                                              : AppColors.cardSurface,
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: unlocked
                                                ? AppColors.emeraldBorder
                                                : AppColors.border,
                                          ),
                                        ),
                                        child: Icon(
                                          unlocked
                                              ? Icons.check_circle_rounded
                                              : Icons.lock_outline_rounded,
                                          size: 12,
                                          color: unlocked
                                              ? AppColors.emerald
                                              : AppColors.textMuted,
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
                ],
              ),
            ),
            const SizedBox(height: 20),

            // 4. Courses (Membership Tiers first, Individual Courses last)
            _AnimatedSection(
              index: 4,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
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
                          'Pull to refresh.',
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
                      height: 310,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        itemCount: publishedTiers.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 14),
                        itemBuilder: (context, idx) {
                          final tier = publishedTiers[idx];
                          final tierCourses = allCourses.where((c) {
                            return LevelHelper.getLevelCode(c.levelCode) ==
                                LevelHelper.getLevelCode(tier.code);
                          }).toList();
                          final coverCourse = tierCourses.firstWhere(
                                (c) => _resolveImageUrl(c.displayImageUrl).isNotEmpty,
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
                              coverImageUrl:
                                  _resolveImageUrl(coverCourse.displayImageUrl),
                              moduleCount: tierCourses.length,
                              onUnlock: () => openUnlock(tier.code),
                            ),
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 20),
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
                          'Pull to refresh.',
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
                      height: 324,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        itemCount: individualCourses.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 14),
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
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCommunityFeedSection(
    CommunityProvider communityProvider,
    List<CommunityWin> feedItems,
  ) {
    final visibleItems = feedItems.take(1).toList();

    void openCommunityFeed() {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const CommunityScreen()),
      );
    }

    return _AnimatedSection(
      index: 1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.dynamic_feed_rounded,
                color: AppColors.primary,
                size: 19,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Community Feed',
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
                onTap: openCommunityFeed,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.accentPeach,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AppColors.badgeBorder),
                  ),
                  child: const Text(
                    'View All >',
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
          const SizedBox(height: 10),
          if (communityProvider.isLoading && feedItems.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.cardSurface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
              ),
              child: const Center(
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
          else if (feedItems.isEmpty)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.cardSurface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
              ),
              child: const Center(
                child: Text(
                  'No community posts yet. Pull to refresh.',
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            )
          else
            AnimatedSize(
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
              child: Column(
                children: visibleItems.map((win) {
                  final initials = win.studentName.trim().isNotEmpty
                      ? win.studentName
                          .trim()
                          .split(RegExp(r'\s+'))
                          .take(2)
                          .map((p) => p[0].toUpperCase())
                          .join()
                      : 'A';
                  final imgUrl = _resolveImageUrl(win.imageUrl);

                  return _PressBounceCard(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const CommunityScreen(),
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(22),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            AppColors.cardSurface,
                            AppColors.accentPeach.withValues(alpha: 0.35),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: AppColors.roseGold.withValues(alpha: 0.55),
                          width: 1.2,
                        ),
                        boxShadow: AppColors.cardShadow,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 17,
                                backgroundColor: AppColors.accentPeach,
                                child: Text(
                                  initials,
                                  style: const TextStyle(
                                    color: AppColors.terracottaDark,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      win.studentName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: AppColors.textPrimary,
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    Text(
                                      win.timeAgo,
                                      style: const TextStyle(
                                        color: AppColors.textMuted,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (win.studentLevel != null &&
                                  win.studentLevel!.trim().isNotEmpty)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.accentPeach,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    LevelHelper.getLevelCode(win.studentLevel),
                                    style: const TextStyle(
                                      color: AppColors.primary,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            win.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (win.achievement.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              win.achievement,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                                height: 1.35,
                              ),
                            ),
                          ],
                          if (imgUrl.isNotEmpty &&
                              !imgUrl.contains('data:image')) ...[
                            const SizedBox(height: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.network(
                                imgUrl,
                                height: 132,
                                width: double.infinity,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) =>
                                    const SizedBox.shrink(),
                              ),
                            ),
                          ],
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Icon(
                                win.likedByMe
                                    ? Icons.favorite_rounded
                                    : Icons.favorite_border_rounded,
                                size: 16,
                                color: win.likedByMe
                                    ? AppColors.error
                                    : AppColors.textMuted,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${win.likes}',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 14),
                              const Icon(
                                Icons.chat_bubble_outline_rounded,
                                size: 15,
                                color: AppColors.textMuted,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${win.commentsCount}',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const Spacer(),
                              if (win.amount != null &&
                                  win.amount!.trim().isNotEmpty)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.emeraldBg,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: AppColors.emeraldBorder,
                                    ),
                                  ),
                                  child: Text(
                                    win.amount!.contains('₹')
                                        ? win.amount!
                                        : '₹${win.amount}',
                                    style: const TextStyle(
                                      color: AppColors.emerald,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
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
    final code = tier.code.toUpperCase();
    final validityText = (tier.validityDays != null && tier.validityDays! > 0)
        ? '${tier.validityDays} Days'
        : 'Lifetime';
    final hasEmi =
        tier.installmentsEnabled == true && (tier.totalInstallments ?? 0) > 1;
    final hasOriginalPrice = tier.originalPrice != null &&
        tier.originalPrice!.trim().isNotEmpty &&
        tier.originalPrice!.trim() != tier.price.trim();
    final displayPrice = tier.price.isNotEmpty ? tier.price : '₹499';

    return _PressBounceCard(
      onTap: onUnlock,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        width: 264,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppColors.cardSurface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.border, width: 1.25),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Cover Image with Gradient Scrim & Badges
            SizedBox(
              height: 98,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _buildCoverImage(
                    imageUrl: coverImageUrl,
                    fallbackLabel: tier.name,
                    compact: true,
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.10),
                          Colors.black.withValues(alpha: 0.45),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 10,
                    left: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _tierBadgeBg(code),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (tier.icon.trim().isNotEmpty) ...[
                            Text(
                              tier.icon,
                              style: const TextStyle(fontSize: 11),
                            ),
                            const SizedBox(width: 4),
                          ],
                          Text(
                            validityText.toUpperCase(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (hasEmi)
                    Positioned(
                      top: 10,
                      right: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${tier.totalInstallments}x EMI',
                          style: const TextStyle(
                            color: AppColors.terracottaDark,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Card Content
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tier.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: AppTheme.fontDisplay,
                        color: AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          displayPrice,
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.3,
                          ),
                        ),
                        if (hasOriginalPrice) ...[
                          const SizedBox(width: 6),
                          Text(
                            tier.originalPrice!,
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      tier.description.isNotEmpty
                          ? tier.description
                          : '$moduleCount guided modules included',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11.5,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.lightPeachBanner,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.badgeBorder),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.play_lesson_rounded,
                            size: 14,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              '$moduleCount Guided Modules',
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
                    const Spacer(),
                    Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryGradient,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ElevatedButton.icon(
                        onPressed: onUnlock,
                        icon: const Icon(Icons.lock_open_rounded, size: 15),
                        label: const Text(
                          'Enroll Now',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          minimumSize: const Size(double.infinity, 42),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          padding: const EdgeInsets.symmetric(
                            vertical: 10,
                            horizontal: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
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
  }

  Widget _buildIndividualCourseCard({
    required Course course,
    required VoidCallback onTap,
  }) {
    final price = (course.price != null && course.price!.trim().isNotEmpty)
        ? (course.price!.contains('₹') ? course.price! : '₹${course.price}')
        : '₹499';
    final validityText =
        (course.validityMonths != null && course.validityMonths! > 0)
            ? '${course.validityMonths! * 30} Days'
            : 'Lifetime';
    final resolvedUrl = _resolveImageUrl(course.displayImageUrl);

    return _PressBounceCard(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        width: 264,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppColors.cardSurface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.border, width: 1.25),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Cover Image with Gradient Scrim & Badges
            SizedBox(
              height: 108,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _buildCoverImage(
                    imageUrl: resolvedUrl,
                    fallbackLabel: course.title,
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.10),
                          Colors.black.withValues(alpha: 0.45),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 10,
                    left: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        validityText.toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'INDIVIDUAL',
                        style: TextStyle(
                          color: AppColors.terracottaDark,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Card Content
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      course.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: AppTheme.fontDisplay,
                        color: AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      price,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      course.description.isNotEmpty
                          ? course.description
                          : 'Live workshop & recording',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11.5,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.lightPeachBanner,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.badgeBorder),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.play_lesson_rounded,
                            size: 14,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              '${course.chapters.length} Guided Lessons',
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
                    const Spacer(),
                    Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryGradient,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ElevatedButton.icon(
                        onPressed: onTap,
                        icon: const Icon(Icons.lock_open_rounded, size: 15),
                        label: const Text(
                          'Enroll Now',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          minimumSize: const Size(double.infinity, 42),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          padding: const EdgeInsets.symmetric(
                            vertical: 10,
                            horizontal: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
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
    final top = apiLeaderboard.take(3).toList();
    if (top.length == 1) {
      return _buildPodiumTile(
        rankIndex: 0,
        row: top[0],
        isCenterChampion: true,
        onTap: onTap,
      );
    }

    // Order visually on podium: [2nd (index 1), 1st (index 0), 3rd (index 2)]
    final slots = <({int rankIndex, dynamic row, bool isChampion})>[
      (rankIndex: 1, row: top[1], isChampion: false),
      (rankIndex: 0, row: top[0], isChampion: true),
      if (top.length >= 3) (rankIndex: 2, row: top[2], isChampion: false),
    ];

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: slots.map((slot) {
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: _buildPodiumTile(
              rankIndex: slot.rankIndex,
              row: slot.row,
              isCenterChampion: slot.isChampion,
              onTap: onTap,
            ),
          ),
        );
      }).toList(),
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
    final xpInt =
        rawXp is int ? rawXp : int.tryParse(rawXp.toString()) ?? 0;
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