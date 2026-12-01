import '../core/api/endpoints.dart';

class Chapter {
  final String id;
  final String title;
  final String? videoUrl;
  final String? pdfUrl;
  final int order;
  final String duration;
  final bool isCompleted;

  Chapter({
    required this.id,
    required this.title,
    this.videoUrl,
    this.pdfUrl,
    this.order = 0,
    this.duration = '15 mins',
    this.isCompleted = false,
  });

  factory Chapter.fromJson(Map<String, dynamic> json) {
    return Chapter(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      videoUrl: json['videoUrl']?.toString(),
      pdfUrl: json['pdfUrl']?.toString(),
      order: json['order'] is int ? json['order'] : (int.tryParse(json['order']?.toString() ?? '') ?? 0),
      duration: json['duration']?.toString() ?? '15 mins',
      isCompleted: json['isCompleted'] == true,
    );
  }
}

class Course {
  final String id;
  final String title;
  final String description;
  final String? image;
  final String? flyerImage;
  final String? levelCode; // 'L0', 'L1', 'L2', 'L3', or 'NONE'/null for standalone
  final int order;
  final String? price;
  final bool offerActive;
  final String? discountType;
  final num? discountValue;
  final String? offerStartDate;
  final String? offerEndDate;
  final String? validityStartDate;
  final String? validityEndDate;
  final int? validityMonths;
  final bool isPublished;
  final List<Chapter> chapters;

  Course({
    required this.id,
    required this.title,
    required this.description,
    this.image,
    this.flyerImage,
    this.levelCode,
    this.order = 0,
    this.price,
    this.offerActive = false,
    this.discountType,
    this.discountValue,
    this.offerStartDate,
    this.offerEndDate,
    this.validityStartDate,
    this.validityEndDate,
    this.validityMonths,
    this.isPublished = true,
    this.chapters = const [],
  });

  String get level => levelCode ?? 'L1';
  bool get isLocked => false;
  double get progress => 0.0;

  /// Returns the most suitable, fully qualified image URL (flyer or course artwork)
  String get displayImageUrl {
    if (flyerImage != null && flyerImage!.trim().isNotEmpty) {
      return normalizeImageUrl(flyerImage);
    }
    if (image != null && image!.trim().isNotEmpty) {
      return normalizeImageUrl(image);
    }
    return '';
  }

  /// Normalizes any raw image value (Map, relative path, or URL) into a full valid URL
  static String normalizeImageUrl(dynamic raw) {
    if (raw == null) return '';
    String url = '';
    if (raw is Map) {
      url = (raw['url'] ??
              raw['secure_url'] ??
              raw['src'] ??
              raw['path'] ??
              raw['uri'] ??
              '')
          .toString()
          .trim();
    } else {
      url = raw.toString().trim();
    }
    if (url.isEmpty || url == 'null' || url == 'undefined') return '';
    if (url.startsWith('http://') || url.startsWith('https://')) {
      if ((url.contains('localhost:5000') || url.contains('127.0.0.1:5000')) &&
          Endpoints.serverBaseUrl.isNotEmpty &&
          !Endpoints.serverBaseUrl.contains('localhost:5000')) {
        return url.replaceFirst(
            RegExp(r'https?://(localhost|127\.0\.0\.1):5000'),
            Endpoints.serverBaseUrl);
      }
      return url;
    }
    if (url.startsWith('//')) return 'https:$url';

    final serverBase = Endpoints.serverBaseUrl.isNotEmpty
        ? Endpoints.serverBaseUrl
        : 'https://lms-backend-qpis.onrender.com';

    if (url.startsWith('/')) {
      return '$serverBase$url';
    }
    if (url.startsWith('uploads/') || url.startsWith('images/') || url.startsWith('courses/')) {
      return '$serverBase/$url';
    }
    if (url.contains('.') && !url.contains('://')) {
      return '$serverBase/$url';
    }
    return url;
  }

