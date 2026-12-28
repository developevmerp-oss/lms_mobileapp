import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../core/api/api_client.dart';
import '../core/api/endpoints.dart';
import '../core/storage/token_storage.dart';
import '../models/user_model.dart';

class AuthProvider with ChangeNotifier {
  User? _user;
  bool _isLoading = false;
  bool _isCheckingAuth = true;
  String? _errorMessage;
  Future<void>? _inFlightCheckAuth;

  User? get user => _user;
  bool get isLoading => _isLoading;
  bool get isCheckingAuth => _isCheckingAuth;
  bool get isAuthenticated => _user != null;
  String? get errorMessage => _errorMessage;

  AuthProvider() {
    checkAuth();
  }

  Future<void> checkAuth() {
    if (_inFlightCheckAuth != null) return _inFlightCheckAuth!;
    _inFlightCheckAuth = _checkAuthImpl().whenComplete(() {
      _inFlightCheckAuth = null;
    });
    return _inFlightCheckAuth!;
  }

  static bool _isStudentRole(String role) =>
      role.trim().toLowerCase() == 'student';

  Future<void> _checkAuthImpl() async {
    debugPrint('[AUTH] Checking existing user session...');
    final token = await TokenStorage.getToken();
    if (token != null && token.isNotEmpty) {
      // Restore cached user immediately so UI opens without waiting on network
      await _loadCachedUser();
      if (_user != null && !_isStudentRole(_user!.role)) {
        debugPrint('[AUTH] Cached user role "${_user!.role}" is not student. Clearing session.');
        await TokenStorage.clear();
        _user = null;
      }
      if (_user != null && _isCheckingAuth) {
        _isCheckingAuth = false;
        notifyListeners();
      }

      debugPrint('[AUTH] Found stored token. Validating with backend...');
      try {
        final response = await ApiClient.get(Endpoints.me);
        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          final userMap = data['user'] ?? data;
          final parsedUser = User.fromJson(userMap is Map<String, dynamic>
              ? userMap
              : Map<String, dynamic>.from(userMap as Map));
          if (!_isStudentRole(parsedUser.role)) {
            debugPrint('[AUTH] Role "${parsedUser.role}" is not allowed in student app. Clearing session.');
            await TokenStorage.clear();
            _user = null;
          } else {
            _user = parsedUser;
            await TokenStorage.saveUser(jsonEncode(_user!.toJson()));
            debugPrint('[AUTH] Session restored from API for user: ${_user?.name}');
          }
        } else if (response.statusCode == 401) {
          debugPrint('[AUTH] Token expired or invalid (401). Clearing session.');
          await TokenStorage.clear();
          _user = null;
        }
      } catch (e) {
        debugPrint('[AUTH] Network error checking /auth/me: $e.');
      }
    } else {
      debugPrint('[AUTH] No stored token found.');
      _user = null;
    }

