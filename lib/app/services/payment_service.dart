import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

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
    required String typeService,
    required Map<String, dynamic> champsPersonnalises,
    int? entrepriseId,
    int? clientId,
    String? description,
    String? payerName,
    String? phone,
    String? raisonSociale,
    Map<String, dynamic>? clientAddress,
    Map<String, dynamic>? rdvData,
  }) async {
    final body = <String, dynamic>{
      'montant': montant,
      'type_paiement': 'service',
      'service_id': serviceId,
    };
    
    // Inclure entreprise_id seulement s'il n'est pas null
    if (entrepriseId != null) {
      body['entreprise_id'] = entrepriseId;
    }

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

    // Construire le recu_paiement selon le type de service
    final recuPaiement = _buildRecuPaiementForService(
      typeService: typeService,
      serviceId: serviceId,
      montant: montant,
      champsPersonnalises: champsPersonnalises,
      clientAddress: clientAddress,
      rdvData: rdvData,
    );
    body['recu_paiement'] = recuPaiement;

    debugPrint('[PaymentService] POST /paiements/initier (service)');
    debugPrint('[PaymentService] Body Map: $body');
    debugPrint('[PaymentService] Body JSON encodé: ${jsonEncode(body)}');
    
    try {
      final response = await _apiClient.post(
        '/paiements/initier',
        body: body,
      );

      debugPrint('[PaymentService] Réponse reçue: $response');
      
      if (response['success'] != true) {
        final message = response['message'] ?? 'Impossible d\'initier le paiement';
        throw ApiException(message: message, statusCode: 400, body: response);
      }

      final data = response['data'] as Map<String, dynamic>? ?? {};
      return data;
    } catch (e) {
      debugPrint('[PaymentService] Exception capturée: $e');
      rethrow;
    }
  }

  /// Construit le recu_paiement selon le type de service
  Map<String, dynamic> _buildRecuPaiementForService({
    required String typeService,
    required int serviceId,
    required num montant,
    required Map<String, dynamic> champsPersonnalises,
    Map<String, dynamic>? clientAddress,
    Map<String, dynamic>? rdvData,
  }) {
    // Formater la date au format ISO 8601
    String formatDate() {
      final now = DateTime.now().toUtc();
      return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}T${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}Z';
    }

    switch (typeService.toLowerCase()) {
      case 'vente_produit':
        final prixUnitaire = _parseToNum(champsPersonnalises['prix_unitaire']) ?? 0;
        final quantiteCommandee = 1; // Par défaut, quantité de 1
        final prixTotalHt = prixUnitaire * quantiteCommandee;
        final livraison = champsPersonnalises['livraison'] as Map<String, dynamic>?;
        final livraisonDisponible = livraison != null && livraison['disponible'] == true;
        
        // Récupérer l'adresse de livraison depuis champsPersonnalises ou clientAddress
        Map<String, dynamic>? adresseLivraison = livraison?['adresse_livraison'] as Map<String, dynamic>?;
        
        // Si aucune adresse dans champsPersonnalises, utiliser l'adresse du client
        if (adresseLivraison == null && clientAddress != null) {
          final rue = clientAddress['adresse']?.toString() ?? '';
          final ville = clientAddress['ville']?.toString() ?? '';
          if (rue.isNotEmpty && ville.isNotEmpty) {
            adresseLivraison = {
              'rue': rue,
              'ville': ville,
              'commune': clientAddress['commune']?.toString() ?? '',
              'pays': clientAddress['pays']?.toString() ?? 'Bénin',
            };
          }
        }
        
        // Vérifier si on a une adresse valide (rue et ville non vides)
        final hasValidAddress = adresseLivraison != null &&
            (adresseLivraison['rue']?.toString() ?? '').isNotEmpty &&
            (adresseLivraison['ville']?.toString() ?? '').isNotEmpty;
        
        // La livraison est souhaitée seulement si disponible ET qu'on a une adresse valide
        final livraisonSouhaitee = livraisonDisponible && hasValidAddress;
        
        final livraisonData = <String, dynamic>{
          'souhaitee': livraisonSouhaitee,
        };
        
        if (livraisonSouhaitee) {
          livraisonData['frais_livraison'] = _parseToNum(livraison['frais_livraison']) ?? 0;
          livraisonData['delai_livraison'] = _parseToNum(livraison['delai_livraison']) ?? 0;
          livraisonData['unite_delai'] = (livraison['unite']?.toString() ?? 'JOUR');
          // adresseLivraison n'est pas null ici car livraisonSouhaitee implique hasValidAddress
          livraisonData['adresse_livraison'] = adresseLivraison;
        }
        
        return {
          'type_paiement': 'service',
          'type_service': 'vente_produit',
          'service_id': serviceId,
          'quantite_commandee': quantiteCommandee,
          'prix_unitaire': prixUnitaire,
          'prix_total_ht': prixTotalHt,
          'livraison': livraisonData,
          'total_ttc': montant,
          'date_commande': formatDate(),
        };

      case 'prise_rdv':
        final rdvPayant = champsPersonnalises['rdv_payant'] as bool? ?? false;
        final prixRdv = rdvPayant ? (_parseToNum(champsPersonnalises['prix_rdv']) ?? 0) : 0;
        final dureeRdv = _parseToNum(champsPersonnalises['duree_rdv_minutes']) ?? 60;
        
        // Utiliser les données sélectionnées par l'utilisateur si disponibles
        DateTime? selectedDate;
        String? selectedStartTimeStr;
        String? selectedEndTimeStr;
        String? selectedLocationType;
        
        if (rdvData != null) {
          selectedDate = rdvData['date'] as DateTime?;
          selectedStartTimeStr = rdvData['heure_debut']?.toString();
          selectedEndTimeStr = rdvData['heure_fin']?.toString();
          selectedLocationType = rdvData['location_type']?.toString();
        }
        
        // Parser location qui peut être un Map ou une String JSON
        final location = _parseMapOrJson(champsPersonnalises['location']);
        final locationType = selectedLocationType ?? location?['type']?.toString() ?? 'bureau';
        
        // Parser deplacement qui peut être un Map ou une String JSON
        final deplacement = _parseMapOrJson(location?['deplacement']);
        final fraisDeplacement = locationType == 'domicile' 
            ? (_parseToNum(deplacement?['frais_deplacement']) ?? 0)
            : 0;
        
        final locationData = <String, dynamic>{
          'type': locationType,
        };
        
        // Adresse obligatoire si location type = "domicile"
        if (locationType == 'domicile') {
          // Parser adresse qui peut être un Map ou une String JSON
          final adresse = _parseMapOrJson(location?['adresse']);
          
          // Si aucune adresse dans location, utiliser l'adresse du client
          Map<String, dynamic>? adresseFinale = adresse;
          if (adresseFinale == null && clientAddress != null) {
            final rue = clientAddress['adresse']?.toString() ?? '';
            final ville = clientAddress['ville']?.toString() ?? '';
            if (rue.isNotEmpty && ville.isNotEmpty) {
              adresseFinale = {
                'rue': rue,
                'ville': ville,
                'commune': clientAddress['commune']?.toString() ?? '',
                'pays': clientAddress['pays']?.toString() ?? 'Bénin',
              };
            }
          }
          
          // Vérifier si on a une adresse valide (rue et ville non vides)
          final hasValidAddress = adresseFinale != null &&
              (adresseFinale['rue']?.toString() ?? '').isNotEmpty &&
              (adresseFinale['ville']?.toString() ?? '').isNotEmpty;
          
          if (hasValidAddress) {
            locationData['adresse'] = adresseFinale;
          } else {
            // Si pas d'adresse valide, changer le type à "bureau" pour éviter erreur 422
            locationData['type'] = 'bureau';
          }
        }
        
        // Formater la date (YYYY-MM-DD)
        String dateStr;
        if (selectedDate != null) {
          dateStr = '${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}';
        } else {
          final defaultDate = DateTime.now().add(const Duration(days: 1));
          dateStr = '${defaultDate.year}-${defaultDate.month.toString().padLeft(2, '0')}-${defaultDate.day.toString().padLeft(2, '0')}';
        }
        
        // Formater les heures (HH:mm)
        String heureDebutStr;
        String heureFinStr;
        if (selectedStartTimeStr != null && selectedEndTimeStr != null) {
          heureDebutStr = selectedStartTimeStr;
          heureFinStr = selectedEndTimeStr;
        } else {
          heureDebutStr = '09:00';
          final endMinutes = 9 * 60 + dureeRdv.toInt();
          heureFinStr = '${(endMinutes ~/ 60).toString().padLeft(2, '0')}:${(endMinutes % 60).toString().padLeft(2, '0')}';
        }
        
        final rendezVousData = <String, dynamic>{
          'date': dateStr,
          'heure_debut': heureDebutStr,
          'heure_fin': heureFinStr,
          'duree_minutes': dureeRdv.toInt(),
          'location': locationData,
        };
        
        if (fraisDeplacement > 0) {
          rendezVousData['frais_deplacement'] = fraisDeplacement;
        }
        
        return {
          'type_paiement': 'service',
          'type_service': 'prise_rdv',
          'service_id': serviceId,
          'rendez_vous': rendezVousData,
          'prix_rdv': prixRdv,
          'total_ttc': montant,
          'date_reservation': formatDate(),
        };

      case 'prestation_service':
        final unitePrix = champsPersonnalises['unite_prix']?.toString() ?? 'forfait';
        final prix = _parseToNum(champsPersonnalises['prix']) ?? 0;
        
        Map<String, dynamic> detailsPrestation;
        if (unitePrix == 'forfait') {
          detailsPrestation = {
            'unite_prix': 'forfait',
            'quantite': 1,
            'prix_base': prix,
            'options_supplementaires': [],
          };
        } else if (unitePrix == 'par_m2') {
          final surfaceM2 = _parseToNum(champsPersonnalises['surface_m2']) ?? 1;
          final prixParM2 = prix;
          detailsPrestation = {
            'unite_prix': 'par_m2',
            'surface_m2': surfaceM2,
            'prix_par_m2': prixParM2,
            'prix_base': prixParM2 * surfaceM2,
            'options_supplementaires': [],
          };
        } else {
          // par_heure ou par_unite
          final quantite = _parseToNum(champsPersonnalises['quantite']) ?? 1;
          detailsPrestation = {
            'unite_prix': unitePrix,
            'quantite': quantite,
            'prix_unitaire': prix,
            'prix_base': prix * quantite,
            'options_supplementaires': [],
          };
        }
        
        // Récupérer l'adresse d'intervention depuis les champs personnalisés si disponible
        // Parser adresse_intervention qui peut être un Map ou une String JSON
        Map<String, dynamic>? adresseIntervention = _parseMapOrJson(champsPersonnalises['adresse_intervention']);
        
        // Si aucune adresse dans champsPersonnalises, utiliser l'adresse du client
        if (adresseIntervention == null && clientAddress != null) {
          final rue = clientAddress['adresse']?.toString() ?? '';
          final ville = clientAddress['ville']?.toString() ?? '';
          if (rue.isNotEmpty && ville.isNotEmpty) {
            adresseIntervention = {
              'rue': rue,
              'ville': ville,
              'commune': clientAddress['commune']?.toString() ?? '',
              'pays': clientAddress['pays']?.toString() ?? 'Bénin',
            };
          }
        }
        
        // Vérifier si on a une adresse valide (rue et ville non vides)
        final hasValidAddress = adresseIntervention != null &&
            (adresseIntervention['rue']?.toString() ?? '').isNotEmpty &&
            (adresseIntervention['ville']?.toString() ?? '').isNotEmpty;
        
        final adresseInterventionData = hasValidAddress
            ? Map<String, dynamic>.from(adresseIntervention!)
            : {
                'rue': clientAddress?['adresse']?.toString() ?? '',
                'ville': clientAddress?['ville']?.toString() ?? '',
                'commune': clientAddress?['commune']?.toString() ?? '',
                'pays': clientAddress?['pays']?.toString() ?? 'Bénin',
              };
        
        return {
          'type_paiement': 'service',
          'type_service': 'prestation_service',
          'service_id': serviceId,
          'details_prestation': detailsPrestation,
          'intervention': {
            'date_prestation': DateTime.now().add(const Duration(days: 1)).toIso8601String().split('T')[0],
            'adresse_intervention': adresseInterventionData,
          },
          'prix_base': detailsPrestation['prix_base'] as num,
          'prix_options': 0,
          'prix_total_ht': montant,
          'total_ttc': montant,
          'date_commande': formatDate(),
        };

      default:
        // Fallback pour types inconnus
        return {
          'type_paiement': 'service',
          'type_service': typeService,
          'service_id': serviceId,
          'total_ttc': montant,
          'date_commande': formatDate(),
        };
    }
  }

  num? _parseToNum(dynamic value) {
    if (value == null) return null;
    if (value is num) return value;
    if (value is String) {
      return num.tryParse(value);
    }
    return null;
  }

  /// Parse une valeur qui peut être un Map ou une String JSON
  Map<String, dynamic>? _parseMapOrJson(dynamic value) {
    if (value == null) return null;
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value.cast<dynamic, dynamic>());
    if (value is String && value.isNotEmpty) {
      try {
        final decoded = jsonDecode(value);
        if (decoded is Map<String, dynamic>) return decoded;
        if (decoded is Map) return Map<String, dynamic>.from(decoded.cast<dynamic, dynamic>());
      } catch (_) {
        // Ignore JSON parse errors
      }
    }
    return null;
  }

  /// Initie un paiement pour une demande d'agent.
  Future<Map<String, dynamic>> initiatePaymentForDemande({
    required num montant,
    required int demandeId,
    required Map<String, dynamic> demande,
    int? entrepriseId,
    int? clientId,
    String? description,
    String? payerName,
    String? phone,
    String? raisonSociale,
  }) async {
    final body = <String, dynamic>{
      'montant': montant,
      'type_paiement': 'demande_agent',
      'demande_id': demandeId,
    };
    
    if (entrepriseId != null) {
      body['entreprise_id'] = entrepriseId;
    }
    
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

    // Construire le recu_paiement pour une demande
    // Formater la date au format ISO 8601 (sans millisecondes si possible)
    String formatDate(dynamic dateValue) {
      if (dateValue == null) {
        final now = DateTime.now().toUtc();
        return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}T${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}Z';
      }
      if (dateValue is String) {
        try {
          final date = DateTime.parse(dateValue).toUtc();
          return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}T${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}:${date.second.toString().padLeft(2, '0')}Z';
        } catch (_) {
          return dateValue;
        }
      }
      return DateTime.now().toUtc().toIso8601String().replaceAll(RegExp(r'\.\d{3}'), '');
    }

    final recuPaiement = <String, dynamic>{
      'type_paiement': 'demande_agent',
      'demande_id': demandeId,
      'demande': {
        'titre': demande['titre']?.toString() ?? '',
        'description': demande['description']?.toString() ?? '',
        'type_demande': demande['type_demande']?.toString() ?? '',
        'priorite': demande['priorite']?.toString() ?? '',
        'tache_id': demande['tache_id'],
        // informations_supplementaires est obligatoire, même si vide
        'informations_supplementaires': demande['informations_supplementaires'] as Map<String, dynamic>? ?? {},
      },
      'montant_demande': montant,
      'total_ttc': montant,
      'date_demande': formatDate(demande['created_at']),
    };
    
    body['recu_paiement'] = recuPaiement;

    debugPrint('[PaymentService] POST /paiements/initier (demande)');
    debugPrint('[PaymentService] Body Map: $body');
    debugPrint('[PaymentService] Body JSON encodé: ${jsonEncode(body)}');
    
    try {
      final response = await _apiClient.post(
        '/paiements/initier',
        body: body,
      );

      debugPrint('[PaymentService] Réponse reçue: $response');
      
      if (response['success'] != true) {
        final message = response['message'] ?? 'Impossible d\'initier le paiement';
        throw ApiException(message: message, statusCode: 400, body: response);
      }

      final data = response['data'] as Map<String, dynamic>? ?? {};
      return data;
    } catch (e) {
      debugPrint('[PaymentService] Exception capturée: $e');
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
