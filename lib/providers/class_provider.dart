import 'dart:convert';
import 'package:flutter/material.dart';
import '../core/api/api_client.dart';
import '../core/api/endpoints.dart';
import '../models/live_class_model.dart';

class ClassProvider with ChangeNotifier {
  List<LiveClass> _classes = [];
  List<LiveClass> _webinars = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<LiveClass> get classes => _classes;
  List<LiveClass> get webinars => _webinars;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  bool _isUpcomingItem(LiveClass c) {
    final s = c.status.trim().toLowerCase();
    if (s == 'live') return true;
    if (s == 'completed' || s == 'ended' || s == 'cancelled') return false;
    try {
      final date = DateTime.parse(c.scheduledAt);
      final end = date.add(Duration(minutes: c.durationMinutes));
      return end.isAfter(DateTime.now());
    } catch (_) {
      return c.isWebinar;
    }
  }

  List<LiveClass> get upcomingClasses {
    final list = _classes.where(_isUpcomingItem).toList()
      ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    return list;
  }

  List<LiveClass> get upcomingWebinars {
    final list = _webinars.where(_isUpcomingItem).toList()
      ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    return list;
  }

  List<LiveClass> get pastClasses =>
      _classes.where((c) => !_isUpcomingItem(c)).toList();

  List<LiveClass> get upcomingAll {
    final combined = [
      ..._classes.where(_isUpcomingItem),
      ..._webinars.where(_isUpcomingItem),
    ];
    combined.sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    return combined;
  }

  List<LiveClass> get pastAll {
    final combined = [
      ..._classes.where((c) => !_isUpcomingItem(c)),
      ..._webinars.where((c) => !_isUpcomingItem(c)),
    ];
    combined.sort((a, b) => b.scheduledAt.compareTo(a.scheduledAt));
    return combined;
  }

  List<LiveClass> _parseList(dynamic raw, {bool isWebinar = false}) {
    dynamic list;
    if (raw is List) {
      list = raw;
    } else if (raw is Map) {
      list = raw['data'] ??
          raw['classes'] ??
          raw['events'] ??
          raw['webinars'] ??
          raw['items'];
      if (list is Map) {
        list = list['classes'] ??
            list['events'] ??
            list['webinars'] ??
            list['data'] ??
            list['items'];
      }
    }
    if (list is! List) return const [];
    return list
        .whereType<Map>()
        .where((c) => c['isActive'] != false)
        .map(
          (c) => LiveClass.fromJson(
            Map<String, dynamic>.from(c),
            isWebinar: isWebinar,
          ),
        )
        .toList();
  }

  Future<void> fetchClasses() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await ApiClient.get(Endpoints.classes);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        _classes = _parseList(data);
      } else {
        _errorMessage = 'Failed to load classes (${response.statusCode})';
      }
    } catch (e) {
      _errorMessage = 'Could not load classes. Check your connection.';
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Fetch both live classes (/classes) and webinars (/webinar/events) together.
  Future<void> fetchClassesAndWebinars() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final errors = <String>[];
    try {
      final results = await Future.wait([
        ApiClient.get(Endpoints.classes).catchError((e) => throw e),
        ApiClient.get(Endpoints.webinarEvents).catchError((e) => throw e),
      ].map((f) async {
        try {
          return await f;
        } catch (_) {
          return null;
        }
      }));

      final classesRes = results[0];
      final webinarsRes = results[1];

      if (classesRes != null && classesRes.statusCode == 200) {
        _classes = _parseList(jsonDecode(classesRes.body));
      } else if (classesRes != null) {
        errors.add('Classes (${classesRes.statusCode})');
      } else {
        errors.add('Classes unreachable');
      }

      if (webinarsRes != null && webinarsRes.statusCode == 200) {
        _webinars = _parseList(
          jsonDecode(webinarsRes.body),
          isWebinar: true,
        );
      } else if (webinarsRes != null) {
        errors.add('Webinars (${webinarsRes.statusCode})');
      } else {
        errors.add('Webinars unreachable');
      }

      if (errors.length == 2) {
        _errorMessage = 'Could not load live classes or webinars.';
      } else if (errors.isNotEmpty) {
        _errorMessage = 'Partial load issue: ${errors.join(', ')}';
      }
      debugPrint(
          '[ClassProvider] Loaded classes=${_classes.length}, webinars=${_webinars.length}');
    } catch (_) {
      _errorMessage = 'Could not load classes and webinars. Check your connection.';
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Join class to record attendance (+50 XP) and retrieve meetingUrl
  Future<String?> joinClass(String classId, {String? fallbackUrl}) async {
    try {
      final response = await ApiClient.post(Endpoints.classJoin(classId));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        await fetchClasses(); // refresh attended state
        return data['meetingUrl']?.toString() ?? fallbackUrl;
      }
    } catch (_) {}
    return fallbackUrl;
  }
}
