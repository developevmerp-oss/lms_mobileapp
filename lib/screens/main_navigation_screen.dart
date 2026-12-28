import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import 'common/app_snackbar.dart';
import 'common/tier_purchase_dialog.dart';

class MainNavigationScreen extends StatefulWidget {
  final int initialIndex;

  const MainNavigationScreen({
    super.key,
    this.initialIndex = 0,
  });

  /// Temporarily hides the bottom navigation bar and returns a
  /// callback that restores it. Safe to call when not inside
  /// [MainNavigationScreen] (returns null).
  static VoidCallback? hideBottomBar(BuildContext context) {
    final state = context.findAncestorStateOfType<_MainNavigationScreenState>();
    return state?._pushBottomBarHide();
  }

  /// Switches the active bottom navigation tab when inside [MainNavigationScreen].
  static bool switchTab(BuildContext context, int index) {
    final state = context.findAncestorStateOfType<_MainNavigationScreenState>();
    if (state == null) return false;
    state._onBottomNavTapped(index);
    return true;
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
  bool _isDrawerOpen = false;
  bool _isBottomBarVisible = true;
  int _bottomBarHideCount = 0;
  double _lastScrollPixels = 0.0;
  Timer? _scrollStopTimer;
  DateTime? _lastBackPressedAt;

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

    _scrollStopTimer?.cancel();
    FocusManager.instance.primaryFocus?.unfocus();
    if (!_isBottomBarVisible || _bottomBarHideCount != 0) {
      setState(() {
        _isBottomBarVisible = true;
        _bottomBarHideCount = 0;
      });
    }

    if (_hasNestedRoute) {
      _nestedNavKey.currentState?.popUntil((route) => route.isFirst);
    }

    if (_selectedIndex != index) {
      _selectedIndexNotifier.value = index;
      setState(() {
        _selectedIndex = index;
        _lastScrollPixels = 0.0;
      });
    }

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
    }
  }

  bool _handleScrollNotification(ScrollNotification notification) {
    return false;
  }

  // =====================================
  // NOTIFICATIONS
  // =====================================

  int _getUnreadNotificationsCount(dynamic notifications) {
    if (notifications == null) return 0;

    try {
      return (notifications as Iterable).where((notification) {
        if (notification is Map) {
          return notification['isRead'] != true && notification['read'] != true;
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
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_isDrawerOpen) {
          _closeDrawer();
          return;
        }
        final nestedNav = _nestedNavKey.currentState;
        if (nestedNav != null && nestedNav.canPop()) {
          FocusManager.instance.primaryFocus?.unfocus();
          nestedNav.maybePop();
          return;
        }
        if (_selectedIndex != 0) {
          _onBottomNavTapped(0);
          return;
        }
        final now = DateTime.now();
        if (_lastBackPressedAt != null &&
            now.difference(_lastBackPressedAt!) < const Duration(seconds: 2)) {
          SystemNavigator.pop();
          return;
        }
        _lastBackPressedAt = now;
        AppSnackBar.show(
          context,
          message: 'Press back again to exit',
          type: AppSnackBarType.info,
          duration: const Duration(seconds: 2),
        );
      },
      child: Scaffold(
        key: _scaffoldKey,
        backgroundColor: AppColors.bgNav,
        drawerEnableOpenDragGesture: !_hasNestedRoute,
        onDrawerChanged: (isOpened) {
          if (_isDrawerOpen != isOpened && mounted) {
            setState(() => _isDrawerOpen = isOpened);
          }
        },

        // =====================================
        // CENTERED BRAND APP BAR (IMAGE STYLE)
        // =====================================

        appBar: _hasNestedRoute
            ? null
            : AppBar(
                backgroundColor: Colors.white,
                surfaceTintColor: Colors.transparent,
                elevation: 0,
                scrolledUnderElevation: 0,
                toolbarHeight: Responsive.value(
                  context,
                  small: 62.0,
                  regular: 68.0,
                  large: 74.0,
                  tablet: 78.0,
                ),
                centerTitle: true,
                automaticallyImplyLeading: false,
                leadingWidth: Responsive.isSmallPhone(context) ? 48 : 56,
                leading: Padding(
                  padding: EdgeInsets.only(
                    left: Responsive.isSmallPhone(context) ? 6 : 10,
                  ),
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 44,
                      minHeight: 44,
                    ),
                    icon: Icon(
                      Icons.menu_rounded,
                      color: AppColors.textPrimary,
                      size: Responsive.isSmallPhone(context) ? 24 : 26,
                    ),
                    onPressed: () {
                      _scaffoldKey.currentState?.openDrawer();
                    },
                  ),
                ),
                title: Image.asset(
                  'assets/images/logo/ravishing_art_logo.png',
                  height: Responsive.value(
                    context,
                    small: 42.0,
                    regular: 48.0,
                    large: 52.0,
                    tablet: 56.0,
                  ),
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) {
                    return Text(
                      'Ravishing Art',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: Responsive.sp(context, 18),
                        fontWeight: FontWeight.w800,
                      ),
                    );
                  },
                ),
                actions: [
                  // NOTIFICATION BELL WITH BADGE
                  _HeaderBadgeIconButton(
                    icon: Icons.notifications_none_rounded,
                    iconSize: Responsive.isSmallPhone(context) ? 23 : 25,
                    badgeCount: unreadNotifsCount,
                    badgeColor: AppColors.brandBrown,
                    onTap: () {
                      _openScreen(const NotificationsScreen());
                    },
                  ),

                  SizedBox(width: Responsive.isSmallPhone(context) ? 6 : 10),
                ],
              ),

        // =====================================
        // LEFT FLOATING DRAWER (REFERENCE UI)
        // =====================================

        drawer: Drawer(
          width: (Responsive.width(context) *
                  Responsive.value(
                    context,
                    small: 0.80,
                    regular: 0.74,
                    large: 0.72,
                    tablet: 0.45,
                  ))
              .clamp(248.0, 340.0),
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 0, 12),
              child: Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.terracottaDark.withValues(alpha: 0.97),
                      AppColors.primary.withValues(alpha: 0.97),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.16),
                    width: 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Close button top-right
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 12, 12, 0),
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: InkWell(
                          onTap: _closeDrawer,
                          borderRadius: BorderRadius.circular(999),
                          child: const Padding(
                            padding: EdgeInsets.all(6),
                            child: Icon(
                              Icons.close_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                      ),
                    ),

                    // User Header: Avatar + "Hi Name" + Profile pill
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 18),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 24,
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.22),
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
                                  'Hi ${userName.trim().split(RegExp(r'\s+')).first}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                InkWell(
                                  onTap: () {
                                    _closeDrawer();
                                    _onBottomNavTapped(3);
                                  },
                                  borderRadius: BorderRadius.circular(999),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: Colors.white
                                            .withValues(alpha: 0.55),
                                        width: 0.9,
                                      ),
                                    ),
                                    child: const Text(
                                      'View Profile',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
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

                    // DRAWER MENU ITEMS
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        children: [
                          // DASHBOARD
                          _buildDrawerItem(
                            icon: Icons.space_dashboard_rounded,
                            title: 'Home',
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
                              if (!LevelHelper.isEventsAccessible(
                                effectiveLevel,
                              )) {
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
                            title: 'Daily Tasks',
                            isAccessible:
                                LevelHelper.isL0Accessible(effectiveLevel),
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

                          // WEBINAR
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
                            title: 'Northstar',
                            isAccessible: LevelHelper.isNorthstarAccessible(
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
                            title: 'Merch Store',
                            isAccessible:
                                LevelHelper.isL0Accessible(effectiveLevel),
                            requiredLevel: 'Fast Track',
                            onTap: () {
                              _closeDrawer();
                              if (!LevelHelper.isL0Accessible(effectiveLevel)) {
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

                          // LEADERBOARD
                          _buildDrawerItem(
                            icon: Icons.leaderboard_rounded,
                            title: 'Leaderboard',
                            isAccessible: true,
                            onTap: () {
                              _openScreen(const LeaderboardScreen());
                            },
                          ),

                          // PORTFOLIO
                          _buildDrawerItem(
                            icon: Icons.collections_rounded,
                            title: 'My Portfolio',
                            isAccessible: true,
                            onTap: () {
                              _openScreen(const PortfolioScreen());
                            },
                          ),

                          // CERTIFICATES
                          _buildDrawerItem(
                            icon: Icons.workspace_premium_rounded,
                            title: 'Certificates',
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
                            title: 'Affiliate Program',
                            isAccessible: true,
                            onTap: () {
                              _openScreen(const AffiliateScreen());
                            },
                          ),
                        ],
                      ),
                    ),

                    // BOTTOM LOGOUT
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 18),
                      child: InkWell(
                        onTap: () async {
                          _closeDrawer();
                          await auth.logout();
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.power_settings_new_rounded,
                                color: Colors.white,
                                size: 20,
                              ),
                              SizedBox(width: 14),
                              Text(
                                'Logout',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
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

        // =====================================
        // BODY + REFERENCE-STYLE BOTTOM BAR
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
              if (MediaQuery.viewInsetsOf(context).bottom == 0)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: _ScrollHiddenBottomBar(
                    isVisible: _isBottomBarVisible && _bottomBarHideCount == 0,
                    selectedIndex: _selectedIndex,
                    borderColor: AppColors.borderWarm,
                    textColor: AppColors.textPrimary,
                    activeCircleColor: AppColors.brandBrown,
                    inactiveIconColor: AppColors.textMuted,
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
  // AVATAR FALLBACK
  // =====================================

  Widget _buildAvatarFallback(String name) {
    final initial = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : 'S';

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
      currentLevel: currentLevel == 'GENERAL' ? 'General Member' : currentLevel,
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
    final color =
        isAccessible ? Colors.white : Colors.white.withValues(alpha: 0.60);
    return ListTile(
      dense: true,
      visualDensity: const VisualDensity(vertical: -1),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      leading: Icon(
        icon,
        color: color,
        size: 19,
      ),
      title: Text(
        title,
        style: TextStyle(
          color: color,
          fontSize: 13.5,
          fontWeight: isAccessible ? FontWeight.w500 : FontWeight.w400,
        ),
      ),
      trailing: !isAccessible
          ? Icon(
              Icons.lock_outline_rounded,
              color: Colors.white.withValues(alpha: 0.65),
              size: 15,
            )
          : null,
      onTap: onTap,
    );
  }
}

class _HeaderBadgeIconButton extends StatelessWidget {
  final IconData icon;
  final double iconSize;
  final int badgeCount;
  final Color badgeColor;
  final VoidCallback onTap;

  const _HeaderBadgeIconButton({
    required this.icon,
    required this.iconSize,
    required this.badgeCount,
    required this.badgeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final badgeText = badgeCount > 9 ? '9+' : '$badgeCount';

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: SizedBox(
        width: 40,
        height: 44,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Icon(
              icon,
              color: AppColors.textPrimary,
              size: iconSize,
            ),
            if (badgeCount > 0)
              Positioned(
                top: 4,
                right: 3,
                child: Container(
                  constraints: const BoxConstraints(
                    minWidth: 16,
                    minHeight: 16,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    color: badgeColor,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.bgNav,
                      width: 1.5,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    badgeText,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      height: 1.0,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ScrollHiddenBottomBar extends StatelessWidget {
  final bool isVisible;
  final int selectedIndex;
  final Color borderColor;
  final Color textColor;
  final Color activeCircleColor;
  final Color inactiveIconColor;
  final ValueChanged<int> onTap;

  const _ScrollHiddenBottomBar({
    required this.isVisible,
    required this.selectedIndex,
    required this.borderColor,
    required this.textColor,
    required this.activeCircleColor,
    required this.inactiveIconColor,
    required this.onTap,
  });

  static const List<_NavTabData> _tabs = [
    _NavTabData(
      inactiveIcon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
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
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final isSmall = Responsive.isSmallPhone(context);
    final outerHorizontalMargin = Responsive.value(
      context,
      small: 12.0,
      regular: 16.0,
      large: 20.0,
      tablet: 24.0,
    );
    final outerBottomMargin = bottomInset + (isSmall ? 8.0 : 12.0);
    final capsulePadding = isSmall ? 4.0 : 6.0;
    final tabVerticalPad = Responsive.value(
      context,
      small: 6.0,
      regular: 7.5,
      large: 8.5,
      tablet: 9.0,
    );
    final iconSize = Responsive.value(
      context,
      small: 20.0,
      regular: 22.0,
      large: 24.0,
      tablet: 25.0,
    );
    final labelFontSize = Responsive.value(
      context,
      small: 10.0,
      regular: 11.0,
      large: 11.5,
      tablet: 12.0,
    );

    return IgnorePointer(
      ignoring: !isVisible,
      child: AnimatedSlide(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        offset: isVisible ? Offset.zero : const Offset(0, 1.3),
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          opacity: isVisible ? 1.0 : 0.0,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              outerHorizontalMargin,
              0,
              outerHorizontalMargin,
              outerBottomMargin,
            ),
            child: Center(
              heightFactor: 1.0,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 540),
                child: Container(
                  padding: EdgeInsets.all(capsulePadding),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: borderColor.withValues(alpha: 0.75),
                      width: 1.0,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                      BoxShadow(
                        color: activeCircleColor.withValues(alpha: 0.06),
                        blurRadius: 10,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: List.generate(_tabs.length, (index) {
                      final tab = _tabs[index];
                      final isSelected = selectedIndex == index;

                      return Expanded(
                        child: Semantics(
                          selected: isSelected,
                          button: true,
                          label: tab.label,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => onTap(index),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOutCubic,
                              padding: EdgeInsets.symmetric(
                                horizontal: isSmall ? 4.0 : 8.0,
                                vertical: tabVerticalPad,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? activeCircleColor.withValues(alpha: 0.12)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(999),
                                border: isSelected
                                    ? Border.all(
                                        color: activeCircleColor.withValues(
                                          alpha: 0.32,
                                        ),
                                        width: 1.0,
                                      )
                                    : null,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Stack(
                                    clipBehavior: Clip.none,
                                    alignment: Alignment.center,
                                    children: [
                                      Icon(
                                        isSelected
                                            ? tab.activeIcon
                                            : tab.inactiveIcon,
                                        color: isSelected
                                            ? activeCircleColor
                                            : inactiveIconColor,
                                        size: iconSize,
                                      ),
                                      if (tab.badgeCount > 0)
                                        Positioned(
                                          top: -4,
                                          right: -8,
                                          child: Container(
                                            constraints: const BoxConstraints(
                                              minWidth: 15,
                                              minHeight: 15,
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: activeCircleColor,
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: Colors.white,
                                                width: 1.5,
                                              ),
                                            ),
                                            alignment: Alignment.center,
                                            child: Text(
                                              tab.badgeCount > 9
                                                  ? '9+'
                                                  : '${tab.badgeCount}',
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 8.5,
                                                fontWeight: FontWeight.w800,
                                                height: 1.0,
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  if (isSelected) ...[
                                    const SizedBox(height: 3),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        tab.label,
                                        maxLines: 1,
                                        style: TextStyle(
                                          color: activeCircleColor,
                                          fontSize: labelFontSize,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: -0.1,
                                        ),
                                      ),
                                    ),
                                  ],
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
        ),
      ),
    );
  }
}

class _NavTabData {
  final IconData inactiveIcon;
  final IconData activeIcon;
  final String label;
  final int badgeCount;

  const _NavTabData({
    required this.inactiveIcon,
    required this.activeIcon,
    required this.label,
    this.badgeCount = 0,
  });
}

class _NestedRouteObserver extends NavigatorObserver {
  final ValueChanged<bool> onChanged;

  _NestedRouteObserver({required this.onChanged});

  void _notify() {
    onChanged(navigator?.canPop() ?? false);
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _notify();

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => _notify();

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _notify();

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) =>
      _notify();
}
