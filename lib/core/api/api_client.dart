import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../storage/token_storage.dart';
import 'endpoints.dart';

class ApiClient {
  static const String _prefHostKey = 'saved_api_base_url';

  static final List<String> _candidateHosts = [
    'http://192.168.1.4:5000',
    'http://192.168.1.3:5000',
    'http://localhost:5000',
    'http://10.0.2.2:5000',
  ];

  static bool _initialized = false;
  static Future<String?>? _resolvingHostFuture;

  /// Loads any previously saved working base URL and verifies reachability quickly.
  /// Avoids blocking app startup with a full LAN scan; full scan runs on demand if requests fail.
  static Future<void> initHost() async {
    if (_initialized) return;
    _initialized = true;
    await resolveWorkingHost(allowLanScan: false);
  }

  /// Resolves a reachable backend host (saved -> known candidates -> optional LAN subnet scan).
  static Future<String?> resolveWorkingHost({
    bool forceRefresh = false,
    bool allowLanScan = true,
  }) {
    if (_resolvingHostFuture != null) return _resolvingHostFuture!;
    _resolvingHostFuture = _resolveWorkingHostImpl(
      forceRefresh: forceRefresh,
      allowLanScan: allowLanScan,
    ).whenComplete(() => _resolvingHostFuture = null);
    return _resolvingHostFuture!;
  }

  static Future<String?> _resolveWorkingHostImpl({
    bool forceRefresh = false,
    bool allowLanScan = true,
  }) async {
    if (kIsWeb) return Endpoints.serverBaseUrl;

    try {
      if (!forceRefresh) {
        final prefs = await SharedPreferences.getInstance();
        final saved = prefs.getString(_prefHostKey);
        if (saved != null && saved.trim().isNotEmpty) {
          final savedBase = saved.trim().replaceAll(RegExp(r'/api/?$'), '');
          if (await _isBackendHealthy(savedBase, timeout: const Duration(milliseconds: 750))) {
            Endpoints.setBaseUrl(saved.trim());
            debugPrint('[API] Restored verified base URL: ${Endpoints.baseUrl}');
            return Endpoints.serverBaseUrl;
          }
          debugPrint('[API] Saved base URL $savedBase is unreachable, probing alternatives...');
        }
      }
    } catch (_) {}

    final candidateMatch = await _probeHostsInParallel(
      _candidateHosts,
      timeout: const Duration(milliseconds: 850),
    );
    if (candidateMatch != null) {
      await persistBaseUrl('$candidateMatch/api');
      debugPrint('[API] Connected via candidate host: ${Endpoints.baseUrl}');
      return candidateMatch;
    }

    if (allowLanScan) {
      final lanMatch = await _discoverLanBackend();
      if (lanMatch != null) {
        await persistBaseUrl('$lanMatch/api');
        debugPrint('[API] Auto-discovered LAN backend: ${Endpoints.baseUrl}');
        return lanMatch;
      }
    }

    return null;
  }

  static Future<bool> _isBackendHealthy(
    String hostBase, {
    Duration timeout = const Duration(milliseconds: 1200),
  }) async {
    try {
      final clean = hostBase
          .trim()
          .replaceAll(RegExp(r'/api/?$'), '')
          .replaceAll(RegExp(r'/$'), '');
      final uri = Uri.parse('$clean/api/health');
      final res = await http.get(uri).timeout(timeout);
      return res.statusCode == 200 && res.body.contains('LMS Backend');
    } catch (_) {
      return false;
    }
  }

  static Future<String?> _probeHostsInParallel(
    List<String> hosts, {
    Duration timeout = const Duration(milliseconds: 1200),
  }) async {
    if (hosts.isEmpty) return null;
    final completer = Completer<String?>();
    var remaining = hosts.length;
    for (final host in hosts) {
      _isBackendHealthy(host, timeout: timeout).then((ok) {
        if (ok && !completer.isCompleted) {
          completer.complete(host);
        } else {
          remaining--;
          if (remaining == 0 && !completer.isCompleted) {
            completer.complete(null);
          }
        }
      });
    }
    return completer.future;
  }

