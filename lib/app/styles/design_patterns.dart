import 'package:flutter/material.dart';
import 'colors.dart';
import 'text_styles.dart';
import 'dimensions.dart';

/// Design patterns réutilisables pour l'application Veryfy
class DesignPatterns {
  
  /// Crée un SliverAppBar avec effet de réduction pour les pages de détails
  /// 
  /// Utilisé pour : Pages de détails d'entreprise, profil utilisateur, etc.
  /// 
  /// Paramètres :
  /// - [title] : Titre affiché dans l'AppBar réduite
  /// - [imageUrl] : URL de l'image de fond
  /// - [isVerified] : Affiche le badge de vérification si true
  /// - [location] : Localisation affichée dans l'image
  /// - [rating] : Note affichée dans l'image
  /// - [reviewCount] : Nombre d'avis affiché dans l'image
  /// - [onBackPressed] : Callback pour le bouton retour
  /// - [onMenuPressed] : Callback pour le bouton menu
  static Widget buildSliverAppBar({
    required String title,
    required String imageUrl,
    bool isVerified = false,
    String? location,
    double? rating,
    int? reviewCount,
    VoidCallback? onBackPressed,
    VoidCallback? onMenuPressed,
  }) {
    return SliverAppBar(
      expandedHeight: 300.0,
      floating: false,
      pinned: true,
      backgroundColor: AppColors.primary,
      flexibleSpace: FlexibleSpaceBar(
        title: const SizedBox.shrink(), // Pas de titre dans l'AppBar
        background: Stack(
          fit: StackFit.expand,
          children: [
            // Image de fond
            Image.network(
              imageUrl,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  color: AppColors.primary,
                  child: const Center(
                    child: Icon(
                      Icons.business,
                      color: Colors.white,
                      size: 80,
                    ),
                  ),
                );
              },
            ),
            // Overlay avec dégradé
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.3),
                    Colors.black.withValues(alpha: 0.1),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
            // Badge de vérification (en bas à droite)
            if (isVerified)
              Positioned(
                bottom: 20,
                right: AppDimensions.screenPadding,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.spacingS,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(AppDimensions.radiusS),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.check_circle, color: Colors.white, size: 14),
                      const SizedBox(width: 4),
                      Text(
                        'verify',
                        style: AppTextStyles.bodySmall.copyWith(color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ),
            // Informations de base
            Positioned(
              bottom: 20,
              left: AppDimensions.screenPadding,
              right: AppDimensions.screenPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Titre de l'entreprise (disparaît lors du scroll)
                  Text(
                    title,
                    style: AppTextStyles.titleLarge.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Note et avis
                  if (rating != null && reviewCount != null)
                    Row(
                      children: [
                        const Icon(Icons.star, color: Colors.amber, size: 16),
                        const SizedBox(width: 4),
                        Text(
                          '$rating ($reviewCount avis clients)',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      leading: Container(
        margin: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.9),
          shape: BoxShape.circle,
        ),
        child: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: AppColors.textPrimary, size: 20),
          onPressed: onBackPressed,
        ),
      ),
      actions: [
        Container(
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.9),
            shape: BoxShape.circle,
          ),
          child: IconButton(
            icon: const Icon(Icons.more_vert, color: AppColors.textPrimary, size: 20),
            onPressed: onMenuPressed,
          ),
        ),
      ],
    );
  }

  /// Crée un contenu principal avec onglets pour les pages de détails
  /// 
  /// Utilisé pour : Pages avec navigation par onglets
  /// 
  /// Paramètres :
  /// - [tabController] : Contrôleur des onglets
  /// - [tabs] : Liste des onglets
  /// - [tabContents] : Liste du contenu des onglets
  static Widget buildTabbedContent({
    required TabController tabController,
    required List<Widget> tabs,
    required List<Widget> tabContents,
  }) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: Column(
        children: [
          // Onglets de navigation
          Container(
            margin: const EdgeInsets.symmetric(horizontal: AppDimensions.screenPadding),
            child: Column(
              children: [
                TabBar(
                  controller: tabController,
                  indicatorColor: AppColors.primary,
                  labelColor: AppColors.primary,
                  unselectedLabelColor: AppColors.textSecondary,
                  labelStyle: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                  unselectedLabelStyle: AppTextStyles.bodyMedium,
                  tabs: tabs,
                ),
                Container(
                  height: 1,
                  color: AppColors.border,
                ),
              ],
            ),
          ),
          
          // Contenu des onglets
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: _getCurrentTabContent(tabController, tabContents),
          ),
        ],
      ),
    );
  }

  /// Méthode helper pour obtenir le contenu de l'onglet actuel
  static Widget _getCurrentTabContent(TabController tabController, List<Widget> tabContents) {
    if (tabController.index < tabContents.length) {
      return tabContents[tabController.index];
    }
    return tabContents.isNotEmpty ? tabContents[0] : const SizedBox.shrink();
  }
}

