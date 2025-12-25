import 'api_client.dart';

/// Service de récupération des réclamations Veryfy.
class ReclamationService {
  ReclamationService({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  /// Récupère les réclamations d'un client.
  Future<List<Map<String, dynamic>>> fetchClientReclamations({
    required int clientId,
    int page = 1,
    int perPage = 20,
  }) async {
    final response = await _apiClient.get(
      '/reclamations',
      queryParameters: {
        'type_reclamation': 'client',
        'reclamant_id': '$clientId',
        'page': '$page',
        'per_page': '$perPage',
      },
    );

    if (response['success'] != true) {
      final message = response['message'] ?? "Impossible de récupérer les réclamations";
      throw ApiException(message: message, statusCode: 400, body: response);
    }

    final data = response['reclamations'] ?? response['data'];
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

  Future<void> createClientReclamation({
    required int clientId,
    required String objet,
    required String description,
    String priorite = 'moyenne',
  }) async {
    final response = await _apiClient.post(
      '/reclamations',
      body: {
        'type_reclamation': 'client',
        'reclamant_id': clientId,
        'objet_reclamation': objet,
        'description': description,
        'priorite': priorite,
      },
    );

    if (response['success'] != true) {
      final message = response['message'] ?? "Impossible de créer la réclamation";
      throw ApiException(message: message, statusCode: 400, body: response);
    }
  }
}
