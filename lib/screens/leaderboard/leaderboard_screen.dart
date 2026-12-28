import 'dart:convert';
import 'package:flutter/material.dart';
import '../../core/api/api_client.dart';
import '../../core/api/endpoints.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/responsive.dart';
import '../../models/leaderboard_model.dart';
import '../common/app_shimmer.dart';

class _LeaderboardRow {
  final String id;
  final String name;
  final int xpPoints;
  final int streak;
  final String membershipLevel;
  final String badgeRank;
  final String? avatarUrl;

  const _LeaderboardRow({
    required this.id,
    required this.name,
    required this.xpPoints,
    required this.streak,
    required this.membershipLevel,
    required this.badgeRank,
    this.avatarUrl,
  });

  factory _LeaderboardRow.fromMap(Map<String, dynamic> map) {
    final rawAvatar = map['avatarUrl']?.toString().trim();
    final cleanAvatar = (rawAvatar == null ||
            rawAvatar.isEmpty ||
            rawAvatar.toLowerCase() == 'null')
        ? null
        : rawAvatar;

    int toInt(dynamic val, [int fallback = 0]) {
      if (val is int) return val;
      if (val is num) return val.toInt();
      if (val != null) return int.tryParse(val.toString()) ?? fallback;
      return fallback;
    }

    final xp = map.containsKey('xpPoints') && map['xpPoints'] != null
        ? toInt(map['xpPoints'])
        : toInt(map['points']);

    return _LeaderboardRow(
      id: map['id']?.toString() ?? '',
      name: (map['name']?.toString().trim().isNotEmpty ?? false)
          ? map['name'].toString().trim()
          : 'Artist',
      xpPoints: xp,
      streak: toInt(map['streak']),
      membershipLevel: map['membershipLevel']?.toString() ?? 'GENERAL',
      badgeRank: map['rank']?.toString() ?? '',
      avatarUrl: cleanAvatar,
    );
  }
}

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  List<_LeaderboardRow> _entries = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchLeaderboard();
  }

  List<dynamic>? _extractList(dynamic decoded) {
    if (decoded is List) return decoded;
    if (decoded is String && decoded.trim().isNotEmpty) {
      try {
        return _extractList(jsonDecode(decoded));
      } catch (_) {}
    }
    if (decoded is Map) {
      final map = Map<String, dynamic>.from(decoded);
      for (final key in ['leaderboard', 'data', 'users', 'items', 'results']) {
        final found = _extractList(map[key]);
        if (found != null) return found;
      }
    }
    return null;
  }

  Future<void> _fetchLeaderboard() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final res = await ApiClient.get(Endpoints.leaderboard);

      dynamic payload;
      if (res is Map || res is List) {
        payload = res;
      } else {
        final statusCode = (res as dynamic).statusCode as int?;
        final body = (res as dynamic).body;
        if (statusCode != null && (statusCode < 200 || statusCode >= 300)) {
          if (!mounted) return;
          setState(() {
            _errorMessage = 'Server returned status $statusCode';
            _isLoading = false;
          });
          return;
        }
        payload = body is String ? jsonDecode(body) : body;
      }

      final rawList = _extractList(payload);
      if (rawList == null) {
        if (!mounted) return;
        setState(() {
          _entries = [];
          _errorMessage = 'Leaderboard list not found in API response.';
          _isLoading = false;
        });
        return;
      }

      final parsed = <_LeaderboardRow>[];
      for (final item in rawList) {
        if (item is Map) {
          parsed.add(_LeaderboardRow.fromMap(Map<String, dynamic>.from(item)));
        }
      }

      if (!mounted) return;
      setState(() {
        _entries = parsed;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Leaderboard fetch error: $e');
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Error loading leaderboard: $e';
        _isLoading = false;
      });
    }
  }

  Widget _buildAvatar({
    required _LeaderboardRow artist,
    required double radius,
    required Color accentColor,
  }) {
    final initial = artist.name.isNotEmpty ? artist.name[0].toUpperCase() : 'A';
    if (artist.avatarUrl == null) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: accentColor.withOpacity(0.16),
        child: Text(
          initial,
          style: TextStyle(
            color: accentColor,
            fontWeight: FontWeight.w900,
            fontSize: radius * 0.65,
          ),
        ),
      );
    }

    return ClipOval(
      child: Image.network(
        artist.avatarUrl!,
        width: radius * 2,
        height: radius * 2,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => CircleAvatar(
          radius: radius,
          backgroundColor: accentColor.withOpacity(0.16),
          child: Text(
            initial,
            style: TextStyle(
              color: accentColor,
              fontWeight: FontWeight.w900,
              fontSize: radius * 0.65,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final top3 = _entries.take(3).toList();
    final rest = _entries.skip(3).toList();

    return Scaffold(
      backgroundColor: AppTheme.bglight,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        title: Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Global Leaderboard',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    'Ravishing Art Hub • Creator Rankings',
                    style: TextStyle(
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
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            height: 1,
            color: AppColors.border,
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _fetchLeaderboard,
        color: AppTheme.primaryOrange,
        backgroundColor: Colors.white,
        child: _isLoading
            ? const ShimmerListSkeleton(showSquareThumb: false)
            : ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: Responsive.pagePadding(context),
                children: [
                  // Hall of Fame Banner
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppColors.primaryOrange,
                          AppColors.activeColor,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.textPrimary.withOpacity(0.12),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppTheme.bglight.withOpacity(0.18),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: AppTheme.bglight.withOpacity(0.5),
                            ),
                          ),
                          child: const Text(
                            'HALL OF FAME',
                            style: TextStyle(
                              color: AppTheme.bglight,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          '🏆 Top Resin Creators',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Compete with creators worldwide and earn your spot at the top',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.78),
                            fontSize: 12,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Error or Empty State
                  if (_errorMessage != null || _entries.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            _errorMessage != null
                                ? Icons.error_outline_rounded
                                : Icons.leaderboard_outlined,
                            size: 36,
                            color: AppTheme.primaryOrange,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _errorMessage ??
                                'No leaderboard rankings available yet.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppColors.espressoDark,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 14),
                          ElevatedButton.icon(
                            onPressed: _fetchLeaderboard,
                            icon: const Icon(Icons.refresh_rounded, size: 16),
                            label: const Text('Retry'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.primaryOrange,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Top 3 Responsive Podium
                  if (top3.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.fromLTRB(12, 18, 12, 0),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: AppColors.border),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.textPrimary.withOpacity(0.04),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (top3.length > 1)
                            Expanded(
                              child: _buildPodiumPlace(
                                top3[1],
                                rank: 2,
                                height: 105,
                                color: AppColors.textMuted,
                              ),
                            ),
                          Expanded(
                            child: _buildPodiumPlace(
                              top3[0],
                              rank: 1,
                              height: 135,
                              color: AppColors.amberVibrant,
                            ),
                          ),
                          if (top3.length > 2)
                            Expanded(
                              child: _buildPodiumPlace(
                                top3[2],
                                rank: 3,
                                height: 88,
                                color: AppColors.amberDeep,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],

                  // Rest of Leaderboard
                  if (rest.isNotEmpty) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text(
                            'Top Ranking Artists',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceMuted,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${rest.length} Artists',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ...rest.asMap().entries.map((entry) {
                      final rank = entry.key + 4;
                      final artist = entry.value;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.border),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.textPrimary.withOpacity(0.03),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                color: AppColors.surfaceMuted,
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: Center(
                                child: Text(
                                  '$rank',
                                  style: const TextStyle(
                                    color: AppColors.espressoMedium,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            _buildAvatar(
                              artist: artist,
                              radius: 18,
                              accentColor: AppTheme.primaryOrange,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    artist.name,
                                    style: const TextStyle(
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13.5,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    artist.badgeRank.isNotEmpty
                                        ? '${artist.badgeRank} • ${artist.streak}d 🔥'
                                        : '${artist.streak} Day Streak 🔥',
                                    style: const TextStyle(
                                      color: AppColors.textMuted,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: AppColors.amberBgWarm,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color:
                                      AppTheme.primaryOrange.withOpacity(0.35),
                                ),
                              ),
                              child: Text(
                                '${artist.xpPoints} XP',
                                style: const TextStyle(
                                  color: AppTheme.primaryOrange,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ],
              ),
      ),
    );
  }

  Widget _buildPodiumPlace(
    _LeaderboardRow entry, {
    required int rank,
    required double height,
    required Color color,
  }) {
    final isFirst = rank == 1;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isFirst)
            const Padding(
              padding: EdgeInsets.only(bottom: 3),
              child: Icon(
                Icons.workspace_premium_rounded,
                color: AppColors.amberVibrant,
                size: 20,
              ),
            ),
          Container(
            padding: const EdgeInsets.all(2.5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: color, width: 2),
            ),
            child: _buildAvatar(
              artist: entry,
              radius: isFirst ? 24 : 19,
              accentColor: color,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            entry.name,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
          Text(
            '${entry.xpPoints} XP',
            style: TextStyle(
              color: color,
              fontSize: 10.5,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            height: height,
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  color.withOpacity(0.24),
                  color.withOpacity(0.06),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(14)),
              border: Border.all(
                color: color.withValues(alpha: 0.42),
                width: 1.2,
              ),
            ),
            child: Center(
              child: Text(
                '#$rank',
                style: TextStyle(
                  color: color,
                  fontSize: isFirst ? 24 : 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
