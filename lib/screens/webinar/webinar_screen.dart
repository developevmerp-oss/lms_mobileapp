import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api/api_client.dart';
import '../../core/api/endpoints.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/responsive.dart';
import '../../providers/auth_provider.dart';
import 'webinar_register_screen.dart';

class WebinarScreen extends StatefulWidget {
  const WebinarScreen({super.key});

  @override
  State<WebinarScreen> createState() => _WebinarScreenState();
}

class _WebinarScreenState extends State<WebinarScreen> {
  List<Map<String, dynamic>> _webinars = [];
  Set<String> _joinedWebinarIds = {};
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadJoinedWebinars();
    _fetchWebinars();
  }

  String _joinedPrefsKey() {
    final user = context.read<AuthProvider>().user;
    final userKey = (user?.id.isNotEmpty == true)
        ? user!.id
        : (user?.email ?? 'guest');
    return 'joined_webinars_$userKey';
  }

  Future<void> _loadJoinedWebinars() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList(_joinedPrefsKey()) ?? const [];
      if (mounted) {
        setState(() {
          _joinedWebinarIds = saved.toSet();
        });
      }
    } catch (_) {}
  }

  Future<void> _saveJoinedWebinar(String webinarId) async {
    _joinedWebinarIds.add(webinarId);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_joinedPrefsKey(), _joinedWebinarIds.toList());
    } catch (_) {}
  }

  String _webinarId(Map<String, dynamic> item) {
    return (item['id'] ?? item['_id'] ?? item['title'] ?? '').toString();
  }

  bool _isWebinarJoined(Map<String, dynamic> item) {
    final id = _webinarId(item);
    if (id.isNotEmpty && _joinedWebinarIds.contains(id)) {
      return true;
    }
    if (item['isRegistered'] == true ||
        item['registered'] == true ||
        item['isJoined'] == true ||
        item['joined'] == true ||
        item['hasJoined'] == true) {
      return true;
    }
    final regs = item['registrations'];
    if (regs is List) {
      final user = context.read<AuthProvider>().user;
      final uid = user?.id ?? '';
      final email = (user?.email ?? '').toLowerCase();
      for (final r in regs) {
        if (r is Map) {
          final rId = (r['studentId'] ?? r['userId'] ?? r['id'] ?? '').toString();
          final rEmail = (r['email'] ?? '').toString().toLowerCase();
          if ((uid.isNotEmpty && rId == uid) ||
              (email.isNotEmpty && rEmail == email)) {
            return true;
          }
        } else if (uid.isNotEmpty && r.toString() == uid) {
          return true;
        }
      }
    }
    return false;
  }

  Future<void> _openRegisterScreen(Map<String, dynamic> item) async {
    final id = _webinarId(item);
    if (id.isEmpty) return;

    final registered = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => WebinarRegisterScreen(webinar: item),
      ),
    );

    if (registered == true) {
      await _saveJoinedWebinar(id);
      if (!mounted) return;
      setState(() {
        final idx = _webinars.indexWhere((w) => _webinarId(w) == id);
        if (idx != -1) {
          final currentCount = _webinars[idx]['attendeesCount'] is int
              ? _webinars[idx]['attendeesCount'] as int
              : int.tryParse(
                    _webinars[idx]['attendeesCount']?.toString() ?? '',
                  ) ??
                  0;
          _webinars[idx] = {
            ..._webinars[idx],
            'isRegistered': true,
            'registered': true,
            'attendeesCount': currentCount + 1,
          };
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Registered for "${item['title'] ?? 'Webinar'}"! You can now join the webinar.',
          ),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
      _fetchWebinars();
    }
  }

  Future<void> _fetchWebinars({bool forceHostRefresh = false}) async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      if (forceHostRefresh) {
        await ApiClient.resolveWorkingHost(forceRefresh: true);
      }
      final res = await ApiClient.get(Endpoints.webinarEvents);
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final list = data is List
            ? data
            : (data is Map
                ? (data['data'] ?? data['events'] ?? data['webinars'])
                : null);
        if (list is List) {
          _webinars = list
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .where((e) => e['isActive'] != false)
              .toList()
            ..sort((a, b) => (a['scheduledAt'] ?? '')
                .toString()
                .compareTo((b['scheduledAt'] ?? '').toString()));
        } else {
          _webinars = [];
        }
      } else {
        _errorMessage = 'Failed to load webinars (${res.statusCode})';
      }
    } catch (e) {
      debugPrint('[WEBINAR] Fetch error (${Endpoints.webinarEvents}): $e');
      _errorMessage =
          'Could not load webinars from ${Endpoints.serverBaseUrl}. Check Wi-Fi / server connection.';
    }

    if (!mounted) return;
    setState(() => _isLoading = false);
  }

  Future<void> _openUrl(String? rawUrl) async {
    final url = rawUrl?.trim() ?? '';
    if (url.isEmpty) return;
    final uri = Uri.tryParse(url);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open link.'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  String _formatSchedule(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return 'Schedule TBA';
    final parsed = DateTime.tryParse(trimmed);
    if (parsed == null) return trimmed.split('T').first;
    return DateFormat('EEE, MMM d • h:mm a').format(parsed.toLocal());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        backgroundColor: AppColors.cardSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        toolbarHeight: 70,
        automaticallyImplyLeading: false,
        titleSpacing: 16,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColors.border),
        ),
        title: Row(
          children: [
            Material(
              color: AppColors.cream,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                onTap: () => Navigator.of(context).maybePop(),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    size: 16,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Live Webinar Hub',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: AppTheme.fontDisplay,
                      color: AppColors.textPrimary,
                      fontSize: 17.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                  Text(
                    'Workshops, Zoom & Prep Sessions',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          if (_errorMessage != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.errorBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.errorBorder),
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
                      _errorMessage!,
                      style: const TextStyle(
                        color: AppColors.error,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _fetchWebinars(forceHostRefresh: true),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _fetchWebinars,
              color: AppColors.primary,
              backgroundColor: AppColors.cardSurface,
              child: _isLoading
                  ? const Center(
                      child:
                          CircularProgressIndicator(color: AppColors.primary),
                    )
                  : _webinars.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(20, 64, 20, 24),
                          children: [
                            Container(
                              padding: const EdgeInsets.all(28),
                              decoration: BoxDecoration(
                                color: AppColors.cardSurface,
                                borderRadius: BorderRadius.circular(22),
                                border: Border.all(color: AppColors.border),
                                boxShadow: AppColors.cardShadow,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 56,
                                    height: 56,
                                    decoration: BoxDecoration(
                                      color: AppColors.accentPeach,
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: const Icon(
                                      Icons.videocam_off_outlined,
                                      color: AppColors.primary,
                                      size: 28,
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  const Text(
                                    'No upcoming live webinar events found.',
                                    style: TextStyle(
                                      color: AppColors.textPrimary,
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 6),
                                  const Text(
                                    'Pull down to refresh when new sessions are scheduled.',
                                    style: TextStyle(
                                      color: AppColors.textMuted,
                                      fontSize: 12.5,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        )
                      : ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: Responsive.pagePadding(context),
                          itemCount: _webinars.length,
                          itemBuilder: (ctx, idx) {
                            final item = _webinars[idx];
                            final title =
                                (item['title'] ?? 'Live Webinar').toString();
                            final desc =
                                (item['description'] ?? '').toString().trim();
                            final zoomUrl =
                                (item['zoomJoinUrl'] ?? item['meetingUrl'])
                                    ?.toString();
                            final waUrl =
                                item['whatsappGroupUrl']?.toString();
                            final prepVideoUrl =
                                (item['prepVideoUrl'] ?? item['recordingUrl'])
                                    ?.toString();
                            final scheduledAt =
                                (item['scheduledAt'] ?? '').toString();
                            final status = (item['status'] ?? '')
                                .toString()
                                .trim()
                                .toUpperCase();
                            final durationMins = item['durationMinutes'] is int
                                ? item['durationMinutes'] as int
                                : int.tryParse(
                                      item['durationMinutes']?.toString() ?? '',
                                    ) ??
                                    0;
                            final totalSeats = item['totalSeats'] is int
                                ? item['totalSeats'] as int
                                : int.tryParse(
                                      item['totalSeats']?.toString() ?? '',
                                    ) ??
                                    0;
                            final attendeesCount = item['attendeesCount'] is int
                                ? item['attendeesCount'] as int
                                : int.tryParse(
                                      item['attendeesCount']?.toString() ?? '',
                                    ) ??
                                    (item['registrations'] is List
                                        ? (item['registrations'] as List).length
                                        : 0);
                            final hasZoom =
                                zoomUrl != null && zoomUrl.trim().isNotEmpty;
                            final hasWa =
                                waUrl != null && waUrl.trim().isNotEmpty;
                            final id = _webinarId(item);
                            final isJoined = _isWebinarJoined(item);
                            final isSeatsFull = !isJoined &&
                                totalSeats > 0 &&
                                attendeesCount >= totalSeats;

                            return Container(
                              margin: const EdgeInsets.only(bottom: 16),
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                color: AppColors.cardSurface,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: AppColors.border),
                                boxShadow: AppColors.cardShadow,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.accentPeach,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          border: Border.all(
                                            color: AppColors.badgeBorder,
                                          ),
                                        ),
                                        child: Text(
                                          status.isNotEmpty
                                              ? status
                                              : 'FAST TRACK WEBINAR',
                                          style: const TextStyle(
                                            color: AppColors.primary,
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                      if (isJoined) ...[
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.successBg,
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: const Text(
                                            'REGISTERED',
                                            style: TextStyle(
                                              color: AppColors.success,
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      ],
                                      const Spacer(),
                                      const Icon(
                                        Icons.schedule_rounded,
                                        size: 14,
                                        color: AppColors.textMuted,
                                      ),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          _formatSchedule(scheduledAt),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: AppColors.textSecondary,
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    title,
                                    style: const TextStyle(
                                      color: AppColors.textPrimary,
                                      fontSize: 16.5,
                                      fontWeight: FontWeight.w800,
                                      height: 1.25,
                                    ),
                                  ),
                                  if (desc.isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      desc,
                                      style: const TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 13,
                                        height: 1.45,
                                      ),
                                    ),
                                  ],
                                  if (durationMins > 0 || totalSeats > 0) ...[
                                    const SizedBox(height: 12),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: [
                                        if (durationMins > 0)
                                          _buildMetaChip(
                                            icon: Icons.timer_outlined,
                                            label: '$durationMins min',
                                          ),
                                        if (totalSeats > 0)
                                          _buildMetaChip(
                                            icon: Icons.people_outline_rounded,
                                            label:
                                                '$attendeesCount / $totalSeats Seats',
                                          ),
                                      ],
                                    ),
                                  ],
                                  if (!isJoined) ...[
                                    const SizedBox(height: 16),
                                    SizedBox(
                                      width: double.infinity,
                                      height: 44,
                                      child: Container(
                                        decoration: BoxDecoration(
                                          gradient: isSeatsFull
                                              ? null
                                              : AppColors.primaryGradient,
                                          color: isSeatsFull
                                              ? AppColors.border
                                              : null,
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          boxShadow: isSeatsFull
                                              ? null
                                              : AppColors.smallShadow,
                                        ),
                                        child: ElevatedButton.icon(
                                          onPressed: isSeatsFull
                                              ? null
                                              : () => _openRegisterScreen(item),
                                          icon: Icon(
                                            isSeatsFull
                                                ? Icons.block_rounded
                                                : Icons.how_to_reg_rounded,
                                            size: 18,
                                          ),
                                          label: Text(
                                            isSeatsFull
                                                ? 'Seats Full'
                                                : 'Register',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 13.5,
                                            ),
                                          ),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Colors.transparent,
                                            shadowColor: Colors.transparent,
                                            disabledBackgroundColor:
                                                Colors.transparent,
                                            foregroundColor: Colors.white,
                                            disabledForegroundColor:
                                                AppColors.textMuted,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ] else ...[
                                    if (hasZoom || hasWa) ...[
                                      const SizedBox(height: 16),
                                      Row(
                                        children: [
                                          if (hasZoom)
                                            Expanded(
                                              child: Container(
                                                height: 44,
                                                decoration: BoxDecoration(
                                                  gradient:
                                                      AppColors.primaryGradient,
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                  boxShadow:
                                                      AppColors.smallShadow,
                                                ),
                                                child: ElevatedButton.icon(
                                                  onPressed: () =>
                                                      _openUrl(zoomUrl),
                                                  icon: const Icon(
                                                    Icons.video_call_rounded,
                                                    size: 18,
                                                  ),
                                                  label: const Text(
                                                    'Join Zoom',
                                                    style: TextStyle(
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      fontSize: 13,
                                                    ),
                                                  ),
                                                  style:
                                                      ElevatedButton.styleFrom(
                                                    backgroundColor:
                                                        Colors.transparent,
                                                    shadowColor:
                                                        Colors.transparent,
                                                    foregroundColor:
                                                        Colors.white,
                                                    shape:
                                                        RoundedRectangleBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              12),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          if (hasZoom && hasWa)
                                            const SizedBox(width: 10),
                                          if (hasWa)
                                            Expanded(
                                              child: SizedBox(
                                                height: 44,
                                                child: OutlinedButton.icon(
                                                  onPressed: () =>
                                                      _openUrl(waUrl),
                                                  icon: const Icon(
                                                    Icons.chat_bubble_rounded,
                                                    size: 16,
                                                    color: AppColors.emerald,
                                                  ),
                                                  label: const Text(
                                                    'VIP WhatsApp',
                                                    style: TextStyle(
                                                      color: AppColors.emerald,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      fontSize: 12.5,
                                                    ),
                                                  ),
                                                  style:
                                                      OutlinedButton.styleFrom(
                                                    backgroundColor:
                                                        AppColors.emeraldBg,
                                                    side: const BorderSide(
                                                      color: AppColors
                                                          .emeraldBorder,
                                                    ),
                                                    shape:
                                                        RoundedRectangleBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              12),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
                                    if (prepVideoUrl != null &&
                                        prepVideoUrl.trim().isNotEmpty) ...[
                                      const SizedBox(height: 10),
                                      SizedBox(
                                        width: double.infinity,
                                        height: 42,
                                        child: TextButton.icon(
                                          onPressed: () =>
                                              _openUrl(prepVideoUrl),
                                          icon: const Icon(
                                            Icons.play_circle_rounded,
                                            size: 18,
                                            color: AppColors.info,
                                          ),
                                          label: const Text(
                                            'Watch Preparation Workshop Video',
                                            style: TextStyle(
                                              color: AppColors.info,
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          style: TextButton.styleFrom(
                                            backgroundColor:
                                                AppColors.infoBgSoft,
                                            side: const BorderSide(
                                              color: AppColors.infoBorder,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ],
                              ),
                            );
                          },
                        ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetaChip({
    required IconData icon,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13.5, color: AppColors.textMuted),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
