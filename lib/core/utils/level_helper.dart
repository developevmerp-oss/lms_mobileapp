import '../../models/student_stats_model.dart';

class LevelHelper {
  static const Map<String, int> hierarchy = {
    'GENERAL': -1,
    'L0': 0,
    'L1': 1,
    'L2': 2,
    'L3': 3,
    'L3+': 4,
  };

  /// Mirror of getLevelCode in StudentNav.tsx & xpHelper.ts
  static String getLevelCode(String? levelName, [int points = 0]) {
    final raw = (levelName ?? '').toUpperCase().trim();
    if (raw.isEmpty || raw.contains('GENERAL')) return 'GENERAL';

    // Normalize "LEVEL 3", "LEVEL-3", "LEVEL3" -> "L3"
    final normalized = raw.replaceAll(RegExp(r'LEVEL[\s\-_]*'), 'L');

    if (normalized == 'L3+' ||
        normalized.contains('L3+') ||
        normalized.contains('MASTERS') ||
        normalized.contains('PILES')) {
      return 'L3+';
    }
    if (normalized == 'L3' ||
        normalized.contains('L3') ||
        normalized.contains('DIAMOND') ||
        normalized.contains('RENAISSANCE')) {
      return 'L3';
    }
    if (normalized == 'L2' ||
        normalized.contains('L2') ||
        normalized.contains('GOLD') ||
        normalized.contains('MASTER')) {
      return 'L2';
    }
    if (normalized == 'L1' ||
        normalized.contains('L1') ||
        normalized.contains('SILVER') ||
        normalized.contains('EXPLORE')) {
      return 'L1';
    }
    if (normalized == 'L0' ||
        normalized.contains('L0') ||
        normalized.contains('FAST TRACK') ||
        normalized.contains('FAST START') ||
        normalized.contains('BRONZE')) {
      return 'L0';
    }

    if (raw == '3' || raw.contains('3')) return 'L3';
    if (raw == '2' || raw.contains('2')) return 'L2';
    if (raw == '1' || raw.contains('1')) return 'L1';
    if (raw == '0' || raw.contains('0')) return 'L0';

    return 'GENERAL';
  }

  /// Resolves the student's active level from `/api/dashboard/student` and `/api/auth/me`
  /// responses, mirroring StudentNav.tsx and respecting membership expiry.
  static String resolveEffectiveLevel({
    StudentStats? stats,
    String? userLevel,
    String? userRank,
  }) {
    if (stats?.isExpired == true) return 'GENERAL';

    final primaryCandidates = <String?>[
      stats?.currentTier?.code,
      stats?.membershipLevel,
      userLevel,
    ];

    for (final cand in primaryCandidates) {
      if (cand != null && cand.trim().isNotEmpty) {
        if (getLevelCode(cand) != 'GENERAL') {
          return cand.trim();
        }
      }
    }

    for (final cand in primaryCandidates) {
      if (cand != null && cand.trim().isNotEmpty) {
        return cand.trim();
      }
    }

    final fallbackRanks = <String?>[stats?.rank, userRank];
    for (final cand in fallbackRanks) {
      if (cand != null && cand.trim().isNotEmpty) {
        return cand.trim();
      }
    }
    return 'GENERAL';
  }

  static bool isGeneral(String? level) => getLevelCode(level) == 'GENERAL';

  static bool isL0Accessible(String? level) => !isGeneral(level);

  static bool isEventsAccessible(String? level) {
    final code = getLevelCode(level);
    return code == 'L1' || code == 'L2' || code == 'L3' || code == 'L3+';
  }

  static bool isNorthstarAccessible(String? level) {
    final code = getLevelCode(level);
    return code == 'L3' || code == 'L3+';
  }

  static bool canPostCommunityWin(String? level) {
    final code = getLevelCode(level);
    return code != 'GENERAL' && code != 'L0';
  }

  static bool canEarnXp(String? level) {
    final code = getLevelCode(level);
    return code == 'L1' || code == 'L2' || code == 'L3' || code == 'L3+';
  }

  static bool canRedeemMerchStore(String? level) {
    final code = getLevelCode(level);
    return code == 'L3' || code == 'L3+';
  }

  static int getLevelOrder(String? level) {
    final code = getLevelCode(level);
    return hierarchy[code] ?? -1;
  }
}
