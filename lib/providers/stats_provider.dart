import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/api/api_client.dart';
import '../core/api/endpoints.dart';
import '../models/student_stats_model.dart';
import '../models/installment_model.dart';

class StatsProvider with ChangeNotifier {
  StudentStats? _stats;
  List<InstallmentPlan> _installmentPlans = [];
  List<LevelTier> _liveTiers = [];
  List<dynamic> _campaignOffers = [];
  List<dynamic> _leaderboardPreview = [];
  List<dynamic> _allBadges = [];
  int _earnedCertificatesCount = 0;
  bool _isLoading = false;
  String? _errorMessage;

  StudentStats? get stats => _stats;
  List<InstallmentPlan> get installmentPlans => _installmentPlans;
  List<LevelTier> get liveTiers => _liveTiers;
  List<dynamic> get campaignOffers => _campaignOffers;
  List<CampaignOffer> get activeOffers {
    final now = DateTime.now();
    final list = _campaignOffers
        .whereType<Map>()
        .map((m) => CampaignOffer.fromJson(Map<String, dynamic>.from(m)))
        .where((o) => o.isCurrentlyActive(now))
        .toList();
    if (list.length > 1) {
      list.sort((a, b) {
        final tb = b.sortTimestamp;
        final ta = a.sortTimestamp;
        if (tb != null && ta != null) return tb.compareTo(ta);
        if (tb != null) return 1;
        if (ta != null) return -1;
        return 0;
      });
    }
    return list;
  }

  CampaignOffer? get latestActiveOffer {
    final list = activeOffers;
    return list.isNotEmpty ? list.first : null;
  }

  String get defaultTierCode {
    final published = _liveTiers.where((t) => t.isPublished).toList()
      ..sort((a, b) => a.order.compareTo(b.order));
    if (published.isNotEmpty && published.first.code.isNotEmpty) {
      return published.first.code;
    }
    return 'L0';
  }
  List<dynamic> get leaderboardPreview => _leaderboardPreview;
  List<dynamic> get allBadges => _allBadges;
  int get earnedCertificatesCount => _earnedCertificatesCount;
  bool get hasEarnedCertificates =>
      _earnedCertificatesCount > 0 || certificates.isNotEmpty;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // Convenience getters used by screens
  String get currentTier =>
      _stats?.currentTier?.name ?? _stats?.rank ?? 'General Member';
  int get xpPoints => _stats?.xpPoints ?? _stats?.points ?? 0;
  int get streakDays => _stats?.streak ?? 0;
  double get levelProgress => (() {
        final pts = _stats?.points ?? 0;
        if (pts < 500) return pts / 500.0;
        if (pts < 1500) return (pts - 500) / 1000.0;
        if (pts < 5000) return (pts - 1500) / 3500.0;
        if (pts < 10000) return (pts - 5000) / 5000.0;
        return 1.0;
      })()
          .clamp(0.0, 1.0);
  num get totalRevenue {
    final records = _stats?.salesRecords ?? [];
    return records.fold<num>(
        0,
        (sum, s) =>
            sum +
            ((s is Map ? (s['amount'] ?? s['saleAmount'] ?? 0) : 0) as num));
  }

  num get totalProfit {
    final records = _stats?.salesRecords ?? [];
    return records.fold<num>(
        0,
        (sum, s) =>
            sum +
            ((s is Map ? (s['profit'] ?? s['netProfit'] ?? 0) : 0) as num));
  }

  List<dynamic> get sales => _stats?.salesRecords ?? [];
  List<dynamic> get certificates =>
      _stats?.milestones.where((m) => m.completed).toList() ?? [];

  static const List<String> _habitTitlesList = [
    'Watch Mindset Video',
    'Review Goal Card',
    'Affirmations (5 min)',
    'Write Goals',
    'Post on Social Media',
    'Connect Within Community',
  ];
  List<String> get habitTitles => _habitTitlesList;
  List<bool> get dailyHabits => _habitTitlesList
      .asMap()
      .entries
      .map((e) => _todayCompletedHabits.contains(e.key.toString()))
      .toList();

  /// Alias for screens using the old method name
  Future<void> fetchDashboardStats({bool silent = false}) =>
      fetchStudentDashboard(silent: silent);

  /// toggleHabit by index (used by student_dashboard_screen)
  Future<String?> toggleHabitByIndex(int index) => toggleHabit(index.toString());

  static const List<String> _allHabitIds = [
    'mindset',
    'goal_card',
    'affirmations',
    'write_goals',
    'social_media',
    'connect_within',
  ];

