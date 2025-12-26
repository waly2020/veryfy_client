import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'api_client.dart';

/// Service de récupération des paiements Veryfy.
class PaymentService {
  PaymentService({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  /// Récupère les paiements d'un client.
  Future<Map<String, dynamic>> fetchClientPayments({
    required int clientId,
    int page = 1,
    int perPage = 20,
    String? statut,
  }) async {
    final queryParams = <String, String>{
      'page': '$page',
      'per_page': '$perPage',
    };
    
    if (statut != null && statut.isNotEmpty) {
      queryParams['statut'] = statut;
    }

    final response = await _apiClient.get(
      '/paiements/client/$clientId',
      queryParameters: queryParams,
    );

    if (response['success'] != true) {
      final message = response['message'] ?? "Impossible de récupérer les paiements";
      throw ApiException(message: message, statusCode: 400, body: response);
    }

    final data = response['data'] as Map<String, dynamic>? ?? {};
    final paiements = data['paiements'] as List? ?? [];
    final pagination = data['pagination'] as Map<String, dynamic>? ?? {};
    
    return {
      'paiements': paiements
          .whereType<dynamic>()
          .map<Map<String, dynamic>>((item) => item is Map<String, dynamic>
              ? item
              : Map<String, dynamic>.from((item as Map).cast()))
          .toList(),
      'pagination': pagination,
      'client': data['client'] as Map<String, dynamic>?,
    };
  }

  /// Initie un paiement pour un service.
  Future<Map<String, dynamic>> initiatePayment({
    required num montant,
    required int serviceId,
    int? entrepriseId,
    int? clientId,
    String? description,
    String? payerName,
    String? phone,
    String? raisonSociale,
  }) async {
    final body = <String, dynamic>{
      'montant': montant,
      'type_paiement': 'service',
      'service_id': serviceId,
    };
    
    // Toujours inclure entreprise_id, même si null
    body['entreprise_id'] = entrepriseId;

    if (clientId != null) {
      body['client_id'] = clientId;
    }
    if (description != null && description.isNotEmpty) {
      body['description'] = description;
    }
    if (payerName != null && payerName.isNotEmpty) {
      body['payerName'] = payerName;
    }
    if (phone != null && phone.isNotEmpty) {
      body['phone'] = phone;
    }
    if (raisonSociale != null && raisonSociale.isNotEmpty) {
      body['raisonSociale'] = raisonSociale;
    }

    debugPrint('[PaymentService] POST /paiements/initier');
    debugPrint('[PaymentService] Body Map: $body');
    debugPrint('[PaymentService] entreprise_id dans body: ${body['entreprise_id']}');
    debugPrint('[PaymentService] entreprise_id type: ${body['entreprise_id']?.runtimeType ?? 'null'}');
    debugPrint('[PaymentService] raisonSociale dans body: ${body['raisonSociale']}');
    
    // Vérifier le JSON encodé
    final jsonBody = jsonEncode(body);
    debugPrint('[PaymentService] Body JSON encodé: $jsonBody');
    
    try {
      final response = await _apiClient.post(
        '/paiements/initier',
        body: body,
      );

      debugPrint('[PaymentService] Réponse reçue: $response');
      debugPrint('[PaymentService] Success: ${response['success']}');
      
      if (response['success'] != true) {
        final message = response['message'] ?? 'Impossible d\'initier le paiement';
        debugPrint('[PaymentService] Erreur: $message');
        debugPrint('[PaymentService] Body complet: ${response.toString()}');
        throw ApiException(message: message, statusCode: 400, body: response);
      }

      final data = response['data'] as Map<String, dynamic>? ?? {};
      debugPrint('[PaymentService] Data extraite: $data');
      debugPrint('[PaymentService] Redirect URL: ${data['redirect_url']}');
      
      return data;
    } catch (e) {
      debugPrint('[PaymentService] Exception capturée: $e');
      debugPrint('[PaymentService] Type: ${e.runtimeType}');
      rethrow;
    }
  }

  /// Vérifie le statut d'un paiement.
  Future<Map<String, dynamic>> verifyPaymentStatus(int paymentId) async {
    final response = await _apiClient.get('/paiements/$paymentId/status');

    if (response['success'] != true) {
      final message = response['message'] ?? 'Impossible de vérifier le statut du paiement';
      throw ApiException(message: message, statusCode: 400, body: response);
    }

    return response['data'] as Map<String, dynamic>? ?? {};
  }
}
