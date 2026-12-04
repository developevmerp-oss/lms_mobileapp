import 'dart:convert';
import 'package:flutter/material.dart';
import '../core/api/api_client.dart';
import '../core/api/endpoints.dart';
import '../models/community_win_model.dart';

class CommunityProvider with ChangeNotifier {
  List<CommunityWin> _wins = [];
  bool _isLoading = false;
  String? _errorMessage;
  final Set<String> _likingWinIds = {};

  List<CommunityWin> get wins => _wins;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> fetchWins({bool silent = false}) async {
    if (!silent) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      final response = await ApiClient.get(Endpoints.communityWins);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data is List) {
          _wins = data.map((w) => CommunityWin.fromJson(w as Map<String, dynamic>)).toList();
        } else if (data is Map && data['data'] is List) {
          _wins = (data['data'] as List).map((w) => CommunityWin.fromJson(w as Map<String, dynamic>)).toList();
        }
      } else {
        _errorMessage = 'Failed to load community wins (${response.statusCode})';
      }
    } catch (e) {
      _errorMessage = 'Could not load community feed. Check your connection.';
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<bool> postWin({
    required String title,
    required String achievement,
    String? salesAmount,
    String? technique,
    String? imageUrl,
  }) async {
    try {
      final response = await ApiClient.post(
        Endpoints.communityWins,
        body: {
          'title': title,
          'achievement': achievement,
          if (salesAmount != null && salesAmount.isNotEmpty) 'salesAmount': salesAmount,
          if (technique != null && technique.isNotEmpty) 'technique': technique,
          if (imageUrl != null && imageUrl.isNotEmpty) 'imageUrl': imageUrl,
        },
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        await fetchWins();
        return true;
      }
    } catch (_) {}
    return false;
  }

  Future<void> likeWin(String winId) async {
    if (_likingWinIds.contains(winId)) return;
    final index = _wins.indexWhere((w) => w.id == winId);
    if (index == -1) return;

    final previous = _wins[index];
    final nextLiked = !previous.likedByMe;
    final nextLikes = (previous.likes + (nextLiked ? 1 : -1)).clamp(0, 1 << 30);

    _likingWinIds.add(winId);
    _wins[index] = previous.copyWith(
      likedByMe: nextLiked,
      likes: nextLikes,
    );
    notifyListeners();

    try {
      final response = await ApiClient.post('${Endpoints.communityWins}/$winId/like');
      if (response.statusCode == 200 || response.statusCode == 201) {
        try {
          final decoded = jsonDecode(response.body);
          final payload = decoded is Map<String, dynamic>
              ? (decoded['data'] is Map<String, dynamic>
                  ? decoded['data'] as Map<String, dynamic>
                  : decoded)
              : null;
          if (payload != null) {
            final currentIndex = _wins.indexWhere((w) => w.id == winId);
            if (currentIndex != -1) {
              final serverLikes = payload['likes'];
              final serverLiked = payload['likedByMe'];
              final parsedLikes = serverLikes is int
                  ? serverLikes
                  : int.tryParse(serverLikes?.toString() ?? '');
              _wins[currentIndex] = _wins[currentIndex].copyWith(
                likes: parsedLikes ?? _wins[currentIndex].likes,
                likedByMe: serverLiked is bool
                    ? serverLiked
                    : _wins[currentIndex].likedByMe,
              );
              notifyListeners();
            }
          }
        } catch (_) {}
      } else {
        final currentIndex = _wins.indexWhere((w) => w.id == winId);
        if (currentIndex != -1) {
          _wins[currentIndex] = previous;
          notifyListeners();
        }
      }
    } catch (_) {
      final currentIndex = _wins.indexWhere((w) => w.id == winId);
      if (currentIndex != -1) {
        _wins[currentIndex] = previous;
        notifyListeners();
      }
    } finally {
      _likingWinIds.remove(winId);
    }
  }

  Future<bool> commentWin(String winId, String text) async {
    try {
      final response = await ApiClient.post(
        '${Endpoints.communityWins}/$winId/comment',
        body: {'text': text},
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        await fetchWins();
        return true;
      }
    } catch (_) {}
    return false;
  }
}
