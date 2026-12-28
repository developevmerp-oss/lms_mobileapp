import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../storage/token_storage.dart';
import 'endpoints.dart';

class ApiClient {
  static const String _prefHostKey = 'saved_api_base_url';
  static const String _liveBaseUrl = 'https://www.ravishingarthub.com/api';

  static bool _initialized = false;

  /// Ensures the app uses the live production API base URL.
  static Future<void> initHost() async {
    if (_initialized) return;
    _initialized = true;
    Endpoints.setBaseUrl(_liveBaseUrl);
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefHostKey);
      if (saved != null && saved.trim().isNotEmpty) {
        final clean = saved.trim().toLowerCase();
        final isLocal = clean.contains('localhost') ||
            clean.contains('127.0.0.1') ||
            clean.contains('10.0.2.2') ||
            clean.contains('192.168.') ||
            clean.contains(':5000');
        if (isLocal) {
          await prefs.remove(_prefHostKey);
        } else {
          Endpoints.setBaseUrl(saved.trim());
        }
      }
    } catch (_) {}
  }

  /// Manually set and persist the base URL.
  static Future<void> persistBaseUrl(String url) async {
    Endpoints.setBaseUrl(url);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefHostKey, Endpoints.baseUrl);
    } catch (_) {}
  }

  /// Ping an API base URL to test reachability
  static Future<bool> testConnection(String url) async {
    try {
      var clean = url.trim();
      if (clean.endsWith('/')) clean = clean.substring(0, clean.length - 1);
      if (!clean.endsWith('/api')) clean = '$clean/api';
      final uri = Uri.parse('$clean/dashboard/levels');
      final res = await http.get(uri).timeout(const Duration(seconds: 4));
      return res.statusCode >= 200 && res.statusCode < 500;
    } catch (_) {
      return false;
    }
  }

  static Future<Map<String, String>> _getHeaders({bool isMultipart = false}) async {
    final token = await TokenStorage.getToken();
    final headers = <String, String>{
      'Accept': 'application/json',
    };
    if (!isMultipart) {
      headers['Content-Type'] = 'application/json';
    }
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  static void _log(String message) {
    if (kDebugMode) {
      debugPrint(message, wrapWidth: 1024);
      developer.log(message, name: 'API');
    }
  }

  static void _logRequest(String method, String url, {Map<String, String>? headers, String? body}) {
    final buffer = StringBuffer()
      ..writeln('\n==================== [API REQUEST] ====================')
      ..writeln('--> $method $url');
    if (headers != null) {
      buffer.writeln('Headers: $headers');
    }
    if (body != null && body.isNotEmpty) {
      buffer.writeln('Body: $body');
    }
    buffer.writeln('=======================================================');
    _log(buffer.toString());
  }

  static void _logResponse(String method, String url, http.Response response) {
    final buffer = StringBuffer()
      ..writeln('\n==================== [API RESPONSE] ====================')
      ..writeln('<-- $method ${response.statusCode} $url')
      ..writeln('Response Body: ${response.body}')
      ..writeln('========================================================');
    _log(buffer.toString());
  }

  static void _logError(String method, String url, dynamic error, [StackTrace? stackTrace]) {
    final buffer = StringBuffer()
      ..writeln('\n==================== [API ERROR] ====================')
      ..writeln('<-- $method $url FAILED')
      ..writeln('Error: $error');
    if (stackTrace != null) {
      buffer.writeln('StackTrace: $stackTrace');
    }
    buffer.writeln('=====================================================');
    _log(buffer.toString());
  }

  static Future<http.Response> _withFallback(
    String method,
    String url,
    Future<http.Response> Function(String candidateUrl) call,
  ) async {
    await initHost();
    try {
      return await call(url);
    } catch (e, st) {
      _logError(method, url, e, st);
      rethrow;
    }
  }

  static Future<http.Response> get(String url) async {
    return _withFallback('GET', url, (activeUrl) async {
      final headers = await _getHeaders();
      _logRequest('GET', activeUrl, headers: headers);
      final response = await http
          .get(Uri.parse(activeUrl), headers: headers)
          .timeout(const Duration(seconds: 8));
      _logResponse('GET', activeUrl, response);
      return response;
    });
  }

  static Future<http.Response> post(String url, {Map<String, dynamic>? body}) async {
    return _withFallback('POST', url, (activeUrl) async {
      final headers = await _getHeaders();
      final encodedBody = body != null ? jsonEncode(body) : null;
      _logRequest('POST', activeUrl, headers: headers, body: encodedBody);
      final response = await http
          .post(
            Uri.parse(activeUrl),
            headers: headers,
            body: encodedBody,
          )
          .timeout(const Duration(seconds: 10));
      _logResponse('POST', activeUrl, response);
      return response;
    });
  }

  static Future<http.Response> put(String url, {Map<String, dynamic>? body}) async {
    return _withFallback('PUT', url, (activeUrl) async {
      final headers = await _getHeaders();
      final encodedBody = body != null ? jsonEncode(body) : null;
      _logRequest('PUT', activeUrl, headers: headers, body: encodedBody);
      final response = await http
          .put(
            Uri.parse(activeUrl),
            headers: headers,
            body: encodedBody,
          )
          .timeout(const Duration(seconds: 10));
      _logResponse('PUT', activeUrl, response);
      return response;
    });
  }

  static Future<http.Response> delete(String url) async {
    return _withFallback('DELETE', url, (activeUrl) async {
      final headers = await _getHeaders();
      _logRequest('DELETE', activeUrl, headers: headers);
      final response = await http
          .delete(Uri.parse(activeUrl), headers: headers)
          .timeout(const Duration(seconds: 8));
      _logResponse('DELETE', activeUrl, response);
      return response;
    });
  }

  /// Upload file using multipart (backend endpoint `/upload/video` expects field 'video')
  static Future<http.Response> uploadFile(
    String url,
    File file, {
    String fieldName = 'video',
    Map<String, String>? fields,
  }) async {
    return _withFallback('MULTIPART POST', url, (activeUrl) async {
      final headers = await _getHeaders(isMultipart: true);
      _logRequest('MULTIPART POST', activeUrl, headers: headers, body: 'File: ${file.path}, FieldName: $fieldName, Fields: $fields');
      final request = http.MultipartRequest('POST', Uri.parse(activeUrl));
      request.headers.addAll(headers);
      if (fields != null) {
        request.fields.addAll(fields);
      }
      request.files.add(await http.MultipartFile.fromPath(fieldName, file.path));
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      _logResponse('MULTIPART POST', activeUrl, response);
      return response;
    });
  }
}
