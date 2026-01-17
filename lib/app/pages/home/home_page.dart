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
import '../../services/api_client.dart';
import '../../config/app_config.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late PageController _pageController;
  Timer? _timer;
  int _currentPage = 0;
  int _totalPages = 0;
  Map<String, dynamic>? _user;
  List<Map<String, dynamic>> _popularEnterprises = [];
  bool _isLoadingEnterprises = true;
  Map<String, dynamic>? _clientStatistics;
  bool _isLoadingStatistics = true;
  List<Map<String, dynamic>> _publicites = [];
  bool _isLoadingPublicites = true;
  final _enterpriseService = EnterpriseService();
  final _apiClient = ApiClient();

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _loadUser();
    _fetchEnterprises();
    _fetchClientStatistics();
    _fetchPublicites();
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
    _stopTimer();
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
    if (_totalPages <= 1) return; // Ne pas démarrer le timer s'il n'y a qu'une seule page ou moins
    
    _stopTimer(); // Arrêter le timer existant s'il y en a un
    
    _timer = Timer.periodic(const Duration(seconds: 4), (timer) {
      if (_currentPage < _totalPages - 1) {
        _currentPage++;
      } else {
        _currentPage = 0;
      }
      if (_pageController.hasClients) {
        _pageController.animateToPage(
          _currentPage,
          duration: const Duration(milliseconds: 800),
          curve: Curves.fastOutSlowIn,
        );
      }
    });
  }

  void _stopTimer() {
    if (_timer != null && _timer!.isActive) {
      _timer!.cancel();
    }
    _timer = null;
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
              
              // Section Statistiques
              _buildStatisticsSection(),
              
              const SizedBox(height: AppDimensions.spacingXL),
              
              // Section Entreprises récentes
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
        backgroundColor: AppColors.veryfyBlue,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      return 'Bonjour';
    } else if (hour < 18) {
      return 'Bon après-midi';
    } else {
      return 'Bonsoir';
    }
  }

  Widget _buildHeader() {
    final userName = _formatUserName();
    final greeting = _getGreeting();
    
    return Container(
      margin: const EdgeInsets.all(AppDimensions.screenPadding),
      padding: const EdgeInsets.all(AppDimensions.spacingM),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.veryfyBlue,
            AppColors.veryfyBlue.withValues(alpha: 0.8),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppDimensions.radiusL),
        boxShadow: [
          BoxShadow(
            color: AppColors.veryfyBlue.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          // Avatar avec icône de salutation
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.3),
                width: 2,
              ),
            ),
            child: const Icon(
              Icons.waving_hand,
              color: Colors.white,
              size: 28,
            ),
          ),
          
          const SizedBox(width: AppDimensions.spacingM),
          
          // Message de salutation et nom
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  greeting,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  userName,
                  style: AppTextStyles.titleMedium.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          
          // Bouton menu
          Builder(
            builder: (context) => Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.3),
                  width: 1.5,
                ),
              ),
              child: IconButton(
                icon: const Icon(
                  Icons.menu,
                  color: Colors.white,
                  size: 24,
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
    if (_isLoadingPublicites) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: AppDimensions.screenPadding),
        height: 220,
        child: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_publicites.isEmpty) {
      return const SizedBox.shrink();
    }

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
                if (index < _publicites.length) {
                  return _buildAdBannerFromData(_publicites[index]);
                }
                return const SizedBox.shrink();
              },
            ),
          ),
          const SizedBox(height: AppDimensions.spacingM),
          // Indicateurs de pagination
          if (_totalPages > 1)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_totalPages, (index) => Container(
                margin: const EdgeInsets.only(right: 6),
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: index == _currentPage ? AppColors.veryfyBlue : AppColors.border,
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
    if (nom != null && nom.isNotEmpty) {
      return nom;
    }
    return 'Invité';
  }

  Future<void> _fetchEnterprises() async {
    try {
      final result = await _enterpriseService.fetchEnterprises(page: 1, perPage: 5);
      // La nouvelle structure est : {success: true, data: [...], pagination: {...}}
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

  Widget _buildAdBannerFromData(Map<String, dynamic> publicite) {
    final titre = publicite['titre']?.toString() ?? '';
    final description = publicite['description']?.toString() ?? '';
    final contact = publicite['contact']?.toString() ?? '';
    final cheminFichier = publicite['chemin_fichier']?.toString() ?? '';
    
    // Construire l'URL complète de l'image
    final imageUrl = cheminFichier.isNotEmpty
        ? '${AppConfig.baseUrlImage}$cheminFichier'
        : '';
    
    return _buildAdBannerWithImage(
      title: titre,
      description: description,
      contact: contact,
      imageUrl: imageUrl,
    );
  }

  Widget _buildAdBannerWithImage({
    required String title,
    required String description,
    required String contact,
    required String imageUrl,
  }) {
    return Container(
      height: 200,
      margin: const EdgeInsets.symmetric(horizontal: AppDimensions.screenPadding),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppDimensions.radiusL),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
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
                    Colors.black.withValues(alpha: 0.3),
                    Colors.black.withValues(alpha: 0.6),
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
                  // Description
                  if (description.isNotEmpty)
                    Expanded(
                      child: Text(
                        description,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: Colors.white,
                          height: 1.3,
                        ),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                    )
                  else
                    const Spacer(),
                  // Contact (téléphone ou email)
                  if (contact.isNotEmpty)
                    Row(
                      children: [
                        Icon(
                          contact.contains('@') ? Icons.email : Icons.phone,
                          color: Colors.white,
                          size: 16,
                        ),
                        const SizedBox(width: AppDimensions.spacingS),
                        Expanded(
                          child: Text(
                            contact,
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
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



  Future<void> _fetchClientStatistics() async {
    try {
      final user = await SessionManager.getUser();
      final clientId = user?['id'] as int?;

      if (clientId == null) {
        setState(() {
          _isLoadingStatistics = false;
        });
        return;
      }

      final response = await _apiClient.get('/clients/$clientId/statistics');
      
      if (response['success'] == true) {
        final data = response['data'] as Map<String, dynamic>?;
        if (!mounted) return;
        setState(() {
          _clientStatistics = data?['statistics'] as Map<String, dynamic>?;
          _isLoadingStatistics = false;
        });
      } else {
        if (!mounted) return;
        setState(() {
          _isLoadingStatistics = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingStatistics = false;
      });
    }
  }

  Future<void> _fetchPublicites() async {
    try {
      final response = await _apiClient.get('/publicites/active');
      
      if (response['success'] == true) {
        final rawList = (response['data'] as List?) ?? [];
        final publicites = rawList
            .whereType<Map>()
            .map((p) => Map<String, dynamic>.from(p))
            .toList();
        
        if (!mounted) return;
        setState(() {
          _publicites = publicites;
          _totalPages = publicites.isEmpty ? 1 : publicites.length;
          _isLoadingPublicites = false;
        });
        
        // Démarrer le timer après le chargement des publicités
        if (_totalPages > 1) {
          _startTimer();
        }
      } else {
        if (!mounted) return;
        setState(() {
          _publicites = [];
          _totalPages = 1;
          _isLoadingPublicites = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _publicites = [];
        _totalPages = 1;
        _isLoadingPublicites = false;
      });
    }
  }

  Widget _buildStatisticsSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppDimensions.screenPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Mes Statistiques',
            style: AppTextStyles.titleMedium,
          ),
          const SizedBox(height: AppDimensions.spacingM),
          _isLoadingStatistics
              ? const SizedBox(
                  height: 200,
                  child: Center(child: CircularProgressIndicator()),
                )
              : _clientStatistics == null
                  ? const SizedBox(
                      height: 200,
                      child: Center(
                        child: Text('Aucune statistique disponible'),
                      ),
                    )
                  : _buildStatisticsCards(),
        ],
      ),
    );
  }

  Widget _buildStatisticsCards() {
    final stats = _clientStatistics!;
    final demandes = stats['demandes'] as Map<String, dynamic>? ?? {};
    final taches = stats['taches'] as Map<String, dynamic>? ?? {};
    final paiements = stats['paiements'] as Map<String, dynamic>? ?? {};

    return Column(
      children: [
        // Première ligne : Demandes et Tâches
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                title: 'Demandes',
                icon: Icons.description_outlined,
                color: AppColors.veryfyBlue,
                total: demandes['total'] ?? 0,
                subtitle: '${demandes['payees'] ?? 0} payées',
              ),
            ),
            const SizedBox(width: AppDimensions.spacingM),
            Expanded(
              child: _buildStatCard(
                title: 'Tâches',
                icon: Icons.checklist_outlined,
                color: AppColors.success,
                total: taches['total'] ?? 0,
                subtitle: '${taches['terminees'] ?? 0} terminées',
              ),
            ),
          ],
        ),
        const SizedBox(height: AppDimensions.spacingM),
        // Deuxième ligne : Paiements
        _buildStatCard(
          title: 'Paiements',
          icon: Icons.account_balance_wallet_outlined,
          color: AppColors.warning,
          total: paiements['total'] ?? 0,
          subtitle: '${paiements['reussis'] ?? 0} réussis • ${_formatAmount(paiements['montant_total_paye'])} FCFA',
          isFullWidth: true,
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required String title,
    required IconData icon,
    required Color color,
    required int total,
    required String subtitle,
    bool isFullWidth = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(AppDimensions.spacingM),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.veryfyBlue,
            AppColors.veryfyBlue.withValues(alpha: 0.8),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppDimensions.radiusL),
        boxShadow: [
          BoxShadow(
            color: AppColors.veryfyBlue.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusS),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.3),
                    width: 1.5,
                  ),
                ),
                child: Icon(icon, color: Colors.white, size: 24),
              ),
              const SizedBox(width: AppDimensions.spacingS),
              Expanded(
                child: Text(
                  title,
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.spacingM),
          Text(
            total.toString(),
            style: AppTextStyles.titleLarge.copyWith(
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: AppTextStyles.bodySmall.copyWith(
              color: Colors.white.withValues(alpha: 0.9),
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  String _formatAmount(dynamic amount) {
    if (amount == null) return '0';
    if (amount is num) {
      return amount.toStringAsFixed(0);
    }
    if (amount is String) {
      try {
        final numValue = num.parse(amount);
        return numValue.toStringAsFixed(0);
      } catch (_) {
        return amount;
      }
    }
    return amount.toString();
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
                'Entreprises récentes',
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
                        color: AppColors.veryfyBlue,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.arrow_forward_ios,
                      color: AppColors.veryfyBlue,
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



  String? _buildLogoUrl(String? logo) {
    if (logo == null || logo.isEmpty) return null;
    
    // Si c'est déjà une URL complète, la retourner telle quelle
    if (logo.startsWith('http://') || logo.startsWith('https://')) {
      return logo;
    }
    
    // Construire l'URL complète avec baseUrlImage
    // baseUrlImage contient déjà "https://veryfy.fr/storage/"
    return '${AppConfig.baseUrlImage}$logo';
  }

  Widget _buildEnterpriseCard(Map<String, dynamic> enterprise) {
    final nom = enterprise['nom']?.toString() ?? 'Entreprise';
    final ville = enterprise['ville']?.toString() ?? 'Ville non renseignée';
    final secteur = enterprise['secteur_activite']?.toString() ?? 'Secteur non renseigné';
    final verifie = enterprise['verifie'] == true;
    final logo = enterprise['logo'] as String?;
    final logoUrl = _buildLogoUrl(logo);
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
            color: Colors.black.withValues(alpha: 0.05),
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
                logoUrl != null && logoUrl.isNotEmpty
                    ? Image.network(
                        logoUrl,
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
                Positioned(
                  top: AppDimensions.spacingS,
                  right: AppDimensions.spacingS,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Badge de vérification
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                        decoration: BoxDecoration(
                          color: verifie ? AppColors.success : AppColors.error,
                          borderRadius: BorderRadius.circular(AppDimensions.radiusS),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              verifie ? Icons.check_circle : Icons.cancel,
                              color: Colors.white,
                              size: 12,
                            ),
                            const SizedBox(width: 2),
                            Text(
                              verifie ? 'Vérifié' : 'Non vérifié',
                              style: AppTextStyles.bodySmall.copyWith(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Badge de fiabilité si disponible (seulement si vérifié)
                      if (verifie &&
                          enterprise['badge_fiabilite'] != null &&
                          (enterprise['badge_fiabilite'] as String).isNotEmpty) ...[
                        const SizedBox(width: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.9),
                            borderRadius: BorderRadius.circular(AppDimensions.radiusS),
                          ),
                          child: Text(
                            enterprise['badge_fiabilite'].toString(),
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.textPrimary,
                              fontSize: 9,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ],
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
    // Passer toutes les données de l'entreprise comme dans enterprises_page.dart
    final apiEnterpriseData = Map<String, dynamic>.from(enterpriseData)
      ..putIfAbsent('description', () => 'Description non disponible')
      ..putIfAbsent('verifie', () => false)
      ..putIfAbsent('actif', () => true)
      ..putIfAbsent('zones_geographiques', () => <String>[]);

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