/// Service pour générer des URLs d'images placeholder
class PlaceholderImages {
  
  /// Base URL pour les images placeholder
  static const String baseUrl = 'https://placehold.co';
  
  /// Génère une URL d'image placeholder
  /// 
  /// Paramètres :
  /// - [width] : Largeur de l'image
  /// - [height] : Hauteur de l'image
  /// - [backgroundColor] : Couleur de fond (hex sans #)
  /// - [textColor] : Couleur du texte (hex sans #)
  /// - [text] : Texte à afficher sur l'image
  static String generateUrl({
    required int width,
    required int height,
    String backgroundColor = 'E0E0E0',
    String textColor = '666666',
    String? text,
  }) {
    final textParam = text != null ? '?text=$text' : '';
    return '$baseUrl/${width}x$height/$backgroundColor/$textColor.png$textParam';
  }
  
  /// Images prédéfinies pour les catégories (format rectangulaire)
  static String getCategoryImage(int index) {
    final colors = ['4A90E2', '27AE60', 'E74C3C', '9B59B6', 'F39C12', '2ECC71'];
    final color = colors[index % colors.length];
    
    return generateUrl(
      width: 80,
      height: 60,
      backgroundColor: color,
      textColor: 'FFFFFF',
    );
  }
  
  /// Images prédéfinies pour les logos d'entreprises (format carré)
  static String getCompanyLogo(int index) {
    final colors = ['3498DB', '2ECC71', 'E67E22', '9B59B6', 'E74C3C', '1ABC9C'];
    final color = colors[index % colors.length];
    
    return generateUrl(
      width: 60,
      height: 60,
      backgroundColor: color,
      textColor: 'FFFFFF',
    );
  }
  
  /// Images prédéfinies pour les services populaires (format rectangulaire large)
  static String getServiceImage(int index) {
    // Image réelle pour l'index 0
    if (index == 0) {
      return 'https://images.prismic.io/unemplacement/65ba734e615e73009ec428e4_definir-projet-creation-entreprise.png';
    }
    
    final colors = ['34495E', '16A085', 'D35400', '8E44AD', 'C0392B', '27AE60'];
    final color = colors[index % colors.length];
    
    return generateUrl(
      width: 200,
      height: 100,
      backgroundColor: color,
      textColor: 'FFFFFF',
    );
  }
  
  /// Images prédéfinies pour les photos de profil
  static String getProfileImage(int index) {
    final colors = ['E74C3C', '3498DB', '2ECC71', 'F39C12', '9B59B6', '1ABC9C'];
    final color = colors[index % colors.length];
    
    return generateUrl(
      width: 60,
      height: 60,
      backgroundColor: color,
      textColor: 'FFFFFF',
    );
  }
  
  /// Images prédéfinies pour les galeries photos
  static String getGalleryImage(int index) {
    final colors = ['2C3E50', '8E44AD', 'E67E22', '27AE60', 'C0392B', '3498DB'];
    final color = colors[index % colors.length];
    
    return generateUrl(
      width: 200,
      height: 150,
      backgroundColor: color,
      textColor: 'FFFFFF',
    );
  }
  
  /// Images prédéfinies pour les bannières publicitaires
  static String getBannerImage(int index) {
    // Images réelles pour les bannières publicitaires
    final List<String> bannerImages = [
      'https://www.lsa-conso.fr/mediatheque/1/3/8/000513831_896x598_c.jpg',
      'https://angiil.com/wp-content/uploads/2021/11/Pub-e1637242285887.png',
      'https://img.freepik.com/photos-gratuite/joyeuse-fille-souriante-recherche-amicale-pointe-cote-expression-heureuse-sourire-pleines-dents-ravie-montrer-publicite-impressionnante_273609-33977.jpg',
      'https://steveaxentios.ch/cms/wp-content/uploads/2018/10/pub-Coca-Cola-e1539265588644.jpg',
    ];
    
    if (index < bannerImages.length) {
      return bannerImages[index];
    }
    
    // Fallback vers les placeholders colorés pour les index supérieurs
    final colors = ['E74C3C', '3498DB', '2ECC71', 'F39C12', '9B59B6'];
    final color = colors[index % colors.length];
    
    return generateUrl(
      width: 400,
      height: 200,
      backgroundColor: color,
      textColor: 'FFFFFF',
    );
  }
  
  /// Images prédéfinies pour les images de détails d'entreprise
  static String getEnterpriseImage(int index) {
    // Image réelle pour l'index 0
    if (index == 0) {
      return 'https://www.compte-pro.com/wp-content/uploads/2019/10/creation-d-entreprise-comment-faire-les-differentes-etapes.jpg';
    }
    
    final colors = ['2C3E50', '8E44AD', 'E67E22', '27AE60', 'C0392B'];
    final color = colors[index % colors.length];
    
    return generateUrl(
      width: 400,
      height: 300,
      backgroundColor: color,
      textColor: 'FFFFFF',
    );
  }
}
