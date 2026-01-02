# 📄 Structure du Champ `recu_paiement` - Documentation Technique

## 🎯 Objectif

Le champ `recu_paiement` (JSON) dans la table `paiements` stocke **tous les choix et informations spécifiques** que l'utilisateur a sélectionnés lors du paiement, en fonction du type de service ou du type de paiement.

Ce document définit la structure JSON pour chaque cas d'usage avant l'implémentation.

---

## 📋 Vue d'Ensemble

Le champ `recu_paiement` est **obligatoire** (non nullable) et doit être structuré différemment selon :

1. **Le type de paiement** (`type_paiement`) : `demande_agent`, `service`, `abonnement`, `prestation`
2. **Le type de service** (`type_service`) : `vente_produit`, `prise_rdv`, `prestation_service` (si `type_paiement = 'service'`)

---

## 🔹 1. Paiement Type : `service` + Service Type : `vente_produit`

### Structure JSON proposée

```json
{
  "type_paiement": "service",
  "type_service": "vente_produit",
  "service_id": 123,
  "quantite_commandee": 5,
  "prix_unitaire": 5000,
  "prix_total_ht": 25000,
  "livraison": {
    "souhaitee": true,
    "adresse_livraison": {
      "rue": "123 Avenue de la Paix",
      "ville": "Cotonou",
      "commune": "6e arrondissement",
      "pays": "Bénin",
      "code_postal": null,
      "coordonnees": {
        "lat": 6.3654,
        "lng": 2.4183
      }
    },
    "frais_livraison": 2000,
    "delai_livraison": 3,
    "unite_delai": "JOUR"
  },
  "total_ttc": 27000,
  "date_commande": "2025-01-15T10:30:00Z"
}
```

### Champs détaillés

| Champ | Type | Obligatoire | Description |
|-------|------|-------------|-------------|
| `type_paiement` | string | ✅ | Toujours `"service"` |
| `type_service` | string | ✅ | Toujours `"vente_produit"` |
| `service_id` | integer | ✅ | ID du service acheté |
| `quantite_commandee` | integer | ✅ | Quantité commandée par le client (doit être ≤ `quantite_disponible` du service) |
| `prix_unitaire` | decimal | ✅ | Prix unitaire au moment du paiement (peut différer du prix actuel) |
| `prix_total_ht` | decimal | ✅ | Prix total hors livraison (quantite × prix_unitaire) |
| `livraison.souhaitee` | boolean | ✅ | Le client souhaite-t-il une livraison ? |
| `livraison.adresse_livraison` | object | ✅ si `livraison.souhaitee = true` | Adresse complète de livraison |
| `livraison.frais_livraison` | decimal | ✅ si `livraison.souhaitee = true` | Frais de livraison appliqués |
| `livraison.delai_livraison` | integer | ✅ si `livraison.souhaitee = true` | Délai estimé de livraison |
| `livraison.unite_delai` | string | ✅ si `livraison.souhaitee = true` | Unité du délai : `"HEURES"`, `"JOUR"`, `"MOIS"`, `"ANNEE"`, `"MINUTES"` |
| `total_ttc` | decimal | ✅ | Total toutes taxes comprises (HT + frais livraison) |
| `date_commande` | string (ISO 8601) | ✅ | Date et heure de la commande |

### Exemple sans livraison

```json
{
  "type_paiement": "service",
  "type_service": "vente_produit",
  "service_id": 123,
  "quantite_commandee": 2,
  "prix_unitaire": 5000,
  "prix_total_ht": 10000,
  "livraison": {
    "souhaitee": false
  },
  "total_ttc": 10000,
  "date_commande": "2025-01-15T10:30:00Z"
}
```

---

## 🔹 2. Paiement Type : `service` + Service Type : `prise_rdv`

### Structure JSON proposée

```json
{
  "type_paiement": "service",
  "type_service": "prise_rdv",
  "service_id": 456,
  "rendez_vous": {
    "date": "2025-01-20",
    "heure_debut": "14:00",
    "heure_fin": "15:00",
    "duree_minutes": 60,
    "location": {
      "type": "domicile",
      "adresse": {
        "rue": "456 Boulevard de la République",
        "ville": "Cotonou",
        "commune": "5e arrondissement",
        "pays": "Bénin",
        "coordonnees": {
          "lat": 6.3700,
          "lng": 2.4200
        }
      }
    },
    "frais_deplacement": 5000
  },
  "prix_rdv": 15000,
  "total_ttc": 20000,
  "date_reservation": "2025-01-15T11:00:00Z"
}
```

### Champs détaillés

