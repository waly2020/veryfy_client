import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../components/common/app_drawer.dart';
import '../../styles/colors.dart';
import '../../styles/text_styles.dart';
import '../../styles/dimensions.dart';
import '../enterprise/enterprise_details_page.dart';
import '../../components/forms/create_request_dialog.dart';
import '../../services/session_manager.dart';
import '../../services/enterprise_service.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late PageController _pageController;
  late Timer _timer;
  int _currentPage = 0;
  final int _totalPages = 4;
  Map<String, dynamic>? _user;
  List<Map<String, dynamic>> _popularEnterprises = [];
  bool _isLoadingEnterprises = true;
  final _enterpriseService = EnterpriseService();

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _startTimer();
    _loadUser();
    _fetchEnterprises();
    // Configurer la barre de statut avec texte sombre
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark, // Texte sombre pour la barre de statut
        statusBarBrightness: Brightness.light, // Pour iOS
      ),
    );
  }

  @override
  void dispose() {
    _timer.cancel();
    _pageController.dispose();
    // Réinitialiser le style de la barre de statut
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
    );
    super.dispose();
  }

  Future<void> _loadUser() async {
    final sessionUser = await SessionManager.getUser();
    if (!mounted) return;
    setState(() {
      _user = sessionUser;
    });
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 4), (timer) {
      if (_currentPage < _totalPages - 1) {
        _currentPage++;
      } else {
        _currentPage = 0;
      }
      _pageController.animateToPage(
        _currentPage,
        duration: const Duration(milliseconds: 800),
        curve: Curves.fastOutSlowIn,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      drawer: const AppDrawer(),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // En-tête avec profil et icônes
              _buildHeader(),
              
              const SizedBox(height: AppDimensions.spacingL),
              
              // Carousel publicitaire
              _buildAdCarousel(),
              
              const SizedBox(height: AppDimensions.spacingXL),
              
              // Section Catégories
              _buildCategoriesSection(),
              
              const SizedBox(height: AppDimensions.spacingXL),
              
              // Section Entreprises Populaires
              _buildPopularServicesSection(),
              
              const SizedBox(height: AppDimensions.spacingXL),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          CreateRequestDialog.show(
            context,
            title: 'Nouvelle Demande',
            onRequestCreated: () {
              // TODO: Rafraîchir si nécessaire
            },
          );
        },
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(AppDimensions.screenPadding),
      child: Row(
        children: [
          // Profil utilisateur
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(
              Icons.person,
              color: AppColors.buttonText,
              size: 24,
            ),
          ),
          
          const SizedBox(width: AppDimensions.spacingM),
          
          // Nom utilisateur
          Text(
            _formatUserName(),
            style: AppTextStyles.titleMedium,
          ),
          
          const Spacer(),
          
          // Icône recherche
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: AppColors.border,
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const Icon(
              Icons.search,
              color: AppColors.textPrimary,
              size: 20,
            ),
          ),
          
          const SizedBox(width: AppDimensions.spacingM),
          
          // Bouton menu pour ouvrir le drawer
          Builder(
            builder: (context) => Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.border,
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: IconButton(
                icon: const Icon(
                  Icons.menu,
                  color: AppColors.textPrimary,
                  size: 20,
                ),
                onPressed: () => Scaffold.of(context).openDrawer(),
                tooltip: 'Ouvrir le menu',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAdCarousel() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppDimensions.screenPadding),
      child: Column(
        children: [
          SizedBox(
            height: 220,
            child: PageView.builder(
              controller: _pageController,
              onPageChanged: (index) {
                setState(() {
                  _currentPage = index;
                });
              },
              itemCount: _totalPages,
              itemBuilder: (context, index) {
                return _getAdBanner(index);
              },
            ),
          ),
          const SizedBox(height: AppDimensions.spacingM),
          // Indicateurs de pagination
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(_totalPages, (index) => Container(
              margin: const EdgeInsets.only(right: 6),
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: index == _currentPage ? AppColors.primary : AppColors.border,
                borderRadius: BorderRadius.circular(4),
              ),
            )),
          ),
        ],
      ),
    );
  }

  String _formatUserName() {
    final nom = _user?['nom']?.toString();
    final prenom = _user?['prenom']?.toString();
    if (prenom != null && prenom.isNotEmpty && nom != null && nom.isNotEmpty) {
      return '$prenom $nom';
    }
    if (prenom != null && prenom.isNotEmpty) return prenom;
    if (nom != null && nom.isNotEmpty) return nom;
    return 'Invité';
  }

  Future<void> _fetchEnterprises() async {
    try {
      final result = await _enterpriseService.fetchEnterprises(page: 1, perPage: 5);
      final rawList = (result['data'] as List?) ?? [];
      final enterprises = rawList
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      if (!mounted) return;
      setState(() {
        _popularEnterprises = enterprises;
        _isLoadingEnterprises = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _popularEnterprises = [];
        _isLoadingEnterprises = false;
      });
    }
  }

  Widget _getAdBanner(int index) {
    // Images réelles pour les bannières publicitaires
    final List<String> bannerImages = [
      'https://www.lsa-conso.fr/mediatheque/1/3/8/000513831_896x598_c.jpg',
      'https://angiil.com/wp-content/uploads/2021/11/Pub-e1637242285887.png',
      'https://img.freepik.com/photos-gratuite/joyeuse-fille-souriante-recherche-amicale-pointe-cote-expression-heureuse-sourire-pleines-dents-ravie-montrer-publicite-impressionnante_273609-33977.jpg',
      'https://steveaxentios.ch/cms/wp-content/uploads/2018/10/pub-Coca-Cola-e1539265588644.jpg',
    ];
    
    final List<Map<String, dynamic>> bannerData = [
      {
        'title': 'PROMOTION',
        'company': 'LSA CONSO',
        'services': 'Découvrez nos offres spéciales\net promotions exclusives',
        'phone': '(+242) 05 123 45 67',
      },
      {
        'title': 'ANGIIL',
        'company': 'SERVICES',
        'services': 'Solutions professionnelles\npour votre entreprise',
        'phone': '(+242) 05 234 56 78',
      },
      {
        'title': 'SERVICE CLIENT',
        'company': 'SMILE',
        'services': 'Service client souriant\net toujours à votre écoute',
        'phone': '(+242) 05 345 67 89',
      },
      {
        'title': 'COCA-COLA',
        'company': 'REFRESH',
        'services': 'Rafraîchissez-vous\navec nos boissons',
        'phone': '(+242) 05 456 78 90',
      },
    ];
    
    final data = bannerData[index % bannerData.length];
    final imageUrl = bannerImages[index % bannerImages.length];
    
    return _buildAdBannerWithImage(
      title: data['title'],
      company: data['company'],
      services: data['services'],
      phone: data['phone'],
      imageUrl: imageUrl,
    );
  }

  Widget _buildAdBannerWithImage({
    required String title,
    required String company,
    required String services,
    required String phone,
    required String imageUrl,
  }) {
    return Container(
      height: 200,
      margin: const EdgeInsets.symmetric(horizontal: AppDimensions.screenPadding),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppDimensions.radiusL),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppDimensions.radiusL),
        child: Stack(
          children: [
            // Image de fond
            Image.network(
              imageUrl,
              width: double.infinity,
              height: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFF1E3A8A), Color(0xFF3B82F6)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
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
                    Colors.black.withOpacity(0.3),
                    Colors.black.withOpacity(0.6),
                  ],
                ),
              ),
            ),
            // Contenu de la bannière
            Padding(
              padding: const EdgeInsets.all(AppDimensions.spacingL),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Titre
                  Text(
                    title,
                    style: AppTextStyles.titleLarge.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: AppDimensions.spacingS),
                  // Nom de l'entreprise
                  Text(
                    company,
                    style: AppTextStyles.titleMedium.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppDimensions.spacingM),
                  // Services
                  Expanded(
                    child: Text(
                      services,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: Colors.white,
                        height: 1.3,
                      ),
                    ),
                  ),
                  // Numéro de téléphone
                  Row(
                    children: [
                      const Icon(
                        Icons.phone,
                        color: Colors.white,
                        size: 16,
                      ),
                      const SizedBox(width: AppDimensions.spacingS),
                      Text(
                        phone,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w500,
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
    );
  }



  Widget _buildCategoriesSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppDimensions.screenPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Titre et lien "Voir tout"
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Catégories',
                style: AppTextStyles.titleMedium,
              ),
              GestureDetector(
                onTap: () {
                  // TODO: Navigation vers toutes les catégories
                },
                child: Row(
                  children: [
                    Text(
                      'Voir tout',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.arrow_forward_ios,
                      color: AppColors.primary,
                      size: 16,
                    ),
                  ],
                ),
              ),
            ],
          ),
          
          const SizedBox(height: AppDimensions.spacingM),
          
          // Liste des catégories
          SizedBox(
            height: 140, // Augmenté de 120 à 140 pour s'adapter aux nouvelles dimensions
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: 5,
              itemBuilder: (context, index) {
                return Container(
                  width: 120, // Augmenté de 100 à 120 pour réduire l'espace blanc
                  margin: const EdgeInsets.only(right: AppDimensions.spacingM),
                  child: Column(
                    children: [
                      // Image de catégorie (rectangulaire comme dans la maquette)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                        child: Image.network(
                          _getCategoryImageUrl(index),
                          width: 100, // Augmenté de 80 à 100
                          height: 75, // Augmenté de 60 à 75 pour garder les proportions
                          fit: BoxFit.cover,
                        ),
                      ),
                      
                      const SizedBox(height: AppDimensions.spacingS),
                      
                      // Nom de la catégorie
                      Text(
                        _getCategoryName(index),
                        style: AppTextStyles.bodySmall,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPopularServicesSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppDimensions.screenPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Entreprises Populaires',
                style: AppTextStyles.titleMedium,
              ),
              GestureDetector(
                onTap: () {
                  // TODO: Navigation vers toutes les entreprises
                },
                child: Row(
                  children: [
                    Text(
                      'Voir tout',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.arrow_forward_ios,
                      color: AppColors.primary,
                      size: 16,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.spacingM),
          SizedBox(
            height: 282,
            child: _isLoadingEnterprises
                ? const Center(child: CircularProgressIndicator())
                : _popularEnterprises.isEmpty
                    ? Center(
                        child: Text(
                          'Aucune entreprise disponible',
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      )
                    : ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: _popularEnterprises.length,
                        itemBuilder: (context, index) {
                          final enterpriseData = _popularEnterprises[index];
                          return GestureDetector(
                            onTap: () => _navigateToEnterpriseDetails(enterpriseData),
                            child: _buildEnterpriseCard(enterpriseData),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }


  String _getCategoryName(int index) {
    final names = [
      'Ménage & entretien',  // 1ère catégorie
      'Ménage & entretien',  // 2ème catégorie (comme dans la maquette)
      'Ménage & entretien',  // 3ème catégorie (comme dans la maquette)
      'Ménage',              // 4ème catégorie (comme dans la maquette)
      'Ménage & entretien',  // 5ème catégorie
    ];
    return names[index % names.length];
  }


  String _getCategoryImageUrl(int index) {
    final urls = [
      'https://placehold.co/100x75/F39C12/FFFFFF.png?text=🧹', // Ménage & entretien - Orange (plus large)
      'https://placehold.co/100x75/3498DB/FFFFFF.png?text=🔧', // Mécanique - Bleu (plus large)
      'https://placehold.co/100x75/27AE60/FFFFFF.png?text=⚡', // Électricité - Vert (plus large)
      'https://placehold.co/100x75/9B59B6/FFFFFF.png?text=🔧', // Plomberie - Violet (plus large)
      'https://placehold.co/100x75/E67E22/FFFFFF.png?text=🌱', // Jardinage - Orange (plus large)
    ];
    return urls[index % urls.length];
  }

  Widget _buildEnterpriseCard(Map<String, dynamic> enterprise) {
    final nom = enterprise['nom']?.toString() ?? 'Entreprise';
    final ville = enterprise['ville']?.toString() ?? 'Ville non renseignée';
    final secteur = enterprise['secteur_activite']?.toString() ?? 'Secteur non renseigné';
    final verifie = enterprise['verifie'] == true;
    final imageUrl = enterprise['image']?.toString();
    final rating = enterprise['rating'] is num ? (enterprise['rating'] as num).toDouble() : null;
    final reviewCount =
        enterprise['reviewCount'] is num ? (enterprise['reviewCount'] as num).toInt() : null;

    return Container(
      width: 280,
      margin: const EdgeInsets.only(right: AppDimensions.spacingM),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(AppDimensions.radiusM),
              topRight: Radius.circular(AppDimensions.radiusM),
            ),
            child: Stack(
              children: [
                imageUrl != null && imageUrl.isNotEmpty
                    ? Image.network(
                        imageUrl,
                        width: double.infinity,
                        height: 180,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            width: double.infinity,
                            height: 180,
                            color: AppColors.background,
                            child: Icon(
                              Icons.business,
                              size: 60,
                              color: AppColors.textSecondary,
                            ),
                          );
                        },
                      )
                    : Container(
                        width: double.infinity,
                        height: 180,
                        color: AppColors.background,
                        child: Icon(
                          Icons.business,
                          size: 60,
                          color: AppColors.textSecondary,
                        ),
                      ),
                if (verifie)
                  Positioned(
                    top: AppDimensions.spacingS,
                    right: AppDimensions.spacingS,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(AppDimensions.radiusS),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.check_circle,
                            color: Colors.white,
                            size: 12,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            'verify',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: Colors.white,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Flexible(
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.spacingS),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    nom,
                    style: AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.bold),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.work_outline,
                        size: 14,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          secteur,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        size: 14,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          ville,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.star,
                        color: Colors.amber,
                        size: 14,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        rating != null ? rating.toStringAsFixed(1) : 'N/A',
                        style: AppTextStyles.bodySmall.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 3),
                      Text(
                        '(${reviewCount ?? 0} avis)',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _navigateToEnterpriseDetails(Map<String, dynamic> enterpriseData) {
    final apiEnterpriseData = {
      'id': enterpriseData['id'],
      'nom': enterpriseData['nom'],
      'ville': enterpriseData['ville'],
      'verifie': enterpriseData['verifie'] ?? false,
      'image': enterpriseData['image'],
      'rating': enterpriseData['rating'] ?? 0,
      'reviewCount': enterpriseData['reviewCount'] ?? 0,
      'secteur_activite': enterpriseData['secteur_activite'] ?? 'Secteur non renseigné',
      'description': enterpriseData['description'] ?? 'Description non disponible',
      'telephone': enterpriseData['telephone'] ?? '',
      'email': enterpriseData['email'] ?? '',
      'zones_geographiques': enterpriseData['zones_geographiques'] ?? [],
      'actif': enterpriseData['actif'] ?? true,
    };

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EnterpriseDetailsPage(
          enterpriseData: apiEnterpriseData,
        ),
      ),
    );
  }
}