    _isCheckingAuth = false;
    notifyListeners();
  }

  Future<void> _loadCachedUser() async {
    final cachedUser = await TokenStorage.getUser();
    if (cachedUser != null && cachedUser.isNotEmpty) {
      try {
        _user = User.fromJson(jsonDecode(cachedUser));
        debugPrint('[AUTH] Restored user from local cache: ${_user?.name}');
      } catch (e) {
        debugPrint('[AUTH] Failed to parse cached user: $e');
        _user = null;
      }
    }
  }

  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    debugPrint('[AUTH] Attempting login for email: $email');

    try {
      final response = await ApiClient.post(
        Endpoints.login,
        body: {'email': email.trim(), 'password': password},
      );

      debugPrint('[AUTH] Login response status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data is Map && data['token'] != null) {
          final token = data['token'].toString();
          final userMap = data['user'] ?? data;
          final parsedUser = User.fromJson(userMap is Map<String, dynamic>
              ? userMap
              : Map<String, dynamic>.from(userMap as Map));

          if (!_isStudentRole(parsedUser.role)) {
            _user = null;
            _errorMessage =
                'This app is for students only. Admin or staff accounts cannot sign in here.';
            debugPrint('[AUTH] Login blocked for non-student role: ${parsedUser.role}');
          } else {
            await TokenStorage.saveToken(token);
            _user = parsedUser;
            await TokenStorage.saveUser(jsonEncode(_user!.toJson()));

            debugPrint('[AUTH] Login successful! User: ${_user?.name} (Role: ${_user?.role})');
            _isLoading = false;
            notifyListeners();
            return true;
          }
        } else {
          _errorMessage = 'Invalid response from server: Missing token';
          debugPrint('[AUTH] Login error: $_errorMessage');
        }
      } else {
        try {
          final data = jsonDecode(response.body);
          _errorMessage = data['message']?.toString() ??
              'Invalid email or password (${response.statusCode})';
        } catch (_) {
          _errorMessage =
              'Server error (${response.statusCode}): ${response.reasonPhrase ?? 'Service unavailable'}';
        }
        debugPrint('[AUTH] Login failed: $_errorMessage');
      }
    } catch (e) {
      _errorMessage = 'Connection error: Could not reach authentication server ($e)';
      debugPrint('[AUTH] Login exception: $e');
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
    String? phone,
    String? city,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    debugPrint('[AUTH] Attempting registration for email: $email');

    try {
      final response = await ApiClient.post(
        Endpoints.register,
        body: {
          'name': name.trim(),
          'email': email.trim(),
          'password': password,
          if (phone != null && phone.isNotEmpty) 'phone': phone.trim(),
          if (city != null && city.isNotEmpty) 'city': city.trim(),
        },
      );

      debugPrint('[AUTH] Register response status: ${response.statusCode}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        if (data is Map && data['token'] != null) {
          final userMap = data['user'] ?? data;
          final parsedUser = User.fromJson(userMap is Map<String, dynamic>
              ? userMap
              : Map<String, dynamic>.from(userMap as Map));

          if (!_isStudentRole(parsedUser.role)) {
            _user = null;
            _errorMessage =
                'This app is for students only. Admin or staff accounts cannot sign in here.';
            debugPrint('[AUTH] Registration blocked for non-student role: ${parsedUser.role}');
          } else {
            await TokenStorage.saveToken(data['token'].toString());
            _user = parsedUser;
            await TokenStorage.saveUser(jsonEncode(_user!.toJson()));

            debugPrint('[AUTH] Registration successful! User: ${_user?.name}');
            _isLoading = false;
            notifyListeners();
            return true;
          }
        }
      }

      try {
        final data = jsonDecode(response.body);
        _errorMessage =
            data['message']?.toString() ?? 'Registration failed (${response.statusCode})';
      } catch (_) {
        _errorMessage = 'Server error (${response.statusCode})';
      }
      debugPrint('[AUTH] Registration error: $_errorMessage');
    } catch (e) {
      _errorMessage = 'Connection error: Could not reach authentication server ($e)';
      debugPrint('[AUTH] Registration exception: $e');
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }

  Future<bool> updateProfile({
    required String name,
    String? city,
    String? phone,
    String? bio,
    String? avatarUrl,
    String? password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final body = <String, dynamic>{
        'name': name.trim(),
        if (city != null) 'city': city.trim(),
        if (phone != null) 'phone': phone.trim(),
        if (bio != null) 'bio': bio.trim(),
        if (avatarUrl != null) 'avatarUrl': avatarUrl,
        if (password != null && password.trim().length >= 6)
          'password': password.trim(),
      };

      final response = await ApiClient.put(Endpoints.profile, body: body);
      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['user'] != null) {
        _user = User.fromJson(data['user'] is Map<String, dynamic>
            ? data['user']
            : Map<String, dynamic>.from(data['user'] as Map));
        await TokenStorage.saveUser(jsonEncode(_user!.toJson()));
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _errorMessage = data['message'] ?? 'Failed to update profile';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _errorMessage = 'Connection error: Could not update profile';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<Map<String, dynamic>> requestPasswordReset(String email) async {
    try {
      final response = await ApiClient.post(
        Endpoints.forgotPassword,
        body: {'email': email.trim()},
      );
      final data = jsonDecode(response.body);
      return {
        'success': response.statusCode == 200,
        'message': data['message'] ??
            (response.statusCode == 200
                ? 'Reset code sent'
                : 'Failed to send reset code'),
        'previewOtp': data['previewOtp'],
      };
    } catch (e) {
      return {'success': false, 'message': 'Network error'};
    }
  }

  Future<Map<String, dynamic>> verifyResetPassword({
    required String email,
    required String otp,
    required String newPassword,
  }) async {
    try {
      final response = await ApiClient.post(
        Endpoints.resetPassword,
        body: {
          'email': email.trim(),
          'otp': otp.trim(),
          'newPassword': newPassword,
        },
      );
      final data = jsonDecode(response.body);
      return {
        'success': response.statusCode == 200,
        'message': data['message'] ??
            (response.statusCode == 200
                ? 'Password reset successfully'
                : 'Reset failed'),
      };
    } catch (e) {
      return {'success': false, 'message': 'Network error'};
    }
  }

  void updateUserLocally(User updated) {
    _user = updated;
    TokenStorage.saveUser(jsonEncode(updated.toJson()));
    notifyListeners();
  }

  /// Hard-refresh the current user from `/api/auth/me` (picks up admin level/profile changes).
  Future<void> refreshUser() async {
    try {
      final response = await ApiClient.get(Endpoints.me);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final userMap = data is Map ? (data['user'] ?? data) : data;
        if (userMap is Map) {
          _user = User.fromJson(Map<String, dynamic>.from(userMap));
          await TokenStorage.saveUser(jsonEncode(_user!.toJson()));
          notifyListeners();
        }
      } else if (response.statusCode == 401) {
        await TokenStorage.clear();
        _user = null;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('[AUTH] refreshUser error: $e');
    }
  }

  Future<void> fetchProfile() => refreshUser();

  Future<void> logout() async {
    debugPrint('[AUTH] User logging out...');
    await TokenStorage.clear();
    _user = null;
    notifyListeners();
  }
}