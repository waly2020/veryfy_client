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
    Map<String, dynamic>? interventionData,
  }) async {
    // Construire le recu_paiement pour obtenir le montant correctement calculé
    final recuPaiement = _buildRecuPaiementForService(
      typeService: typeService,
      serviceId: serviceId,
      montant: montant,
      champsPersonnalises: champsPersonnalises,
      clientAddress: clientAddress,
      rdvData: rdvData,
      interventionData: interventionData,
    );
    
    // Utiliser TOUJOURS le total_ttc du recu_paiement comme montant final
    // Le recu_paiement calcule correctement le total (prix + frais de livraison/déplacement)
    final montantFinal = recuPaiement['total_ttc'] as num? ?? montant;
    
    debugPrint('[PaymentService] ===== Montant pour le paiement =====');
    debugPrint('[PaymentService] - montant reçu en paramètre: $montant');
    debugPrint('[PaymentService] - total_ttc du recu_paiement: ${recuPaiement['total_ttc']}');
    debugPrint('[PaymentService] - montant final utilisé: $montantFinal');
    
    final body = <String, dynamic>{
      'montant': montantFinal,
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

    // Le recu_paiement a déjà été construit ci-dessus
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
    Map<String, dynamic>? interventionData,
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
          // clientAddress peut avoir soit 'adresse'/'ville', soit 'rue'/'ville'
          final rue = clientAddress['rue']?.toString() ?? clientAddress['adresse']?.toString() ?? '';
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
        
        // IMPORTANT: Si livraison.souhaitee = true, l'adresse_livraison (rue et ville) est OBLIGATOIRE selon l'API
        // Donc on ne peut mettre souhaitee = true QUE si on a une adresse valide
        // Sinon, souhaitee = false et on n'inclut pas les frais dans le total
        final livraisonSouhaitee = livraisonDisponible && hasValidAddress;
        
        num fraisLivraison = 0;
        final livraisonData = <String, dynamic>{
          'souhaitee': livraisonSouhaitee,
        };
        
        if (livraisonSouhaitee) {
          // Si livraison souhaitée ET adresse valide, inclure tous les détails
          fraisLivraison = _parseToNum(livraison['frais_livraison']) ?? 0;
          livraisonData['frais_livraison'] = fraisLivraison;
          livraisonData['delai_livraison'] = _parseToNum(livraison['delai_livraison']) ?? 0;
          livraisonData['unite_delai'] = (livraison['unite']?.toString() ?? 'JOUR');
          // Adresse obligatoire si souhaitee = true
          livraisonData['adresse_livraison'] = adresseLivraison;
        }
        
        // Calculer explicitement le total_ttc = prix_total_ht + frais_livraison (si applicable)
        final totalTtc = prixTotalHt + fraisLivraison;
        
        debugPrint('[PaymentService] Calcul total_ttc pour vente_produit:');
        debugPrint('[PaymentService] - prix_total_ht: $prixTotalHt');
        debugPrint('[PaymentService] - frais_livraison: $fraisLivraison');
        debugPrint('[PaymentService] - total_ttc calculé: $totalTtc');
        debugPrint('[PaymentService] - montant reçu: $montant');
        
        // Vérifier que le montant passé correspond au calcul attendu
        // Si ce n'est pas le cas, on utilise le calcul explicite
        final montantFinal = (montant == totalTtc) ? montant : totalTtc;
        
        if (montantFinal != montant) {
          debugPrint('[PaymentService] ATTENTION: Le montant reçu ($montant) ne correspond pas au calcul ($totalTtc). Utilisation du montant calculé.');
        }
        
        return {
          'type_paiement': 'service',
          'type_service': 'vente_produit',
          'service_id': serviceId,
          'quantite_commandee': quantiteCommandee,
          'prix_unitaire': prixUnitaire,
          'prix_total_ht': prixTotalHt,
          'livraison': livraisonData,
          'total_ttc': montantFinal,
          'date_commande': formatDate(),
        };

      case 'prise_rdv':
        final rdvPayant = champsPersonnalises['rdv_payant'] as bool? ?? false;
        final prixRdv = rdvPayant ? (_parseToNum(champsPersonnalises['prix_rdv']) ?? 0) : 0;
        final dureeRdv = _parseToNum(champsPersonnalises['duree_rdv_minutes']) ?? 60;
        
        // Utiliser les données sélectionnées par l'utilisateur si disponibles
        String? selectedJour; // lundi, mardi, etc.
        String? selectedStartTimeStr;
        String? selectedEndTimeStr;
        
        if (rdvData != null) {
          // Récupérer le jour sélectionné (lundi, mardi, etc.)
          selectedJour = rdvData['jour']?.toString();
          selectedStartTimeStr = rdvData['heure_debut']?.toString();
          selectedEndTimeStr = rdvData['heure_fin']?.toString();
          
          debugPrint('[PaymentService] RDV Data reçu:');
          debugPrint('[PaymentService] - jour: $selectedJour');
          debugPrint('[PaymentService] - heure_debut: $selectedStartTimeStr');
          debugPrint('[PaymentService] - heure_fin: $selectedEndTimeStr');
        }
        
        // Parser location qui peut être un Map ou une String JSON
        // Le locationType vient de la configuration du service, pas de la sélection utilisateur
        final location = _parseMapOrJson(champsPersonnalises['location']);
        final locationType = location?['type']?.toString() ?? 'bureau';
        
        // Parser deplacement qui peut être un Map ou une String JSON
        final deplacement = _parseMapOrJson(location?['deplacement']);
        
        // Calculer les frais de déplacement : SIMPLE - si inclus alors on les ajoute
        num fraisDeplacement = 0;
        if (deplacement != null && deplacement['inclus'] == true) {
          final frais = _parseToNum(deplacement['frais_deplacement']);
          if (frais != null && frais > 0) {
            fraisDeplacement = frais;
          }
        }
        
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
            final rue = clientAddress['rue']?.toString() ?? clientAddress['adresse']?.toString() ?? '';
            final ville = clientAddress['ville']?.toString() ?? '';
            if (rue.isNotEmpty && ville.isNotEmpty) {
              adresseFinale = {
                'rue': rue,
                'ville': ville,
                'commune': clientAddress['commune']?.toString() ?? '',
                'pays': clientAddress['pays']?.toString() ?? 'Gabon',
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
        
        // Utiliser le jour sélectionné directement (lundi, mardi, etc.)
        final dateStr = selectedJour ?? 'lundi';
        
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
          'date': dateStr, // Jour sélectionné directement (lundi, mardi, etc.)
          'heure_debut': heureDebutStr,
          'heure_fin': heureFinStr,
          'duree_minutes': dureeRdv.toInt(),
          'location': locationData,
        };
        
        debugPrint('[PaymentService] ===== Structure rendez_vous créée =====');
        debugPrint('[PaymentService] - date: ${rendezVousData['date']}');
        debugPrint('[PaymentService] - heure_debut: ${rendezVousData['heure_debut']}');
        debugPrint('[PaymentService] - heure_fin: ${rendezVousData['heure_fin']}');
        debugPrint('[PaymentService] - duree_minutes: ${rendezVousData['duree_minutes']}');
        debugPrint('[PaymentService] - location: ${rendezVousData['location']}');
        
        // Ajouter les frais de déplacement au rendez-vous si applicables
        if (fraisDeplacement > 0) {
          rendezVousData['frais_deplacement'] = fraisDeplacement;
        }
        
        // Calculer explicitement le total_ttc : prix_rdv + frais_deplacement (si applicable)
        final totalTtc = prixRdv + fraisDeplacement;
        
        debugPrint('[PaymentService] ===== Calcul total_ttc pour prise_rdv =====');
        debugPrint('[PaymentService] - locationType (config): $locationType');
        debugPrint('[PaymentService] - prix_rdv: $prixRdv');
        debugPrint('[PaymentService] - frais_deplacement: $fraisDeplacement');
        debugPrint('[PaymentService] - total_ttc calculé: $totalTtc');
        debugPrint('[PaymentService] - montant reçu en paramètre: $montant');
        
        // TOUJOURS utiliser le totalTtc calculé pour garantir la cohérence avec l'API
        final montantFinal = totalTtc;
        
        final recuPaiement = {
          'type_paiement': 'service',
          'type_service': 'prise_rdv',
          'service_id': serviceId,
          'rendez_vous': rendezVousData,
          'prix_rdv': prixRdv,
          'total_ttc': montantFinal,
          'date_reservation': formatDate()
        };
        
        debugPrint('[PaymentService] ===== recu_paiement final pour prise_rdv =====');
        debugPrint('[PaymentService] Date du rendez-vous dans recu_paiement: ${(recuPaiement['rendez_vous'] as Map<String, dynamic>?)?['date']}');
        debugPrint('[PaymentService] JSON complet: ${jsonEncode(recuPaiement)}');
        
        return recuPaiement;

      case 'prestation_service':
        final unitePrix = champsPersonnalises['unite_prix']?.toString() ?? 'forfait';
        final prix = _parseToNum(champsPersonnalises['prix']) ?? 0;
        
        // Construire options_supplementaires avec le jour et le créneau sélectionnés
        final optionsSupplementaires = <Map<String, dynamic>>[];
        
        // Ajouter le jour et le créneau sélectionnés comme options
        if (interventionData != null) {
          final jour = interventionData['jour']?.toString();
          final heureDebut = interventionData['heure_debut']?.toString();
          final heureFin = interventionData['heure_fin']?.toString();
          
          if (jour != null && jour.isNotEmpty) {
            // Formater le nom du jour (capitaliser la première lettre)
            final jourFormate = jour[0].toUpperCase() + jour.substring(1);
            optionsSupplementaires.add({
              'nom': 'Jour: $jourFormate',
              'prix': 0,
            });
          }
          
          if (heureDebut != null && heureFin != null && 
              heureDebut.isNotEmpty && heureFin.isNotEmpty) {
            optionsSupplementaires.add({
              'nom': 'Créneau: $heureDebut - $heureFin',
              'prix': 0,
            });
          }
        }
        
        Map<String, dynamic> detailsPrestation;
        if (unitePrix == 'forfait') {
          detailsPrestation = {
            'unite_prix': 'forfait',
            'quantite': 1,
            'prix_base': prix,
            'options_supplementaires': optionsSupplementaires,
          };
        } else if (unitePrix == 'par_m2') {
          final surfaceM2 = _parseToNum(champsPersonnalises['surface_m2']) ?? 1;
          final prixParM2 = prix;
          detailsPrestation = {
            'unite_prix': 'par_m2',
            'surface_m2': surfaceM2,
            'prix_par_m2': prixParM2,
            'prix_base': prixParM2 * surfaceM2,
            'options_supplementaires': optionsSupplementaires,
          };
        } else {
          // par_heure ou par_unite
          final quantite = _parseToNum(champsPersonnalises['quantite']) ?? 1;
          detailsPrestation = {
            'unite_prix': unitePrix,
            'quantite': quantite,
            'prix_unitaire': prix,
            'prix_base': prix * quantite,
            'options_supplementaires': optionsSupplementaires,
          };
        }
        
        debugPrint('[PaymentService] ===== Construction prestation_service =====');
        debugPrint('[PaymentService] clientAddress reçu: $clientAddress');
        
        // Utiliser l'adresse d'intervention fournie par le composant
        Map<String, dynamic> adresseInterventionData;
        if (clientAddress != null && clientAddress.isNotEmpty) {
          // Utiliser l'adresse fournie (depuis le composant PrestationServiceRecapWidget)
          final rue = clientAddress['rue']?.toString() ?? '';
          final ville = clientAddress['ville']?.toString() ?? '';
          
          debugPrint('[PaymentService] Adresse depuis composant - rue: $rue, ville: $ville');
          
          // Vérifier que rue et ville ne sont pas vides
          if (rue.isEmpty || ville.isEmpty) {
            debugPrint('[PaymentService] ERREUR: Rue ou ville vide dans clientAddress');
            throw Exception('L\'adresse d\'intervention doit contenir au moins la rue et la ville');
          }
          
          adresseInterventionData = {
            'rue': rue,
            'ville': ville,
            'commune': clientAddress['commune']?.toString() ?? '',
            'pays': clientAddress['pays']?.toString() ?? 'Gabon',
          };
        } else {
          debugPrint('[PaymentService] ERREUR: clientAddress est null ou vide');
          throw Exception('L\'adresse d\'intervention est requise pour une prestation de service');
        }
        
        debugPrint('[PaymentService] adresseInterventionData: $adresseInterventionData');
        
        // Construire les données d'intervention
        final interventionMap = <String, dynamic>{
          'adresse_intervention': adresseInterventionData,
        };
        
        // Utiliser les données fournies par le composant (jour, créneau, date calculée)
        if (interventionData != null) {
          if (interventionData['date_prestation'] != null) {
            final datePrestation = interventionData['date_prestation'] as DateTime;
            interventionMap['date_prestation'] = 
                '${datePrestation.year}-${datePrestation.month.toString().padLeft(2, '0')}-${datePrestation.day.toString().padLeft(2, '0')}';
          } else {
            interventionMap['date_prestation'] = 
                DateTime.now().add(const Duration(days: 1)).toIso8601String().split('T')[0];
          }
          
          // Ajouter les heures depuis le créneau sélectionné
          if (interventionData['heure_debut'] != null) {
            interventionMap['heure_debut'] = interventionData['heure_debut']?.toString();
          }
          if (interventionData['heure_fin'] != null) {
            interventionMap['heure_fin'] = interventionData['heure_fin']?.toString();
          }
        } else {
          // Fallback si aucune donnée n'est fournie
          interventionMap['date_prestation'] = 
              DateTime.now().add(const Duration(days: 1)).toIso8601String().split('T')[0];
        }
        
        final recuPaiement = {
          'type_paiement': 'service',
          'type_service': 'prestation_service',
          'service_id': serviceId,
          'details_prestation': detailsPrestation,
          'intervention': interventionMap,
          'prix_base': detailsPrestation['prix_base'] as num,
          'prix_options': 0,
          'prix_total_ht': montant,
          'total_ttc': montant,
          'date_commande': formatDate(),
        };
        
        debugPrint('[PaymentService] ===== recu_paiement final pour prestation_service =====');
        debugPrint('[PaymentService] details_prestation: ${jsonEncode(detailsPrestation)}');
        debugPrint('[PaymentService] details_prestation.options_supplementaires type: ${detailsPrestation['options_supplementaires'].runtimeType}');
        debugPrint('[PaymentService] details_prestation.options_supplementaires valeur: ${detailsPrestation['options_supplementaires']}');
        debugPrint('[PaymentService] intervention: ${jsonEncode(interventionMap)}');
        debugPrint('[PaymentService] intervention.adresse_intervention.rue: ${adresseInterventionData['rue']}');
        debugPrint('[PaymentService] intervention.adresse_intervention.ville: ${adresseInterventionData['ville']}');
        debugPrint('[PaymentService] recu_paiement complet: ${jsonEncode(recuPaiement)}');
        
        return recuPaiement;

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

    // Parser informations_supplementaires qui peut être un Map ou une String JSON
    // IMPORTANT: Ce champ est obligatoire et doit toujours être un objet
    // Si l'objet est vide, on met au moins une clé pour que Laravel l'accepte
    Map<String, dynamic> parseInformationsSupplementaires(dynamic value) {
      debugPrint('[PaymentService] Parsing informations_supplementaires: $value (type: ${value.runtimeType})');
      
      Map<String, dynamic> result;
      
      if (value == null) {
        debugPrint('[PaymentService] informations_supplementaires est null');
        result = {};
      } else if (value is Map<String, dynamic>) {
        debugPrint('[PaymentService] informations_supplementaires est Map<String, dynamic>: $value');
        result = value;
      } else if (value is Map) {
        debugPrint('[PaymentService] informations_supplementaires est Map générique, conversion...');
        result = Map<String, dynamic>.from(value.cast<dynamic, dynamic>());
      } else if (value is String) {
        debugPrint('[PaymentService] informations_supplementaires est String: $value');
        if (value.isEmpty) {
          result = {};
        } else {
          try {
            final decoded = jsonDecode(value);
            debugPrint('[PaymentService] JSON décodé: $decoded (type: ${decoded.runtimeType})');
            if (decoded is Map<String, dynamic>) {
              result = decoded;
            } else if (decoded is Map) {
              result = Map<String, dynamic>.from(decoded.cast<dynamic, dynamic>());
            } else {
              result = {};
            }
          } catch (e) {
            debugPrint('[PaymentService] Erreur lors du parsing JSON: $e');
            result = {};
          }
        }
      } else {
        debugPrint('[PaymentService] Type inattendu, fallback: {}');
        result = {};
      }
      
      // Si l'objet est vide, ajouter une clé pour que Laravel l'accepte
      // Laravel peut rejeter un objet vide {}, donc on met au moins une clé
      if (result.isEmpty) {
        debugPrint('[PaymentService] Objet vide détecté, ajout d\'une clé par défaut');
        result = {'_empty': true};
      }
      
      debugPrint('[PaymentService] Résultat final: $result');
      return result;
    }

    // Récupérer tache_id (peut être null)
    int? tacheId;
    final tacheIdValue = demande['tache_id'];
    if (tacheIdValue != null) {
      if (tacheIdValue is int) {
        tacheId = tacheIdValue;
      } else if (tacheIdValue is String && tacheIdValue.isNotEmpty) {
        tacheId = int.tryParse(tacheIdValue);
      } else if (tacheIdValue is num) {
        tacheId = tacheIdValue.toInt();
      }
    }

    // Parser informations_supplementaires AVANT de construire le recu_paiement
    final informationsSupplementaires = parseInformationsSupplementaires(
      demande['informations_supplementaires']
    );
    
    debugPrint('[PaymentService] informations_supplementaires parsé: $informationsSupplementaires');
    debugPrint('[PaymentService] Type: ${informationsSupplementaires.runtimeType}');
    debugPrint('[PaymentService] Est vide: ${informationsSupplementaires.isEmpty}');
    
    // Construire l'objet demande avec informations_supplementaires toujours présent
    final demandeData = <String, dynamic>{
      'titre': demande['titre']?.toString() ?? '',
      'description': demande['description']?.toString() ?? '',
      'type_demande': demande['type_demande']?.toString() ?? '',
      'priorite': demande['priorite']?.toString() ?? 'normale',
      'tache_id': tacheId,
    };
    
    // S'assurer que informations_supplementaires est toujours présent
    // Même s'il est vide, on le force explicitement
    demandeData['informations_supplementaires'] = informationsSupplementaires;
    
    debugPrint('[PaymentService] demandeData avant recu_paiement: $demandeData');
    debugPrint('[PaymentService] informations_supplementaires dans demandeData: ${demandeData['informations_supplementaires']}');
    debugPrint('[PaymentService] JSON de demandeData: ${jsonEncode(demandeData)}');
    
    final recuPaiement = <String, dynamic>{
      'type_paiement': 'demande_agent',
      'demande_id': demandeId,
      'demande': demandeData,
      'montant_demande': montant,
      'total_ttc': montant,
      'date_demande': formatDate(demande['created_at'] ?? demande['date_creation']),
    };
    
    debugPrint('[PaymentService] Structure demande dans recu_paiement: ${jsonEncode(recuPaiement['demande'])}');
    
    body['recu_paiement'] = recuPaiement;

    debugPrint('[PaymentService] POST /paiements/initier (demande)');
    debugPrint('[PaymentService] Demande ID: $demandeId');
    debugPrint('[PaymentService] Montant: $montant');
    debugPrint('[PaymentService] Structure demande dans recu_paiement:');
    debugPrint('[PaymentService] - titre: ${recuPaiement['demande']['titre']}');
    debugPrint('[PaymentService] - description: ${recuPaiement['demande']['description']}');
    debugPrint('[PaymentService] - type_demande: ${recuPaiement['demande']['type_demande']}');
    debugPrint('[PaymentService] - priorite: ${recuPaiement['demande']['priorite']}');
    debugPrint('[PaymentService] - tache_id: ${recuPaiement['demande']['tache_id']}');
    debugPrint('[PaymentService] - informations_supplementaires: ${recuPaiement['demande']['informations_supplementaires']}');
    debugPrint('[PaymentService] - informations_supplementaires type: ${recuPaiement['demande']['informations_supplementaires'].runtimeType}');
    debugPrint('[PaymentService] - informations_supplementaires isEmpty: ${(recuPaiement['demande']['informations_supplementaires'] as Map).isEmpty}');
    debugPrint('[PaymentService] Recu paiement complet: ${jsonEncode(recuPaiement)}');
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