  static Future<String?> _discoverLanBackend() async {
    if (kIsWeb) return null;
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
      );
      final subnets = <String>{};
      final ownIps = <String>{};
      for (final iface in interfaces) {
        for (final addr in iface.addresses) {
          final ip = addr.address;
          final parts = ip.split('.');
          if (parts.length == 4 &&
              (ip.startsWith('192.168.') || ip.startsWith('10.') || ip.startsWith('172.'))) {
            ownIps.add(ip);
            subnets.add('${parts[0]}.${parts[1]}.${parts[2]}');
          }
        }
      }

      for (final subnet in subnets) {
        final candidates = <String>[];
        for (var i = 1; i <= 254; i++) {
          final ip = '$subnet.$i';
          if (ownIps.contains(ip)) continue;
          candidates.add('http://$ip:5000');
        }
        const batchSize = 64;
        for (var offset = 0; offset < candidates.length; offset += batchSize) {
          final end = (offset + batchSize < candidates.length)
              ? offset + batchSize
              : candidates.length;
          final match = await _probeHostsInParallel(
            candidates.sublist(offset, end),
            timeout: const Duration(milliseconds: 700),
          );
          if (match != null) return match;
        }
      }
    } catch (_) {}
    return null;
  }

  /// Manually set and persist the base URL (e.g. from developer/settings UI)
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

  static void _logRequest(String method, String url, {Map<String, String>? headers, String? body}) {
    debugPrint('\n==================== [API REQUEST] ====================');
    debugPrint('--> $method $url');
    if (headers != null) {
      debugPrint('Headers: $headers');
    }
    if (body != null && body.isNotEmpty) {
      debugPrint('Body: $body');
    }
    debugPrint('=======================================================\n');
  }

  static void _logResponse(String method, String url, http.Response response) {
    debugPrint('\n==================== [API RESPONSE] ====================');
    debugPrint('<-- $method ${response.statusCode} $url');
    debugPrint('Response Body: ${response.body}');
    debugPrint('========================================================\n');
  }

  static void _logError(String method, String url, dynamic error, [StackTrace? stackTrace]) {
    debugPrint('\n==================== [API ERROR] ====================');
    debugPrint('<-- $method $url FAILED');
    debugPrint('Error: $error');
    if (stackTrace != null) {
      debugPrint('StackTrace: $stackTrace');
    }
    debugPrint('=====================================================\n');
  }

  static bool _isLocalHost(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.port != 5000) return false;
    final host = uri.host;
    return host == 'localhost' ||
        host == '127.0.0.1' ||
        host == '10.0.2.2' ||
        host.startsWith('192.168.') ||
        host.startsWith('10.') ||
        host.startsWith('172.');
  }

  static String _rewriteUrlHost(String url, String newServerBase) {
    final target = Uri.tryParse(url);
    final base = Uri.tryParse(newServerBase.trim());
    if (target == null || base == null || base.host.isEmpty) return url;
    return target
        .replace(
          scheme: base.scheme,
          host: base.host,
          port: base.hasPort ? base.port : target.port,
        )
        .toString();
  }

  /// Automatically resolves and retries on a reachable local/LAN backend
  /// if a connection is refused or times out (no `adb reverse` required).
  static Future<http.Response> _withFallback(
    String method,
    String url,
    Future<http.Response> Function(String candidateUrl) call,
  ) async {
    await initHost();

    final activeUrl = _isLocalHost(url)
        ? _rewriteUrlHost(url, Endpoints.serverBaseUrl)
        : url;

    try {
      return await call(activeUrl);
    } catch (e, st) {
      final isConnectionIssue = e is SocketException ||
          e is TimeoutException ||
          e is http.ClientException ||
          e.toString().contains('Connection refused') ||
          e.toString().contains('Failed host lookup');

      if (isConnectionIssue && _isLocalHost(activeUrl)) {
        debugPrint('[API] Connection failed on $activeUrl. Discovering reachable backend...');
        final resolvedBase = await resolveWorkingHost(forceRefresh: true);
        if (resolvedBase != null) {
          final retryUrl = _rewriteUrlHost(activeUrl, resolvedBase);
          if (retryUrl != activeUrl) {
            debugPrint('[API] Retrying on discovered host: $retryUrl');
            return await call(retryUrl);
          }
        }
      }

      _logError(method, activeUrl, e, st);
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
