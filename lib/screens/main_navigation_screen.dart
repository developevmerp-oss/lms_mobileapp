import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/level_helper.dart';
import '../core/utils/responsive.dart';
import '../providers/auth_provider.dart';
import '../providers/course_provider.dart';
import '../providers/stats_provider.dart';

import 'dashboard/dashboard_screen.dart';
import 'courses/courses_screen.dart';
import 'classes/classes_screen.dart';
import 'webinar/webinar_screen.dart';
import 'northstar/northstar_screen.dart';
import 'rewards/rewards_screen.dart';
import 'leaderboard/leaderboard_screen.dart';
import 'certificates/certificates_screen.dart';
import 'tasks/tasks_screen.dart';
import 'portfolio/portfolio_screen.dart';
import 'affiliate/affiliate_screen.dart';
import 'notifications/notifications_screen.dart';
import 'profile/profile_screen.dart';

import 'common/access_lock_dialog.dart';
import 'common/tier_purchase_dialog.dart';

class MainNavigationScreen extends StatefulWidget {
  final int initialIndex;

  const MainNavigationScreen({
    super.key,
    this.initialIndex = 0,
  });

  /// Temporarily hides the floating bottom navigation bar and returns a
  /// callback that restores it. Safe to call when not inside
  /// [MainNavigationScreen] (returns null).
  static VoidCallback? hideBottomBar(BuildContext context) {
    final state = context.findAncestorStateOfType<_MainNavigationScreenState>();
    return state?._pushBottomBarHide();
  }

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final GlobalKey<NavigatorState> _nestedNavKey = GlobalKey<NavigatorState>();
  late final ValueNotifier<int> _selectedIndexNotifier;
  late final _NestedRouteObserver _nestedObserver;
  late int _selectedIndex;
  bool _hasNestedRoute = false;
  bool _isBottomBarVisible = true;
  int _bottomBarHideCount = 0;
  double _lastScrollPixels = 0.0;
  Timer? _scrollStopTimer;

  // =====================================
  // SCREENS
  // =====================================

