import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import 'session_manager.dart';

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
    final mergedHeaders = await _mergeHeaders(headers);
    
    debugPrint('[ApiClient] POST $path');
    debugPrint('[ApiClient] URI: $uri');
    debugPrint('[ApiClient] Headers: ${mergedHeaders.keys.join(", ")} (token: ${mergedHeaders.containsKey('Authorization') ? 'présent' : 'absent'})');
    debugPrint('[ApiClient] Body Map: $body');
    
    final jsonBodyString = body == null ? null : jsonEncode(body);
    debugPrint('[ApiClient] Body JSON string: $jsonBodyString');
    
    final response = await _httpClient.post(
      uri,
      headers: mergedHeaders,
      body: jsonBodyString,
    );

    debugPrint('[ApiClient] Response status code: ${response.statusCode}');
    debugPrint('[ApiClient] Response body: ${response.body}');
    
    return _handleResponse(response);
  }

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? headers,
    Map<String, String>? queryParameters,
  }) async {
    final uri = _buildUri(path, queryParameters);
    final mergedHeaders = await _mergeHeaders(headers);
    
    // Ajouter un paramètre de cache-busting pour forcer le rafraîchissement
    final cacheBustingParams = {
      ...?queryParameters,
      '_t': DateTime.now().millisecondsSinceEpoch.toString(),
    };
    final finalUri = uri.replace(queryParameters: cacheBustingParams);
    
    debugPrint('[ApiClient] GET $path');
    debugPrint('[ApiClient] URI final: $finalUri');
    
    final response = await _httpClient.get(
      finalUri,
      headers: mergedHeaders,
    );

    return _handleResponse(response);
  }

  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async {
    final uri = _buildUri(path);
    final mergedHeaders = await _mergeHeaders(headers);
    final response = await _httpClient.put(
      uri,
      headers: mergedHeaders,
      body: body == null ? null : jsonEncode(body),
    );
    return _handleResponse(response);
  }

  Uri _buildUri(String path, [Map<String, String>? queryParameters]) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    return Uri.parse(AppConfig.baseUrl + normalizedPath).replace(queryParameters: queryParameters);
  }

  Future<Map<String, String>> _mergeHeaders(Map<String, String>? headers) async {
    final token = await SessionManager.getToken();
    final defaultHeaders = <String, String>{
      ...AppConfig.defaultJsonHeaders,
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
    
    return {
      ...defaultHeaders,
      if (headers != null) ...headers,
    };
  }

  Map<String, dynamic> _handleResponse(http.Response response) {
    final statusCode = response.statusCode;
    final bodyString = response.body;

    debugPrint('[ApiClient] _handleResponse - Status: $statusCode');
    debugPrint('[ApiClient] _handleResponse - Body string: $bodyString');

    Map<String, dynamic> jsonBody = {};
    if (bodyString.isNotEmpty) {
      try {
        final decoded = jsonDecode(bodyString);
        if (decoded is Map<String, dynamic>) {
          jsonBody = decoded;
          debugPrint('[ApiClient] JSON décodé avec succès: $jsonBody');
        } else {
          debugPrint('[ApiClient] JSON décodé mais pas un Map: ${decoded.runtimeType}');
        }
      } catch (e) {
        debugPrint('[ApiClient] Erreur lors du décodage JSON: $e');
        debugPrint('[ApiClient] Body string complet: $bodyString');
      }
    } else {
      debugPrint('[ApiClient] Body string est vide');
    }

    if (statusCode >= 200 && statusCode < 300) {
      debugPrint('[ApiClient] Statut OK, retour du JSON body');
      return jsonBody;
    }

    final message = jsonBody['message'] ??
        jsonBody['error'] ??
        'Une erreur est survenue (code HTTP $statusCode)';
    
    debugPrint('[ApiClient] Erreur détectée - Message: $message');
    debugPrint('[ApiClient] Status code: $statusCode');
    debugPrint('[ApiClient] Body complet: $jsonBody');
    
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


