import 'package:flutter/foundation.dart';

/// Modèle représentant une réclamation Veryfy tel que documenté dans API.md.
///
/// Ce modèle couvre :
/// - les attributs principaux (`type_reclamation`, `objet_reclamation`, `statut`, `priorite`, …)
/// - les relations optionnelles vers `client`, `entreprise` ou `agent`
/// - les métadonnées de résolution et de suivi.
@immutable
class Reclamation {
  const Reclamation({
    required this.id,
    required this.typeReclamation,
    required this.reclamantId,
    required this.objetReclamation,
    required this.description,
    required this.statut,
    required this.priorite,
    required this.dateCreation,
    required this.createdAt,
    required this.updatedAt,
    this.dateResolution,
    this.resolutionNotes,
    this.client,
    this.entreprise,
    this.agent,
    this.metadata,
  });

  /// Identifiant unique de la réclamation.
  final int id;

  /// Type du réclamant (`client`, `entreprise`, `agent`).
  final String typeReclamation;

  /// Identifiant du réclamant associé au type.
  final int reclamantId;

  /// Objet de la réclamation (titre court).
  final String objetReclamation;

  /// Description détaillée.
  final String description;

  /// Statut actuel (`en_attente`, `en_cours`, `resolue`, `rejetee`).
  final String statut;

  /// Priorité (`faible`, `moyenne`, `haute`, `critique`).
  final String priorite;

  /// Date de création métier (souvent identique à `created_at`).
  final DateTime dateCreation;

  /// Date de résolution si le statut est `resolue` ou `rejetee`.
  final DateTime? dateResolution;

  /// Notes de résolution facultatives (renseignées par l'équipe support).
  final String? resolutionNotes;

  /// Timestamps fournis par l’API.
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Relations optionnelles.
  final Map<String, dynamic>? client;
  final Map<String, dynamic>? entreprise;
  final Map<String, dynamic>? agent;

  /// Données supplémentaires éventuelles (filtres, tags…).
  final Map<String, dynamic>? metadata;

  /// Fabrique un modèle à partir d’un JSON API.
  factory Reclamation.fromJson(Map<String, dynamic> json) {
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

    int parseId(dynamic value) {
      if (value is int) return value;
      if (value is String) return int.tryParse(value) ?? 0;
      return 0;
    }

    return Reclamation(
      id: parseId(json['id']),
      typeReclamation: json['type_reclamation'] ?? '',
      reclamantId: parseId(json['reclamant_id']),
      objetReclamation: json['objet_reclamation'] ?? '',
      description: json['description'] ?? '',
      statut: json['statut'] ?? '',
      priorite: json['priorite'] ?? '',
      dateCreation: parseDate(json['date_creation']) ?? DateTime.now(),
      dateResolution: parseDate(json['date_resolution']),
      resolutionNotes: json['resolution_notes'],
      createdAt: parseDate(json['created_at']) ?? DateTime.now(),
      updatedAt: parseDate(json['updated_at']) ?? DateTime.now(),
      client: parseRelation('client'),
      entreprise: parseRelation('entreprise'),
      agent: parseRelation('agent'),
      metadata: json['metadata'] is Map<String, dynamic>
          ? json['metadata'] as Map<String, dynamic>
          : null,
    );
  }

  /// Sérialise le modèle en Map utilisable par l’API.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'type_reclamation': typeReclamation,
      'reclamant_id': reclamantId,
      'objet_reclamation': objetReclamation,
      'description': description,
      'statut': statut,
      'priorite': priorite,
      'date_creation': dateCreation.toIso8601String(),
      'date_resolution': dateResolution?.toIso8601String(),
      'resolution_notes': resolutionNotes,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      if (client != null) 'client': client,
      if (entreprise != null) 'entreprise': entreprise,
      if (agent != null) 'agent': agent,
      if (metadata != null) 'metadata': metadata,
    };
  }

  Reclamation copyWith({
    int? id,
    String? typeReclamation,
    int? reclamantId,
    String? objetReclamation,
    String? description,
    String? statut,
    String? priorite,
    DateTime? dateCreation,
    DateTime? dateResolution,
    String? resolutionNotes,
    DateTime? createdAt,
    DateTime? updatedAt,
    Map<String, dynamic>? client,
    Map<String, dynamic>? entreprise,
    Map<String, dynamic>? agent,
    Map<String, dynamic>? metadata,
  }) {
    return Reclamation(
      id: id ?? this.id,
      typeReclamation: typeReclamation ?? this.typeReclamation,
      reclamantId: reclamantId ?? this.reclamantId,
      objetReclamation: objetReclamation ?? this.objetReclamation,
      description: description ?? this.description,
      statut: statut ?? this.statut,
      priorite: priorite ?? this.priorite,
      dateCreation: dateCreation ?? this.dateCreation,
      dateResolution: dateResolution ?? this.dateResolution,
      resolutionNotes: resolutionNotes ?? this.resolutionNotes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      client: client ?? this.client,
      entreprise: entreprise ?? this.entreprise,
      agent: agent ?? this.agent,
      metadata: metadata ?? this.metadata,
    );
  }
}