  static const List<Widget> _screens = [
    DashboardScreen(),
    CoursesScreen(),
    ClassesScreen(),
    ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();

    // Prevent invalid IndexedStack index.
    _selectedIndex = widget.initialIndex.clamp(0, 3).toInt();
    _selectedIndexNotifier = ValueNotifier<int>(_selectedIndex);
    _nestedObserver = _NestedRouteObserver(
      onChanged: (canPop) {
        if (!mounted || _hasNestedRoute == canPop) return;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _hasNestedRoute != canPop) {
            setState(() {
              _hasNestedRoute = canPop;
              _isBottomBarVisible = true;
            });
          }
        });
      },
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      context.read<StatsProvider>().fetchStudentDashboard();
      context.read<CourseProvider>().fetchCourses();
    });
  }

  @override
  void dispose() {
    _scrollStopTimer?.cancel();
    _selectedIndexNotifier.dispose();
    super.dispose();
  }

  // =====================================
  // BOTTOM NAVIGATION & SCROLL VISIBILITY
  // =====================================

  VoidCallback _pushBottomBarHide() {
    if (mounted) {
      setState(() => _bottomBarHideCount++);
    }
    var restored = false;
    return () {
      if (restored) return;
      restored = true;
      if (!mounted) return;
      setState(() {
        if (_bottomBarHideCount > 0) {
          _bottomBarHideCount--;
        }
      });
    };
  }

  void _scheduleShowOnScrollStop() {
    _scrollStopTimer?.cancel();
    _scrollStopTimer = Timer(const Duration(milliseconds: 220), () {
      if (mounted && !_isBottomBarVisible) {
        setState(() => _isBottomBarVisible = true);
      }
    });
  }

  void _onBottomNavTapped(int index) {
    if (index < 0 || index >= _screens.length) return;

    final auth = context.read<AuthProvider>();
    final stats = context.read<StatsProvider>().stats;
    final effectiveLevel = LevelHelper.resolveEffectiveLevel(
      stats: stats,
      userLevel: auth.user?.membershipLevel,
      userRank: auth.user?.rank,
    );
    final studentLevelCode = LevelHelper.getLevelCode(effectiveLevel);
    final points = stats?.points ?? auth.user?.points ?? 0;

    if (index == 2 && !LevelHelper.isEventsAccessible(effectiveLevel)) {
      _showAccessLock(
        featureName: 'Live Classes',
        requiredLevel: 'Silver Membership',
        requiredPoints: 500,
        currentLevel: studentLevelCode,
        currentPoints: points,
        description:
        'Live interactive coaching calls, weekly mentor Q&A, and attendance XP unlock with Silver Membership.',
        tier: 'L1',
      );
      return;
    }

    _scrollStopTimer?.cancel();
    if (!_isBottomBarVisible) {
      setState(() => _isBottomBarVisible = true);
    }

    if (_hasNestedRoute) {
      _nestedNavKey.currentState?.popUntil((route) => route.isFirst);
    }

    if (_selectedIndex == index) return;

    _selectedIndexNotifier.value = index;
    setState(() {
      _selectedIndex = index;
      _lastScrollPixels = 0.0;
    });
  }

  bool _handleScrollNotification(ScrollNotification notification) {
    if (notification.depth != 0) return false;

    if (notification is ScrollUpdateNotification) {
      final currentPixels = notification.metrics.pixels;
      final delta =
          notification.scrollDelta ?? (currentPixels - _lastScrollPixels);
      _lastScrollPixels = currentPixels;

      if (currentPixels <= 12.0) {
        _scrollStopTimer?.cancel();
        if (!_isBottomBarVisible && mounted) {
          setState(() => _isBottomBarVisible = true);
        }
      } else if (delta.abs() > 0.5 && currentPixels > 12.0) {
        if (_isBottomBarVisible && mounted) {
          setState(() => _isBottomBarVisible = false);
        }
        _scheduleShowOnScrollStop();
      }
    } else if (notification is ScrollEndNotification) {
      _scrollStopTimer?.cancel();
      _lastScrollPixels = notification.metrics.pixels;
      if (!_isBottomBarVisible && mounted) {
        setState(() => _isBottomBarVisible = true);
      }
    }

    return false;
  }

  // =====================================
  // SEARCH
  // =====================================

  void _showSearchMessage() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Search functionality is not available yet.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // =====================================
  // NOTIFICATIONS
  // =====================================

  int _getUnreadNotificationsCount(dynamic notifications) {
    if (notifications == null) return 0;

    try {
      return (notifications as Iterable).where((notification) {
        if (notification is Map) {
          return notification['isRead'] != true &&
              notification['read'] != true;
        }
        return false;
      }).length;
    } catch (_) {
      return 0;
    }
  }

  // =====================================
  // BUILD
  // =====================================

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final statsProvider = context.watch<StatsProvider>();

    final stats = statsProvider.stats;
    final user = auth.user;

    final effectiveLevel = LevelHelper.resolveEffectiveLevel(
      stats: stats,
      userLevel: user?.membershipLevel,
      userRank: user?.rank,
    );

    final studentLevelCode = LevelHelper.getLevelCode(effectiveLevel);

    final points = stats?.points ?? user?.points ?? 0;

    final unreadNotifsCount =
    _getUnreadNotificationsCount(stats?.notifications);

    final userName = user?.name ?? 'Art Student';
    final userEmail = user?.email ?? '';
    final avatarUrl = user?.avatarUrl ?? '';

    return PopScope(
      canPop: !_hasNestedRoute,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _hasNestedRoute) {
          _nestedNavKey.currentState?.maybePop();
        }
      },
      child: Scaffold(
        key: _scaffoldKey,
        backgroundColor: AppColors.bgNav,

        // =====================================
        // APP BAR
        // =====================================

        appBar: _hasNestedRoute
            ? null
            : AppBar(
        backgroundColor: AppColors.bgNav,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: 74,
        automaticallyImplyLeading: false,
        titleSpacing: 16,
        title: Row(
          children: [
            Image.asset(
              'assets/images/logo/logoicon.png',
              width: 36,
              height: 36,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) {
                return const Icon(
                  Icons.palette_rounded,
                  color: AppColors.brandBrown,
                  size: 32,
                );
              },
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      const Flexible(
                        child: Text(
                          'Ravishing Art',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppColors.brandBrown,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.4,
                          ),
                        ),
                      ),
                      if (_selectedIndex == 0) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.amberBg,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 1),
                  Text(
                    _getPageTitle(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          // SEARCH
          IconButton(
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(
              minWidth: 36,
              minHeight: 44,
            ),
            icon: const Icon(
              Icons.search_rounded,
              color: AppColors.textPrimary,
              size: 23,
            ),
            onPressed: _showSearchMessage,
          ),

          // NOTIFICATION BELL
          Stack(
            clipBehavior: Clip.none,
            children: [
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(
                  minWidth: 38,
                  minHeight: 44,
                ),
                icon: const Icon(
                  Icons.notifications_none_rounded,
                  color: AppColors.textPrimary,
                  size: 26,
                ),
                onPressed: () {
                  _openScreen(const NotificationsScreen());
                },
              ),

              // Show badge only when unread notifications exist.
              if (unreadNotifsCount > 0)
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppColors.terracottaDark,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),

          // DRAWER MENU
          Builder(
            builder: (ctx) => IconButton(
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(
                minWidth: 36,
                minHeight: 44,
              ),
              icon: const Icon(
                Icons.menu_rounded,
                color: AppColors.textPrimary,
                size: 25,
              ),
              onPressed: () {
                Scaffold.of(ctx).openEndDrawer();
              },
            ),
          ),

          const SizedBox(width: 10),
        ],
      ),

      // =====================================
      // END DRAWER
      // =====================================

      endDrawer: Drawer(
        backgroundColor: AppColors.bgNav,
        child: SafeArea(
          child: Column(
            children: [
              // USER HEADER
              Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: AppColors.borderWarm),
                  ),
                ),
                child: Row(
                  children: [
                    // USER AVATAR WITH ERROR HANDLING
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: AppColors.primary,
                      child: ClipOval(
                        child: SizedBox(
                          width: 48,
                          height: 48,
                          child: avatarUrl.isNotEmpty
                              ? Image.network(
                            avatarUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) {
                              return _buildAvatarFallback(userName);
                            },
                          )
                              : _buildAvatarFallback(userName),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            userName,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            userEmail,
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 11,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.accentGold,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              studentLevelCode == 'GENERAL'
                                  ? 'General Member'
                                  : '$studentLevelCode Tier',
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // DRAWER MENU ITEMS
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  children: [
                    // DASHBOARD
                    _buildDrawerItem(
                      icon: Icons.space_dashboard_rounded,
                      title: 'Home (Dashboard)',
                      isAccessible: true,
                      onTap: () {
                        _closeDrawer();
                        _onBottomNavTapped(0);
                      },
                    ),

                    // COURSES
                    _buildDrawerItem(
                      icon: Icons.menu_book_rounded,
                      title: 'Courses',
                      isAccessible: true,
                      onTap: () {
                        _closeDrawer();
                        _onBottomNavTapped(1);
                      },
                    ),

                    // CLASSES
                    _buildDrawerItem(
                      icon: Icons.video_camera_front_rounded,
                      title: 'Live Classes',
                      isAccessible:
                      LevelHelper.isEventsAccessible(effectiveLevel),
                      requiredLevel: 'Silver Membership',
                      onTap: () {
                        _closeDrawer();
                        if (!LevelHelper.isEventsAccessible(effectiveLevel)) {
                          _showAccessLock(
                            featureName: 'Live Classes',
                            requiredLevel: 'Silver Membership',
                            requiredPoints: 500,
                            currentLevel: studentLevelCode,
                            currentPoints: points,
                            description:
                            'Live interactive coaching calls, weekly mentor Q&A, and attendance XP unlock with Silver Membership.',
                            tier: 'L1',
                          );
                        } else {
                          _onBottomNavTapped(2);
                        }
                      },
                    ),

                    // DAILY TASKS
                    _buildDrawerItem(
                      icon: Icons.assignment_turned_in_rounded,
                      title: 'Daily Tasks & Missions',
                      isAccessible: LevelHelper.isL0Accessible(effectiveLevel),
                      requiredLevel: 'Fast Track',
                      onTap: () {
                        _closeDrawer();
                        if (!LevelHelper.isL0Accessible(effectiveLevel)) {
                          _showAccessLock(
                            featureName: 'Daily Tasks',
                            requiredLevel: 'Fast Track',
                            requiredPoints: 0,
                            currentLevel: studentLevelCode,
                            currentPoints: points,
                            description:
                            'Daily resin habits, practice checklists, and assignments to earn bonus XP unlock with Fast Track.',
                            tier: 'L0',
                          );
                        } else {
                          _openScreen(const TasksScreen());
                        }
                      },
                    ),

                    // WEBINAR (Unlocked for all students including General)
                    _buildDrawerItem(
                      icon: Icons.play_lesson_rounded,
                      title: 'Webinar Hub',
                      isAccessible: true,
                      onTap: () {
                        _closeDrawer();
                        _openScreen(const WebinarScreen());
                      },
                    ),

                    // NORTHSTAR
                    _buildDrawerItem(
                      icon: Icons.track_changes_rounded,
                      title: 'Northstar Revenue Tracker',
                      isAccessible:
                      LevelHelper.isNorthstarAccessible(
                        effectiveLevel,
                      ),
                      requiredLevel: 'Diamond Membership',
                      onTap: () {
                        _closeDrawer();

                        if (!LevelHelper.isNorthstarAccessible(
                          effectiveLevel,
                        )) {
                          _showAccessLock(
                            featureName: 'Northstar',
                            requiredLevel: 'Diamond Membership',
                            requiredPoints: 10000,
                            currentLevel: studentLevelCode,
                            currentPoints: points,
                            description:
                            'Northstar revenue tracking, sales goal projections, and 90-day business KPI scorecards unlock with Diamond Membership.',
                            tier: 'L3',
                          );
                        } else {
                          _openScreen(const NorthstarScreen());
                        }
                      },
                    ),

                    // REWARDS
                    _buildDrawerItem(
                      icon: Icons.card_giftcard_rounded,
                      title: 'Merch store (Rewards)',
                      isAccessible:
                      LevelHelper.isL0Accessible(effectiveLevel),
                      requiredLevel: 'Fast Track',
                      onTap: () {
                        _closeDrawer();

                        if (!LevelHelper.isL0Accessible(
                          effectiveLevel,
                        )) {
                          _showAccessLock(
                            featureName: 'Merch store',
                            requiredLevel: 'Fast Track',
                            requiredPoints: 0,
                            currentLevel: studentLevelCode,
                            currentPoints: points,
                            description:
                            'Exclusive resin art kits, pigments, molds, silicone tools, and official merchandise unlock with Fast Track.',
                            tier: 'L0',
                          );
                        } else {
                          _openScreen(const RewardsScreen());
                        }
                      },
                    ),

                    const Divider(
                      color: AppColors.borderWarm,
                      height: 16,
                    ),

                    // LEADERBOARD
                    _buildDrawerItem(
                      icon: Icons.leaderboard_rounded,
                      title: 'Global Leaderboard',
                      isAccessible: true,
                      onTap: () {
                        _openScreen(const LeaderboardScreen());
                      },
                    ),

                    // PORTFOLIO
                    _buildDrawerItem(
                      icon: Icons.collections_rounded,
                      title: 'My Artwork Portfolio',
                      isAccessible: true,
                      onTap: () {
                        _openScreen(const PortfolioScreen());
                      },
                    ),

                    // CERTIFICATES (Unlocks when student earns at least 1 certificate)
                    _buildDrawerItem(
                      icon: Icons.workspace_premium_rounded,
                      title: 'Certificates Vault',
                      isAccessible: statsProvider.hasEarnedCertificates,
                      requiredLevel: '1+ Earned',
                      onTap: () {
                        _closeDrawer();
                        if (!statsProvider.hasEarnedCertificates) {
                          _showAccessLock(
                            featureName: 'Certificates Vault',
                            requiredLevel: 'Complete a Course',
                            requiredPoints: points,
                            currentLevel: studentLevelCode,
                            currentPoints: points,
                            description:
                                'Complete a course and earn your first verified certificate to unlock the Certificates Vault.',
                            tier: LevelHelper.isGeneral(effectiveLevel)
                                ? 'L0'
                                : studentLevelCode,
                          );
                        } else {
                          _openScreen(const CertificatesScreen());
                        }
                      },
                    ),

                    // AFFILIATE
                    _buildDrawerItem(
                      icon: Icons.share_rounded,
                      title: 'Affiliate Partner Program',
                      isAccessible: true,
                      onTap: () {
                        _openScreen(const AffiliateScreen());
                      },
                    ),
                  ],
                ),
              ),

              // LOGOUT
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  border: Border(
                    top: BorderSide(color: AppColors.borderWarm),
                  ),
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      _closeDrawer();
                      await auth.logout();
                    },
                    icon: const Icon(
                      Icons.logout_rounded,
                      color: Colors.redAccent,
                      size: 18,
                    ),
                    label: const Text(
                      'Sign Out',
                      style: TextStyle(
                        color: Colors.redAccent,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(
                        color: Colors.redAccent.withValues(alpha: 0.3),
                      ),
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
      ),

      // =====================================
      // BODY + ALL-IN-ONE SCROLL-HIDDEN BOTTOM BAR
      // =====================================

      body: NotificationListener<ScrollNotification>(
        onNotification: _handleScrollNotification,
        child: Stack(
          children: [
            Positioned.fill(
              child: Navigator(
                key: _nestedNavKey,
                observers: [_nestedObserver],
                onGenerateRoute: (_) => MaterialPageRoute(
                  builder: (_) => ValueListenableBuilder<int>(
                    valueListenable: _selectedIndexNotifier,
                    builder: (_, activeIndex, __) => IndexedStack(
                      index: activeIndex,
                      children: _screens,
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _ScrollHiddenBottomBar(
                isVisible: _isBottomBarVisible && _bottomBarHideCount == 0,
                selectedIndex: _selectedIndex,
                borderColor: AppColors.borderWarm,
                textColor: AppColors.textPrimary,
                pillBgColor: AppColors.navPillBg,
                pillAccentColor: AppColors.navPillAccent,
                onTap: _onBottomNavTapped,
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }

  // =====================================
  // PAGE TITLE
  // =====================================

  String _getPageTitle() {
    switch (_selectedIndex) {
      case 0:
        return 'Home';
      case 1:
        return 'Courses';
      case 2:
        return 'Live Classes';
      case 3:
        return 'Profile';
      default:
        return 'Home';
    }
  }

  // =====================================
  // AVATAR FALLBACK
  // =====================================

  Widget _buildAvatarFallback(String name) {
    final initial =
    name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : 'S';

    return Container(
      color: AppColors.primary,
      alignment: Alignment.center,
      child: Text(
        initial,
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.bold,
          fontSize: 18,
        ),
      ),
    );
  }

  // =====================================
  // CLOSE DRAWER
  // =====================================

  void _closeDrawer() {
    if (_scaffoldKey.currentState?.isEndDrawerOpen == true) {
      _scaffoldKey.currentState?.closeEndDrawer();
    }
    if (_scaffoldKey.currentState?.isDrawerOpen == true) {
      _scaffoldKey.currentState?.closeDrawer();
    }
  }

  // =====================================
  // OPEN SCREEN
  // =====================================

  void _openScreen(Widget screen) {
    _closeDrawer();
    final nested = _nestedNavKey.currentState;
    if (nested != null) {
      nested.popUntil((route) => route.isFirst);
      nested.push(
        MaterialPageRoute(builder: (_) => screen),
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => screen,
      ),
    );
  }

  // =====================================
  // ACCESS LOCK DIALOG
  // =====================================

  void _showAccessLock({
    required String featureName,
    required String requiredLevel,
    required int requiredPoints,
    required String currentLevel,
    required int currentPoints,
    required String description,
    required String tier,
  }) {
    AccessLockDialog.show(
      context,
      featureName: featureName,
      requiredLevel: requiredLevel,
      requiredPoints: requiredPoints,
      currentLevel: currentLevel == 'GENERAL'
          ? 'General Member'
          : currentLevel,
      currentPoints: currentPoints,
      description: description,
      onUpgrade: () {
        TierPurchaseDialog.show(
          context,
          preselectedTier: tier,
        );
      },
    );
  }

  // =====================================
  // DRAWER ITEM
  // =====================================

  Widget _buildDrawerItem({
    required IconData icon,
    required String title,
    required bool isAccessible,
    String? requiredLevel,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(
        icon,
        color: isAccessible ? AppColors.textPrimary : AppColors.textMuted,
        size: 20,
      ),
      title: Text(
        title,
        style: TextStyle(
          color: isAccessible ? AppColors.textPrimary : AppColors.textMuted,
          fontSize: 13,
          fontWeight: isAccessible ? FontWeight.w600 : FontWeight.normal,
        ),
      ),
      trailing: !isAccessible
          ? Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 6,
          vertical: 2,
        ),
        decoration: BoxDecoration(
          color: AppColors.accentGold.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(6),
        ),
        child: const Icon(
          Icons.lock_rounded,
          color: AppColors.gold,
          size: 12,
        ),
      )
          : const Icon(
        Icons.chevron_right_rounded,
        color: AppColors.textMuted,
        size: 18,
      ),
      onTap: onTap,
    );
  }
}

class _ScrollHiddenBottomBar extends StatelessWidget {
  final bool isVisible;
  final int selectedIndex;
  final Color borderColor;
  final Color textColor;
  final Color pillBgColor;
  final Color pillAccentColor;
  final ValueChanged<int> onTap;

  const _ScrollHiddenBottomBar({
    required this.isVisible,
    required this.selectedIndex,
    required this.borderColor,
    required this.textColor,
    required this.pillBgColor,
    required this.pillAccentColor,
    required this.onTap,
  });

  static const List<_NavTabData> _tabs = [
    _NavTabData(
      inactiveIcon: Icons.home,
      activeIcon: Icons.home,
      label: 'Home',
    ),
    _NavTabData(
      inactiveIcon: Icons.menu_book_outlined,
      activeIcon: Icons.menu_book_rounded,
      label: 'Courses',
    ),
    _NavTabData(
      inactiveIcon: Icons.videocam_outlined,
      activeIcon: Icons.videocam_rounded,
      label: 'Classes',
    ),
    _NavTabData(
      inactiveIcon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
      label: 'Profile',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return IgnorePointer(
      ignoring: !isVisible,
      child: AnimatedSlide(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        offset: isVisible ? Offset.zero : const Offset(0, 1.45),
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeInOut,
          opacity: isVisible ? 1.0 : 0.0,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              Responsive.isSmallPhone(context) ? 10 : 14,
              6,
              Responsive.isSmallPhone(context) ? 10 : 14,
              10 + bottomInset,
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: AppColors.borderWarm,
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.textPrimary.withValues(alpha: 0.07),
                    blurRadius: 16,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Row(
                children: List.generate(_tabs.length, (index) {
                  final tab = _tabs[index];
                  final isSelected = selectedIndex == index;

                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onTap(index),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeOutCubic,
                          padding: const EdgeInsets.symmetric(
                            vertical: 7,
                            horizontal: 6,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected ? pillBgColor : Colors.transparent,
                            borderRadius: BorderRadius.circular(22),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              AnimatedScale(
                                scale: isSelected ? 1.12 : 1.0,
                                duration: const Duration(milliseconds: 240),
                                curve: Curves.easeOutBack,
                                child: Icon(
                                  isSelected
                                      ? tab.activeIcon
                                      : tab.inactiveIcon,
                                  color: isSelected
                                      ? pillAccentColor
                                      : AppColors.textMuted,
                                  size: 21,
                                ),
                              ),
                              const SizedBox(height: 3),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: AnimatedDefaultTextStyle(
                                  duration: const Duration(milliseconds: 220),
                                  curve: Curves.easeOut,
                                  style: TextStyle(
                                    color: isSelected
                                        ? pillAccentColor
                                        : AppColors.textMuted,
                                    fontSize: isSelected ? 11 : 10.5,
                                    fontWeight: isSelected
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                    letterSpacing: isSelected ? -0.2 : 0,
                                  ),
                                  child: Text(
                                    tab.label,
                                    maxLines: 1,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavTabData {
  final IconData inactiveIcon;
  final IconData activeIcon;
  final String label;

  const _NavTabData({
    required this.inactiveIcon,
    required this.activeIcon,
    required this.label,
  });
}

class _NestedRouteObserver extends NavigatorObserver {
  final ValueChanged<bool> onChanged;

  _NestedRouteObserver({required this.onChanged});

  void _notify() {
    onChanged(navigator?.canPop() ?? false);
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => _notify();

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => _notify();

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _notify();

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) =>
      _notify();
}