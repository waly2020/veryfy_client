import 'api_client.dart';

/// Service de récupération des entreprises via l'API Veryfy.
class EnterpriseService {
  EnterpriseService({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  /// Récupère la liste paginée des entreprises.
  Future<Map<String, dynamic>> fetchEnterprises({int page = 1, int perPage = 10}) async {
    final response = await _apiClient.get(
      '/entreprises',
      queryParameters: {
        'page': '$page',
        'per_page': '$perPage',
      },
    );

    if (response['success'] != true) {
      final message = response['message'] ?? 'Impossible de récupérer les entreprises';
      throw ApiException(message: message, statusCode: 400, body: response);
    }

    return response['data'] as Map<String, dynamic>? ?? {};
  }

  /// Récupère les détails d'une entreprise.
  Future<Map<String, dynamic>> fetchEnterpriseDetail(int id) async {
    final response = await _apiClient.get('/entreprises/$id');

    if (response['success'] != true) {
      final message = response['message'] ?? 'Impossible de récupérer l\'entreprise';
      throw ApiException(message: message, statusCode: 400, body: response);
    }

    return response['data'] as Map<String, dynamic>? ?? {};
  }

  /// Récupère les statistiques complètes d'une entreprise.
  Future<Map<String, dynamic>> fetchEnterpriseDashboard(int id) async {
    final response = await _apiClient.get('/entreprise-statistics/dashboard/$id');

    if (response['success'] != true) {
      final message = response['message'] ?? 'Impossible de récupérer les statistiques de l\'entreprise';
      throw ApiException(message: message, statusCode: 400, body: response);
    }

    return response['data'] as Map<String, dynamic>? ?? {};
  }

  /// Récupère les employés d'une entreprise.
  Future<List<Map<String, dynamic>>> fetchEnterpriseEmployees(int id) async {
    final response = await _apiClient.get('/employers/entreprise/$id');

    if (response['success'] != true) {
      final message = response['message'] ?? "Impossible de récupérer les employés";
      throw ApiException(message: message, statusCode: 400, body: response);
    }

    final data = response['employers'] ?? response['data'];
    if (data is Map<String, dynamic>) {
      final list = data['data'] as List?;
      if (list != null) {
        return list
            .whereType<dynamic>()
            .map<Map<String, dynamic>>((item) => item is Map<String, dynamic>
                ? item
                : Map<String, dynamic>.from((item as Map).cast()))
            .toList();
      }
    }

    if (data is List) {
      return data
          .whereType<dynamic>()
          .map<Map<String, dynamic>>((item) => item is Map<String, dynamic>
              ? item
              : Map<String, dynamic>.from((item as Map).cast()))
          .toList();
    }

    return const [];
  }

  /// Récupère les services d'une entreprise.
  Future<List<Map<String, dynamic>>> fetchEnterpriseServices(int id) async {
    final response = await _apiClient.get('/services/entreprise/$id');

    if (response['success'] != true) {
      final message = response['message'] ?? "Impossible de récupérer les services";
      throw ApiException(message: message, statusCode: 400, body: response);
    }

    final data = response['services'] ?? response['data'];
    if (data is Map<String, dynamic>) {
      final list = data['data'] as List?;
      if (list != null) {
        return list
            .whereType<dynamic>()
            .map<Map<String, dynamic>>((item) => item is Map<String, dynamic>
                ? item
                : Map<String, dynamic>.from((item as Map).cast()))
            .toList();
      }
    }

    if (data is List) {
      return data
          .whereType<dynamic>()
          .map<Map<String, dynamic>>((item) => item is Map<String, dynamic>
              ? item
              : Map<String, dynamic>.from((item as Map).cast()))
          .toList();
    }

    return const [];
  }
}