  // Local daily routine habit keys (A-F) - starts fresh each day
  List<String> _todayCompletedHabits = [];
  List<String> get todayCompletedHabits {
    if (_loadedDateKey.isNotEmpty && _loadedDateKey != _todayDateKey) {
      return const [];
    }
    return _todayCompletedHabits;
  }

  String _loadedDateKey = '';
  bool _isTodayRoutineLocked = false;
  Timer? _midnightRefreshTimer;
  bool get isTodayRoutineCompleted {
    if (_loadedDateKey.isNotEmpty && _loadedDateKey != _todayDateKey) {
      final week = _stats?.weekStatus ?? const <WeekStatusItem>[];
      return week.any((w) => w.isToday && w.status.toLowerCase() == 'completed');
    }
    if (_isTodayRoutineLocked || _todayCompletedHabits.length >= _allHabitIds.length) {
      return true;
    }
    final week = _stats?.weekStatus ?? const <WeekStatusItem>[];
    return week.any((w) => w.isToday && w.status.toLowerCase() == 'completed');
  }

  String get _todayDateKey {
    final now = DateTime.now();
    final y = now.year.toString().padLeft(4, '0');
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    return '${y}_${m}_$d';
  }

  String get _todayRoutineKey => 'routine_$_todayDateKey';
  String get _todayRoutineLockedKey => 'routine_locked_$_todayDateKey';

  Future<void>? _inFlightDashboard;

  Future<void> fetchStudentDashboard({bool silent = false}) {
    if (_inFlightDashboard != null) return _inFlightDashboard!;
    _inFlightDashboard = _fetchStudentDashboardImpl(silent: silent)
        .whenComplete(() => _inFlightDashboard = null);
    return _inFlightDashboard!;
  }

  Future<void> _fetchStudentDashboardImpl({bool silent = false}) async {
    if (!silent && _stats == null) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    await loadTodayHabitsFromStorage();

    await Future.wait([
      () async {
        try {
          final response = await ApiClient.get(Endpoints.studentDashboard);
          if (response.statusCode == 200) {
            final data = jsonDecode(response.body);
            _stats = StudentStats.fromJson(data);
            if (_stats!.weekStatus.any(
                (w) => w.isToday && w.status.toLowerCase() == 'completed')) {
              await _lockTodayRoutine();
            } else if (_isTodayRoutineLocked) {
              _stats = _copyStatsWith(
                _stats!,
                weekStatus: _markTodayCompletedInWeekStatus(_stats!.weekStatus),
              );
            }
          } else {
            _errorMessage =
                'Failed to load dashboard data (${response.statusCode})';
          }
        } catch (e) {
          _errorMessage = 'Could not load student stats. Check your connection.';
        }
      }(),
      fetchInstallments(),
      fetchLevelsAndOffers(),
      fetchMyCertificatesCount(),
    ]);

    _isLoading = false;
    notifyListeners();
  }

