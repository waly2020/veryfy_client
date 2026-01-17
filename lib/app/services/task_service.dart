import 'api_client.dart';

/// Service de récupération des tâches/prestations Veryfy.
class TaskService {
  TaskService({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  /// Récupère les tâches d'un client avec pagination optionnelle.
  Future<List<Map<String, dynamic>>> fetchClientTasks({
    required int clientId,
    int page = 1,
    int perPage = 20,
  }) async {
    final response = await _apiClient.get(
      '/taches/client/$clientId',
      queryParameters: {
        'page': '$page',
        'per_page': '$perPage',
      },
    );

    if (response['success'] != true) {
      final message = response['message'] ?? "Impossible de récupérer les tâches";
      throw ApiException(message: message, statusCode: 400, body: response);
    }

    final data = response['taches'] ?? response['data'];

    if (data is Map<String, dynamic>) {
      // Structure: { data: [...] }
      final directList = data['data'];
      if (directList is List) {
        return directList
            .whereType<dynamic>()
            .map<Map<String, dynamic>>((item) => item is Map<String, dynamic>
                ? item
                : Map<String, dynamic>.from((item as Map).cast()))
            .toList();
      }

      // Structure: { client: {...}, taches: { data: [...] } }
      final nested = data['taches'];
      if (nested is Map<String, dynamic>) {
        final list = nested['data'] as List?;
        if (list != null) {
          return list
              .whereType<dynamic>()
              .map<Map<String, dynamic>>((item) => item is Map<String, dynamic>
                  ? item
                  : Map<String, dynamic>.from((item as Map).cast()))
              .toList();
        }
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

  Future<Map<String, dynamic>> fetchTaskDetail(int taskId) async {
    final response = await _apiClient.get('/taches/$taskId');

    if (response['success'] != true) {
      final message = response['message'] ?? "Impossible de récupérer la tâche";
      throw ApiException(message: message, statusCode: 400, body: response);
    }

    final data = response['data'] ?? response['tache'];
    if (data is Map<String, dynamic>) {
      return data;
    }

    throw ApiException(
      message: 'La réponse de la tâche est invalide',
      statusCode: 500,
      body: response,
    );
  }

  /// Ajoute un commentaire à une tâche.
  /// 
  /// Paramètres:
  /// - [taskId] : ID de la tâche
  /// - [contenu] : Contenu du commentaire (max 1000 caractères)
  /// - [commentableType] : Type d'auteur (ex: "App\\Models\\Client")
  /// - [commentableId] : ID de l'auteur du commentaire
  Future<Map<String, dynamic>> addCommentToTask({
    required int taskId,
    required String contenu,
    required String commentableType,
    required int commentableId,
  }) async {
    final response = await _apiClient.post(
      '/commentaires/tache/$taskId',
      body: {
        'contenu': contenu,
        'commentable_type': commentableType,
        'commentable_id': commentableId,
      },
    );

    if (response['success'] != true) {
      final message = response['message'] ?? "Impossible d'ajouter le commentaire";
      throw ApiException(message: message, statusCode: 400, body: response);
    }

    final data = response['data'] ?? response['commentaire'];
    if (data is Map<String, dynamic>) {
      return data;
    }

    throw ApiException(
      message: 'La réponse du commentaire est invalide',
      statusCode: 500,
      body: response,
    );
  }
}
