import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/app_config.dart';

class ApiService {
  ApiService({
    required String baseUrl,
    http.Client? client,
  })  : baseUrl = _normalizeBaseUrl(baseUrl),
        _client = client ?? http.Client();

  final String baseUrl;
  final http.Client _client;

  static String _normalizeBaseUrl(String value) {
    final trimmed = value.trim();
    final withoutControlChars = trimmed.replaceAll(
      RegExp(r'[\u0000-\u001F\u007F-\u009F]'),
      '',
    );
    return withoutControlChars.endsWith('/')
        ? withoutControlChars.substring(0, withoutControlChars.length - 1)
        : withoutControlChars;
  }

  Future<Map<String, dynamic>> postWithToken({
    required String path,
    required String idToken,
    Map<String, dynamic>? body,
  }) async {
    final response = await _send(
      () => _client.post(
        Uri.parse('$baseUrl$path'),
        headers: _headers(idToken),
        body: jsonEncode(body ?? <String, dynamic>{}),
      ),
    );

    return _decodeResponse(response);
  }

  Future<List<dynamic>> postListWithToken({
    required String path,
    required String idToken,
    Map<String, dynamic>? body,
  }) async {
    final response = await _send(
      () => _client.post(
        Uri.parse('$baseUrl$path'),
        headers: _headers(idToken),
        body: jsonEncode(body ?? <String, dynamic>{}),
      ),
    );

    return _decodeListResponse(response);
  }

  Future<Map<String, dynamic>> getWithToken({
    required String path,
    required String idToken,
  }) async {
    final response = await _send(
      () => _client.get(
        Uri.parse('$baseUrl$path'),
        headers: _headers(idToken),
      ),
    );

    return _decodeResponse(response);
  }

  Future<Map<String, dynamic>> get({
    required String path,
  }) async {
    final response = await _send(
      () => _client.get(Uri.parse('$baseUrl$path')),
    );

    return _decodeResponse(response);
  }

  Future<List<dynamic>> getListWithToken({
    required String path,
    required String idToken,
  }) async {
    final response = await _send(
      () => _client.get(
        Uri.parse('$baseUrl$path'),
        headers: _headers(idToken),
      ),
    );

    return _decodeListResponse(response);
  }

  Future<List<dynamic>> getList({
    required String path,
  }) async {
    final response = await _send(
      () => _client.get(Uri.parse('$baseUrl$path')),
    );

    return _decodeListResponse(response);
  }

  Future<Map<String, dynamic>> patchWithToken({
    required String path,
    required String idToken,
    required Map<String, dynamic> body,
  }) async {
    final response = await _send(
      () => _client.patch(
        Uri.parse('$baseUrl$path'),
        headers: _headers(idToken),
        body: jsonEncode(body),
      ),
    );

    return _decodeResponse(response);
  }

  Future<Map<String, dynamic>> putWithToken({
    required String path,
    required String idToken,
    required Map<String, dynamic> body,
  }) async {
    final response = await _send(
      () => _client.put(
        Uri.parse('$baseUrl$path'),
        headers: _headers(idToken),
        body: jsonEncode(body),
      ),
    );

    return _decodeResponse(response);
  }

  Future<void> deleteWithToken({
    required String path,
    required String idToken,
  }) async {
    final response = await _send(
      () => _client.delete(
        Uri.parse('$baseUrl$path'),
        headers: _headers(idToken),
      ),
    );

    if (response.statusCode >= 400) {
      final decoded = await _decodeJsonBody(response.body);
      throw ApiException(
        statusCode: response.statusCode,
        body: decoded is Map<String, dynamic> ? decoded : <String, dynamic>{},
      );
    }
  }

  Future<http.Response> _send(
    Future<http.Response> Function() request,
  ) async {
    try {
      return await request().timeout(AppConfig.apiRequestTimeout);
    } on TimeoutException {
      throw ApiException.network(
        detail: _timeoutErrorMessage(),
        baseUrl: baseUrl,
      );
    } on SocketException catch (error) {
      throw ApiException.network(
        detail: _networkErrorMessage(error),
        baseUrl: baseUrl,
      );
    } on http.ClientException catch (error) {
      throw ApiException.network(
        detail: _networkErrorMessage(error),
        baseUrl: baseUrl,
      );
    }
  }