  /// Scans all standard image keys returned by the API
  static String resolveImageFromMap(Map<String, dynamic> json) {
    for (final key in [
      'image',
      'imageUrl',
      'thumbnail',
      'thumbnailUrl',
      'flyerImage',
      'flyerImageUrl',
      'coverImage',
      'coverImageUrl',
      'banner',
      'bannerUrl',
      'poster',
      'posterUrl',
      'photoUrl',
    ]) {
      final val = json[key];
      if (val != null) {
        final normalized = normalizeImageUrl(val);
        if (normalized.isNotEmpty) return normalized;
      }
    }
    // Check nested course or UserCourse objects
    if (json['course'] is Map<String, dynamic>) {
      final nested = resolveImageFromMap(json['course'] as Map<String, dynamic>);
      if (nested.isNotEmpty) return nested;
    }
    if (json['UserCourse'] is Map<String, dynamic>) {
      final nested = resolveImageFromMap(json['UserCourse'] as Map<String, dynamic>);
      if (nested.isNotEmpty) return nested;
    }
    if (json['userCourse'] is Map<String, dynamic>) {
      final nested = resolveImageFromMap(json['userCourse'] as Map<String, dynamic>);
      if (nested.isNotEmpty) return nested;
    }
    return '';
  }

  String get validityDurationLabel {
    if (validityMonths != null && validityMonths! > 0) {
      if (validityMonths == 1) return '1 Month Access';
      if (validityMonths == 3) return '3 Months Access';
      if (validityMonths == 6) return '6 Months Access';
      if (validityMonths == 12) return '1 Year Access';
      if (validityMonths == 36) return '3 Years Access';
      return '$validityMonths Months Access';
    }
    return 'Lifetime Access';
  }

  static String? _resolveLevelCodeFromJson(Map<String, dynamic> data) {
    const keys = [
      'levelCode',
      'requiredLevel',
      'level',
      'tier',
      'membershipLevel',
    ];
    for (final key in keys) {
      final val = data[key];
      if (val == null) continue;
      if (val is Map) {
        final nested = (val['code'] ?? val['levelCode'] ?? val['name'] ?? '')
            .toString()
            .trim();
        if (nested.isNotEmpty) return nested;
        continue;
      }
      final str = val.toString().trim();
      if (str.isNotEmpty) return str;
    }
    return null;
  }

  factory Course.fromJson(Map<String, dynamic> json) {
    final courseData = json['course'] is Map<String, dynamic>
        ? (Map<String, dynamic>.from(json['course'] as Map<String, dynamic>)..addAll(json))
        : json;

    final rawChapters = courseData['chapters'] ??
        courseData['lessons'] ??
        courseData['curriculum'] ??
        courseData['modules'];
    List<Chapter> chapList = [];
    if (rawChapters is List) {
      chapList = rawChapters
          .whereType<Map>()
          .map((c) => Chapter.fromJson(Map<String, dynamic>.from(c)))
          .toList();
    }

    final resolvedImg = Course.resolveImageFromMap(courseData);
    final rawFlyer = courseData['flyerImage'] ?? courseData['flyerImageUrl'] ?? courseData['poster'] ?? courseData['posterUrl'];
    final resolvedFlyer = rawFlyer != null ? normalizeImageUrl(rawFlyer) : resolvedImg;

    return Course(
      id: courseData['id']?.toString() ?? courseData['_id']?.toString() ?? '',
      title: courseData['title']?.toString() ?? courseData['name']?.toString() ?? '',
      description: courseData['description']?.toString() ?? courseData['shortDescription']?.toString() ?? '',
      image: resolvedImg.isNotEmpty ? resolvedImg : null,
      flyerImage: resolvedFlyer.isNotEmpty ? resolvedFlyer : (resolvedImg.isNotEmpty ? resolvedImg : null),
      levelCode: _resolveLevelCodeFromJson(courseData),
      order: courseData['order'] is int ? courseData['order'] : (int.tryParse(courseData['order']?.toString() ?? '') ?? 0),
      price: courseData['price']?.toString(),
      offerActive: courseData['offerActive'] == true,
      discountType: courseData['discountType']?.toString(),
      discountValue: courseData['discountValue'] is num ? courseData['discountValue'] : num.tryParse(courseData['discountValue']?.toString() ?? ''),
      offerStartDate: courseData['offerStartDate']?.toString(),
      offerEndDate: courseData['offerEndDate']?.toString(),
      validityStartDate: courseData['validityStartDate']?.toString(),
      validityEndDate: courseData['validityEndDate']?.toString(),
      validityMonths: courseData['validityMonths'] is int ? courseData['validityMonths'] : int.tryParse(courseData['validityMonths']?.toString() ?? ''),
      isPublished: courseData['isPublished'] != false,
      chapters: chapList,
    );
  }
}