| Champ | Type | Obligatoire | Description |
|-------|------|-------------|-------------|
| `type_paiement` | string | ✅ | Toujours `"service"` |
| `type_service` | string | ✅ | Toujours `"prise_rdv"` |
| `service_id` | integer | ✅ | ID du service |
| `rendez_vous.date` | string (YYYY-MM-DD) | ✅ | Date du rendez-vous sélectionnée |
| `rendez_vous.heure_debut` | string (HH:mm) | ✅ | Heure de début du créneau sélectionné |
| `rendez_vous.heure_fin` | string (HH:mm) | ✅ | Heure de fin du créneau sélectionné |
| `rendez_vous.duree_minutes` | integer | ✅ | Durée du rendez-vous en minutes |
| `rendez_vous.location.type` | string | ✅ | Type de location : `"bureau"`, `"domicile"`, `"les_deux"` |
| `rendez_vous.location.adresse` | object | ✅ si `location.type = "domicile"` | Adresse complète si rendez-vous à domicile |
| `rendez_vous.frais_deplacement` | decimal | ✅ si `location.type = "domicile"` et frais applicables | Frais de déplacement si applicable |
| `prix_rdv` | decimal | ✅ | Prix du rendez-vous (hors frais déplacement) |
| `total_ttc` | decimal | ✅ | Total à payer (prix_rdv + frais_deplacement) |
| `date_reservation` | string (ISO 8601) | ✅ | Date et heure de la réservation |

### Exemple rendez-vous au bureau

```json
{
  "type_paiement": "service",
  "type_service": "prise_rdv",
  "service_id": 456,
  "rendez_vous": {
    "date": "2025-01-20",
    "heure_debut": "09:00",
    "heure_fin": "10:00",
    "duree_minutes": 60,
    "location": {
      "type": "bureau"
    }
  },
  "prix_rdv": 15000,
  "total_ttc": 15000,
  "date_reservation": "2025-01-15T11:00:00Z"
}
```

---

## 🔹 3. Paiement Type : `service` + Service Type : `prestation_service`

### Structure JSON proposée

```json
{
  "type_paiement": "service",
  "type_service": "prestation_service",
  "service_id": 789,
  "details_prestation": {
    "unite_prix": "forfait",
    "quantite": 1,
    "prix_unitaire": 50000,
    "options_supplementaires": [
      {
        "nom": "Désinfection",
        "prix": 10000
      },
      {
        "nom": "Nettoyage vitres",
        "prix": 8000
      }
    ]
  },
  "intervention": {
    "date_prestation": "2025-01-22",
    "heure_debut": "08:00",
    "heure_fin": "12:00",
    "adresse_intervention": {
      "rue": "789 Rue du Commerce",
      "ville": "Calavi",
      "commune": "Abomey-Calavi",
      "pays": "Bénin",
      "coordonnees": {
        "lat": 6.4500,
        "lng": 2.3500
      }
    }
  },
  "prix_base": 50000,
  "prix_options": 18000,
  "prix_total_ht": 68000,
  "total_ttc": 68000,
  "date_commande": "2025-01-15T12:00:00Z"
}
```

### Cas particulier : Prestation mesurée (par m², par heure, etc.)

```json
{
  "type_paiement": "service",
  "type_service": "prestation_service",
  "service_id": 790,
  "details_prestation": {
    "unite_prix": "par_m2",
    "surface_m2": 150,
    "prix_par_m2": 1500,
    "prix_base": 225000,
    "options_supplementaires": []
  },
  "intervention": {
    "date_prestation": "2025-01-25",
    "adresse_intervention": {
      "rue": "100 Avenue de la Victoire",
      "ville": "Porto-Novo",
      "commune": "Porto-Novo",
      "pays": "Bénin",
      "coordonnees": {
        "lat": 6.4969,
        "lng": 2.6284
      }
    }
  },
  "prix_base": 225000,
  "prix_options": 0,
  "prix_total_ht": 225000,
  "total_ttc": 225000,
  "date_commande": "2025-01-15T12:30:00Z"
}
```

### Champs détaillés

| Champ | Type | Obligatoire | Description |
|-------|------|-------------|-------------|
| `type_paiement` | string | ✅ | Toujours `"service"` |
| `type_service` | string | ✅ | Toujours `"prestation_service"` |
| `service_id` | integer | ✅ | ID du service |
| `details_prestation.unite_prix` | string | ✅ | Unité de prix : `"forfait"`, `"par_heure"`, `"par_m2"`, `"par_unite"` |
| `details_prestation.quantite` | integer/decimal | ✅ | Quantité selon l'unité (1 pour forfait, heures pour par_heure, m² pour par_m2, etc.) |
| `details_prestation.prix_unitaire` | decimal | ⚠️ | Prix unitaire (obligatoire si `unite_prix != "forfait"`) |
| `details_prestation.prix_base` | decimal | ⚠️ | Prix de base calculé (obligatoire si `unite_prix = "forfait"`) |
| `details_prestation.surface_m2` | decimal | ⚠️ | Surface en m² (obligatoire si `unite_prix = "par_m2"`) |
| `details_prestation.options_supplementaires` | array | ✅ | Liste des options sélectionnées par le client |
| `intervention.date_prestation` | string (YYYY-MM-DD) | ✅ | Date prévue pour l'intervention |
| `intervention.heure_debut` | string (HH:mm) | ⚠️ | Heure de début (optionnel selon le service) |
| `intervention.heure_fin` | string (HH:mm) | ⚠️ | Heure de fin (optionnel selon le service) |
| `intervention.adresse_intervention` | object | ✅ | Adresse où se déroulera la prestation |
| `prix_base` | decimal | ✅ | Prix de base de la prestation |
| `prix_options` | decimal | ✅ | Total des options supplémentaires |
| `prix_total_ht` | decimal | ✅ | Prix total hors taxes (base + options) |
| `total_ttc` | decimal | ✅ | Total toutes taxes comprises |
| `date_commande` | string (ISO 8601) | ✅ | Date et heure de la commande |

