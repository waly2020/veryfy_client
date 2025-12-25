# PROJET VERYFY CLIENT - APPLICATION MOBILE

## Vue d'ensemble
Application mobile Flutter destinée aux **clients** de la plateforme VERYFY pour :
- Rechercher des entreprises vérifiées
- Demander des devis
- Suivre les chantiers
- Noter les prestations
- Signaler des problèmes
- Contacter le support Veryfy

## Méthode de travail
✅ **Développement fonctionnalité par fonctionnalité**
- Une fonctionnalité à la fois
- Test et validation avant de passer à la suivante
- Pas de développement en masse

## Organisation des dossiers proposée

```
lib/
├── main.dart
├── app/
│   ├── controllers/          # Logique métier et gestion d'état
│   │   ├── auth_controller.dart
│   │   ├── search_controller.dart
│   │   ├── profile_controller.dart
│   │   └── notification_controller.dart
│   │
│   ├── models/              # Modèles de données
│   │   ├── user.dart
│   │   ├── entreprise.dart
│   │   ├── service.dart
│   │   ├── tache.dart
│   │   └── note.dart
│   │
│   ├── services/            # Services API et utilitaires
│   │   ├── api_service.dart
│   │   ├── auth_service.dart
│   │   ├── storage_service.dart
│   │   └── notification_service.dart
│   │
│   ├── pages/               # Écrans de l'application
│   │   ├── auth/
│   │   │   ├── login_page.dart
│   │   │   ├── register_page.dart
│   │   │   └── forgot_password_page.dart
│   │   ├── home/
│   │   │   ├── home_page.dart
│   │   │   └── search_page.dart
│   │   ├── profile/
│   │   │   ├── profile_page.dart
│   │   │   └── edit_profile_page.dart
│   │   ├── entreprises/
│   │   │   ├── entreprise_list_page.dart
│   │   │   ├── entreprise_detail_page.dart
│   │   │   └── entreprise_rating_page.dart
│   │   └── notifications/
│   │       └── notifications_page.dart
│   │
│   ├── components/          # Composants réutilisables
│   │   ├── common/
│   │   │   ├── custom_button.dart
│   │   │   ├── custom_text_field.dart
│   │   │   ├── loading_widget.dart
│   │   │   └── error_widget.dart
│   │   ├── cards/
│   │   │   ├── entreprise_card.dart
│   │   │   ├── service_card.dart
│   │   │   └── notification_card.dart
│   │   └── forms/
│   │       ├── login_form.dart
│   │       └── rating_form.dart
│   │
│   └── styles/              # Styles globaux
│       ├── colors.dart
│       ├── text_styles.dart
│       ├── dimensions.dart
│       └── theme.dart
│
└── utils/                   # Utilitaires
    ├── constants.dart
    ├── validators.dart
    └── helpers.dart
```

## Fonctionnalités à développer (par ordre de priorité)

### Phase 1 : Authentification 🔐
- [x] Page de connexion
- [x] Page d'inscription
- [x] Navigation entre les pages d'authentification
- [ ] Gestion des tokens
- [ ] Déconnexion

### Phase 2 : Accueil et Recherche 🏠
- [x] Page d'accueil
- [x] Liste des entreprises avec recherche et filtres
- [x] Page de détails d'entreprise
- [ ] Recherche globale depuis la page d'accueil
- [ ] Filtres de recherche avancés

### Phase 3 : Prestations et Tâches 🛠️
- [x] Page de liste des prestations (tâches)
- [x] Page de détails d'une prestation
- [x] Interface de suivi avec checklist et commentaires
- [x] Ajout de documents aux prestations
- [ ] Intégration API pour les prestations

### Phase 4 : Demandes et Interactions 📱
- [x] Page de liste des demandes
- [x] Formulaire de création de demande (composant réutilisable)
- [x] Navigation depuis plusieurs pages (accueil, détails prestation)
- [ ] Suivi des demandes
- [ ] Notifications
- [ ] Signalements

### Phase 5 : Fonctionnalités avancées ⚡
- [ ] Paiements
- [ ] Historique
- [ ] Paramètres
- [ ] Support

