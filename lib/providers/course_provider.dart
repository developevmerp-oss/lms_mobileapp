import 'dart:convert';
import 'package:flutter/material.dart';
import '../core/api/api_client.dart';
import '../core/api/endpoints.dart';
import '../core/utils/level_helper.dart';
import '../models/course_model.dart';
import '../models/student_stats_model.dart';

class CourseProvider with ChangeNotifier {
  List<Course> _courses = [];
  List<Course> _filteredCourses = [];
  Course? _selectedCourse;
  String _selectedLevel = 'All';
  bool _isLoading = false;
  String? _errorMessage;
  Future<void>? _inFlightCourses;

  List<Course> get courses =>
      _filteredCourses.isNotEmpty || _selectedLevel != 'All'
          ? _filteredCourses
          : _courses;
  Course? get selectedCourse => _selectedCourse;
  String get selectedLevel => _selectedLevel;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> fetchCourses({
    String? level,
    String? access,
    bool forceRefresh = false,
  }) {
    if (!forceRefresh && _inFlightCourses != null) return _inFlightCourses!;
    _inFlightCourses = _fetchCoursesImpl(
      level: level,
      access: access,
      forceRefresh: forceRefresh,
    ).whenComplete(() => _inFlightCourses = null);
    return _inFlightCourses!;
  }

  Future<void> _fetchCoursesImpl({
    String? level,
    String? access,
    bool forceRefresh = false,
  }) async {
    if (_courses.isEmpty || forceRefresh) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      final queryParams = <String, String>{};
      if (level != null &&
          level.trim().isNotEmpty &&
          level.trim().toUpperCase() != 'ALL') {
        queryParams['level'] = level.trim();
      }
      if (access != null &&
          access.trim().isNotEmpty &&
          access.trim().toUpperCase() != 'ALL') {
        queryParams['access'] = access.trim();
      }
      final url = queryParams.isEmpty
          ? Endpoints.courses
          : Uri.parse(Endpoints.courses)
              .replace(queryParameters: queryParams)
              .toString();

      final response = await ApiClient.get(url);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        List<dynamic>? rawList;
        if (data is List) {
          rawList = data;
        } else if (data is Map) {
          if (data['courses'] is List) {
            rawList = data['courses'];
          } else if (data['data'] is List) {
            rawList = data['data'];
          } else if (data['data'] is Map && data['data']['courses'] is List) {
            rawList = data['data']['courses'];
          }
        }
        if (rawList != null) {
          _courses = rawList
              .whereType<Map>()
              .map((c) => Course.fromJson(Map<String, dynamic>.from(c)))
              .toList();
          _applyFilter();
        }
      } else {
        _errorMessage = 'Failed to load courses (${response.statusCode})';
      }
    } catch (e) {
      _errorMessage = 'Could not load courses. Check your connection.';
    }

    _isLoading = false;
    notifyListeners();
  }

  void filterByLevel(String level) {
    _selectedLevel = level;
    _applyFilter();
    notifyListeners();
  }

  void _applyFilter() {
    if (_selectedLevel == 'All') {
      _filteredCourses = List.from(_courses);
    } else {
      _filteredCourses = _courses
          .where(
              (c) => c.levelCode?.toUpperCase() == _selectedLevel.toUpperCase())
          .toList();
    }
  }

  Future<Course?> fetchCourseById(String id) async {
    try {
      final response = await ApiClient.get(Endpoints.courseDetail(id));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final map = (data is Map && data['course'] is Map)
            ? data['course']
            : (data is Map && data['data'] is Map ? data['data'] : data);
        if (map is Map<String, dynamic>) {
          final course = Course.fromJson(map);
          _selectedCourse = course;
          notifyListeners();
          return course;
        }
      }
    } catch (_) {}
    return null;
  }

  void selectCourse(Course course) {
    _selectedCourse = course;
    notifyListeners();
  }

  /// Level-wise & direct-enrollment course unlock check:
  /// - L0 -> L0 only
  /// - L1 -> L0 + L1
  /// - L2 -> L0 + L1 + L2
  /// - L3 / L3+ -> L0 + L1 + L2 + L3
  /// - Individual/Standalone -> only if directly enrolled/purchased & not expired
  bool isCourseUnlocked(Course course, StudentStats? stats, String? userLevel) {
    // 1. Direct enrollment / purchase check (from /api/dashboard/student)
    if (stats != null) {
      for (final sc in stats.courses) {
        if (sc is Map) {
          final scId = (sc['id'] ?? sc['courseId'])?.toString().toLowerCase();
          if (scId == course.id.toString().toLowerCase()) {
            if (sc['isLocked'] == true || sc['locked'] == true) {
              break;
            }
            final uc = sc['UserCourse'] ?? sc['userCourse'];
            final hasDirectPurchase = uc is Map ||
                sc['isEnrolled'] == true ||
                sc['enrolled'] == true ||
                sc['purchased'] == true;
            if (hasDirectPurchase) {
              if (uc is Map && uc['expiresAt'] != null) {
                final exp = DateTime.tryParse(uc['expiresAt'].toString());
                if (exp != null && exp.isBefore(DateTime.now())) {
                  return false; // Enrollment validity expired
                }
              }
              return true;
            }
          }
        }
      }
      if (stats.isExpired) return false;
    }

    // 2. Standalone course (without level tier) requires direct purchase
    final lvl = (course.levelCode ?? '').trim().toUpperCase();
    if (lvl.isEmpty || lvl == 'NONE' || lvl == 'STANDALONE') {
      return false;
    }

    // 3. Level-wise membership check (L0 <= L1 <= L2 <= L3 <= L3+)
    final effectiveLevel = LevelHelper.resolveEffectiveLevel(
      stats: stats,
      userLevel: userLevel,
    );
    final studentLevelCode = LevelHelper.getLevelCode(effectiveLevel);
    if (studentLevelCode == 'GENERAL') return false;

    final studentRankNum = LevelHelper.getLevelOrder(studentLevelCode);
    final requiredCode = LevelHelper.getLevelCode(lvl);
    final requiredNum = LevelHelper.getLevelOrder(requiredCode);
    if (requiredNum < 0) return false;
    return studentRankNum >= requiredNum;
  }
}
