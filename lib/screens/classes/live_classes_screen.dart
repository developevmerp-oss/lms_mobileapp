import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/app_theme.dart';
import '../../models/live_class_model.dart';
import '../../providers/class_provider.dart';
import '../../providers/stats_provider.dart';

class LiveClassesScreen extends StatefulWidget {
  const LiveClassesScreen({super.key});

  @override
  State<LiveClassesScreen> createState() => _LiveClassesScreenState();
}

class _LiveClassesScreenState extends State<LiveClassesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String? _joiningClassId;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ClassProvider>().fetchClassesAndWebinars();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _openExternalUrl(String? rawUrl, {String? emptyMessage}) async {
    final url = rawUrl?.trim() ?? '';
    if (url.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            emptyMessage ?? 'Meeting or replay link is not available yet.',
          ),
          backgroundColor: AppColors.white,
        ),
      );
      return;
    }
    final uri = Uri.tryParse(url);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open the link.'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _handleClassAction(LiveClass cls, {required bool isReplay}) async {
    if (isReplay) {
      // Only use recordingUrl—never fall back to meetingUrl for replays
      await _openExternalUrl(
        cls.recordingUrl,
        emptyMessage: 'Recording is being processed and will be uploaded soon.',
      );
      return;
    }

    if (cls.isWebinar) {
      await _openExternalUrl(cls.meetingUrl);
      return;
    }

    if (_joiningClassId != null) return;
    setState(() => _joiningClassId = cls.id);

    try {
      final classProvider = context.read<ClassProvider>();
      final statsProvider = context.read<StatsProvider>();
      final meetingUrl = await classProvider.joinClass(
        cls.id,
        fallbackUrl: cls.meetingUrl,
      );
      await statsProvider.fetchStudentDashboard(silent: true);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              cls.isAttended
                  ? 'Rejoining live meeting...'
                  : 'Attendance recorded! Opening live meeting link...',
            ),
            backgroundColor: AppColors.emerald,
          ),
        );
      }
      await _openExternalUrl(meetingUrl);
    } finally {
      if (mounted) setState(() => _joiningClassId = null);
    }
  }

  bool _isSessionLiveNow(LiveClass cls) {
    if (cls.status == 'live') return true;
    final start = DateTime.tryParse(cls.scheduledAt)?.toLocal();
    if (start == null) return false;
    final duration = cls.durationMinutes > 0 ? cls.durationMinutes : 60;
    final end = start.add(Duration(minutes: duration));
    final now = DateTime.now();
    return now.isAfter(start) && now.isBefore(end);
  }

  @override
  Widget build(BuildContext context) {
    final classProvider = context.watch<ClassProvider>();
    final upcoming = classProvider.upcomingAll;
    final replays = classProvider.pastAll;

    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        backgroundColor: AppColors.cardSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Live Classes & Webinars',
          style: TextStyle(
            fontFamily: AppTheme.fontDisplay,
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w800,
            fontSize: 19,
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.primary,
          indicatorWeight: 2.5,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textMuted,
          labelStyle: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 13,
          ),
          tabs: [
            Tab(text: 'Upcoming (${upcoming.length})'),
            Tab(text: 'Replays (${replays.length})'),
          ],
        ),
      ),
      body: Column(
        children: [
          if (classProvider.errorMessage != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.errorBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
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
                    onPressed: classProvider.fetchClassesAndWebinars,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          Expanded(
            child: classProvider.isLoading &&
                upcoming.isEmpty &&
                replays.isEmpty
                ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
                : TabBarView(
              controller: _tabController,
              children: [
                _buildTabList(
                  items: upcoming,
                  isReplay: false,
                  emptyTitle: 'No upcoming live classes or webinars',
                  emptySubtitle:
                  'Pull down to refresh for newly scheduled sessions.',
                  onRefresh: classProvider.fetchClassesAndWebinars,
                ),
                _buildTabList(
                  items: replays,
                  isReplay: true,
                  emptyTitle: 'No past replays available yet',
                  emptySubtitle:
                  'Completed classes and webinar recordings appear here.',
                  onRefresh: classProvider.fetchClassesAndWebinars,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabList({
    required List<LiveClass> items,
    required bool isReplay,
    required String emptyTitle,
    required String emptySubtitle,
    required Future<void> Function() onRefresh,
  }) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      color: AppColors.primary,
      backgroundColor: AppColors.cardSurface,
      child: items.isEmpty
          ? ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 48, 20, 104),
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.cardSurface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.event_note_rounded,
                  color: AppColors.primary,
                  size: 36,
                ),
                const SizedBox(height: 12),
                Text(
                  emptyTitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  emptySubtitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      )
          : ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 104),
        itemCount: items.length,
        itemBuilder: (context, index) =>
            _buildClassCard(items[index], isReplay: isReplay),
      ),
    );
  }

  Widget _buildClassCard(LiveClass cls, {required bool isReplay}) {
    final parsedDate = DateTime.tryParse(cls.scheduledAt);
    final timeFormatted = parsedDate != null
        ? DateFormat('EEE, MMM d • h:mm a').format(parsedDate.toLocal())
        : cls.scheduledAt;

    final isLiveNow = !isReplay && _isSessionLiveNow(cls);
    final hasRecording = (cls.recordingUrl?.trim().isNotEmpty ?? false);
    final isJoining = _joiningClassId == cls.id;

    final badgeLabel = cls.isWebinar
        ? (isReplay ? 'WEBINAR REPLAY' : 'FAST TRACK WEBINAR')
        : (isReplay
        ? 'VIDEO REPLAY'
        : (isLiveNow ? 'LIVE NOW' : 'UPCOMING LIVE'));

    final badgeColor = cls.isWebinar
        ? AppColors.primary
        : (isReplay ? AppColors.info : AppColors.error);
    final badgeBg = cls.isWebinar
        ? AppColors.accentPeach
        : (isReplay
        ? AppColors.info.withValues(alpha: 0.12)
        : AppColors.errorBg);

    final targetLevel = cls.targetLevel.trim();

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isLiveNow
              ? AppColors.error.withValues(alpha: 0.45)
              : AppColors.border,
        ),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  badgeLabel,
                  style: TextStyle(
                    color: badgeColor,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (targetLevel.isNotEmpty) ...[
                const SizedBox(width: 6),
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.cream,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    targetLevel == 'All' ? 'All Levels' : 'Level $targetLevel',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
              const Spacer(),
              if (!cls.isWebinar)
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.emeraldBg,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.emeraldBorder),
                  ),
                  child: Text(
                    cls.isAttended ? 'Attended ✓' : '+50 Attendance XP',
                    style: const TextStyle(
                      color: AppColors.emerald,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            cls.title,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 16.5,
              fontWeight: FontWeight.w800,
              height: 1.25,
            ),
          ),
          if (cls.description.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              cls.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12.5,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.person_outline_rounded,
                    size: 14,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Mentor: ${cls.instructor ?? 'Vrajangna Patel'}',
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.schedule_rounded,
                    size: 14,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    cls.durationMinutes > 0
                        ? '$timeFormatted (${cls.durationMinutes}m)'
                        : timeFormatted,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: isReplay ? null : AppColors.primaryGradient,
                    color: isReplay ? AppColors.cream : null,
                    borderRadius: BorderRadius.circular(12),
                    border: isReplay
                        ? Border.all(color: AppColors.border)
                        : null,
                  ),
                  child: ElevatedButton.icon(
                    icon: isJoining
                        ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                        : Icon(
                      isReplay
                          ? (hasRecording
                          ? Icons.play_arrow_rounded
                          : Icons.hourglass_empty_rounded)
                          : Icons.videocam_rounded,
                      size: 18,
                    ),
                    label: Text(
                      isReplay
                          ? (hasRecording
                          ? 'Watch Recorded Replay'
                          : 'Recording Coming Soon')
                          : (cls.isWebinar
                          ? 'Join Webinar'
                          : (cls.isAttended
                          ? 'Rejoin Live Class'
                          : '1-Click Join Live Class')),
                      overflow: TextOverflow.ellipsis,
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      foregroundColor: isReplay
                          ? (hasRecording
                          ? AppColors.textPrimary
                          : AppColors.textMuted)
                          : Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: isJoining
                        ? null
                        : () => _handleClassAction(cls, isReplay: isReplay),
                  ),
                ),
              ),
              if (cls.isWebinar &&
                  (cls.whatsappGroupUrl?.isNotEmpty ?? false)) ...[
                const SizedBox(width: 10),
                OutlinedButton.icon(
                  onPressed: () => _openExternalUrl(cls.whatsappGroupUrl),
                  icon: const Icon(
                    Icons.chat_rounded,
                    size: 17,
                    color: AppColors.emerald,
                  ),
                  label: const Text(
                    'Group',
                    style: TextStyle(
                      color: AppColors.emerald,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppColors.emeraldBg,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    side: const BorderSide(color: AppColors.emeraldBorder),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}