---

## 🔹 4. Paiement Type : `demande_agent`

### Structure JSON proposée

```json
{
  "type_paiement": "demande_agent",
  "demande_id": 42,
  "demande": {
    "titre": "Nettoyage urgent d'un local commercial",
    "description": "Nettoyage complet d'un local de 200m² suite à rénovation",
    "type_demande": "intervention",
    "priorite": "urgente",
    "tache_id": null,
    "informations_supplementaires": {
      "surface": 200,
      "type_local": "commercial",
      "prestation_requise": "nettoyage_complet"
    }
  },
  "montant_demande": 85000,
  "total_ttc": 85000,
  "date_demande": "2025-01-15T13:00:00Z"
}
```

### Champs détaillés

| Champ | Type | Obligatoire | Description |
|-------|------|-------------|-------------|
| `type_paiement` | string | ✅ | Toujours `"demande_agent"` |
| `demande_id` | integer | ✅ | ID de la demande liée |
| `demande.titre` | string | ✅ | Titre de la demande |
| `demande.description` | string | ✅ | Description complète de la demande |
| `demande.type_demande` | string | ✅ | Type de demande |
| `demande.priorite` | string | ✅ | Priorité : `"basse"`, `"normale"`, `"haute"`, `"urgente"` |
| `demande.tache_id` | integer/null | ✅ | ID de la tâche si déjà liée (peut être null) |
| `demande.informations_supplementaires` | object | ✅ | Informations supplémentaires spécifiques à la demande |
| `montant_demande` | decimal | ✅ | Montant convenu pour la demande |
| `total_ttc` | decimal | ✅ | Total à payer (équivaut à montant_demande) |
| `date_demande` | string (ISO 8601) | ✅ | Date et heure de création de la demande |

---

## 🔹 5. Paiement Type : `abonnement`

### Structure JSON proposée

```json
{
  "type_paiement": "abonnement",
  "service_id": 999,
  "abonnement": {
    "type": "mensuel",
    "duree_mois": 3,
    "prix_mensuel": 30000,
    "date_debut": "2025-02-01",
    "date_fin": "2025-04-30",
    "engagement_minimum": true,
    "frequence_prestation": "mensuelle"
  },
  "prix_total_abonnement": 90000,
  "total_ttc": 90000,
  "date_souscription": "2025-01-15T14:00:00Z"
}
```

### Champs détaillés

| Champ | Type | Obligatoire | Description |
|-------|------|-------------|-------------|
| `type_paiement` | string | ✅ | Toujours `"abonnement"` |
| `service_id` | integer | ✅ | ID du service souscrit en abonnement |
| `abonnement.type` | string | ✅ | Type d'abonnement : `"hebdomadaire"`, `"bi-hebdomadaire"`, `"mensuel"`, etc. |
| `abonnement.duree_mois` | integer | ✅ | Durée de l'abonnement en mois |
| `abonnement.prix_mensuel` | decimal | ✅ | Prix mensuel de l'abonnement |
| `abonnement.date_debut` | string (YYYY-MM-DD) | ✅ | Date de début de l'abonnement |
| `abonnement.date_fin` | string (YYYY-MM-DD) | ✅ | Date de fin de l'abonnement |
| `abonnement.engagement_minimum` | boolean | ✅ | Y a-t-il un engagement minimum ? |
| `abonnement.frequence_prestation` | string | ✅ | Fréquence des prestations : `"hebdomadaire"`, `"mensuelle"`, etc. |
| `prix_total_abonnement` | decimal | ✅ | Prix total de l'abonnement (prix_mensuel × duree_mois) |
| `total_ttc` | decimal | ✅ | Total toutes taxes comprises |
| `date_souscription` | string (ISO 8601) | ✅ | Date et heure de la souscription |

---

## 🔹 6. Paiement Type : `prestation`

