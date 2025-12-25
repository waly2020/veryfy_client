# Design Patterns - Application Veryfy

## 📋 Vue d'ensemble

Ce document décrit les patterns de design réutilisables implémentés dans l'application Veryfy Client. Ces patterns permettent de maintenir une cohérence visuelle et une expérience utilisateur uniforme à travers toute l'application.

## 🎨 Patterns de Design

### 1. SliverAppBar avec effet de réduction

**Fichier :** `lib/app/styles/design_patterns.dart`

**Utilisation :** Pages de détails (entreprise, profil, etc.)

**Avantages :**
- Header qui se réduit progressivement lors du scroll
- Image de fond avec overlay dégradé
- Informations contextuelles dans l'image
- Boutons de navigation stylisés

**Exemple d'utilisation :**
```dart
import '../styles/design_patterns.dart';

// Dans votre page de détails
CustomScrollView(
  slivers: [
    DesignPatterns.buildSliverAppBar(
      title: 'Nom de l\'entreprise',
      imageUrl: PlaceholderImages.getEnterpriseImage(0),
      isVerified: true,
      location: 'Paris, France',
      rating: 4.5,
      reviewCount: 128,
      onBackPressed: () => Navigator.pop(context),
      onMenuPressed: () => _showMenu(),
    ),
    SliverToBoxAdapter(
      child: YourContentWidget(),
    ),
  ],
)
```

### 2. Contenu avec onglets

**Utilisation :** Pages avec navigation par onglets

**Avantages :**
- Navigation fluide entre les sections
- Design cohérent pour toutes les pages à onglets
- Animations de transition

**Exemple d'utilisation :**
```dart
DesignPatterns.buildTabbedContent(
  tabController: _tabController,
  tabs: [
    Tab(text: 'À propos'),
    Tab(text: 'Services'),
    Tab(text: 'Galerie'),
    Tab(text: 'Avis'),
  ],
  tabContents: [
    AboutTabContent(),
    ServicesTabContent(),
    GalleryTabContent(),
    ReviewsTabContent(),
  ],
)
```

## 🖼️ Service d'images placeholder

**Fichier :** `lib/app/styles/design_patterns.dart`

**Classe :** `PlaceholderImages`

### Images prédéfinies disponibles :

#### 1. Catégories (format rectangulaire 80x60)
```dart
PlaceholderImages.getCategoryImage(0) // Couleur bleue, texte "CAT"
PlaceholderImages.getCategoryImage(1) // Couleur verte, texte "SVC"
// etc.
```

#### 2. Logos d'entreprises (format carré 60x60)
```dart
PlaceholderImages.getCompanyLogo(0) // Couleur bleue, texte "CO"
PlaceholderImages.getCompanyLogo(1) // Couleur verte, texte "SV"
// etc.
```

#### 3. Services populaires (format rectangulaire 200x100)
```dart
PlaceholderImages.getServiceImage(0) // Couleur sombre, texte "SERVICE"
PlaceholderImages.getServiceImage(1) // Couleur turquoise, texte "CLEAN"
// etc.
```

#### 4. Photos de profil (format carré 60x60)
```dart
PlaceholderImages.getProfileImage(0) // Couleur rouge, texte "A"
PlaceholderImages.getProfileImage(1) // Couleur bleue, texte "B"
// etc.
```

#### 5. Galeries photos (format rectangulaire 200x150)
```dart
PlaceholderImages.getGalleryImage(0) // Couleur sombre, texte "IMG"
PlaceholderImages.getGalleryImage(1) // Couleur violette, texte "PIC"
// etc.
```

#### 6. Bannières publicitaires (format rectangulaire 400x200)
```dart
PlaceholderImages.getBannerImage(0) // Couleur rouge, texte "PROMO"
PlaceholderImages.getBannerImage(1) // Couleur bleue, texte "SALE"
// etc.
```

#### 7. Images d'entreprises (format rectangulaire 400x300)
```dart
PlaceholderImages.getEnterpriseImage(0) // Couleur sombre, texte "BIZ"
PlaceholderImages.getEnterpriseImage(1) // Couleur violette, texte "COMP"
// etc.
```

### Images personnalisées

Pour créer des images placeholder personnalisées :

```dart
PlaceholderImages.generateUrl(
  width: 300,
  height: 200,
  backgroundColor: 'FF5733', // Couleur hex sans #
  textColor: 'FFFFFF',       // Couleur du texte
  text: 'MON TEXTE',         // Texte à afficher
)
```

## 🚀 Implémentation dans les nouvelles pages

### Étape 1 : Importer les patterns
```dart
import '../styles/design_patterns.dart';
```

### Étape 2 : Utiliser le SliverAppBar
```dart
@override
Widget build(BuildContext context) {
  return Scaffold(
    body: CustomScrollView(
      slivers: [
        DesignPatterns.buildSliverAppBar(
          title: 'Titre de la page',
          imageUrl: PlaceholderImages.getEnterpriseImage(0),
          isVerified: true,
          location: 'Localisation',
          rating: 4.5,
          reviewCount: 100,
          onBackPressed: () => Navigator.pop(context),
        ),
        SliverToBoxAdapter(
          child: YourContentWidget(),
        ),
      ],
    ),
  );
}
```

### Étape 3 : Utiliser les images placeholder
```dart
Image.network(
  PlaceholderImages.getServiceImage(0),
  width: 200,
  height: 100,
  fit: BoxFit.cover,
)
```

## 📱 Pages utilisant ces patterns

### ✅ Implémentées
- **Page de détails d'entreprise** : Utilise le SliverAppBar et les images placeholder

### 🔄 À implémenter
- **Page de profil utilisateur** : SliverAppBar + onglets
- **Page de détails de service** : SliverAppBar + contenu détaillé
- **Page de galerie** : SliverAppBar + grille d'images
- **Page de paramètres** : SliverAppBar + liste de paramètres

## 🎯 Avantages

1. **Cohérence visuelle** : Toutes les pages suivent le même design
2. **Réutilisabilité** : Patterns facilement réutilisables
3. **Maintenabilité** : Modifications centralisées
4. **Performance** : Images placeholder optimisées
5. **UX moderne** : Effets de scroll fluides et naturels

## 🔧 Personnalisation

### Modifier les couleurs des placeholders
Éditez les tableaux de couleurs dans `PlaceholderImages` :
```dart
final colors = ['4A90E2', '27AE60', 'E74C3C']; // Vos couleurs
```

### Modifier les tailles des images
Ajustez les paramètres `width` et `height` dans les méthodes de `PlaceholderImages`.

### Ajouter de nouveaux types d'images
Créez une nouvelle méthode dans `PlaceholderImages` :
```dart
static String getMyCustomImage(int index) {
  // Votre logique ici
}
```

---

**Note :** Ces patterns sont conçus pour être flexibles et facilement adaptables aux besoins spécifiques de chaque page tout en maintenant une cohérence visuelle globale.
