import 'package:flutter/foundation.dart';

import 'api_client.dart';
import 'session_manager.dart';

/// Service de gestion des demandes Veryfy.
class RequestService {
  RequestService({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  Future<List<Map<String, dynamic>>> fetchClientRequests({
    required int clientId,
    int page = 1,
    int perPage = 20,
  }) async {
    debugPrint('[RequestService] GET /demandes/client/$clientId | page=$page | perPage=$perPage');
    final token = await SessionManager.getToken();
    final headers = token != null ? {'Authorization': 'Bearer $token'} : null;

    final response = await _apiClient.get(
      '/demandes/client/$clientId',
      headers: headers,
      queryParameters: {
        'page': '$page',
        'per_page': '$perPage',
      },
    );

    debugPrint('[RequestService] GET /demandes/client/$clientId response: $response');

    if (response['success'] != true) {
      final message = response['message'] ?? "Impossible de récupérer les demandes";
      throw ApiException(message: message, statusCode: 400, body: response);
    }

    final demandes = _extractRequestsFromResponse(response);
    debugPrint('[RequestService] Extracted ${demandes.length} demandes from response');

    return demandes;
  }

  Future<void> createClientRequest({
    required int clientId,
    required String titre,
    required String description,
    required String typeDemande,
    String priorite = 'normale',
    String statut = 'en_attente',
    int? entrepriseId,
    int? tacheId,
    int? agentId,
    num? prixFixe,
  }) async {
    final payload = <String, dynamic>{
      'client_id': clientId,
      'titre': titre,
      'description': description,
      'type_demande': typeDemande,
      'priorite': priorite,
      'statut': statut,
    };

    if (entrepriseId != null) {
      payload['entreprise_id'] = entrepriseId;
    }
    
    if (tacheId != null) {
      payload['tache_id'] = tacheId;
    }
    
    if (agentId != null) {
      payload['agent_id'] = agentId;
    }
    
    if (prixFixe != null) {
      payload['prix_fixe'] = prixFixe;
    }

    final token = await SessionManager.getToken();
    final headers = token != null ? {'Authorization': 'Bearer $token'} : null;

    debugPrint('[RequestService] POST /demandes payload: $payload');

    final response = await _apiClient.post(
      '/demandes',
      body: payload,
      headers: headers,
    );

    debugPrint('[RequestService] POST /demandes response: $response');

    if (response['success'] != true) {
      final message = response['message'] ?? "Impossible de créer la demande";
      throw ApiException(message: message, statusCode: 400, body: response);
    }
  }

  List<Map<String, dynamic>> _extractRequestsFromResponse(Map<String, dynamic> response) {
    List<dynamic>? dataList;

    final demandesRoot = response['demandes'];
    if (demandesRoot is Map<String, dynamic>) {
      dataList = demandesRoot['data'] as List?;
      debugPrint('[RequestService] Found demandes at root map with ${dataList?.length ?? 0} entrées');
    } else if (demandesRoot is List) {
      dataList = demandesRoot;
      debugPrint('[RequestService] Found demandes at root list with ${dataList.length} entrées');
    }

    final dataNode = response['data'];
    if (dataList == null && dataNode is Map<String, dynamic>) {
      final demandesNode = dataNode['demandes'];
      if (demandesNode is Map<String, dynamic>) {
        dataList = demandesNode['data'] as List?;
        debugPrint('[RequestService] Found demandes in data.demandes map with ${dataList?.length ?? 0} entrées');
      } else if (demandesNode is List) {
        dataList = demandesNode;
        debugPrint('[RequestService] Found demandes in data.demandes list with ${dataList.length} entrées');
      } else {
        dataList = dataNode['data'] as List?;
        if (dataList != null) {
          debugPrint('[RequestService] Found demandes in data.data list with ${dataList.length} entrées');
        }
      }
    } else if (dataList == null && dataNode is List) {
      dataList = dataNode;
      debugPrint('[RequestService] Found demandes directly in data list with ${dataList.length} entrées');
    }

    if (dataList == null) {
      debugPrint('[RequestService] Aucun tableau de demandes détecté dans la réponse.');
      return const [];
    }

    return dataList
        .whereType<dynamic>()
        .map<Map<String, dynamic>>((item) {
          if (item is Map<String, dynamic>) {
            return item;
          }
          final map = Map<String, dynamic>.from((item as Map).cast<String, dynamic>());
          return map;
        })
        .toList();
  }
}
