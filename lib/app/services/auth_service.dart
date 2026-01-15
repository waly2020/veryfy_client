import 'package:flutter/foundation.dart';

import 'api_client.dart';
import 'session_manager.dart';

/// Service d'authentification et de gestion des comptes clients.
class AuthService {
  AuthService({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  /// Connecte un client via l'endpoint `/api/auth/clients/login`.
  ///
  /// Retourne les informations du client et persiste le token si présent.
  Future<Map<String, dynamic>> loginClient({
    required String email,
    required String password,
  }) async {
    debugPrint('[AuthService] POST /auth/clients/login | email=$email');

    final response = await _apiClient.post(
      '/auth/clients/login',
      body: {'email': email, 'password': password},
    );

    debugPrint('[AuthService] POST /auth/clients/login response: $response');

    final success = response['success'] == true;
    if (!success) {
      final message = response['message'] ?? 'Connexion impossible';
      throw ApiException(message: message, statusCode: 400, body: response);
    }

    final data = response['data'] as Map<String, dynamic>? ?? {};
    final client = data['client'] as Map<String, dynamic>? ?? data;
    final token = data['token']?.toString() ?? response['token']?.toString();

    if (token != null && token.isNotEmpty) {
      await SessionManager.saveSession(token: token, user: client);
    } else {
      debugPrint('[AuthService] Aucun token reçu lors de la connexion.');
    }

    return client;
  }

  /// Inscrit un client en appelant l'endpoint `/api/auth/clients/register`.
  ///
  /// Retourne les données du client telles que renvoyées par l'API.
  /// En cas de succès, le token d'authentification et les informations
  /// cliente sont sauvegardés via [SessionManager].
  Future<Map<String, dynamic>> registerClient({
    required String nom,
    required String prenom,
    required String email,
    required String password,
    required String type,
    String? passwordConfirmation,
    String? telephone,
    String? adresse,
    String? ville,
    String? dateNaissance,
    int? agentId,
    int? entrepriseId,
  }) async {
    final response = await _apiClient.post(
      '/auth/clients/register',
      body: {
        'nom': nom,
        'prenom': prenom,
        'email': email,
        'password': password,
        'password_confirmation': passwordConfirmation ?? password,
        'type': type,
        if (telephone != null && telephone.isNotEmpty) 'telephone': telephone,
        if (adresse != null && adresse.isNotEmpty) 'adresse': adresse,
        if (ville != null && ville.isNotEmpty) 'ville': ville,
        if (dateNaissance != null && dateNaissance.isNotEmpty)
          'date_naissance': dateNaissance,
        if (agentId != null) 'agent_id': agentId,
        if (entrepriseId != null) 'entreprise_id': entrepriseId,
      },
    );

    final success = response['success'] == true;
    if (!success) {
      final message =
          response['message'] ?? 'Impossible de créer le compte client';
      throw ApiException(message: message, statusCode: 400, body: response);
    }

    final data = response['data'] as Map<String, dynamic>? ?? {};
    final client = data['client'] as Map<String, dynamic>? ?? {};
    final token = data['token']?.toString();

    if (token != null && token.isNotEmpty) {
      await SessionManager.saveSession(token: token, user: client);
    }

    return client;
  }

  /// Retourne `true` si un token d'authentification est déjà stocké.
  Future<bool> isLoggedIn() => SessionManager.isLoggedIn();

  Future<void> logout() async {
    final token = await SessionManager.getToken();

    if (token != null && token.isNotEmpty) {
      try {
        debugPrint('[AuthService] POST /auth/clients/logout');
        await _apiClient.post(
          '/auth/clients/logout',
          headers: {'Authorization': 'Bearer $token'},
        );
      } on ApiException catch (e) {
        debugPrint('[AuthService] Logout API error: ${e.message}');
      } catch (e) {
        debugPrint('[AuthService] Unexpected logout error: $e');
      }
    }

    await SessionManager.clearSession();
    debugPrint('[AuthService] Session cleared locally');
  }

  /// Met à jour les informations d'un client via l'endpoint `/api/clients/{id}`.
  Future<Map<String, dynamic>> updateClient({
    required int clientId,
    String? nom,
    String? prenom,
    String? email,
    String? telephone,
    String? adresse,
    String? ville,
    String? dateNaissance,
    String? password,
    String? passwordConfirmation,
  }) async {
    debugPrint('[AuthService] PUT /clients/$clientId');

    final body = <String, dynamic>{};
    if (nom != null && nom.isNotEmpty) body['nom'] = nom;
    if (prenom != null && prenom.isNotEmpty) body['prenom'] = prenom;
    if (email != null && email.isNotEmpty) body['email'] = email;
    if (telephone != null && telephone.isNotEmpty)
      body['telephone'] = telephone;
    if (adresse != null && adresse.isNotEmpty) body['adresse'] = adresse;
    if (ville != null && ville.isNotEmpty) body['ville'] = ville;
    if (dateNaissance != null && dateNaissance.isNotEmpty)
      body['date_naissance'] = dateNaissance;
    if (password != null && password.isNotEmpty) {
      body['password'] = password;
      body['password_confirmation'] = passwordConfirmation ?? password;
    }

    final token = await SessionManager.getToken();
    final headers = token != null ? {'Authorization': 'Bearer $token'} : null;

    final response = await _apiClient.put(
      '/clients/$clientId',
      body: body,
      headers: headers,
    );

    debugPrint('[AuthService] PUT /clients/$clientId response: $response');

    final success = response['success'] == true;
    if (!success) {
      final message =
          response['message'] ?? 'Impossible de mettre à jour le client';
      throw ApiException(message: message, statusCode: 400, body: response);
    }

    final data = response['data'] as Map<String, dynamic>? ?? {};

    // Mettre à jour la session si les données sont présentes
    if (data.isNotEmpty) {
      final currentUser = await SessionManager.getUser();
      final token = await SessionManager.getToken();
      if (token != null && currentUser != null) {
        final updatedUser = {...currentUser, ...data};
        await SessionManager.saveSession(token: token, user: updatedUser);
      }
    }

    return data;
  }

  /// Vérifie le code 2FA et active le compte client via l'endpoint `/api/auth/clients/verify-2fa`.
  ///
  /// Retourne les informations du client activé et persiste le token si présent.
  Future<Map<String, dynamic>> verify2FA({
    required String email,
    String? firebaseToken,
  }) async {
    debugPrint('[AuthService] POST /auth/clients/verify-2fa | email=$email');

    final response = await _apiClient.post(
      '/auth/clients/verify-2fa',
      body: {
        'email': email,
        if (firebaseToken != null && firebaseToken.isNotEmpty)
          'firebase_token': firebaseToken,
      },
    );

    debugPrint(
      '[AuthService] POST /auth/clients/verify-2fa response: $response',
    );

    final success = response['success'] == true;
    if (!success) {
      final message = response['message'] ?? 'Vérification 2FA impossible';
      throw ApiException(message: message, statusCode: 400, body: response);
    }

    final data = response['data'] as Map<String, dynamic>? ?? {};
    final client = data['client'] as Map<String, dynamic>? ?? data;
    final token = data['token']?.toString() ?? response['token']?.toString();

    if (token != null && token.isNotEmpty) {
      await SessionManager.saveSession(token: token, user: client);
    } else {
      debugPrint('[AuthService] Aucun token reçu lors de la vérification 2FA.');
    }

    return client;
  }

  /// Récupère un client par email en appelant l'endpoint `/api/auth/clients/find-by-email`.
  ///
  /// Retourne les informations du client (email et téléphone si disponible).
  Future<Map<String, dynamic>> findClientByEmail({
    required String email,
  }) async {
    debugPrint('[AuthService] POST /auth/clients/find-by-email | email=$email');

    final response = await _apiClient.post(
      '/auth/clients/find-by-email',
      body: {'email': email},
    );

    debugPrint(
      '[AuthService] POST /auth/clients/find-by-email response: $response',
    );

    final success = response['success'] == true;
    if (!success) {
      final message = response['message'] ?? 'Client non trouvé';
      throw ApiException(message: message, statusCode: 404, body: response);
    }

    final data = response['data'] as Map<String, dynamic>? ?? {};

    return data;
  }

  /// Réinitialise le mot de passe après vérification 2FA.
  ///
  /// Endpoint: POST /api/auth/clients/reset-password
  /// La vérification 2FA Firebase se fait côté application mobile.
  Future<void> resetPassword({
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    debugPrint(
      '[AuthService] POST /auth/clients/reset-password | email=$email',
    );

    final response = await _apiClient.post(
      '/auth/clients/reset-password',
      body: {
        'email': email,
        'password': password,
        'password_confirmation': passwordConfirmation,
      },
    );

    debugPrint(
      '[AuthService] POST /auth/clients/reset-password response: $response',
    );

    final success = response['success'] == true;
    if (!success) {
      final message =
          response['message'] ?? 'Impossible de réinitialiser le mot de passe';
      throw ApiException(message: message, statusCode: 400, body: response);
    }
  }
}
