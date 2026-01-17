/// Configuration globale de l'application Veryfy Client.
///
/// Centralise les constantes partagées (URL d'API, en-têtes par défaut, clés
/// de stockage local, etc.) afin de faciliter la maintenance.
class AppConfig {
  AppConfig._();

  /// URL de base de l'API Veryfy.
  static const String baseUrl = 'https://www.veryfy.fr/api';
  static const String baseUrlImage = 'https://www.veryfy.fr/storage/';

  /// En-têtes HTTP applicables à la majorité des requêtes JSON.
  static const Map<String, String> defaultJsonHeaders = {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  /// Clés utilisées pour persister les informations d'authentification.
  static const String storageAuthTokenKey = 'veryfy_auth_token';
  static const String storageUserKey = 'veryfy_user';
}
