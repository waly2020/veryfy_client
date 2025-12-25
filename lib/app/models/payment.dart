import 'package:flutter/foundation.dart';

/// Représente un paiement tel que décrit dans la documentation API (API.md).
///
/// La structure couvre les champs principaux retournés par les endpoints
/// `/api/paiements`, `/api/paiements/{id}` ainsi que les métadonnées
/// associées (relations optionnelles vers client, entreprise, service ou demande).
@immutable
class Payment {
  const Payment({
    required this.id,
    required this.montant,
    required this.typePaiement,
    required this.statut,
    required this.methodePaiement,
    required this.createdAt,
    required this.updatedAt,
    this.clientId,
    this.entrepriseId,
    this.demandeId,
    this.serviceId,
    this.referenceTransaction,
    this.description,
    this.datePaiement,
    this.client,
    this.entreprise,
    this.demande,
    this.service,
    this.metadata,
  });

  /// Identifiant unique du paiement.
  final int id;

  /// Identifiants relationnels (tous optionnels côté API).
  final int? clientId;
  final int? entrepriseId;
  final int? demandeId;
  final int? serviceId;

  /// Montant du paiement (FCFA dans l’écosystème Veryfy).
  final double montant;

  /// Type de paiement (`demande`, `service`, `abonnement`, `prestation`, …).
  final String typePaiement;

  /// Statut normalisé (`paye`, `en_attente`, `failed`, `refund`, …).
  final String statut;

  /// Méthode utilisée (`mobile_money`, `carte_bancaire`, `banque`, `especes`, …).
  final String methodePaiement;

  /// Référence externe éventuelle (transaction PSP, numéro de reçu, …).
  final String? referenceTransaction;

  /// Description libre ou note ajoutée côté back-office.
  final String? description;

  /// Date de paiement effective (lorsqu’un paiement est marqué comme payé).
  final DateTime? datePaiement;

  /// Timestamps fournis par l’API.
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Relations optionnelles incluses dans certaines réponses API.
  final Map<String, dynamic>? client;
  final Map<String, dynamic>? entreprise;
  final Map<String, dynamic>? demande;
  final Map<String, dynamic>? service;

  /// Données supplémentaires éventuelles (ex : décomptes, breakdown).
  final Map<String, dynamic>? metadata;

  /// Construit un [Payment] depuis la réponse JSON de l’API.
  factory Payment.fromJson(Map<String, dynamic> json) {
    double parseMontant(dynamic value) {
      if (value == null) return 0;
      if (value is num) return value.toDouble();
      if (value is String) {
        return double.tryParse(value) ?? 0;
      }
      return 0;
    }

    DateTime? parseDate(dynamic value) {
      if (value == null) return null;
      if (value is DateTime) return value;
      if (value is String && value.isNotEmpty) {
        return DateTime.tryParse(value);
      }
      return null;
    }

    Map<String, dynamic>? parseRelation(String key) {
      final relation = json[key];
      if (relation is Map<String, dynamic>) {
        return relation;
      }
      return null;
    }

    return Payment(
      id: json['id'] is String ? int.parse(json['id']) : json['id'] ?? 0,
      clientId: json['client_id'],
      entrepriseId: json['entreprise_id'],
      demandeId: json['demande_id'],
      serviceId: json['service_id'],
      montant: parseMontant(json['montant']),
      typePaiement: json['type_paiement'] ?? '',
      statut: json['statut'] ?? '',
      methodePaiement: json['methode_paiement'] ?? '',
      referenceTransaction: json['reference_transaction'],
      description: json['description'],
      datePaiement: parseDate(json['date_paiement']),
      createdAt: parseDate(json['created_at']) ?? DateTime.now(),
      updatedAt: parseDate(json['updated_at']) ?? DateTime.now(),
      client: parseRelation('client'),
      entreprise: parseRelation('entreprise'),
      demande: parseRelation('demande'),
      service: parseRelation('service'),
      metadata: json['metadata'] is Map<String, dynamic> ? json['metadata'] as Map<String, dynamic> : null,
    );
  }

  /// Sérialise le paiement vers un [Map] compatible API.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'client_id': clientId,
      'entreprise_id': entrepriseId,
      'demande_id': demandeId,
      'service_id': serviceId,
      'montant': montant,
      'type_paiement': typePaiement,
      'statut': statut,
      'methode_paiement': methodePaiement,
      'reference_transaction': referenceTransaction,
      'description': description,
      'date_paiement': datePaiement?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      if (client != null) 'client': client,
      if (entreprise != null) 'entreprise': entreprise,
      if (demande != null) 'demande': demande,
      if (service != null) 'service': service,
      if (metadata != null) 'metadata': metadata,
    };
  }

  /// Crée une copie avec quelques champs modifiés.
  Payment copyWith({
    int? id,
    int? clientId,
    int? entrepriseId,
    int? demandeId,
    int? serviceId,
    double? montant,
    String? typePaiement,
    String? statut,
    String? methodePaiement,
    String? referenceTransaction,
    String? description,
    DateTime? datePaiement,
    DateTime? createdAt,
    DateTime? updatedAt,
    Map<String, dynamic>? client,
    Map<String, dynamic>? entreprise,
    Map<String, dynamic>? demande,
    Map<String, dynamic>? service,
    Map<String, dynamic>? metadata,
  }) {
    return Payment(
      id: id ?? this.id,
      clientId: clientId ?? this.clientId,
      entrepriseId: entrepriseId ?? this.entrepriseId,
      demandeId: demandeId ?? this.demandeId,
      serviceId: serviceId ?? this.serviceId,
      montant: montant ?? this.montant,
      typePaiement: typePaiement ?? this.typePaiement,
      statut: statut ?? this.statut,
      methodePaiement: methodePaiement ?? this.methodePaiement,
      referenceTransaction: referenceTransaction ?? this.referenceTransaction,
      description: description ?? this.description,
      datePaiement: datePaiement ?? this.datePaiement,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      client: client ?? this.client,
      entreprise: entreprise ?? this.entreprise,
      demande: demande ?? this.demande,
      service: service ?? this.service,
      metadata: metadata ?? this.metadata,
    );
  }
}