**Note :** Ce type semble être un doublon avec `service` + `prestation_service`. À clarifier lors de l'implémentation.

**Structure proposée (identique à `service` + `prestation_service`)** :

```json
{
  "type_paiement": "prestation",
  "service_id": 789,
  "details_prestation": {
    "unite_prix": "forfait",
    "quantite": 1,
    "prix_base": 50000,
    "options_supplementaires": []
  },
  "intervention": {
    "date_prestation": "2025-01-22",
    "adresse_intervention": {
      "rue": "789 Rue du Commerce",
      "ville": "Calavi",
      "commune": "Abomey-Calavi",
      "pays": "Bénin",
      "coordonnees": {
        "lat": 6.4500,
        "lng": 2.3500
      }
    }
  },
  "prix_total_ht": 50000,
  "total_ttc": 50000,
  "date_commande": "2025-01-15T12:00:00Z"
}
```

---

## ✅ Règles de Validation Générales

### 1. Champs communs obligatoires

Tous les `recu_paiement` doivent contenir :
- `type_paiement` : string, doit correspondre au `type_paiement` de la table `paiements`
- `total_ttc` : decimal, doit correspondre au `montant` de la table `paiements`
- Une date de création/commande : `date_commande`, `date_reservation`, `date_demande`, ou `date_souscription`

### 2. Cohérence des données

- Le `total_ttc` dans `recu_paiement` **doit toujours être égal** au `montant` du paiement
- Si `type_paiement = "service"`, `service_id` doit être présent et valide
- Si `type_paiement = "demande_agent"`, `demande_id` doit être présent et valide
- Les dates doivent être au format ISO 8601 (YYYY-MM-DDTHH:mm:ssZ)
- Les heures doivent être au format HH:mm (24h)

### 3. Validation selon le type

#### Pour `vente_produit`
- `quantite_commandee` doit être > 0
- `quantite_commandee` doit être ≤ `quantite_disponible` du service
- Si `livraison.souhaitee = true`, `livraison.adresse_livraison` est obligatoire

#### Pour `prise_rdv`
- `rendez_vous.date` doit être une date future valide
- `rendez_vous.heure_debut` < `rendez_vous.heure_fin`
- Si `location.type = "domicile"`, `location.adresse` est obligatoire

#### Pour `prestation_service`
- Si `unite_prix = "par_m2"`, `surface_m2` est obligatoire et > 0
- Si `unite_prix = "par_heure"`, `quantite` (heures) est obligatoire et > 0
- `intervention.adresse_intervention` est toujours obligatoire

---

## 🎯 Recommandations d'Implémentation

### 1. Validation Laravel

Créer des validateurs spécifiques pour chaque type :

```php
// Exemple de structure de validation
class RecuPaiementValidator
{
    public static function validate(array $recu, string $typePaiement, ?string $typeService = null): array
    {
        return match($typePaiement) {
            'service' => self::validateService($recu, $typeService),
            'demande_agent' => self::validateDemandeAgent($recu),
            'abonnement' => self::validateAbonnement($recu),
            'prestation' => self::validatePrestation($recu),
            default => throw new ValidationException("Type de paiement invalide")
        };
    }
    
    private static function validateService(array $recu, string $typeService): array
    {
        return match($typeService) {
            'vente_produit' => self::validateVenteProduit($recu),
            'prise_rdv' => self::validatePriseRDV($recu),
            'prestation_service' => self::validatePrestationService($recu),
            default => throw new ValidationException("Type de service invalide")
        };
    }
}
```

### 2. Structure dans le modèle Paiement

Le champ `recu_paiement` est déjà casté en `array` dans le modèle `Paiement` :

```php
protected $casts = [
    'recu_paiement' => 'array',
    // ...
];
```

### 3. Format des dates

- Utiliser le format ISO 8601 pour toutes les dates avec heure : `"2025-01-15T10:30:00Z"`
- Utiliser le format YYYY-MM-DD pour les dates simples : `"2025-01-15"`

---

## 📝 Notes Finales

1. **Évolutivité** : Cette structure est flexible et peut être étendue sans migration de base de données
2. **Traçabilité** : Tous les choix de l'utilisateur sont conservés pour référence future
3. **Cohérence** : Le `total_ttc` dans `recu_paiement` doit toujours correspondre au `montant` du paiement
4. **Validation** : La validation doit être effectuée au niveau de l'application (Laravel) avant l'enregistrement

---

## ✅ Validation à effectuer avant l'implémentation

- [ ] Vérifier que tous les cas d'usage sont couverts
- [ ] Valider la structure avec l'équipe frontend
- [ ] Confirmer le format des dates et heures
- [ ] Vérifier la cohérence avec les types de services existants
- [ ] Valider les règles métier spécifiques à chaque type

---

**Date de création** : 2025-01-15  
**Version** : 1.0  
**Auteur** : Analyse technique - Veryfy API