  String _networkErrorMessage(Object error) {
    if (AppConfig.usesAndroidEmulatorLoopback) {
      return 'The app cannot reach the backend at $baseUrl. '
          '10.0.2.2 only works inside the Android emulator. '
          'For a real Android device, rebuild with '
          '--dart-define=DUFUTH_API_BASE_URL=http://<your-computer-LAN-IP>:8000/api/v1 '
          'or use your hosted HTTPS backend URL.';
    }

    if (AppConfig.usesPrivateLanBaseUrl) {
      return 'The app cannot reach the backend at $baseUrl. '
          'If you restarted your computer or router, your LAN IP may have changed. '
          'Also make sure the backend is started with '
          '`uvicorn app.main:app --host 0.0.0.0 --port 8000` so your phone can reach it. '
          'If the LAN IP changed, rebuild the app with the new '
          '--dart-define=DUFUTH_API_BASE_URL=http://<your-current-LAN-IP>:8000/api/v1 value. '
          'Original error: $error';
    }

    return 'The app cannot reach the backend at $baseUrl. '
        'Check that the API server is running and reachable from this device. '
        'Original error: $error';
  }

  String _timeoutErrorMessage() {
    if (AppConfig.usesPrivateLanBaseUrl) {
      return 'The app timed out trying to reach $baseUrl. '
          'This usually means the phone cannot reach your computer on that address. '
          'Make sure the backend is running with '
          '`uvicorn app.main:app --host 0.0.0.0 --port 8000`, '
          'confirm your computer and phone are on the same Wi-Fi network, '
          'and rebuild the app if your computer LAN IP changed.';
    }

    return 'The app timed out trying to reach $baseUrl. '
        'Check that the backend is running and reachable from this device.';
  }

  Map<String, String> _headers(String idToken) {
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $idToken',
    };
  }

  Future<Map<String, dynamic>> _decodeResponse(http.Response response) async {
    final decoded = await _decodeJsonBody(response.body);
    final payload =
        decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};

    if (response.statusCode >= 400) {
      throw ApiException(
        statusCode: response.statusCode,
        body: payload,
      );
    }

    return payload;
  }

  Future<List<dynamic>> _decodeListResponse(http.Response response) async {
    final decoded = await _decodeJsonBody(response.body);
    final payload = decoded is List<dynamic> ? decoded : <dynamic>[];

    if (response.statusCode >= 400) {
      throw ApiException(
        statusCode: response.statusCode,
        body: decoded is Map<String, dynamic> ? decoded : <String, dynamic>{},
      );
    }

    return payload;
  }
}

Future<Object?> _decodeJsonBody(String body) {
  if (body.isEmpty) {
    return SynchronousFuture<Object?>(const <String, dynamic>{});
  }

  if (body.length < 2048) {
    return SynchronousFuture<Object?>(jsonDecode(body));
  }

  return compute(_parseJsonPayload, body);
}

Object? _parseJsonPayload(String body) {
  return jsonDecode(body);
}

class ApiException implements Exception {
  ApiException({
    required this.statusCode,
    required this.body,
    this.fallbackDetail,
  })  : baseUrl = null,
        isNetworkError = false;

  ApiException.network({
    required String detail,
    required this.baseUrl,
  })  : statusCode = 0,
        body = const <String, dynamic>{},
        fallbackDetail = detail,
        isNetworkError = true;

  final int statusCode;
  final Map<String, dynamic> body;
  final String? fallbackDetail;
  final String? baseUrl;
  final bool isNetworkError;

  String get detail {
    if (fallbackDetail != null && fallbackDetail!.trim().isNotEmpty) {
      return fallbackDetail!.trim();
    }

    final value = body['detail'];
    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }
    return 'Request failed.';
  }

  @override
  String toString() {
    return 'ApiException(statusCode: $statusCode, detail: $detail, body: $body)';
  }
}
