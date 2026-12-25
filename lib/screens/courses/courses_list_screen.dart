import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/level_helper.dart';
import '../../core/utils/responsive.dart';
import '../../models/course_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/course_provider.dart';
import '../../providers/stats_provider.dart';
import '../common/app_shimmer.dart';
import '../common/course_purchase_sheet.dart';
import '../common/tier_purchase_dialog.dart';
import 'course_detail_screen.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  String _selectedLevelFilter = 'ALL';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CourseProvider>().fetchCourses();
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

    final effectiveLevel = stats?.membershipLevel.isNotEmpty == true
        ? stats!.membershipLevel
        : (user?.membershipLevel ?? 'GENERAL');
    final studentLevel = LevelHelper.getLevelCode(effectiveLevel);
    final studentRank = LevelHelper.getLevelOrder(studentLevel);

    // Filter level chips so disabled levels are omitted unless unlocked by student
    final filterOptions = ['ALL', 'INDIVIDUAL', 'L0', 'L1', 'L2', 'L3'].where((f) {
      if (f == 'ALL' || f == 'INDIVIDUAL') return true;
      if (liveTiers.isNotEmpty) {
        final match = liveTiers.where((t) => t.code.toUpperCase() == f).firstOrNull;
        if (match != null && !match.isPublished) {
          final tierRank = LevelHelper.getLevelOrder(f);
          if (studentRank < tierRank) {
            return false;
          }
        }
      }
      return true;
    }).toList();

    // All visible courses (published or already unlocked)
    final visibleCourses = courseProvider.courses.where((c) {
      final isUnlocked = courseProvider.isCourseUnlocked(c, stats, user?.membershipLevel);
      return c.isPublished || isUnlocked;
    }).toList();

    // Filtered by selected level chip
    final filteredCourses = visibleCourses.where((c) {
      if (_selectedLevelFilter == 'ALL') return true;
      final lvl = (c.levelCode ?? '').toUpperCase();
      if (_selectedLevelFilter == 'INDIVIDUAL') {
        return lvl.isEmpty || lvl == 'NONE';
      }
      return lvl == _selectedLevelFilter;
    }).toList();

    // Featured banner courses (courses with flyers/images)
    final featuredCourses = visibleCourses
        .where((c) => (c.flyerImage != null && c.flyerImage!.isNotEmpty) || (c.image != null && c.image!.isNotEmpty))
        .take(5)
        .toList();

    return Scaffold(
      backgroundColor: Colors.white,
      body: RefreshIndicator(
        onRefresh: () => courseProvider.fetchCourses(),
        color: AppTheme.primaryOrange,
        child: courseProvider.isLoading
            ? const ShimmerListSkeleton(showHeaderChips: true)
            : Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Bar: Level & Track Filter Pills
            Container(
              width: double.infinity,
              color: Colors.white,
              padding: const EdgeInsets.only(top: 10, bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'Browse by level & track',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: filterOptions.map((f) {
                        final isSelected = _selectedLevelFilter == f;
                        final isIndividual = f == 'INDIVIDUAL';

                        int count;
                        String title;
                        IconData pillIcon;
                        Color accentColor;

                        if (f == 'ALL') {
                          count = visibleCourses.length;
                          title = 'All Tracks';
                          pillIcon = Icons.grid_view_rounded;
                          accentColor = AppColors.infoRoyal;
                        } else if (isIndividual) {
                          count = visibleCourses.where((c) {
                            final lvl = (c.levelCode ?? '').toUpperCase();
                            return lvl.isEmpty || lvl == 'NONE';
                          }).length;
                          title = 'Individual';
                          pillIcon = Icons.auto_awesome_rounded;
                          accentColor = Colors.purple;
                        } else {
                          count = visibleCourses.where((c) {
                            final lvl = (c.levelCode ?? '').toUpperCase();
                            return lvl == f;
                          }).length;
                          title = 'Level $f';
                          pillIcon = Icons.workspace_premium_rounded;
                          accentColor = AppTheme.primaryOrange;
                        }

                        return GestureDetector(
                          onTap: () => setState(() => _selectedLevelFilter = f),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            margin: const EdgeInsets.only(right: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: isSelected ? AppColors.textPrimary : Colors.white,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: isSelected ? AppColors.textPrimary : AppColors.borderWarm,
                                width: 1.2,
                              ),
                              boxShadow: [
                                if (!isSelected)
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.03),
                                    blurRadius: 5,
                                    offset: const Offset(0, 2),
                                  ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  pillIcon,
                                  size: 16,
                                  color: isSelected ? Colors.white : accentColor,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '$title ($count)',
                                  style: TextStyle(
                                    color: isSelected ? Colors.white : AppColors.textPrimary,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12.5,
                                  ),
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
            ),

            const Divider(height: 1, color: AppColors.border),

            // Main Scrollable Content
            Expanded(
              child: ListView(
                padding: EdgeInsets.only(
                  top: 12,
                  bottom: Responsive.bottomBarClearance(context),
                ),
                children: [
                  // 1. Top Horizontal Promo / Featured Banners
                  if (featuredCourses.isNotEmpty) ...[
                    SizedBox(
                      height: 150,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                        itemCount: featuredCourses.length,
                        itemBuilder: (ctx, index) {
                          final bannerCourse = featuredCourses[index];
                          final isUnlocked = courseProvider.isCourseUnlocked(
                            bannerCourse,
                            stats,
                            user?.membershipLevel,
                          );
                          return _buildPromoBannerCard(context, bannerCourse, isUnlocked, index);
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  // 2. Section Heading
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      _selectedLevelFilter == 'ALL'
                          ? 'New and popular'
                          : _selectedLevelFilter == 'INDIVIDUAL'
                          ? 'Standalone Masterclasses'
                          : 'Level $_selectedLevelFilter Courses',
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // 3. Soft Tinted Container with Compact Horizontal Course Cards
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.infoRoyalBg,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Text(
                                  _selectedLevelFilter == 'ALL'
                                      ? 'Most popular'
                                      : '$_selectedLevelFilter Track',
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Icon(Icons.arrow_forward_rounded, size: 18, color: AppColors.textPrimary),
                              ],
                            ),
                            Text(
                              '${filteredCourses.length} courses',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (filteredCourses.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 28),
                            child: Center(
                              child: Text(
                                'No courses found in this category.',
                                style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                              ),
                            ),
                          )
                        else
                          ...filteredCourses.map((course) {
                            final isUnlocked = courseProvider.isCourseUnlocked(
                              course,
                              stats,
                              user?.membershipLevel,
                            );
                            return _buildCourseraStyleCourseCard(context, course, isUnlocked);
                          }),
                      ],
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

  Widget _buildPromoBannerCard(BuildContext context, Course course, bool isUnlocked, int index) {
    final List<Color> bannerColors = [
      AppColors.infoRoyal,
      AppColors.purpleRoyal,
      AppColors.textPrimary,
    ];
    final bgColor = bannerColors[index % bannerColors.length];
    final imgUrl = (course.image != null && course.image!.isNotEmpty) ? course.image! : course.flyerImage!;

    return GestureDetector(
      onTap: () => _handleCourseAction(context, course, isUnlocked),
      child: Container(
        width: 280,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: bgColor.withOpacity(0.22),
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
                  opacity: 0.28,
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
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.amber,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      (course.levelCode == null || course.levelCode == 'NONE' || course.levelCode!.isEmpty)
                          ? 'FEATURED MASTERCLASS'
                          : 'LEVEL ${course.levelCode}',
                      style: const TextStyle(
                        color: Colors.black,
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
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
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

  Widget _buildCourseraStyleCourseCard(BuildContext context, Course course, bool isUnlocked) {
    final lvl = course.levelCode ?? 'NONE';
    final isStandalone = lvl == 'NONE' || lvl.isEmpty;

    bool isExpired = false;
    bool isUpcoming = false;
    if (isStandalone) {
      final now = DateTime.now();
      if (course.validityEndDate != null && course.validityEndDate!.isNotEmpty) {
        final end = DateTime.tryParse(course.validityEndDate!);
        if (end != null && now.isAfter(end)) isExpired = true;
      }
      if (course.validityStartDate != null && course.validityStartDate!.isNotEmpty) {
        final start = DateTime.tryParse(course.validityStartDate!);
        if (start != null && now.isBefore(start)) isUpcoming = true;
      }
    }

    final thumbUrl = (course.image != null && course.image!.isNotEmpty)
        ? course.image!
        : (course.flyerImage != null && course.flyerImage!.isNotEmpty ? course.flyerImage! : null);

    return GestureDetector(
      onTap: () => _handleCourseAction(context, course, isUnlocked, isExpired: isExpired, isUpcoming: isUpcoming),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isExpired ? Colors.red.withOpacity(0.35) : AppColors.border,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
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
                      errorBuilder: (_, __, ___) => _buildSquarePlaceholder(),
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
                          color: Colors.black.withOpacity(0.65),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: const Icon(Icons.fullscreen_rounded, color: Colors.white, size: 12),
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
                        isStandalone ? Icons.auto_awesome_rounded : Icons.verified_rounded,
                        size: 13,
                        color: isStandalone ? Colors.purple : AppColors.infoRoyal,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          isStandalone ? 'Ravishing Masterclass' : 'Level $lvl Track',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: isUnlocked
                              ? Colors.green.withOpacity(0.12)
                              : isExpired
                              ? Colors.red.withOpacity(0.12)
                              : isUpcoming
                              ? Colors.blue.withOpacity(0.12)
                              : Colors.amber.withOpacity(0.16),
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
                                  ? Colors.green.shade700
                                  : isExpired
                                  ? Colors.red.shade700
                                  : isUpcoming
                                  ? Colors.blue.shade700
                                  : Colors.amber.shade900,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              isUnlocked
                                  ? 'Unlocked'
                                  : isExpired
                                  ? 'Expired'
                                  : isUpcoming
                                  ? 'Upcoming'
                                  : (course.price != null && course.price!.isNotEmpty
                                  ? course.price!
                                  : 'Locked'),
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: isUnlocked
                                    ? Colors.green.shade700
                                    : isExpired
                                    ? Colors.red.shade700
                                    : isUpcoming
                                    ? Colors.blue.shade700
                                    : Colors.amber.shade900,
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
                      color: AppColors.textPrimary,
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
                            color: AppColors.textMuted,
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
                              ? AppColors.infoRoyal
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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enrollment for this course has closed.'),
          backgroundColor: AppColors.error,
        ),
      );
    } else if (isStandalone && isUpcoming) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enrollment for this course will open soon.'),
          backgroundColor: Colors.blueAccent,
        ),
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
      color: AppColors.border,
      child: const Center(
        child: Icon(Icons.palette_rounded, color: AppColors.textMuted, size: 30),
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
                    color: Colors.white,
                    child: const Text('Failed to load flyer', style: TextStyle(color: Colors.black87)),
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