import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/responsive.dart';
import '../../core/utils/level_helper.dart';
import '../../models/live_class_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/class_provider.dart';
import '../../providers/stats_provider.dart';
import '../common/app_shimmer.dart';
import '../common/tier_purchase_dialog.dart';

class ClassesScreen extends StatefulWidget {
  const ClassesScreen({super.key});

  @override
  State<ClassesScreen> createState() => _ClassesScreenState();
}

class _ClassesScreenState extends State<ClassesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String? _joiningClassId;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ClassProvider>().fetchClasses();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _launchExternalLink(
      String? rawUrl, {
        String emptyMessage = 'Link is not available yet.',
      }) async {
    final cleaned = rawUrl?.trim() ?? '';
    if (cleaned.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          content: Text(
            emptyMessage,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          backgroundColor: AppColors.white,
        ),
      );
      return;
    }

    final uri = Uri.tryParse(cleaned);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          content: const Text(
            'Could not open the meeting or recording link.',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _handleJoinClass(BuildContext context, LiveClass liveClass) async {
    if (_joiningClassId != null) return;
    setState(() => _joiningClassId = liveClass.id);

    try {
      final classProvider = context.read<ClassProvider>();
      final statsProvider = context.read<StatsProvider>();

      final meetingUrl = await classProvider.joinClass(
        liveClass.id,
        fallbackUrl: liveClass.meetingUrl,
      );
      await statsProvider.fetchStudentDashboard(silent: true);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            content: Text(
              liveClass.isAttended
                  ? 'Re-joining live meeting...'
                  : 'Attendance recorded! +50 XP awarded to your profile.',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            backgroundColor: AppColors.emeraldDeep,
          ),
        );
      }

      final urlToOpen =
      (meetingUrl != null && meetingUrl.trim().isNotEmpty)
          ? meetingUrl.trim()
          : (liveClass.meetingUrl?.trim() ?? '');

      await _launchExternalLink(
        urlToOpen,
        emptyMessage: 'Meeting link will be shared shortly before class.',
      );
    } finally {
      if (mounted) {
        setState(() => _joiningClassId = null);
      }
    }
  }

  bool _isSessionLiveNow(LiveClass item) {
    if (item.status.toLowerCase() == 'live') return true;
    final start = DateTime.tryParse(item.scheduledAt)?.toLocal();
    if (start == null) return false;
    final minutes = item.durationMinutes > 0 ? item.durationMinutes : 60;
    final end = start.add(Duration(minutes: minutes));
    final now = DateTime.now();
    return now.isAfter(start) && now.isBefore(end);
  }

  String _formatDateLabel(String rawDate) {
    final parsed = DateTime.tryParse(rawDate)?.toLocal();
    if (parsed != null) {
      return DateFormat('d MMM yyyy • h:mm a').format(parsed);
    }
    final datePart = rawDate.contains('T') ? rawDate.split('T')[0] : rawDate;
    return datePart;
  }

  String _formatLevelBadge(String? rawLevel) {
    final level = rawLevel?.trim() ?? '';
    if (level.isEmpty || level.toLowerCase() == 'all') {
      return 'ALL LEVELS';
    }
    return level.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final stats = context.watch<StatsProvider>().stats;
    final classProvider = context.watch<ClassProvider>();

    final user = auth.user;
    final effectiveLevel = LevelHelper.resolveEffectiveLevel(
      stats: stats,
      userLevel: user?.membershipLevel,
      userRank: user?.rank,
    );
    final isAccessible = LevelHelper.isEventsAccessible(effectiveLevel);

    if (!isAccessible) {
      return Container(
        color: AppColors.creamSoft,
        width: double.infinity,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 420),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: AppColors.amberVibrant.withOpacity(0.22),
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.brownDeep.withOpacity(0.08),
                    blurRadius: 32,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      vertical: 28,
                      horizontal: 24,
                    ),
                    decoration: const BoxDecoration(
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(28),
                      ),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppColors.charcoalWarm,
                          AppColors.charcoalUmber,
                        ],
                      ),
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 68,
                          height: 68,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                AppColors.amberVibrant.withOpacity(0.32),
                                AppColors.amberDeep.withOpacity(0.18),
                              ],
                            ),
                            border: Border.all(
                              color: AppColors.amberVibrant.withOpacity(0.65),
                              width: 1.5,
                            ),
                          ),
                          child: const Icon(
                            Icons.workspace_premium_rounded,
                            color: AppColors.amberGold,
                            size: 34,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.amberVibrant.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: AppColors.amberGold.withOpacity(0.4),
                            ),
                          ),
                          child: const Text(
                            'SILVER MEMBERSHIP (L1)',
                            style: TextStyle(
                              color: AppColors.amberGoldLight,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
                    child: Column(
                      children: [
                        const Text(
                          'Live Coaching Calls Locked',
                          style: TextStyle(
                            color: AppColors.richCharcoal,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.4,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Weekly live Q&A coaching calls with Vrajangna Patel and attendance XP unlock at Level 1 (Silver Membership).',
                          style: TextStyle(
                            color: AppColors.mutedInk,
                            fontSize: 13.5,
                            height: 1.55,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 20),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.softSand,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: AppColors.amberVibrant.withOpacity(0.18),
                            ),
                          ),
                          child: Column(
                            children: [
                              _buildPerkRow(
                                Icons.live_tv_rounded,
                                'Live Resin Q&A & Technique Reviews',
                              ),
                              const SizedBox(height: 8),
                              _buildPerkRow(
                                Icons.bolt_rounded,
                                'Earn +50 XP Every Live Attendance',
                              ),
                              const SizedBox(height: 8),
                              _buildPerkRow(
                                Icons.video_library_rounded,
                                'On-Demand Session Replays',
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton.icon(
                            onPressed: () => TierPurchaseDialog.show(
                              context,
                              preselectedTier: 'L1',
                            ),
                            icon: const Icon(Icons.flash_on_rounded, size: 20),
                            label: const Text('Enroll & Purchase (L1)'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.primaryOrange,
                              foregroundColor: Colors.black,
                              elevation: 2,
                              shadowColor:
                              AppColors.amberVibrant.withOpacity(0.35),
                              textStyle: const TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 14.5,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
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
          ),
        ),
      );
    }

    final upcoming = classProvider.upcomingClasses;
    final past = classProvider.pastClasses;

    return Scaffold(
      backgroundColor: AppColors.creamSoft,
      body: SafeArea(
        bottom: false,
        child: Column(
        children: [
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(
                bottom: BorderSide(
                  color: AppColors.amberVibrant.withOpacity(0.16),
                ),
              ),
            ),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Container(
              height: 44,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.softSand,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.amberVibrant.withOpacity(0.15),
                ),
              ),
              child: TabBar(
                controller: _tabController,
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: Colors.transparent,
                indicator: BoxDecoration(
                  color: AppColors.richCharcoal,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.12),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                labelColor: Colors.white,
                unselectedLabelColor: AppColors.mutedInk,
                labelStyle: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 12.5,
                ),
                unselectedLabelStyle: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 12.5,
                ),
                tabs: [
                  Tab(text: 'Upcoming (${upcoming.length})'),
                  Tab(text: 'Replays & Past (${past.length})'),
                ],
              ),
            ),
          ),
          if (classProvider.errorMessage != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.errorBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.error.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    color: AppColors.error,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      classProvider.errorMessage!,
                      style: const TextStyle(
                        color: AppColors.error,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () =>
                        context.read<ClassProvider>().fetchClasses(),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          Expanded(
            child: classProvider.isLoading && upcoming.isEmpty && past.isEmpty
                ? const ShimmerListSkeleton(showSquareThumb: false)
                : TabBarView(
              controller: _tabController,
              children: [
                _buildClassList(context, upcoming, isUpcoming: true),
                _buildClassList(context, past, isUpcoming: false),
              ],
            ),
          ),
        ],
      ),
      ),
    );
  }

  Widget _buildPerkRow(IconData icon, String label) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.amberDeep),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.richCharcoal,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildClassList(
      BuildContext context,
      List<LiveClass> classes, {
        required bool isUpcoming,
      }) {
    if (classes.isEmpty) {
      return RefreshIndicator(
        color: AppTheme.primaryOrange,
        onRefresh: () => context.read<ClassProvider>().fetchClasses(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(32.0),
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: AppColors.amberVibrant.withOpacity(0.18),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 62,
                    height: 62,
                    decoration: BoxDecoration(
                      color: AppColors.softSand,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: AppColors.amberVibrant.withOpacity(0.25),
                      ),
                    ),
                    child: Icon(
                      isUpcoming
                          ? Icons.event_available_rounded
                          : Icons.video_library_outlined,
                      color: AppColors.amberDeep,
                      size: 28,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    isUpcoming
                        ? 'No upcoming live masterclasses scheduled.'
                        : 'No past session replays available yet.',
                    style: const TextStyle(
                      color: AppColors.richCharcoal,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isUpcoming
                        ? 'New weekly resin coaching calls are announced soon.'
                        : 'Completed sessions will appear here for on-demand viewing.',
                    style: const TextStyle(
                      color: AppColors.mutedInk,
                      fontSize: 12,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: AppTheme.primaryOrange,
      onRefresh: () => context.read<ClassProvider>().fetchClasses(),
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: Responsive.pagePadding(context),
        itemCount: classes.length,
        itemBuilder: (ctx, idx) {
          final item = classes[idx];
          final isLive = isUpcoming && _isSessionLiveNow(item);
          final isFeatured = isUpcoming && idx == 0;

          if (isFeatured) {
            return _buildSpotlightHeroCard(context, item, isLive: isLive);
          }

          return _buildStandardClassCard(
            context,
            item,
            isUpcoming: isUpcoming,
            isLive: isLive,
          );
        },
      ),
    );
  }

  Widget _buildSpotlightHeroCard(
      BuildContext context,
      LiveClass item, {
        required bool isLive,
      }) {
    final isJoining = _joiningClassId == item.id;
    final mentorName =
    (item.instructor != null && item.instructor!.trim().isNotEmpty)
        ? item.instructor!.trim()
        : 'Vrajangna Patel';

    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.charcoalDeep,
            AppColors.charcoalBrown,
          ],
        ),
        border: Border.all(
          color: isLive
              ? AppColors.errorLight.withOpacity(0.75)
              : AppColors.amberLight.withOpacity(0.45),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.brownDeep.withOpacity(0.18),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: isLive
                          ? AppColors.error
                          : AppColors.amberLight.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isLive
                            ? AppColors.errorSoft
                            : AppColors.amberGold.withOpacity(0.55),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isLive) ...[
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        Flexible(
                          child: Text(
                            isLive
                                ? 'LIVE NOW · JOIN ROOM'
                                : '✨ FEATURED · ${_formatLevelBadge(item.targetLevel)} MASTERCLASS',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: isLive
                                  ? Colors.white
                                  : AppColors.amberGoldLight,
                              fontWeight: FontWeight.w800,
                              fontSize: 10.5,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                if (item.isAttended)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.emeraldDeep.withOpacity(0.25),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppColors.emeraldMint.withOpacity(0.5),
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.check_circle_rounded,
                          size: 13,
                          color: AppColors.emeraldMint,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Attended (+50 XP)',
                          style: TextStyle(
                            color: AppColors.emeraldMintLight,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              item.title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 19,
                fontWeight: FontWeight.w900,
                height: 1.25,
                letterSpacing: -0.2,
              ),
            ),
            if (item.description.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                item.description,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.78),
                  fontSize: 13,
                  height: 1.48,
                ),
              ),
            ],
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildDarkMetaChip(
                  Icons.calendar_today_rounded,
                  _formatDateLabel(item.scheduledAt),
                ),
                if (item.durationMinutes > 0)
                  _buildDarkMetaChip(
                    Icons.access_time_rounded,
                    '${item.durationMinutes} mins',
                  ),
                _buildDarkMetaChip(
                  Icons.person_outline_rounded,
                  mentorName,
                ),
              ],
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: isJoining
                    ? null
                    : () => _handleJoinClass(context, item),
                icon: isJoining
                    ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.black,
                  ),
                )
                    : const Icon(Icons.video_call_rounded, size: 20),
                label: Text(
                  isJoining
                      ? 'Joining...'
                      : (item.isAttended
                      ? 'Re-Join Live Meeting'
                      : 'Join Live Class (+50 XP)'),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                  isLive ? AppColors.error : AppTheme.primaryOrange,
                  foregroundColor: isLive ? Colors.white : Colors.black,
                  elevation: 0,
                  textStyle: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDarkMetaChip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white.withOpacity(0.12)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.amberGold),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStandardClassCard(
      BuildContext context,
      LiveClass item, {
        required bool isUpcoming,
        required bool isLive,
      }) {
    final isJoining = _joiningClassId == item.id;
    final hasRecording =
        item.recordingUrl != null && item.recordingUrl!.trim().isNotEmpty;
    final levelText = _formatLevelBadge(item.targetLevel);
    final durationLabel =
    item.durationMinutes > 0 ? ' · ${item.durationMinutes} mins' : '';

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isLive
              ? Colors.red.withOpacity(0.4)
              : AppColors.amberVibrant.withOpacity(0.18),
          width: isLive ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.brownDeep.withOpacity(0.05),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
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
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: isLive
                          ? Colors.red.withOpacity(0.1)
                          : AppColors.softSand,
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(
                        color: isLive
                            ? Colors.red.withOpacity(0.35)
                            : AppColors.amberVibrant.withOpacity(0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isLive) ...[
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              color: Colors.red,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        Flexible(
                          child: Text(
                            isLive
                                ? 'LIVE NOW'
                                : (isUpcoming
                                ? '🎥 $levelText Masterclass'
                                : '🎞️ $levelText Session Replay'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color:
                              isLive ? AppColors.error : AppColors.amberDeep,
                              fontWeight: FontWeight.w800,
                              fontSize: 10.5,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                if (item.isAttended)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.emeraldMintBg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.check_circle_rounded,
                          size: 13,
                          color: AppColors.emeraldDeep,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Attended (+50 XP)',
                          style: TextStyle(
                            color: AppColors.emeraldDeep,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              item.title,
              style: const TextStyle(
                color: AppColors.richCharcoal,
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
                height: 1.25,
              ),
            ),
            if (item.description.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                item.description,
                style: const TextStyle(
                  color: AppColors.mutedInk,
                  fontSize: 12.5,
                  height: 1.45,
                ),
              ),
            ],
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.softSand,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.amberVibrant.withOpacity(0.15),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.access_time_rounded,
                    color: AppColors.amberDeep,
                    size: 14,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${_formatDateLabel(item.scheduledAt)}$durationLabel',
                    style: const TextStyle(
                      color: AppColors.richCharcoal,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (isUpcoming)
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton.icon(
                  onPressed: isJoining
                      ? null
                      : () => _handleJoinClass(context, item),
                  icon: isJoining
                      ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.black,
                    ),
                  )
                      : const Icon(Icons.video_call_rounded, size: 19),
                  label: Text(
                    isJoining
                        ? 'Joining...'
                        : (item.isAttended
                        ? 'Re-Join Live Meeting'
                        : 'Join Live Class (+50 XP)'),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                    isLive ? AppColors.error : AppTheme.primaryOrange,
                    foregroundColor: isLive ? Colors.white : Colors.black,
                    elevation: 0,
                    textStyle: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 13.5,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              )
            else
              SizedBox(
                width: double.infinity,
                height: 46,
                child: OutlinedButton.icon(
                  onPressed: hasRecording
                      ? () => _launchExternalLink(
                    item.recordingUrl,
                    emptyMessage:
                    'Recording is not available for this session.',
                  )
                      : null,
                  icon: Icon(
                    hasRecording
                        ? Icons.play_circle_filled_rounded
                        : Icons.hourglass_empty_rounded,
                    size: 20,
                    color: hasRecording
                        ? AppColors.amberDeep
                        : AppColors.mutedInk,
                  ),
                  label: Text(
                    hasRecording
                        ? 'Watch Session Recording'
                        : 'Recording Coming Soon',
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: hasRecording
                        ? AppColors.richCharcoal
                        : AppColors.mutedInk,
                    backgroundColor: AppColors.softSand,
                    side: BorderSide(
                      color: AppColors.amberVibrant.withOpacity(0.35),
                    ),
                    textStyle: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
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
    );
  }
}