  Future<void> fetchMyCertificatesCount() async {
    try {
      final response = await ApiClient.get(Endpoints.myCertificates);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final list = data is List
            ? data
            : (data is Map
                ? (data['data'] ?? data['certificates'])
                : null);
        if (list is List) {
          _earnedCertificatesCount = list.length;
          notifyListeners();
        }
      }
    } catch (_) {}
  }

  Future<void> fetchInstallments() async {
    try {
      final response = await ApiClient.get(Endpoints.myInstallments);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['plans'] is List) {
          _installmentPlans = (data['plans'] as List)
              .map((p) => InstallmentPlan.fromJson(p as Map<String, dynamic>))
              .toList();
          notifyListeners();
        }
      }
    } catch (_) {}
  }

  List<dynamic>? _extractOfferList(dynamic offersData) {
    if (offersData is List) return offersData;
    if (offersData is Map) {
      final direct = offersData['offers'] ??
          offersData['activeOffers'] ??
          offersData['items'] ??
          offersData['results'] ??
          offersData['data'];
      if (direct is List) return direct;
      if (direct is Map) {
        final nested = direct['offers'] ??
            direct['activeOffers'] ??
            direct['items'] ??
            direct['results'] ??
            direct['list'];
        if (nested is List) return nested;
      }
    }
    return null;
  }

  Future<void> fetchOffers() async {
    try {
      final res = await ApiClient.get(Endpoints.offers);
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final list = _extractOfferList(data);
        if (list != null) {
          _campaignOffers = list;
          debugPrint('[StatsProvider] Loaded ${list.length} offers from ${Endpoints.offers}');
          notifyListeners();
        }
      } else {
        debugPrint('[StatsProvider] fetchOffers failed: ${res.statusCode}');
      }
    } catch (e) {
      debugPrint('[StatsProvider] fetchOffers error: $e');
    }
  }

  Future<void> fetchLevelsAndOffers() async {
    Future<dynamic> safeGetJson(String url) async {
      try {
        final res = await ApiClient.get(url);
        if (res.statusCode == 200) {
          return jsonDecode(res.body);
        }
      } catch (_) {}
      return null;
    }

    final results = await Future.wait([
      safeGetJson(Endpoints.levels),
      safeGetJson(Endpoints.offers),
      safeGetJson(Endpoints.leaderboard),
      safeGetJson(Endpoints.badges),
    ]);

    final levelsData = results[0];
    final offersData = results[1];
    final leaderboardData = results[2];
    final badgesData = results[3];

    if (levelsData != null) {
      final list = levelsData is List
          ? levelsData
          : (levelsData is Map
              ? (levelsData['data'] ?? levelsData['levels'])
              : null);
      if (list is List) {
        _liveTiers = list
            .whereType<Map>()
            .map((t) => LevelTier.fromJson(Map<String, dynamic>.from(t)))
            .toList();
      }
    }

    if (offersData != null) {
      final list = _extractOfferList(offersData);
      if (list != null) {
        _campaignOffers = list;
      }
    }

    if (leaderboardData != null) {
      final list = leaderboardData is List
          ? leaderboardData
          : (leaderboardData is Map
              ? (leaderboardData['leaderboard'] ??
                  leaderboardData['data'] ??
                  leaderboardData['users'] ??
                  leaderboardData['students'])
              : null);
      if (list is List) {
        _leaderboardPreview = list;
      }
    }

    if (badgesData != null) {
      final list = badgesData is List
          ? badgesData
          : (badgesData is Map
              ? (badgesData['badges'] ?? badgesData['data'])
              : null);
      if (list is List) {
        _allBadges = list;
      }
    }
    notifyListeners();
  }

  // Daily Routine local management & backend sync (+10 XP)
  void _scheduleMidnightRefresh() {
    _midnightRefreshTimer?.cancel();
    final now = DateTime.now();
    final nextMidnight = DateTime(now.year, now.month, now.day + 1, 0, 0, 1);
    final delay = nextMidnight.difference(now);
    _midnightRefreshTimer = Timer(delay, () {
      refreshIfNewDay();
      _scheduleMidnightRefresh();
    });
  }

  void _ensureCurrentDayInMemory() {
    final currentKey = _todayDateKey;
    if (_loadedDateKey.isNotEmpty && _loadedDateKey != currentKey) {
      _loadedDateKey = currentKey;
      _isTodayRoutineLocked = false;
      _todayCompletedHabits = [];
    }
  }

  /// Refreshes the daily routine and streak when the calendar day rolls over.
  Future<void> refreshIfNewDay() async {
    if (_loadedDateKey.isEmpty || _loadedDateKey == _todayDateKey) {
      return;
    }
    _loadedDateKey = _todayDateKey;
    _isTodayRoutineLocked = false;
    _todayCompletedHabits = [];
    notifyListeners();
    await loadTodayHabitsFromStorage();
    await fetchStudentDashboard(silent: true);
  }

  @override
  void dispose() {
    _midnightRefreshTimer?.cancel();
    super.dispose();
  }

  Future<void> loadTodayHabitsFromStorage() async {
    _scheduleMidnightRefresh();
    final prefs = await SharedPreferences.getInstance();
    final currentKey = _todayDateKey;
    _loadedDateKey = currentKey;
    _isTodayRoutineLocked = prefs.getBool(_todayRoutineLockedKey) ?? false;
    final list = prefs.getStringList(_todayRoutineKey);
    if (_isTodayRoutineLocked) {
      _todayCompletedHabits = List<String>.from(_allHabitIds);
    } else {
      _todayCompletedHabits = list ?? [];
    }
    notifyListeners();
  }

  Future<void> _lockTodayRoutine() async {
    _loadedDateKey = _todayDateKey;
    _isTodayRoutineLocked = true;
    _todayCompletedHabits = List<String>.from(_allHabitIds);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_todayRoutineKey, _todayCompletedHabits);
    await prefs.setBool(_todayRoutineLockedKey, true);
  }

  Future<String?> toggleHabit(String habitId) async {
    _ensureCurrentDayInMemory();
    if (isTodayRoutineCompleted) {
      return 'Daily routine already completed for today!';
    }
    final updated = List<String>.from(_todayCompletedHabits);
    if (updated.contains(habitId)) {
      updated.remove(habitId);
    } else {
      updated.add(habitId);
    }
    _todayCompletedHabits = updated;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_todayRoutineKey, updated);
    notifyListeners();

    // If all 6 habits completed (mindset, goal_card, affirmations, write_goals, social_media, connect_within), sync to backend
    if (updated.length >= _allHabitIds.length) {
      return await _syncRoutineWithBackend(updated);
    }
    return null;
  }

  /// Complete all 6 habits at once and sync with backend routine API
  Future<String?> completeAllHabits() async {
    _ensureCurrentDayInMemory();
    if (isTodayRoutineCompleted) {
      return 'Daily routine already completed for today!';
    }
    _todayCompletedHabits = List<String>.from(_allHabitIds);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_todayRoutineKey, _todayCompletedHabits);
    notifyListeners();

    return await _syncRoutineWithBackend(_todayCompletedHabits);
  }

  List<WeekStatusItem> _markTodayCompletedInWeekStatus(
      List<WeekStatusItem> current) {
    const weekdayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final todayName = weekdayNames[DateTime.now().weekday - 1];
    if (current.isEmpty) {
      return [
        WeekStatusItem(
          dayName: todayName,
          status: 'completed',
          isToday: true,
        ),
      ];
    }
    var updatedToday = false;
    final next = current.map((w) {
      if (w.isToday ||
          w.dayName.trim().toLowerCase().startsWith(todayName.toLowerCase())) {
        updatedToday = true;
        return WeekStatusItem(
          dayName: w.dayName.isNotEmpty ? w.dayName : todayName,
          status: 'completed',
          isToday: true,
        );
      }
      return w;
    }).toList();
    if (!updatedToday) {
      next.add(WeekStatusItem(
        dayName: todayName,
        status: 'completed',
        isToday: true,
      ));
    }
    return next;
  }

  StudentStats _copyStatsWith(
    StudentStats base, {
    int? points,
    int? streak,
    List<WeekStatusItem>? weekStatus,
  }) {
    final pts = points ?? base.points;
    return StudentStats(
      points: pts,
      xpPoints: pts,
      streak: streak ?? base.streak,
      membershipLevel: base.membershipLevel,
      rank: base.rank,
      membershipExpiresAt: base.membershipExpiresAt,
      isExpired: base.isExpired,
      daysRemaining: base.daysRemaining,
      currentTier: base.currentTier,
      levelTiers: base.levelTiers,
      weekStatus: weekStatus ?? base.weekStatus,
      skills: base.skills,
      badges: base.badges,
      portfolios: base.portfolios,
      milestones: base.milestones,
      salesRecords: base.salesRecords,
      courses: base.courses,
      allCourses: base.allCourses,
      notifications: base.notifications,
      communityWins: base.communityWins,
      nextGoal: base.nextGoal,
    );
  }

  Future<void> markAllNotificationsRead() async {
    final current = _stats;
    if (current != null && current.notifications.isNotEmpty) {
      final hasUnread = current.notifications.any((n) {
        if (n is Map) {
          return n['isRead'] != true && n['read'] != true;
        }
        return false;
      });
      if (hasUnread) {
        final updatedNotifications = current.notifications.map((n) {
          if (n is Map) {
            return {
              ...Map<String, dynamic>.from(n),
              'isRead': true,
              'read': true,
            };
          }
          return n;
        }).toList();

        _stats = StudentStats(
          points: current.points,
          xpPoints: current.xpPoints,
          streak: current.streak,
          membershipLevel: current.membershipLevel,
          rank: current.rank,
          membershipExpiresAt: current.membershipExpiresAt,
          isExpired: current.isExpired,
          daysRemaining: current.daysRemaining,
          currentTier: current.currentTier,
          levelTiers: current.levelTiers,
          weekStatus: current.weekStatus,
          skills: current.skills,
          badges: current.badges,
          portfolios: current.portfolios,
          milestones: current.milestones,
          salesRecords: current.salesRecords,
          courses: current.courses,
          allCourses: current.allCourses,
          notifications: updatedNotifications,
          communityWins: current.communityWins,
          nextGoal: current.nextGoal,
        );
        notifyListeners();
      }
    }

    try {
      await ApiClient.post(Endpoints.markNotificationsRead, body: {});
    } catch (_) {}
  }

  Future<String?> _syncRoutineWithBackend(List<String> habits) async {
    try {
      final now = DateTime.now();
      final dateStr =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      final response = await ApiClient.post(
        Endpoints.studentRoutine,
        body: {
          'completedHabits': habits,
          'habits': habits,
          'allCompleted': habits.length >= 6,
          'date': dateStr,
        },
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);

        // Set proper response data directly into _stats if available
        var updatedStatsFromResponse = false;
        if (data is Map<String, dynamic>) {
          final Map<String, dynamic>? statsPayload =
              data['stats'] is Map<String, dynamic>
                  ? data['stats'] as Map<String, dynamic>
                  : (data['data'] is Map<String, dynamic> &&
                          data['data']['stats'] is Map<String, dynamic>
                      ? data['data']['stats'] as Map<String, dynamic>
                      : (data['data'] is Map<String, dynamic> &&
                              ((data['data'] as Map)
                                      .containsKey('membershipLevel') ||
                                  (data['data'] as Map).containsKey('weekStatus'))
                          ? data['data'] as Map<String, dynamic>
                          : null));

          if (statsPayload != null) {
            final parsed = StudentStats.fromJson(statsPayload);
            _stats = _copyStatsWith(
              parsed,
              weekStatus: _markTodayCompletedInWeekStatus(parsed.weekStatus),
            );
            updatedStatsFromResponse = true;
          } else {
            final src = data['data'] is Map<String, dynamic>
                ? data['data'] as Map<String, dynamic>
                : data;
            final newPoints =
                src['points'] ?? src['xpPoints'] ?? src['newPoints'] ?? src['totalPoints'];
            final newStreak = src['streak'] ?? src['newStreak'];
            if (_stats != null && (newPoints != null || newStreak != null)) {
              final pts = newPoints is int
                  ? newPoints
                  : (int.tryParse(newPoints?.toString() ?? '') ??
                      _stats!.points);
              final stk = newStreak is int
                  ? newStreak
                  : (int.tryParse(newStreak?.toString() ?? '') ??
                      _stats!.streak);
              _stats = _copyStatsWith(
                _stats!,
                points: pts,
                streak: stk,
                weekStatus: _markTodayCompletedInWeekStatus(_stats!.weekStatus),
              );
              updatedStatsFromResponse = true;
            }
          }
        }

        if (!updatedStatsFromResponse &&
            _stats != null &&
            !_isTodayRoutineLocked) {
          final alreadyCompletedToday = _stats!.weekStatus
              .any((w) => w.isToday && w.status.toLowerCase() == 'completed');
          _stats = _copyStatsWith(
            _stats!,
            points: alreadyCompletedToday ? _stats!.points : _stats!.points + 10,
            streak: alreadyCompletedToday ? _stats!.streak : _stats!.streak + 1,
            weekStatus: _markTodayCompletedInWeekStatus(_stats!.weekStatus),
          );
        }
        await _lockTodayRoutine();
        notifyListeners();

        // Silently refresh full stats from backend to keep everything synchronized
        await fetchStudentDashboard(silent: true);

        return (data is Map && data['message'] != null)
            ? data['message'].toString()
            : '🎉 Daily 6-step routine completed! +10 XP earned!';
      } else if (response.statusCode >= 400) {
        try {
          final errData = jsonDecode(response.body);
          if (errData is Map && errData['message'] != null) {
            final errMsg = errData['message'].toString();
            if (errMsg.toLowerCase().contains('already')) {
              await _lockTodayRoutine();
              notifyListeners();
            }
            return errMsg;
          }
        } catch (_) {}
        return 'Could not sync daily routine. Please try again.';
      }
    } catch (e) {
      debugPrint('Routine API sync error: $e');
      return 'Could not sync daily routine. Check your connection.';
    }
    return null;
  }

  // Sales Records for Northstar (+100 XP on backend)
  Future<bool> addSale({
    required num amount,
    required String productName,
    required String date,
    String? imageUrl,
  }) async {
    try {
      final body = <String, dynamic>{
        'amount': amount,
        'productName': productName,
        'date': date,
        if (imageUrl != null && imageUrl.trim().isNotEmpty)
          'imageUrl': imageUrl.trim(),
      };
      final response = await ApiClient.post(
        Endpoints.studentSales,
        body: body,
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        await fetchStudentDashboard(silent: true);
        return true;
      }
    } catch (_) {}
    return false;
  }

  Future<bool> deleteSale(String saleId) async {
    try {
      final response =
          await ApiClient.delete('${Endpoints.studentSales}/$saleId');
      if (response.statusCode == 200) {
        await fetchStudentDashboard(silent: true);
        return true;
      }
    } catch (_) {}
    return false;
  }

  // Portfolio artwork submission
  Future<bool> submitPortfolio({
    required String title,
    required String technique,
    required String imageUrl,
  }) async {
    try {
      final response = await ApiClient.post(
        Endpoints.portfolio,
        body: {
          'title': title,
          'technique': technique,
          'imageUrl': imageUrl,
        },
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        await fetchStudentDashboard(silent: true);
        return true;
      }
    } catch (_) {}
    return false;
  }
}
