class Endpoints {
  // Active base URL. Automatically resolves between Wi-Fi LAN IP, localhost,
  // and emulator host depending on device connectivity.
  // static String _baseUrl = 'http://192.168.1.4:5000/api';
  static String _baseUrl = 'https://www.ravishingarthub.com/api';

  static String get baseUrl => _baseUrl;

  static set baseUrl(String url) => setBaseUrl(url);

  static void setBaseUrl(String url) {
    var clean = url.trim();
    if (clean.endsWith('/')) {
      clean = clean.substring(0, clean.length - 1);
    }
    if (!clean.endsWith('/api')) {
      clean = '$clean/api';
    }
    _baseUrl = clean;
  }

  static String get serverBaseUrl =>
      _baseUrl.trim().replaceAll(RegExp(r'/api/?$'), '');

  // Auth
  static String get login => '$_baseUrl/auth/login';
  static String get register => '$_baseUrl/auth/register';
  static String get me => '$_baseUrl/auth/me';
  static String get profile => '$_baseUrl/auth/profile';
  static String get forgotPassword => '$_baseUrl/auth/forgot-password';
  static String get resetPassword => '$_baseUrl/auth/reset-password';

  // Dashboard & Student Stats (the primary unified data contract)
  static String get studentDashboard => '$_baseUrl/dashboard/student';
  static String get studentRoutine => '$_baseUrl/dashboard/student/routine';
  static String get studentSales => '$_baseUrl/dashboard/student/sales';
  static String get levels => '$_baseUrl/dashboard/levels';
  static String get offers => '$_baseUrl/dashboard/offers';
  static String get badges => '$_baseUrl/dashboard/badges';
  static String get communityWins => '$_baseUrl/dashboard/community-wins';

  // Courses
  static String get courses => '$_baseUrl/courses';
  static String courseDetail(String id) => '$_baseUrl/courses/$id';

  // Classes & Live Masterclasses
  static String get classes => '$_baseUrl/classes';
  static String classJoin(String id) => '$_baseUrl/classes/$id/join';

  // Webinar Events
  static String get webinarEvents => '$_baseUrl/webinar/events';
  static String webinarRegister(String id) =>
      '$_baseUrl/webinar/events/$id/register';

  // Rewards Store
  static String get rewards => '$_baseUrl/rewards';
  static String rewardRedeem(String id) => '$_baseUrl/rewards/$id/redeem';

  // Leaderboard
  static String get leaderboard => '$_baseUrl/leaderboard';

  // Certificates
  static String get myCertificates => '$_baseUrl/certificates/mine';

  // Portfolio
  static String get portfolio => '$_baseUrl/portfolio';

  // Assignments / Tasks
  static String get studentAssignments => '$_baseUrl/assignments/student';
  static String submitAssignment(String id) => '$_baseUrl/assignments/$id/submit';

  // Payments & Installments
  static String get paymentKey => '$_baseUrl/payments/key';
  static String get createOrder => '$_baseUrl/payments/create-order';
  static String get verifyPayment => '$_baseUrl/payments/verify';
  static String get recordPaymentFailure => '$_baseUrl/payments/record-failure';
  static String get myInstallments => '$_baseUrl/payments/my-installments';

  // Upload
  static String get uploadVideo => '$_baseUrl/upload/video';

  /// Normalizes any backend media reference (Map, relative path, localhost URL,
  /// or data:image base64 URI) into a renderable string using the active host.
  static String resolveMediaUrl(dynamic rawValue) {
    if (rawValue == null) return '';
    String url;
    if (rawValue is Map) {
      url = (rawValue['url'] ??
              rawValue['secure_url'] ??
              rawValue['src'] ??
              rawValue['path'] ??
              '')
          .toString()
          .trim();
    } else {
      url = rawValue.toString().trim();
    }
    if (url.isEmpty || url.toLowerCase() == 'null') return '';
    if (url.startsWith('data:image/')) return url;

    final base = serverBaseUrl;
    if ((url.contains('localhost:5000') || url.contains('127.0.0.1:5000')) &&
        !base.contains('localhost:5000')) {
      return url.replaceAll(
        RegExp(r'https?://(localhost|127\.0\.0\.1):5000'),
        base,
      );
    }
    if (url.startsWith('http://') || url.startsWith('https://')) {
      return url;
    }
    return url.startsWith('/') ? '$base$url' : '$base/$url';
  }
}
