import '../core/api/endpoints.dart';

class WinComment {
  final String author;
  final String text;

  WinComment({required this.author, required this.text});

  factory WinComment.fromJson(Map<String, dynamic> json) {
    return WinComment(
      author: json['author']?.toString() ?? 'Art Student',
      text: json['text']?.toString() ?? '',
    );
  }
}

class CommunityWin {
  final String id;
  final String studentName;
  final String? studentLevel;
  final String title;
  final String achievement;
  final String? amount;
  final String? image;
  final int likes;
  final bool likedByMe;
  final List<WinComment> comments;
  final String? badge;
  final String timeAgo;
  final String? createdAt;

  String get authorName => studentName;
  String? get imageUrl => normalizedImageUrl ?? image;
  String get content => achievement;
  int get commentsCount => comments.length;

  String? get normalizedImageUrl {
    if (image == null || image!.isEmpty) return null;
    final img = image!.trim().replaceAll('\\', '/');
    if (img.startsWith('data:image/')) return img;
    final serverBase = Endpoints.serverBaseUrl;
    if (img.startsWith('http://localhost:5000') || img.startsWith('https://localhost:5000')) {
      return img.replaceFirst(RegExp(r'^https?://localhost:5000'), serverBase);
    }
    if (img.startsWith('http://127.0.0.1:5000') || img.startsWith('https://127.0.0.1:5000')) {
      return img.replaceFirst(RegExp(r'^https?://127.0.0.1:5000'), serverBase);
    }
    if (img.startsWith('/')) {
      return '$serverBase$img';
    }
    if (!img.startsWith('http://') && !img.startsWith('https://')) {
      return '$serverBase/$img';
    }
    return img;
  }

  CommunityWin({
    required this.id,
    required this.studentName,
    this.studentLevel,
    required this.title,
    required this.achievement,
    this.amount,
    this.image,
    this.likes = 0,
    this.likedByMe = false,
    this.comments = const [],
    this.badge,
    this.timeAgo = 'Recently',
    this.createdAt,
  });

  CommunityWin copyWith({
    int? likes,
    bool? likedByMe,
    List<WinComment>? comments,
  }) {
    return CommunityWin(
      id: id,
      studentName: studentName,
      studentLevel: studentLevel,
      title: title,
      achievement: achievement,
      amount: amount,
      image: image,
      likes: likes ?? this.likes,
      likedByMe: likedByMe ?? this.likedByMe,
      comments: comments ?? this.comments,
      badge: badge,
      timeAgo: timeAgo,
      createdAt: createdAt,
    );
  }

  factory CommunityWin.fromJson(Map<String, dynamic> json) {
    List<WinComment> commentList = [];
    if (json['comments'] is List) {
      commentList = (json['comments'] as List)
          .map((c) => WinComment.fromJson(c as Map<String, dynamic>))
          .toList();
    }
    return CommunityWin(
      id: json['id']?.toString() ?? '',
      studentName: json['studentName']?.toString() ?? json['student']?['name']?.toString() ?? 'Artist',
      studentLevel: json['studentLevel']?.toString() ?? json['student']?['membershipLevel']?.toString(),
      title: json['title']?.toString() ?? json['achievement']?.toString() ?? 'Win',
      achievement: json['achievement']?.toString() ?? json['title']?.toString() ?? '',
      amount: json['amount']?.toString() ?? json['salesAmount']?.toString(),
      image: json['image']?.toString() ?? json['imageUrl']?.toString(),
      likes: json['likes'] is int ? json['likes'] : (int.tryParse(json['likes']?.toString() ?? '') ?? 0),
      likedByMe: json['likedByMe'] == true,
      comments: commentList,
      badge: json['badge']?.toString(),
      timeAgo: json['timeAgo']?.toString() ?? 'Recently',
      createdAt: json['createdAt']?.toString(),
    );
  }
}
