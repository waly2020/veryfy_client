import 'api_client.dart';

/// Service de récupération des paiements Veryfy.
class PaymentService {
  PaymentService({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  /// Récupère les paiements d'un client.
  Future<List<Map<String, dynamic>>> fetchClientPayments({
    required int clientId,
    int page = 1,
    int perPage = 20,
  }) async {
    final response = await _apiClient.get(
      '/paiements/client/$clientId',
      queryParameters: {
        'page': '$page',
        'per_page': '$perPage',
      },
    );

    if (response['success'] != true) {
      final message = response['message'] ?? "Impossible de récupérer les paiements";
      throw ApiException(message: message, statusCode: 400, body: response);
    }

    final data = response['paiements'] ?? response['data'];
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
