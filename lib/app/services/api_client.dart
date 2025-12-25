import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';

/// Client HTTP léger pour centraliser les requêtes vers l'API Veryfy.
class ApiClient {
  ApiClient({http.Client? httpClient}) : _httpClient = httpClient ?? http.Client();

  final http.Client _httpClient;

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
    Map<String, String>? queryParameters,
  }) async {
    final uri = _buildUri(path, queryParameters);
    final response = await _httpClient.post(
      uri,
      headers: _mergeHeaders(headers),
      body: body == null ? null : jsonEncode(body),
    );

    return _handleResponse(response);
  }

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? headers,
    Map<String, String>? queryParameters,
  }) async {
    final uri = _buildUri(path, queryParameters);
    final response = await _httpClient.get(
      uri,
      headers: _mergeHeaders(headers),
    );

    return _handleResponse(response);
  }

  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async {
    final uri = _buildUri(path);
    final response = await _httpClient.put(
      uri,
      headers: _mergeHeaders(headers),
      body: body == null ? null : jsonEncode(body),
    );
    return _handleResponse(response);
  }

  Uri _buildUri(String path, [Map<String, String>? queryParameters]) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    return Uri.parse(AppConfig.baseUrl + normalizedPath).replace(queryParameters: queryParameters);
  }

  Map<String, String> _mergeHeaders(Map<String, String>? headers) {
    return {
      ...AppConfig.defaultJsonHeaders,
      if (headers != null) ...headers,
    };
  }

  Map<String, dynamic> _handleResponse(http.Response response) {
    final statusCode = response.statusCode;
    final bodyString = response.body;

    Map<String, dynamic> jsonBody = {};
    if (bodyString.isNotEmpty) {
      try {
        final decoded = jsonDecode(bodyString);
        if (decoded is Map<String, dynamic>) {
          jsonBody = decoded;
        }
      } catch (_) {
        // ignore: avoid_print
        print('Impossible de décoder la réponse JSON: $bodyString');
      }
    }

    if (statusCode >= 200 && statusCode < 300) {
      return jsonBody;
    }

    final message = jsonBody['message'] ??
        jsonBody['error'] ??
        'Une erreur est survenue (code HTTP $statusCode)';
    throw ApiException(message: message, statusCode: statusCode, body: jsonBody);
  }
}

class ApiException implements Exception {
  ApiException({
    required this.message,
    required this.statusCode,
    Map<String, dynamic>? body,
  }) : body = body ?? const {};

  final String message;
  final int statusCode;
  final Map<String, dynamic> body;

  @override
  String toString() => 'ApiException($statusCode): $message';
}