## État actuel
- ✅ Structure de base Flutter créée
- ✅ Fichier de suivi créé
- ✅ Structure de dossiers créée
- ✅ Design system défini (couleurs, styles, dimensions)
- ✅ Page de login implémentée avec le design Figma
- ✅ Page d'inscription implémentée avec le design Figma
- ✅ Navigation entre les pages d'authentification
- ✅ Page d'accueil implémentée avec le design Figma
- ✅ Navigation vers la page d'accueil après authentification
- ✅ Carousel automatique pour la section publicitaire
- ✅ Layout principal avec barre de navigation pour les pages indexées
- ✅ Page Prestations (tâches) complète avec recherche et filtres par statut
- ✅ Page Entreprises complète avec recherche, filtres et navigation vers détails
- ✅ Page Demandes complète avec création et gestion des demandes
- ✅ Page Profil complète avec statistiques et paramètres
- ✅ Page de détails d'entreprise alignée avec la structure API
- ✅ Page de détails de prestation avec onglets (Détails, Équipe, Documents, Suivi)
- ✅ SliverAppBar avec effet de réduction implémenté
- ✅ Patterns de design réutilisables créés et documentés
- ✅ Service d'images placeholder avec URLs prédéfinies
- ✅ Images réelles intégrées (header entreprise, cartes services, publicités)
- ✅ Composant réutilisable pour la création de demandes
- ✅ Harmonisation des cartes d'entreprise entre page d'accueil et liste
- ✅ Configuration de la barre de statut (texte sombre pour meilleure lisibilité)
- ✅ Corrections de débordements et problèmes d'UI/UX
- 🔄 Prêt pour l'intégration API

## Notes de développement
- Utiliser l'API backend Laravel (114 endpoints disponibles)
- Authentification avec Laravel Sanctum
- Gestion d'état avec Provider ou Riverpod
- Navigation avec GoRouter
- Design responsive et moderne

## Sessions précédentes

### Session 1 : Intégration de toutes les interfaces
- ✅ Pages Services, Entreprises, Notifications et Profil complètes
- ✅ Design cohérent avec le design system
- ✅ Navigation fluide entre les pages

### Session 2 : Transformation en parcours Prestations et Demandes
- ✅ Remplacement de la page "Agents" par "Entreprises"
- ✅ Remplacement de la page "Notifications" par "Demandes"
- ✅ Transformation de la page "Services" en "Prestations" (tâches)
- ✅ Création de la page de détails de prestation avec onglets
- ✅ Interface de suivi avec checklist, commentaires et documents
- ✅ Possibilité pour les clients d'ajouter des éléments (checklist, commentaires, documents)
- ✅ Composant réutilisable pour la création de demandes
- ✅ Boutons flottants pour demander un agent depuis plusieurs pages

### Session 3 : Améliorations UI/UX et harmonisation
- ✅ Alignement de la page de détails d'entreprise avec la structure API
- ✅ Harmonisation des cartes d'entreprise entre page d'accueil et liste
- ✅ Configuration de la barre de statut (texte sombre pour meilleure lisibilité)
- ✅ Corrections de débordements et problèmes de rendu
- ✅ Optimisation du positionnement des boutons (SafeArea)

### Session 4 : Intégration API - Demandes
- ✅ Ajout d'un statut par défaut `en_attente` lors de la création d'une demande
- ✅ Journalisation de la valeur de statut envoyée à l'API
- ✅ Ajout de traces de chargement et de filtrage sur la page liste de demandes
- ✅ Logs sur les appels GET des demandes (requête et réponse)
- ✅ Normalisation de la réponse paginée pour rendre l'affichage de la liste fonctionnel
- ✅ Connexion/déconnexion client branchées sur l'API avec gestion des erreurs et feedback UI
- ✅ Ajout de la permission `INTERNET` pour les builds APK

## Prochaines étapes
1. 🔌 Intégrer l'authentification avec l'API Laravel
2. 🔌 Connecter toutes les pages à l'API backend
3. 📊 Implémenter la gestion d'état globale (Provider/Riverpod)
4. ✏️ Ajouter les pages d'édition (profil, paramètres)
5. 🔔 Implémenter le système de notifications push
6. 🎨 Affiner les designs selon les maquettes Figma (retouches finales)
7. 🧪 Tests et validation complète de l'application
