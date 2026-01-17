import 'dart:convert';

import 'package:flutter/material.dart';

import '../../config/app_config.dart';
import '../../services/enterprise_service.dart';
import '../../services/payment_service.dart';
import '../../services/session_manager.dart';
import '../payment/payment_webview_page.dart';
import '../../styles/colors.dart';
import '../../styles/text_styles.dart';
import '../../styles/dimensions.dart';
import '../../components/payment_recap/vente_produit_recap_widget.dart';
import '../../components/payment_recap/prestation_service_recap_widget.dart';

/// ScrollBehavior personnalisé pour désactiver l'indicateur de stretch
class _NoStretchScrollBehavior extends ScrollBehavior {
  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    return child; // Pas d'indicateur de stretch
  }
}

class EnterpriseDetailsPage extends StatefulWidget {
  final Map<String, dynamic> enterpriseData;

  const EnterpriseDetailsPage({super.key, required this.enterpriseData});

  @override
  State<EnterpriseDetailsPage> createState() => _EnterpriseDetailsPageState();
}

class _EnterpriseDetailsPageState extends State<EnterpriseDetailsPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late Map<String, dynamic> _fullEnterpriseData;
  bool _isLoadingDetail = true;
  bool _isLoadingStats = true;
  bool _isLoadingEmployers = true;
  bool _isLoadingServices = true;
  Map<String, dynamic>? _dashboardData;
  List<Map<String, dynamic>> _enterpriseEmployees = [];
  List<Map<String, dynamic>> _enterpriseServices = [];
  Map<String, dynamic>? _selectedService;
  bool get _isLoading => _isLoadingDetail || _isLoadingStats;
  final _enterpriseService = EnterpriseService();
  final _paymentService = PaymentService();

  // Variables pour la sélection de RDV
  String? _selectedRdvJour; // 'lundi', 'mardi', etc.
  Map<String, dynamic>? _selectedRdvCreneau; // {debut: "08:00", fin: "12:00"}
  String? _selectedLocationType; // 'bureau', 'domicile', 'les_deux'

  // Contrôleurs pour l'adresse de livraison (prise_rdv à domicile)
  final _rdvRueController = TextEditingController();
  final _rdvVilleController = TextEditingController();
  final _rdvCommuneController = TextEditingController();
  final _rdvPaysController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      setState(() {});
    });
    // Initialiser avec les données minimales du widget (seulement pour l'ID)
    // Les données complètes seront récupérées depuis l'API
    _fullEnterpriseData = {
      'id': widget.enterpriseData['id'],
      'nom': widget.enterpriseData['nom'] ?? 'Entreprise',
    };
    // Réinitialiser tous les états de chargement
    _isLoadingDetail = true;
    _isLoadingStats = true;
    _isLoadingEmployers = true;
    _isLoadingServices = true;
    // Récupérer les données fraîches depuis l'API
    _fetchEnterpriseDetail();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Ne pas rafraîchir automatiquement ici car cela cause un rechargement
    // quand on ferme une modal. Le rafraîchissement se fait déjà dans initState.
  }

  Future<void> _fetchEnterpriseDetail() async {
    final rawId = _fullEnterpriseData['id'] ?? widget.enterpriseData['id'];
    final int? enterpriseId;
    if (rawId is int) {
      enterpriseId = rawId;
    } else if (rawId is String) {
      enterpriseId = int.tryParse(rawId);
    } else {
      enterpriseId = null;
    }

    if (enterpriseId == null) {
      setState(() {
        _isLoadingDetail = false;
        _isLoadingStats = false;
        _isLoadingEmployers = false;
        _isLoadingServices = false;
      });
      return;
    }

    // Récupérer l'entreprise et ses services en deux appels séparés
    try {
      // Appel 1 : Récupérer toutes les données de l'entreprise (avec logo, site_web, etc.)
      final entreprise = await _enterpriseService.fetchEnterpriseDetail(
        enterpriseId,
      );

      if (!mounted) return;

      setState(() {
        // Mettre à jour les données de l'entreprise avec toutes les informations
        _fullEnterpriseData = Map<String, dynamic>.from(entreprise);
        _normalizeAllFields();
        _isLoadingDetail = false;
      });

      // Récupérer les autres données en parallèle (services, stats et employés)
      await Future.wait([
        _fetchEnterpriseServices(enterpriseId),
        _fetchEnterpriseStats(enterpriseId),
        _fetchEnterpriseEmployees(enterpriseId),
      ]);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingDetail = false;
        _isLoadingServices = false;
        _isLoadingStats = false;
        _isLoadingEmployers = false;
      });
    }
  }

  Future<void> _fetchEnterpriseServices(int enterpriseId) async {
    try {
      final servicesList = await _enterpriseService.fetchEnterpriseServices(
        enterpriseId,
      );
      if (!mounted) return;
      setState(() {
        _enterpriseServices = servicesList;
        _isLoadingServices = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _enterpriseServices = [];
        _isLoadingServices = false;
      });
    }
  }

  Future<void> _fetchEnterpriseStats(int enterpriseId) async {
    try {
      final response = await _enterpriseService.fetchEnterpriseDashboard(
        enterpriseId,
      );
      if (!mounted) return;
      setState(() {
        // Remplacer complètement les données, ne pas fusionner
        _dashboardData = response;
        _isLoadingStats = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _dashboardData = null;
        _isLoadingStats = false;
      });
    }
  }

  Future<void> _fetchEnterpriseEmployees(int enterpriseId) async {
    try {
      final employees = await _enterpriseService.fetchEnterpriseEmployees(
        enterpriseId,
      );
      if (!mounted) return;
      setState(() {
        // Remplacer complètement les données, ne pas fusionner
        _enterpriseEmployees = employees;
        _isLoadingEmployers = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _enterpriseEmployees = const [];
        _isLoadingEmployers = false;
      });
    }
  }

  void _normalizeAllFields() {
    _normalizeListField('services', _getDefaultServices);
    _normalizeListField('employers', _getDefaultEmployers);
    _normalizeListField('documents', _getDefaultDocuments);
    _normalizeListField('notes', _getDefaultNotes);
  }

  void _normalizeListField(
    String key,
    List<Map<String, dynamic>> Function() fallback,
  ) {
    final value = _fullEnterpriseData[key];
    if (value is List) {
      final normalized = value
          .whereType<dynamic>()
          .map<Map<String, dynamic>>((item) {
            if (item is Map<String, dynamic>) {
              return Map<String, dynamic>.from(item);
            }
            if (item is Map) {
              return Map<String, dynamic>.from(item.cast<dynamic, dynamic>());
            }
            return <String, dynamic>{};
          })
          .where((item) => item.isNotEmpty)
          .toList();
      _fullEnterpriseData[key] = normalized.isNotEmpty
          ? normalized
          : fallback();
    } else {
      _fullEnterpriseData[key] = fallback();
    }
  }

  List<Map<String, dynamic>> _getDefaultServices() {
    return const [];
  }

  List<Map<String, dynamic>> _getDefaultEmployers() {
    return const [];
  }

  List<Map<String, dynamic>> _getDefaultDocuments() {
    return [
      {
        'id': 1,
        'type_document': 'photo',
        'chemin_fichier':
            'https://placehold.co/400x300/4A90E2/FFFFFF.png?text=Équipe+1',
        'description': 'Photo de l\'équipe',
      },
      {
        'id': 2,
        'type_document': 'photo',
        'chemin_fichier':
            'https://placehold.co/400x300/27AE60/FFFFFF.png?text=Travaux',
        'description': 'Photos de nos travaux',
      },
      {
        'id': 3,
        'type_document': 'photo',
        'chemin_fichier':
            'https://placehold.co/400x300/E74C3C/FFFFFF.png?text=Avant',
        'description': 'Avant intervention',
      },
      {
        'id': 4,
        'type_document': 'photo',
        'chemin_fichier':
            'https://placehold.co/400x300/9B59B6/FFFFFF.png?text=Après',
        'description': 'Après intervention',
      },
      {
        'id': 5,
        'type_document': 'certificat',
        'chemin_fichier': 'storage/documents/certificat_iso.pdf',
        'description': 'ISO 9001 - Qualité de service',
      },
      {
        'id': 6,
        'type_document': 'certificat',
        'chemin_fichier': 'storage/documents/certificat_ecologique.pdf',
        'description': 'Certification Écologique',
      },
    ];
  }

  List<Map<String, dynamic>> _getDefaultNotes() {
    return [
      {
        'id': 1,
        'note': 5,
        'client': {'nom': 'Dupont', 'prenom': 'Marie'},
        'created_at': DateTime.now()
            .subtract(const Duration(days: 2))
            .toIso8601String(),
      },
      {
        'id': 2,
        'note': 4,
        'client': {'nom': 'Martin', 'prenom': 'Jean'},
        'created_at': DateTime.now()
            .subtract(const Duration(days: 7))
            .toIso8601String(),
      },
      {
        'id': 3,
        'note': 5,
        'client': {'nom': 'Leroy', 'prenom': 'Sophie'},
        'created_at': DateTime.now()
            .subtract(const Duration(days: 14))
            .toIso8601String(),
      },
      {
        'id': 4,
        'note': 4,
        'client': {'nom': 'Dupont', 'prenom': 'Pierre'},
        'created_at': DateTime.now()
            .subtract(const Duration(days: 30))
            .toIso8601String(),
      },
    ];
  }

  // Getter pour les propriétés calculées
  String get _enterpriseName =>
      _fullEnterpriseData['nom'] as String? ?? 'Entreprise';
  bool get _isVerified => _fullEnterpriseData['verifie'] as bool? ?? false;
  String? get _logoUrl => _fullEnterpriseData['logo'] as String?;

  /// Construit l'URL complète du logo depuis le chemin relatif
  String? get _fullLogoUrl {
    final logo = _logoUrl;
    if (logo == null || logo.isEmpty) return null;

    // Si c'est déjà une URL complète (commence par http), retourner tel quel
    if (logo.startsWith('http://') || logo.startsWith('https://')) {
      return logo;
    }

    // Concaténer directement baseUrlImage avec le chemin du logo
    // baseUrlImage contient déjà "https://veryfy.fr/storage/"
    // Même si le logo contient déjà "storage/", on le garde tel quel
    return '${AppConfig.baseUrlImage}$logo';
  }

  String? get _description => _fullEnterpriseData['description'] as String?;
  String? get _telephone => _fullEnterpriseData['telephone'] as String?;
  String? get _email => _fullEnterpriseData['email'] as String?;
  String? get _secteurActivite =>
      _fullEnterpriseData['secteur_activite'] as String?;
  List<String> get _zonesGeographiques {
    final zones = _fullEnterpriseData['zones_geographiques'];
    if (zones is List) {
      return zones.map((zone) => zone.toString()).toList();
    }
    if (zones is String && zones.isNotEmpty) {
      return [zones];
    }
    return [];
  }

  Map<String, dynamic> get _statsOverview =>
      (_dashboardData?['overview'] as Map<String, dynamic>?) ?? const {};

  int get _statTotalTasks =>
      (_statsOverview['total_taches'] as num?)?.toInt() ?? 0;
  int get _statTasksTerminees =>
      (_statsOverview['taches_terminees'] as num?)?.toInt() ?? 0;
  int get _statTotalEmployees =>
      (_statsOverview['total_employes'] as num?)?.toInt() ?? 0;
  int get _statTotalServices =>
      (_statsOverview['total_services'] as num?)?.toInt() ?? 0;

  double get _rating {
    final notes = _fullEnterpriseData['notes'] as List<dynamic>? ?? [];
    if (notes.isEmpty) return 0.0;
    final sum = notes
        .map((n) => (n as Map)['note'] as int? ?? 0)
        .fold(0, (a, b) => a + b);
    return sum / notes.length;
  }

  int get _reviewCount =>
      (_fullEnterpriseData['notes'] as List<dynamic>? ?? []).length;

  List<Map<String, dynamic>> get _services {
    // Toujours utiliser _enterpriseServices si disponible (même pendant le chargement)
    if (_enterpriseServices.isNotEmpty) {
      return _enterpriseServices;
    }
    // Fallback sur _fullEnterpriseData seulement si _enterpriseServices est vide
    final value = _fullEnterpriseData['services'];
    if (value is List) {
      return value
          .whereType<dynamic>()
          .map<Map<String, dynamic>>(
            (item) => item is Map<String, dynamic>
                ? item
                : Map<String, dynamic>.from((item as Map).cast()),
          )
          .toList();
    }
    return const [];
  }

  List<Map<String, dynamic>> get _employers {
    if (!_isLoadingEmployers && _enterpriseEmployees.isNotEmpty) {
      return _enterpriseEmployees;
    }
    final value = _fullEnterpriseData['employers'];
    if (value is List) {
      return value
          .whereType<dynamic>()
          .map<Map<String, dynamic>>(
            (item) => item is Map<String, dynamic>
                ? item
                : Map<String, dynamic>.from((item as Map).cast()),
          )
          .toList();
    }
    return const [];
  }

  @override
  @override
  void dispose() {
    _tabController.dispose();
    _rdvRueController.dispose();
    _rdvVilleController.dispose();
    _rdvCommuneController.dispose();
    _rdvPaysController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: ScrollConfiguration(
        behavior: _NoStretchScrollBehavior(),
        child: NestedScrollView(
          headerSliverBuilder: (BuildContext context, bool innerBoxIsScrolled) {
            return <Widget>[
              _buildSliverAppBar(),
              SliverPersistentHeader(
                pinned: true,
                delegate: _TabBarDelegate(
                  child: Container(color: Colors.white, child: _buildTabBar()),
                ),
              ),
            ];
          },
          body: _buildTabBarView(),
        ),
      ),
    );
  }

  Widget _buildSliverAppBar() {
    return SliverAppBar(
      expandedHeight: 300.0,
      floating: false,
      pinned: true,
      backgroundColor: AppColors.veryfyBlue,
      leading: Container(
        margin: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.9),
          shape: BoxShape.circle,
        ),
        child: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new,
            color: AppColors.textPrimary,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      flexibleSpace: FlexibleSpaceBar(
        title: const SizedBox.shrink(),
        background: Stack(
          fit: StackFit.expand,
          children: [
            // Image de fond (logo de l'entreprise si disponible)
            Builder(
              builder: (context) {
                String? imageUrl;
                final fullLogoUrl = _fullLogoUrl;
                if (fullLogoUrl != null && fullLogoUrl.isNotEmpty) {
                  imageUrl = fullLogoUrl;
                } else {
                  // Fallback sur l'image de l'enterpriseData ou placeholder
                  imageUrl =
                      widget.enterpriseData['image'] as String? ??
                      'https://placehold.co/400x300/FF5722/FFFFFF.png?text=${Uri.encodeComponent(_enterpriseName)}';
                }

                return Image.network(
                  imageUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      color: AppColors.veryfyBlue,
                      child: const Center(
                        child: Icon(
                          Icons.business,
                          color: Colors.white,
                          size: 80,
                        ),
                      ),
                    );
                  },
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
            if (_isVerified)
              Positioned(
                bottom: 20,
                right: AppDimensions.screenPadding,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.spacingS,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.veryfyBlue,
                    borderRadius: BorderRadius.circular(AppDimensions.radiusS),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.check_circle,
                        color: Colors.white,
                        size: 14,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'verify',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: Colors.white,
                        ),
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
                    _enterpriseName,
                    style: AppTextStyles.titleLarge.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Note et avis
                  if (_reviewCount > 0)
                    Row(
                      children: [
                        const Icon(Icons.star, color: Colors.amber, size: 16),
                        const SizedBox(width: 4),
                        Text(
                          '${_rating.toStringAsFixed(1)} ($_reviewCount avis)',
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
    );
  }

  Widget _buildTabBar() {
    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: AppDimensions.screenPadding,
      ),
      child: Column(
        children: [
          TabBar(
            controller: _tabController,
            indicatorColor: AppColors.veryfyBlue,
            labelColor: AppColors.veryfyBlue,
            unselectedLabelColor: AppColors.textSecondary,
            labelStyle: AppTextStyles.bodyMedium.copyWith(
              fontWeight: FontWeight.w500,
            ),
            unselectedLabelStyle: AppTextStyles.bodyMedium,
            onTap: (index) {
              setState(() {});
            },
            tabs: const [
              Tab(text: 'A propos'),
              Tab(text: 'Nos services'),
              Tab(text: 'Avis client'),
            ],
          ),
          Container(height: 1, color: AppColors.border),
        ],
      ),
    );
  }

  Widget _buildTabBarView() {
    return TabBarView(
      controller: _tabController,
      children: [
        _buildAboutTabWithFooter(),
        _buildServicesTabWithFooter(),
        _buildCustomerServiceSectionOnly(),
      ],
    );
  }

  Widget _buildCustomerServiceSectionOnly() {
    return SingleChildScrollView(
      child: Column(
        children: [
          _buildCustomerService(),
          SizedBox(height: MediaQuery.of(context).padding.bottom),
        ],
      ),
    );
  }

  Widget _buildAboutTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppDimensions.screenPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Titre et localisation
          Text(
            _enterpriseName,
            style: AppTextStyles.titleLarge.copyWith(
              fontWeight: FontWeight.bold,
              color: AppColors.veryfyBlueDeep,
            ),
          ),
          const SizedBox(height: AppDimensions.spacingS),
          if (_zonesGeographiques.isNotEmpty)
            Row(
              children: [
                Icon(
                  Icons.location_on_outlined,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    _zonesGeographiques.join(', '),
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          // Rating
          if (_reviewCount > 0) ...[
            const SizedBox(height: AppDimensions.spacingS),
            Row(
              children: [
                const Icon(Icons.star, color: Colors.amber, size: 16),
                const SizedBox(width: 4),
                Text(
                  '${_rating.toStringAsFixed(1)} ($_reviewCount avis)',
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppDimensions.spacingL),
          const Divider(),
          const SizedBox(height: AppDimensions.spacingL),
          // Description
          Text(
            _description ?? 'Aucune description disponible.',
            style: AppTextStyles.bodyMedium.copyWith(
              height: 1.6,
              color: AppColors.textPrimary,
            ),
            maxLines: 5,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppDimensions.spacingM),
          // Informations complémentaires
          if (_secteurActivite != null) ...[
            Row(
              children: [
                Icon(
                  Icons.work_outline,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: AppDimensions.spacingS),
                Text(
                  _secteurActivite!,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.spacingM),
          ],
          if (_telephone != null || _email != null) ...[
            if (_telephone != null) ...[
              Row(
                children: [
                  Icon(
                    Icons.phone_outlined,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: AppDimensions.spacingS),
                  Text(
                    _telephone!,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppDimensions.spacingM),
            ],
            if (_email != null) ...[
              Row(
                children: [
                  Icon(
                    Icons.email_outlined,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: AppDimensions.spacingS),
                  Expanded(
                    child: Text(
                      _email!,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textSecondary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppDimensions.spacingM),
            ],
          ],
          const SizedBox(height: AppDimensions.spacingXL),
          const Divider(),
          const SizedBox(height: AppDimensions.spacingXL),

          // Section Statistiques
          Text(
            'Statistiques',
            style: AppTextStyles.titleMedium.copyWith(
              fontWeight: FontWeight.bold,
              color: AppColors.veryfyBlueDeep,
            ),
          ),
          const SizedBox(height: AppDimensions.spacingL),

          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  _statTotalTasks.toString(),
                  'Tâches totales',
                  Icons.view_list,
                  Colors.blue,
                ),
              ),
              const SizedBox(width: AppDimensions.spacingM),
              Expanded(
                child: _buildStatCard(
                  _statTasksTerminees.toString(),
                  'Tâches terminées',
                  Icons.check_circle,
                  Colors.green,
                ),
              ),
            ],
          ),

          const SizedBox(height: AppDimensions.spacingM),

          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  _statTotalEmployees.toString(),
                  'Employés',
                  Icons.people,
                  Colors.orange,
                ),
              ),
              const SizedBox(width: AppDimensions.spacingM),
              Expanded(
                child: _buildStatCard(
                  _statTotalServices.toString(),
                  'Services',
                  Icons.build,
                  Colors.purple,
                ),
              ),
            ],
          ),

          const SizedBox(height: AppDimensions.spacingXL),
          const Divider(),
          const SizedBox(height: AppDimensions.spacingXL),

          // Section Équipe
          Text(
            'Notre Équipe',
            style: AppTextStyles.titleMedium.copyWith(
              fontWeight: FontWeight.bold,
              color: AppColors.veryfyBlueDeep,
            ),
          ),
          const SizedBox(height: AppDimensions.spacingL),

          Container(
            padding: const EdgeInsets.all(AppDimensions.spacingM),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppDimensions.radiusM),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: _isLoadingEmployers
                ? const Center(child: CircularProgressIndicator())
                : _employers.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppDimensions.spacingL),
                      child: Column(
                        children: [
                          Icon(
                            Icons.people_outline,
                            size: 48,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(height: AppDimensions.spacingM),
                          Text(
                            'Aucun membre d\'équipe',
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : Column(
                    children: [
                      for (var i = 0; i < _employers.length; i++) ...[
                        if (i > 0)
                          const SizedBox(height: AppDimensions.spacingM),
                        _buildTeamMember(
                          _employers[i]['prenom']?.toString() ?? '',
                          _employers[i]['nom']?.toString() ?? '',
                          _employers[i]['poste']?.toString() ?? 'Employé',
                          (_employers[i]['specialites'] as List?)
                                  ?.map((e) => e.toString())
                                  .toList() ??
                              [],
                        ),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildAboutTabWithFooter() {
    return SingleChildScrollView(
      child: Column(
        children: [
          _buildAboutTab(),
          _buildCustomerService(),
          SizedBox(height: MediaQuery.of(context).padding.bottom),
        ],
      ),
    );
  }

  Widget _buildServicesTab() {
    final services = _services.where((s) => s['actif'] != false).toList();

    return SingleChildScrollView(
      padding: EdgeInsets.only(
        left: AppDimensions.screenPadding,
        right: AppDimensions.screenPadding,
        top: AppDimensions.spacingL,
        bottom: AppDimensions.spacingXL + MediaQuery.of(context).padding.bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle('Nos Services'),
          const SizedBox(height: AppDimensions.spacingL),
          if (_isLoadingServices)
            const SizedBox(
              height: 200,
              child: Center(child: CircularProgressIndicator()),
            )
          else if (services.isEmpty)
            SizedBox(
              height: 200,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppDimensions.spacingXL),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.work_outline,
                        size: 64,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(height: AppDimensions.spacingM),
                      Text(
                        'Aucun service disponible',
                        style: AppTextStyles.titleMedium.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            ...services.map(
              (service) => Padding(
                padding: const EdgeInsets.only(bottom: AppDimensions.spacingL),
                child: _buildServiceCard(
                  service,
                  service['nom']?.toString() ?? 'Service',
                  service['description']?.toString() ?? '',
                  _formatServicePrice(service),
                  _getServiceIcon(service['type_service']?.toString()),
                  _getServiceColor(service['type_service']?.toString()),
                ),
              ),
            ),
          const SizedBox(height: AppDimensions.spacingL),
        ],
      ),
    );
  }

  Widget _buildServicesTabWithFooter() {
    return _buildServicesTab();
  }

  Widget _buildCustomerService() {
    return Container(
      margin: const EdgeInsets.all(AppDimensions.screenPadding),
      padding: const EdgeInsets.all(AppDimensions.spacingM),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Photo du service client
          CircleAvatar(
            radius: 20,
            backgroundColor: AppColors.border,
            child: const Icon(Icons.person, color: AppColors.textSecondary),
          ),

          const SizedBox(width: AppDimensions.spacingM),

          // Informations
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Service client', style: AppTextStyles.bodyMedium),
                const SizedBox(height: 2),
                Text(
                  _telephone ?? _email ?? 'Contact non disponible',
                  style: AppTextStyles.bodySmall,
                ),
              ],
            ),
          ),

          // Bouton d'appel
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: AppColors.veryfyBlue,
              shape: BoxShape.circle,
            ),
            child: IconButton(
              onPressed: () {
                if (_telephone != null) {
                  // TODO: Lancer l'appel avec _telephone
                }
              },
              icon: const Icon(Icons.phone, color: Colors.white, size: 20),
            ),
          ),
        ],
      ),
    );
  }

  void _showReservationModal(Map<String, dynamic> service) {
    final typeService = service['type_service']?.toString() ?? '';
    final champs = _parseChampsPersonnalises(service);
    final rdvPayant =
        typeService == 'prise_rdv' && (champs['rdv_payant'] as bool? ?? false);

    // Réinitialiser les sélections pour les RDV payants
    if (rdvPayant) {
      _selectedRdvJour = null;
      _selectedRdvCreneau = null;
      _selectedLocationType = null;
    }

    setState(() {
      _selectedService = service;
    });

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      enableDrag: true,
      builder: (context) => StatefulBuilder(
        builder: (BuildContext context, StateSetter setModalState) {
          // Utiliser setModalState pour mettre à jour la modal
          return _buildReservationModal(setModalState);
        },
      ),
    );
  }

  String _getReservationModalTitle(String? typeService) {
    switch (typeService?.toLowerCase()) {
      case 'vente_produit':
        return 'Récapitulatif d\'achat';
      case 'prise_rdv':
        return 'Récapitulatif de réservation';
      case 'prestation_service':
        return 'Récapitulatif de commande';
      default:
        return 'Récapitulatif de réservation';
    }
  }

  String _getReservationConfirmButtonText(String? typeService) {
    switch (typeService?.toLowerCase()) {
      case 'vente_produit':
        return 'Payer maintenant';
      case 'prise_rdv':
        return 'Réserver maintenant';
      case 'prestation_service':
        return 'Commander maintenant';
      default:
        return 'Confirmer la réservation';
    }
  }

  Widget _buildReservationModal(StateSetter setModalState) {
    if (_selectedService == null) {
      return const SizedBox.shrink();
    }

    final service = _selectedService!;
    final typeService = service['type_service']?.toString() ?? '';

    // Sécuriser le parsing pour éviter les blocages
    Map<String, dynamic> champs;
    try {
      champs = _parseChampsPersonnalises(service);
    } catch (e) {
      champs = {};
    }

    // Pour vente_produit, utiliser le composant dédié
    if (typeService == 'vente_produit') {
      return Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: DraggableScrollableSheet(
          initialChildSize: 0.9,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          builder: (context, scrollController) {
            return Padding(
              padding: EdgeInsets.only(
                left: AppDimensions.screenPadding,
                right: AppDimensions.screenPadding,
                top: AppDimensions.spacingXS,
                bottom: MediaQuery.of(context).viewInsets.bottom +
                    MediaQuery.of(context).padding.bottom +
                    AppDimensions.screenPadding,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Barre de glissement
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(
                        bottom: AppDimensions.spacingXS,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  // Titre
                  Text(
                    _getReservationModalTitle(typeService),
                    style: AppTextStyles.titleLarge.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: AppDimensions.spacingL),
                  // Composant de récapitulatif avec scroll
                  Expanded(
                    child: VenteProduitRecapWidget(
                      service: service,
                      champs: champs,
                      onConfirm: (adresseLivraison, montantTotal) {
                        // Ne pas fermer la modal ici, _handlePaymentConfirmation le fera
                        _handlePaymentConfirmation(
                          typeService,
                          champs,
                          montantTotal,
                          service,
                          adresseLivraison: adresseLivraison,
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      );
    }

    // Pour prestation_service, utiliser le composant dédié
    if (typeService == 'prestation_service') {
      final prix = _parseToNum(champs['prix']) ?? 0;
      final montantTotal = prix;
      
      return Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: DraggableScrollableSheet(
          initialChildSize: 0.9,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          builder: (context, scrollController) {
            return Padding(
              padding: EdgeInsets.only(
                left: AppDimensions.screenPadding,
                right: AppDimensions.screenPadding,
                top: AppDimensions.spacingXS,
                bottom: MediaQuery.of(context).viewInsets.bottom +
                    MediaQuery.of(context).padding.bottom +
                    AppDimensions.screenPadding,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Barre de glissement
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(
                        bottom: AppDimensions.spacingXS,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  // Titre
                  Text(
                    _getReservationModalTitle(typeService),
                    style: AppTextStyles.titleLarge.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: AppDimensions.spacingL),
                  // Composant de récapitulatif avec scroll
                  Expanded(
                    child: PrestationServiceRecapWidget(
                      service: service,
                      champs: champs,
                      montantTotal: montantTotal,
                      onConfirm: (jour, creneau, adresseIntervention) {
                        // Ne pas fermer la modal ici, _handlePaymentConfirmation le fera
                        _handlePaymentConfirmation(
                          typeService,
                          champs,
                          montantTotal,
                          service,
                          adresseIntervention: adresseIntervention,
                          prestationJour: jour,
                          prestationCreneau: creneau,
                        );
                      },
                      onCancel: () => Navigator.pop(context),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      );
    }

    // Pour les autres types de services, garder l'ancienne logique
    final nomService = service['nom']?.toString() ?? 'Service';
    final description = service['description']?.toString() ?? '';

    // Calculer le montant total selon le type de service
    num? montantTotal;
    String prixLabel = 'Montant';
    String prixText = '';
    num? fraisLivraison; // Pour afficher les frais de livraison séparément

    switch (typeService) {
      case 'prise_rdv':
        final rdvPayant = champs['rdv_payant'] as bool? ?? false;
        if (rdvPayant) {
          final prixRdv = _parseToNum(champs['prix_rdv']) ?? 0;
          
          // Calculer les frais de déplacement : simple, si inclus alors on les ajoute
          num fraisDeplacement = 0;
          final location = _parseMapOrJson(champs['location']);
          final deplacement = _parseMapOrJson(location?['deplacement']);
          
          // Si les frais de déplacement sont inclus, on les ajoute au total
          if (deplacement != null && deplacement['inclus'] == true) {
            final frais = _parseToNum(deplacement['frais_deplacement']);
            if (frais != null && frais > 0) {
              fraisDeplacement = frais;
            }
          }

          montantTotal = prixRdv + fraisDeplacement;
          prixText = '${prixRdv.toStringAsFixed(0)} FCFA';
          prixLabel = 'Prix du rendez-vous';

          // Stocker les frais de déplacement pour l'affichage
          if (fraisDeplacement > 0) {
            fraisLivraison = fraisDeplacement;
          }
        } else {
          prixText = 'Gratuit';
          montantTotal = 0;
        }
        break;
      case 'prestation_service':
        final prix = _parseToNum(champs['prix']);
        if (prix != null) {
          montantTotal = prix;
          prixText = '${prix.toStringAsFixed(0)} FCFA';
          prixLabel = 'Prix';
        }
        break;
    }

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: Padding(
        padding: EdgeInsets.only(
          left: AppDimensions.screenPadding,
          right: AppDimensions.screenPadding,
          top: AppDimensions.spacingXS,
          bottom: MediaQuery.of(context).viewInsets.bottom +
              MediaQuery.of(context).padding.bottom +
              AppDimensions.screenPadding,
        ),
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Barre de glissement
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: AppDimensions.spacingXS),
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              // Titre
              Text(
                _getReservationModalTitle(typeService),
                style: AppTextStyles.titleLarge.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            const SizedBox(height: AppDimensions.spacingL),
            // Informations du service
            Container(
              padding: const EdgeInsets.all(AppDimensions.spacingM),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(AppDimensions.radiusM),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        _getServiceIcon(typeService),
                        color: _getServiceColor(typeService),
                        size: 24,
                      ),
                      const SizedBox(width: AppDimensions.spacingM),
                      Expanded(
                        child: Text(
                          nomService,
                          style: AppTextStyles.bodyMedium.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (description.isNotEmpty) ...[
                    const SizedBox(height: AppDimensions.spacingS),
                    Text(
                      description,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                  const SizedBox(height: AppDimensions.spacingM),
                  const Divider(),
                  const SizedBox(height: AppDimensions.spacingM),
                  // Afficher les détails selon le type de service
                  ..._buildReservationServiceDetails(typeService, champs),
                  // Afficher le prix unitaire/base
                  if (prixText.isNotEmpty) ...[
                    const SizedBox(height: AppDimensions.spacingM),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          prixLabel,
                          style: AppTextStyles.bodyMedium.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          prixText,
                          style: AppTextStyles.bodyMedium.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppColors.veryfyBlue,
                          ),
                        ),
                      ],
                    ),
                  ],
                  // Afficher les frais de livraison pour vente_produit si applicable
                  if (typeService == 'vente_produit' &&
                      fraisLivraison != null &&
                      fraisLivraison > 0) ...[
                    const SizedBox(height: AppDimensions.spacingS),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Frais de livraison',
                          style: AppTextStyles.bodyMedium.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '${fraisLivraison.toStringAsFixed(0)} FCFA',
                          style: AppTextStyles.bodyMedium.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppColors.veryfyBlue,
                          ),
                        ),
                      ],
                    ),
                  ],
                  // Afficher les frais de déplacement pour prise_rdv si applicable
                  if (typeService == 'prise_rdv' &&
                      fraisLivraison != null &&
                      fraisLivraison > 0) ...[
                    const SizedBox(height: AppDimensions.spacingS),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Frais de déplacement',
                          style: AppTextStyles.bodyMedium.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '${fraisLivraison.toStringAsFixed(0)} FCFA',
                          style: AppTextStyles.bodyMedium.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppColors.veryfyBlue,
                          ),
                        ),
                      ],
                    ),
                  ],
                  // Afficher le montant total (pour tous les types sauf RDV gratuit)
                  if (montantTotal != null && montantTotal > 0) ...[
                    const SizedBox(height: AppDimensions.spacingS),
                    const Divider(),
                    const SizedBox(height: AppDimensions.spacingS),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Montant total',
                          style: AppTextStyles.bodyMedium.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '${montantTotal.toStringAsFixed(0)} FCFA',
                          style: AppTextStyles.bodyMedium.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppColors.veryfyBlue,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.spacingL),
            // Contenu spécifique selon le type de service
            if (typeService == 'prise_rdv') ...[
              _buildRdvContent(champs, montantTotal, setModalState),
            ],
            const SizedBox(height: AppDimensions.spacingL),
            // Boutons d'action
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppDimensions.spacingM,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppDimensions.radiusM,
                        ),
                      ),
                      side: const BorderSide(color: AppColors.border),
                    ),
                    child: Text(
                      'Annuler',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppDimensions.spacingM),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: () {
                      // Pour RDV non payants, afficher les infos de contact
                      if (typeService == 'prise_rdv' && montantTotal == 0) {
                        Navigator.pop(context);
                        _showContactInfo();
                      } else {
                        // Vérifier que les champs requis sont remplis pour RDV payants
                        if (typeService == 'prise_rdv' &&
                            montantTotal != null &&
                            montantTotal > 0) {
                          if (_selectedRdvJour == null ||
                              _selectedLocationType == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Veuillez sélectionner un jour'),
                                backgroundColor: AppColors.error,
                              ),
                            );
                            return;
                          }
                          // Vérifier qu'un créneau a été sélectionné automatiquement
                          if (_selectedRdvCreneau == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Aucun créneau disponible pour ce jour',
                                ),
                                backgroundColor: AppColors.error,
                              ),
                            );
                            return;
                          }
                          // Vérifier l'adresse si rendez-vous à domicile
                          if (_selectedLocationType == 'domicile') {
                            if (_rdvRueController.text.trim().isEmpty ||
                                _rdvVilleController.text.trim().isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Veuillez remplir l\'adresse (rue et ville)',
                                  ),
                                  backgroundColor: AppColors.error,
                                ),
                              );
                              return;
                            }
                          }
                        }
                        _handlePaymentConfirmation(
                          typeService,
                          champs,
                          montantTotal,
                          service,
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.veryfyBlue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        vertical: AppDimensions.spacingM,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppDimensions.radiusM,
                        ),
                      ),
                    ),
                    child: Text(
                      typeService == 'prise_rdv' && montantTotal == 0
                          ? 'Contacter l\'entreprise'
                          : _getReservationConfirmButtonText(typeService),
                      style: AppTextStyles.bodyMedium,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      ),
    );
  }

  List<Widget> _buildReservationServiceDetails(
    String typeService,
    Map<String, dynamic> champs,
  ) {
    switch (typeService) {
      case 'vente_produit':
        final stock = _parseToNum(
          champs['quantite_disponible'] ?? champs['stock_actuel'],
        );
        final livraison = champs['livraison'] as Map<String, dynamic>?;
        return [
          if (stock != null) ...[
            Row(
              children: [
                Icon(
                  Icons.inventory_2,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 4),
                Text(
                  'Stock disponible: ${stock.toStringAsFixed(0)}',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.spacingS),
          ],
          if (livraison != null && livraison['disponible'] == true) ...[
            Row(
              children: [
                Icon(
                  Icons.local_shipping,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    'Livraison disponible',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ];
      case 'prise_rdv':
        final duree = _parseToNum(champs['duree_rdv_minutes']);
        final location = _parseMapOrJson(champs['location']);
        final locationType = location?['type']?.toString() ?? 'bureau';
        final deplacement = _parseMapOrJson(location?['deplacement']);

        return [
          if (duree != null) ...[
            Row(
              children: [
                Icon(
                  Icons.access_time,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 4),
                Text(
                  'Durée: ${duree.toStringAsFixed(0)} minutes',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.spacingS),
          ],
          if (location != null) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.location_on,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    locationType == 'domicile'
                        ? 'À domicile'
                        : locationType == 'bureau'
                        ? 'Au bureau'
                        : 'Domicile ou bureau',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            // Afficher les frais de déplacement si applicable
            if (locationType == 'domicile' &&
                deplacement != null &&
                deplacement['inclus'] == true) ...[
              const SizedBox(height: AppDimensions.spacingS),
              Row(
                children: [
                  Icon(
                    Icons.local_shipping,
                    size: 16,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      deplacement['frais_deplacement'] != null
                          ? 'Frais de déplacement: ${_parseToNum(deplacement['frais_deplacement'])?.toStringAsFixed(0) ?? '0'} FCFA'
                          : 'Déplacement inclus',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ];
      case 'prestation_service':
        final unitePrix = champs['unite_prix']?.toString();
        if (unitePrix != null && unitePrix != 'forfait') {
          return [
            Row(
              children: [
                Icon(
                  Icons.info_outline,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 4),
                Text(
                  'Unité: $unitePrix',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ];
        }
        return [];
      default:
        return [];
    }
  }

  Widget _buildRdvContent(
    Map<String, dynamic> champs,
    num? montantTotal,
    StateSetter setModalState,
  ) {
    final rdvPayant = montantTotal != null && montantTotal > 0;

    if (!rdvPayant) {
      // RDV non payant : afficher les informations de contact
      return Container(
        padding: const EdgeInsets.all(AppDimensions.spacingM),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(AppDimensions.radiusM),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.info_outline, color: AppColors.veryfyBlue, size: 20),
                const SizedBox(width: AppDimensions.spacingS),
                Text(
                  'Rendez-vous gratuit',
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppColors.veryfyBlue,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.spacingM),
            Text(
              'Pour prendre rendez-vous, veuillez contacter directement l\'entreprise :',
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppDimensions.spacingM),
            if (_telephone != null) ...[
              Row(
                children: [
                  Icon(Icons.phone, size: 18, color: AppColors.textSecondary),
                  const SizedBox(width: AppDimensions.spacingS),
                  Expanded(
                    child: Text(_telephone!, style: AppTextStyles.bodyMedium),
                  ),
                ],
              ),
              const SizedBox(height: AppDimensions.spacingS),
            ],
            if (_email != null) ...[
              Row(
                children: [
                  Icon(Icons.email, size: 18, color: AppColors.textSecondary),
                  const SizedBox(width: AppDimensions.spacingS),
                  Expanded(
                    child: Text(_email!, style: AppTextStyles.bodyMedium),
                  ),
                ],
              ),
            ],
          ],
        ),
      );
    }

    // RDV payant : formulaire de sélection avec jours et créneaux fixes
    // Sécuriser le parsing pour éviter les blocages
    Map<String, dynamic>? location;
    try {
      location = _parseMapOrJson(champs['location']);
    } catch (e) {
      location = null;
    }

    final locationType = location?['type']?.toString() ?? 'bureau';

    // Initialiser le type de location si non défini
    _selectedLocationType ??= locationType;

    // Récupérer les jours d'ouverture (tous les jours, même fermés)
    List<Map<String, dynamic>> joursOuverture = [];
    try {
      final jours = champs['jours_ouverture'];
      if (jours is List) {
        joursOuverture = jours
            .whereType<dynamic>()
            .map<Map<String, dynamic>>((item) {
              if (item is Map<String, dynamic>) {
                return item;
              }
              if (item is Map) {
                return Map<String, dynamic>.from(item.cast<dynamic, dynamic>());
              }
              return <String, dynamic>{};
            })
            .where((item) => item['jour'] != null)
            .toList();
      }
    } catch (e) {
      // Ignore parse errors
    }

    if (joursOuverture.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(AppDimensions.spacingM),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(AppDimensions.radiusM),
          border: Border.all(color: AppColors.border),
        ),
        child: Text(
          'Aucun créneau disponible',
          style: AppTextStyles.bodyMedium.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(AppDimensions.spacingM),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Sélectionnez votre rendez-vous',
            style: AppTextStyles.bodyMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: AppDimensions.spacingL),

          // Sélection du jour
          _buildJourSelector(joursOuverture, setModalState),
          const SizedBox(height: AppDimensions.spacingM),

          // Sélection du type de location
          _buildLocationTypeSelector(location),

          // Champs d'adresse si à domicile
          if (locationType == 'domicile' ||
              _selectedLocationType == 'domicile') ...[
            const SizedBox(height: AppDimensions.spacingM),
            _buildRdvAddressFields(setModalState),
          ],
        ],
      ),
    );
  }

  Widget _buildJourSelector(
    List<Map<String, dynamic>> joursOuverture,
    StateSetter setModalState,
  ) {
    // Mapper les noms de jours en français
    final joursMap = {
      'lundi': 'Lundi',
      'mardi': 'Mardi',
      'mercredi': 'Mercredi',
      'jeudi': 'Jeudi',
      'vendredi': 'Vendredi',
      'samedi': 'Samedi',
      'dimanche': 'Dimanche',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Sélectionnez un jour',
          style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: AppDimensions.spacingM),
        ...joursOuverture.map((jourData) {
          final jour = jourData['jour']?.toString() ?? '';
          final jourLabel = joursMap[jour.toLowerCase()] ?? jour;
          final ouvert = jourData['ouvert'] as bool? ?? false;
          final horaires = jourData['horaires'] as List? ?? [];

          // Formater les horaires
          String horairesText = '';
          if (horaires.isNotEmpty) {
            final horairesList = horaires
                .whereType<dynamic>()
                .map((h) {
                  if (h is Map<String, dynamic>) {
                    return h;
                  }
                  if (h is Map) {
                    return Map<String, dynamic>.from(
                      h.cast<dynamic, dynamic>(),
                    );
                  }
                  return <String, dynamic>{};
                })
                .where((h) => h['debut'] != null && h['fin'] != null)
                .map((h) => '${h['debut']} - ${h['fin']}')
                .toList();
            horairesText = horairesList.join(', ');
          }

          // Comparaison stricte pour la sélection
          final isSelected =
              _selectedRdvJour != null &&
              _selectedRdvJour!.toLowerCase() == jour.toLowerCase();

          return GestureDetector(
            key: ValueKey('jour_$jour'),
            behavior: HitTestBehavior.opaque,
            onTap: ouvert
                ? () {
                    // IMPORTANT: Utiliser setModalState pour mettre à jour la modal
                    setModalState(() {
                      // Mettre à jour l'état DANS le callback de setModalState
                      _selectedRdvJour = jour;

                      // Sélectionner automatiquement le premier créneau du jour
                      if (horaires.isNotEmpty) {
                        final premierCreneau = horaires.first;
                        if (premierCreneau is Map<String, dynamic>) {
                          _selectedRdvCreneau = premierCreneau;
                        } else if (premierCreneau is Map) {
                          _selectedRdvCreneau = Map<String, dynamic>.from(
                            premierCreneau.cast<dynamic, dynamic>(),
                          );
                        } else {
                          _selectedRdvCreneau = null;
                        }
                      } else {
                        _selectedRdvCreneau = null;
                      }
                    });
                  }
                : null,
            child: Material(
              color: Colors.transparent,
              child: Container(
                margin: const EdgeInsets.only(bottom: AppDimensions.spacingS),
                padding: const EdgeInsets.all(AppDimensions.spacingM),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.veryfyBlue.withValues(alpha: 0.15)
                      : Colors.white,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                  border: Border.all(
                    color: isSelected
                        ? AppColors.veryfyBlue
                        : (ouvert
                              ? AppColors.border
                              : AppColors.textSecondary.withValues(alpha: 0.3)),
                    width: isSelected ? 2.5 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    // Indicateur de sélection - plus visible
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected
                              ? AppColors.veryfyBlue
                              : AppColors.border,
                          width: isSelected ? 2.5 : 2,
                        ),
                        color: isSelected
                            ? AppColors.veryfyBlue
                            : Colors.transparent,
                      ),
                      child: isSelected
                          ? const Icon(
                              Icons.check,
                              size: 16,
                              color: Colors.white,
                            )
                          : null,
                    ),
                    const SizedBox(width: AppDimensions.spacingM),
                    // Informations du jour
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                jourLabel,
                                style: AppTextStyles.bodyMedium.copyWith(
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.w600,
                                  color: isSelected
                                      ? AppColors.veryfyBlue
                                      : (ouvert
                                            ? AppColors.textPrimary
                                            : AppColors.textSecondary),
                                  fontSize: isSelected ? 15 : 14,
                                ),
                              ),
                              const SizedBox(width: AppDimensions.spacingS),
                              // Statut ouvert/fermé
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: ouvert
                                      ? AppColors.success.withValues(alpha: 0.1)
                                      : AppColors.error.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(
                                    AppDimensions.radiusS,
                                  ),
                                ),
                                child: Text(
                                  ouvert ? 'Ouvert' : 'Fermé',
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: ouvert
                                        ? AppColors.success
                                        : AppColors.error,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (horairesText.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(
                                  Icons.access_time,
                                  size: 14,
                                  color: AppColors.textSecondary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  horairesText,
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (ouvert)
                      Icon(
                        Icons.arrow_forward_ios,
                        size: 16,
                        color: AppColors.textSecondary,
                      ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildLocationTypeSelector(Map<String, dynamic>? location) {
    final locationType = location?['type']?.toString() ?? 'bureau';

    // Déterminer le type de lieu à afficher
    String lieuText;
    if (locationType == 'les_deux') {
      lieuText = 'Bureau ou Domicile';
    } else if (locationType == 'domicile') {
      lieuText = 'À domicile';
    } else {
      lieuText = 'Au bureau';
    }

    // Initialiser le type sélectionné si pas encore défini
    if (_selectedLocationType == null) {
      if (locationType == 'les_deux') {
        _selectedLocationType =
            'bureau'; // Par défaut bureau si les deux sont possibles
      } else {
        _selectedLocationType = locationType;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Lieu du rendez-vous',
          style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: AppDimensions.spacingM),
        // Afficher le lieu comme un badge informatif
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.veryfyBlue.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppDimensions.radiusS),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    locationType == 'domicile' ? Icons.home : Icons.business,
                    size: 16,
                    color: AppColors.veryfyBlue,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    lieuText,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.veryfyBlue,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            // Afficher les options de sélection si les deux sont possibles
            if (locationType == 'les_deux') ...[
              const SizedBox(width: AppDimensions.spacingM),
              Expanded(
                child: Wrap(
                  spacing: AppDimensions.spacingS,
                  children: [
                    InkWell(
                      onTap: () {
                        setState(() {
                          _selectedLocationType = 'bureau';
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: _selectedLocationType == 'bureau'
                              ? AppColors.veryfyBlue
                              : Colors.white,
                          borderRadius: BorderRadius.circular(
                            AppDimensions.radiusS,
                          ),
                          border: Border.all(
                            color: _selectedLocationType == 'bureau'
                                ? AppColors.veryfyBlue
                                : AppColors.border,
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.business,
                              size: 14,
                              color: _selectedLocationType == 'bureau'
                                  ? Colors.white
                                  : AppColors.textSecondary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Bureau',
                              style: AppTextStyles.bodySmall.copyWith(
                                color: _selectedLocationType == 'bureau'
                                    ? Colors.white
                                    : AppColors.textPrimary,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: () {
                        setState(() {
                          _selectedLocationType = 'domicile';
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: _selectedLocationType == 'domicile'
                              ? AppColors.veryfyBlue
                              : Colors.white,
                          borderRadius: BorderRadius.circular(
                            AppDimensions.radiusS,
                          ),
                          border: Border.all(
                            color: _selectedLocationType == 'domicile'
                                ? AppColors.veryfyBlue
                                : AppColors.border,
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.home,
                              size: 14,
                              color: _selectedLocationType == 'domicile'
                                  ? Colors.white
                                  : AppColors.textSecondary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Domicile',
                              style: AppTextStyles.bodySmall.copyWith(
                                color: _selectedLocationType == 'domicile'
                                    ? Colors.white
                                    : AppColors.textPrimary,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildRdvAddressFields(StateSetter setModalState) {
    // Initialiser le pays par défaut si vide
    if (_rdvPaysController.text.isEmpty) {
      _rdvPaysController.text = 'Gabon';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Adresse de rendez-vous',
          style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: AppDimensions.spacingM),
        TextFormField(
          controller: _rdvRueController,
          decoration: InputDecoration(
            labelText: 'Rue / Adresse *',
            hintText: 'Ex: 123 Avenue de la République',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppDimensions.radiusM),
            ),
            filled: true,
            fillColor: Colors.white,
          ),
          onChanged: (_) => setModalState(() {}),
        ),
        const SizedBox(height: AppDimensions.spacingM),
        TextFormField(
          controller: _rdvVilleController,
          decoration: InputDecoration(
            labelText: 'Ville *',
            hintText: 'Ex: Libreville',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppDimensions.radiusM),
            ),
            filled: true,
            fillColor: Colors.white,
          ),
          onChanged: (_) => setModalState(() {}),
        ),
        const SizedBox(height: AppDimensions.spacingM),
        TextFormField(
          controller: _rdvCommuneController,
          decoration: InputDecoration(
            labelText: 'Commune (optionnel)',
            hintText: 'Ex: Akanda',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppDimensions.radiusM),
            ),
            filled: true,
            fillColor: Colors.white,
          ),
          onChanged: (_) => setModalState(() {}),
        ),
        const SizedBox(height: AppDimensions.spacingM),
        TextFormField(
          controller: _rdvPaysController,
          decoration: InputDecoration(
            labelText: 'Pays',
            hintText: 'Ex: Gabon',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppDimensions.radiusM),
            ),
            filled: true,
            fillColor: Colors.white,
          ),
          onChanged: (_) => setModalState(() {}),
        ),
      ],
    );
  }

  void _showContactInfo() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Contacter $_enterpriseName',
          style: AppTextStyles.titleMedium.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_telephone != null) ...[
              ListTile(
                leading: const Icon(Icons.phone, color: AppColors.veryfyBlue),
                title: const Text('Téléphone'),
                subtitle: Text(_telephone!),
                onTap: () {
                  // TODO: Lancer l'appel téléphonique
                  Navigator.pop(context);
                },
              ),
            ],
            if (_email != null) ...[
              ListTile(
                leading: const Icon(Icons.email, color: AppColors.veryfyBlue),
                title: const Text('Email'),
                subtitle: Text(_email!),
                onTap: () {
                  // TODO: Ouvrir l'application email
                  Navigator.pop(context);
                },
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  /// Calcule la prochaine date correspondant au jour de la semaine donné
  DateTime _calculateNextDateForDay(String jour) {
    final joursMap = {
      'lundi': 1,
      'mardi': 2,
      'mercredi': 3,
      'jeudi': 4,
      'vendredi': 5,
      'samedi': 6,
      'dimanche': 7,
    };

    final jourNum = joursMap[jour.toLowerCase()] ?? 1;
    final now = DateTime.now();
    final currentDayOfWeek = now.weekday; // 1 = lundi, 7 = dimanche

    int daysToAdd = (jourNum - currentDayOfWeek) % 7;
    if (daysToAdd == 0) {
      // Si c'est aujourd'hui, prendre la semaine prochaine
      daysToAdd = 7;
    }

    final resultDate = now.add(Duration(days: daysToAdd));
    return resultDate;
  }

  Map<String, dynamic>? _parseMapOrJson(dynamic value) {
    if (value == null) {
      return null;
    }
    if (value is Map<String, dynamic>) {
      return value;
    }
    if (value is Map) {
      return Map<String, dynamic>.from(value.cast<dynamic, dynamic>());
    }
    if (value is String && value.isNotEmpty) {
      try {
        final decoded = jsonDecode(value);
        if (decoded is Map<String, dynamic>) {
          return decoded;
        }
        if (decoded is Map) {
          return Map<String, dynamic>.from(decoded.cast<dynamic, dynamic>());
        }
      } catch (_) {
        // Ignore JSON parse errors
      }
    }
    return null;
  }

  Future<void> _handlePaymentConfirmation(
    String typeService,
    Map<String, dynamic> champsPersonnalises,
    num? montantTotal,
    Map<String, dynamic> service, {
    Map<String, dynamic>? adresseLivraison,
    Map<String, dynamic>? adresseIntervention,
    String? prestationJour,
    Map<String, dynamic>? prestationCreneau,
  }) async {
    if (montantTotal == null && typeService != 'prise_rdv') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Impossible de déterminer le montant du paiement'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    // Pour prise_rdv gratuit, montantTotal peut être 0 ou null
    if (typeService == 'prise_rdv' && montantTotal == null) {
      montantTotal = 0;
    }

    // Récupérer les informations du client connecté
    final user = await SessionManager.getUser();
    final clientId = user?['id'] as int?;

    // Préparer l'adresse du client pour la livraison/intervention
    Map<String, dynamic>? clientAddress;

    // Pour vente_produit, utiliser l'adresse fournie par le composant
    if (typeService == 'vente_produit' &&
        adresseLivraison != null &&
        adresseLivraison.isNotEmpty) {
      clientAddress = adresseLivraison;
    } else if (typeService == 'prestation_service' &&
        adresseIntervention != null &&
        adresseIntervention.isNotEmpty) {
      // Pour prestation_service, utiliser l'adresse d'intervention fournie par le composant
      clientAddress = adresseIntervention;
    } else if (typeService == 'prise_rdv' &&
        _selectedLocationType == 'domicile' &&
        _rdvRueController.text.trim().isNotEmpty &&
        _rdvVilleController.text.trim().isNotEmpty) {
      // Pour prise_rdv à domicile, utiliser l'adresse saisie dans le formulaire
      clientAddress = {
        'rue': _rdvRueController.text.trim(),
        'ville': _rdvVilleController.text.trim(),
        'commune': _rdvCommuneController.text.trim(),
        'pays': _rdvPaysController.text.trim().isNotEmpty
            ? _rdvPaysController.text.trim()
            : 'Gabon',
      };
    } else {
      // Pour les autres types, utiliser l'adresse du profil utilisateur
      if (user != null) {
        final adresse = user['adresse']?.toString();
        final ville = user['ville']?.toString();
        if (adresse != null &&
            ville != null &&
            adresse.isNotEmpty &&
            ville.isNotEmpty) {
          clientAddress = {
            'adresse': adresse,
            'ville': ville,
            'commune': user['commune']?.toString() ?? '',
            'pays': user['pays']?.toString() ?? 'Bénin',
          };
        }
      }
    }
    
    // Vérification spéciale pour prestation_service
    if (typeService == 'prestation_service') {
      if (clientAddress == null || clientAddress.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('L\'adresse d\'intervention est requise'),
            backgroundColor: AppColors.error,
          ),
        );
        return;
      }
      // Vérifier que rue et ville sont présentes
      final rue = clientAddress['rue']?.toString() ?? '';
      final ville = clientAddress['ville']?.toString() ?? '';
      if (rue.isEmpty || ville.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('La rue et la ville sont obligatoires pour l\'adresse d\'intervention'),
            backgroundColor: AppColors.error,
          ),
        );
        return;
      }
    }

    final serviceId = service['id'] as int?;

    if (serviceId == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Informations de service invalides'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (clientId == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vous devez être connecté pour effectuer un paiement'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    // Préparer les informations du payeur
    String? payerName;
    String? phone;
    String? raisonSociale;
    if (user != null) {
      final nom = user['nom']?.toString();
      final prenom = user['prenom']?.toString();
      if (nom != null && prenom != null) {
        payerName = '$prenom $nom';
        raisonSociale = '$prenom $nom'; // Raison sociale = nom complet
      } else if (nom != null) {
        payerName = nom;
        raisonSociale = nom;
      } else if (prenom != null) {
        raisonSociale = prenom;
      }
      phone = user['telephone']?.toString();
    }

    // Fermer la modal d'abord
    if (!mounted) return;
    Navigator.pop(context);

    // Attendre un peu pour que la modal se ferme complètement
    await Future.delayed(const Duration(milliseconds: 200));

    // Vérifier que le widget est toujours monté après la fermeture de la modal
    if (!mounted) return;

    // Afficher un indicateur de chargement avec le context du State parent
    BuildContext? dialogContext;
    if (mounted) {
      showDialog(
        context: this.context,
        barrierDismissible: false,
        builder: (context) {
          dialogContext = context;
          return const Center(child: CircularProgressIndicator());
        },
      );
    }

    try {
      // S'assurer que le montant est valide
      final montantFinal = montantTotal ?? 0.0;
      if (montantFinal <= 0 && typeService != 'prise_rdv') {
        if (!mounted) return;
        // Fermer le dialog de chargement
        if (dialogContext != null && Navigator.canPop(dialogContext!)) {
          Navigator.pop(dialogContext!);
        } else if (Navigator.canPop(this.context)) {
          Navigator.pop(this.context);
        }
        if (!mounted) return;
        ScaffoldMessenger.of(this.context).showSnackBar(
          const SnackBar(
            content: Text('Le montant doit être supérieur à 0'),
            backgroundColor: AppColors.error,
          ),
        );
        return;
      }

      // Récupérer l'entreprise_id du service
      final entrepriseId = service['entreprise_id'] is int
          ? service['entreprise_id'] as int?
          : (service['entreprise'] is Map<String, dynamic>
                ? (service['entreprise']['id'] as int?)
                : null);

      // Préparer les données de rendez-vous si applicable
      Map<String, dynamic>? rdvData;
      if (typeService == 'prise_rdv' &&
          _selectedRdvJour != null &&
          _selectedRdvCreneau != null &&
          _selectedLocationType != null) {
        // Calculer la prochaine date correspondant au jour sélectionné
        final dateRdv = _calculateNextDateForDay(_selectedRdvJour!);

        rdvData = {
          'date':
              dateRdv, // DateTime object - IMPORTANT: doit correspondre au jour sélectionné
          'jour': _selectedRdvJour!,
          'heure_debut': _selectedRdvCreneau!['debut']?.toString() ?? '',
          'heure_fin': _selectedRdvCreneau!['fin']?.toString() ?? '',
          'location_type': _selectedLocationType!,
        };
      }

      // Préparer les données d'intervention pour prestation_service
      Map<String, dynamic>? interventionData;
      if (typeService == 'prestation_service' && prestationJour != null && prestationCreneau != null) {
        // Calculer la prochaine date correspondant au jour sélectionné
        final datePrestationCalcul = _calculateNextDateForDay(prestationJour);
        
        interventionData = {
          'date_prestation': datePrestationCalcul,
          'jour': prestationJour,
          'heure_debut': prestationCreneau['debut']?.toString() ?? '',
          'heure_fin': prestationCreneau['fin']?.toString() ?? '',
        };
      }

      // Initier le paiement
      final paymentData = await _paymentService.initiatePayment(
        montant: montantFinal,
        serviceId: serviceId,
        typeService: typeService,
        champsPersonnalises: champsPersonnalises,
        entrepriseId: entrepriseId,
        clientId: clientId,
        description: service['nom']?.toString(),
        payerName: payerName,
        phone: phone,
        raisonSociale: raisonSociale, // Requis par Bamboo Pay
        clientAddress: clientAddress,
        rdvData: rdvData,
        interventionData: interventionData,
      );

      // Fermer l'indicateur de chargement
      if (!mounted) return;
      if (dialogContext != null && Navigator.canPop(dialogContext!)) {
        Navigator.pop(dialogContext!);
      } else if (Navigator.canPop(this.context)) {
        Navigator.pop(this.context);
      }

      final redirectUrl = paymentData['redirect_url'] as String?;
      final referenceTransaction =
          paymentData['reference_transaction'] as String?;

      if (redirectUrl == null || redirectUrl.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Erreur: URL de redirection non disponible'),
            backgroundColor: AppColors.error,
          ),
        );
        return;
      }

      // Ouvrir la WebView de paiement
      if (!mounted) return;
      await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (context) => PaymentWebViewPage(
            paymentUrl: redirectUrl,
            referenceTransaction: referenceTransaction,
          ),
        ),
      );

      // TODO: Rafraîchir les données si nécessaire
    } catch (e) {
      // Fermer l'indicateur de chargement
      if (!mounted) return;
      if (dialogContext != null && Navigator.canPop(dialogContext!)) {
        Navigator.pop(dialogContext!);
      } else if (Navigator.canPop(this.context)) {
        Navigator.pop(this.context);
      }

      // Afficher l'erreur
      if (!mounted) return;
      ScaffoldMessenger.of(this.context).showSnackBar(
        SnackBar(
          content: Text(
            'Erreur lors de l\'initiation du paiement: ${e.toString()}',
          ),
          backgroundColor: AppColors.error,
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  // Méthodes utilitaires pour les sections
  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: AppTextStyles.titleMedium.copyWith(
        fontWeight: FontWeight.bold,
        color: AppColors.veryfyBlue,
      ),
    );
  }

  Widget _buildStatCard(
    String value,
    String label,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(AppDimensions.spacingM),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 32),
          const SizedBox(height: AppDimensions.spacingS),
          Text(
            value,
            style: AppTextStyles.titleLarge.copyWith(
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildTeamMember(
    String prenom,
    String nom,
    String poste,
    List<dynamic> specialites,
  ) {
    final fullName = '$prenom $nom';
    final initials =
        '${prenom.isNotEmpty ? prenom[0] : ''}${nom.isNotEmpty ? nom[0] : ''}';

    return Row(
      children: [
        CircleAvatar(
          radius: 30,
          backgroundColor: AppColors.veryfyBlue.withValues(alpha: 0.1),
          child: Text(
            initials.toUpperCase(),
            style: AppTextStyles.titleMedium.copyWith(
              color: AppColors.veryfyBlue,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(width: AppDimensions.spacingM),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                fullName,
                style: AppTextStyles.bodyMedium.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                poste,
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              if (specialites.isNotEmpty) ...[
                const SizedBox(height: 4),
                Wrap(
                  spacing: 4,
                  children: specialites
                      .take(3)
                      .map(
                        (spec) => Chip(
                          label: Text(
                            spec.toString(),
                            style: const TextStyle(fontSize: 10),
                          ),
                          padding: EdgeInsets.zero,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          visualDensity: VisualDensity.compact,
                        ),
                      )
                      .toList(),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildServiceCard(
    Map<String, dynamic> service,
    String title,
    String description,
    String price,
    IconData icon,
    Color color,
  ) {
    // Récupérer les documents du service
    final documents = service['documents'] as List<dynamic>?;

    // Filtrer les documents pour ne garder que les images
    final imageDocuments = documents != null
        ? documents
              .whereType<dynamic>()
              .map<Map<String, dynamic>?>((item) {
                if (item is Map<String, dynamic>) {
                  return item;
                }
                if (item is Map) {
                  return Map<String, dynamic>.from(
                    item.cast<dynamic, dynamic>(),
                  );
                }
                return null;
              })
              .whereType<Map<String, dynamic>>()
              .where((doc) {
                final isImage = _isImageDocument(doc);
                return isImage;
              })
              .toList()
        : <Map<String, dynamic>>[];

    // Construire les URLs des images
    final imageUrls = imageDocuments
        .map((doc) {
          final chemin = doc['chemin_fichier']?.toString();
          final url = _buildImageUrl(chemin);
          return url;
        })
        .where((url) => url.isNotEmpty)
        .toList();

    final typeService = service['type_service']?.toString() ?? '';
    final buttonText = _getReservationConfirmButtonText(typeService);

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusL),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Carousel d'images du service
          ClipRRect(
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(AppDimensions.radiusL),
              topRight: Radius.circular(AppDimensions.radiusL),
            ),
            child: _ServiceImageCarousel(
              imageUrls: imageUrls,
              icon: icon,
              color: color,
            ),
          ),
          // Contenu de la card
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Titre et type
                Text(
                  title,
                  style: AppTextStyles.bodyLarge.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppColors.veryfyBlueDeep,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  _getServiceTypeLabel(typeService),
                  style: AppTextStyles.bodySmall.copyWith(
                    color: color,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                // Description
                Text(
                  description.isNotEmpty
                      ? description
                      : 'Aucune description disponible',
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                // Infos spécifiques (stock, durée, etc.)
                if (_buildServiceSpecificInfo(
                  service,
                  compact: true,
                ).isNotEmpty) ...[
                  const SizedBox(height: 12),
                  ..._buildServiceSpecificInfo(service, compact: true),
                ],
                const SizedBox(height: 16),
                // Prix
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Prix',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      price,
                      style: AppTextStyles.titleMedium.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.veryfyBlue,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Bouton - Pleine largeur
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => _showReservationModal(service),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.veryfyBlue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 14,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppDimensions.radiusM,
                        ),
                      ),
                    ),
                    child: Text(buttonText),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Parse les champs personnalisés qui peuvent être un Map ou une String JSON
  Map<String, dynamic> _parseChampsPersonnalises(Map<String, dynamic> service) {
    final champs = service['champs_personnalises'];
    if (champs == null) return {};
    if (champs is Map<String, dynamic>) return champs;
    if (champs is String && champs.isNotEmpty) {
      try {
        final decoded = jsonDecode(champs);
        if (decoded is Map<String, dynamic>) return decoded;
      } catch (_) {
        // Ignore JSON parse errors
      }
    }
    return {};
  }

  String _formatServicePrice(Map<String, dynamic> service) {
    final typeService = service['type_service']?.toString() ?? '';
    final champs = _parseChampsPersonnalises(service);

    switch (typeService) {
      case 'vente_produit':
        final prixUnitaire = _parseToNum(champs['prix_unitaire']);
        final unite = champs['unite']?.toString();
        if (prixUnitaire != null) {
          return '${prixUnitaire.toStringAsFixed(0)} FCFA${unite != null ? ' / $unite' : ''}';
        }
        break;
      case 'prise_rdv':
        final rdvPayant = champs['rdv_payant'] as bool? ?? false;
        if (rdvPayant) {
          final prixRdv = _parseToNum(champs['prix_rdv']);
          if (prixRdv != null) {
            return '${prixRdv.toStringAsFixed(0)} FCFA';
          }
        }
        return 'Gratuit';
      case 'prestation_service':
        final prix = _parseToNum(champs['prix']);
        final unitePrix = champs['unite_prix']?.toString();
        if (prix != null) {
          String uniteText = '';
          if (unitePrix != null) {
            switch (unitePrix) {
              case 'forfait':
                uniteText = '';
                break;
              case 'par_heure':
                uniteText = ' / heure';
                break;
              case 'par_m2':
                uniteText = ' / m²';
                break;
              case 'par_unite':
                uniteText = ' / unité';
                break;
            }
          }
          return '${prix.toStringAsFixed(0)} FCFA$uniteText';
        }
        break;
    }

    // Fallback pour les anciens services ou types inconnus
    final prixMin = _parseToNum(service['prix_minimum']);
    final prixMax = _parseToNum(service['prix_maximum']);
    final unite = service['unite_prix'] as String?;

    if (prixMin != null && prixMax != null) {
      if (prixMin == prixMax) {
        return '${prixMin.toStringAsFixed(0)} FCFA${unite != null ? ' / $unite' : ''}';
      } else {
        return '${prixMin.toStringAsFixed(0)} - ${prixMax.toStringAsFixed(0)} FCFA${unite != null ? ' / $unite' : ''}';
      }
    } else if (prixMin != null) {
      return 'À partir de ${prixMin.toStringAsFixed(0)} FCFA${unite != null ? ' / $unite' : ''}';
    }
    return 'Prix sur demande';
  }

  num? _parseToNum(dynamic value) {
    if (value == null) return null;
    if (value is num) return value;
    if (value is String) {
      return num.tryParse(value);
    }
    return null;
  }

  /// Construit les widgets d'infos spécifiques selon le type de service
  List<Widget> _buildServiceSpecificInfo(
    Map<String, dynamic> service, {
    bool compact = false,
  }) {
    final typeService = service['type_service']?.toString() ?? '';
    final champs = _parseChampsPersonnalises(service);
    final iconSize = compact ? 16.0 : 16.0;
    final spacing = compact ? AppDimensions.spacingS : 4.0;
    final textStyle = compact
        ? AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary)
        : AppTextStyles.bodySmall.copyWith(
            color: AppColors.textSecondary,
            fontSize: 11,
          );

    switch (typeService) {
      case 'vente_produit':
        final stock = _parseToNum(
          champs['quantite_disponible'] ?? champs['stock_actuel'],
        );
        if (stock != null) {
          return [
            SizedBox(height: spacing),
            Row(
              children: [
                Icon(
                  Icons.inventory_2_outlined,
                  size: iconSize,
                  color: AppColors.textSecondary,
                ),
                SizedBox(width: compact ? 6 : 4),
                Text(
                  compact
                      ? 'Stock: ${stock.toStringAsFixed(0)}'
                      : 'Stock: ${stock.toStringAsFixed(0)}',
                  style: textStyle,
                ),
              ],
            ),
          ];
        }
        break;
      case 'prise_rdv':
        final duree = _parseToNum(champs['duree_rdv_minutes']);
        if (duree != null) {
          return [
            SizedBox(height: spacing),
            Row(
              children: [
                Icon(
                  Icons.access_time_outlined,
                  size: iconSize,
                  color: AppColors.textSecondary,
                ),
                SizedBox(width: compact ? 6 : 4),
                Text(
                  compact
                      ? 'Durée: ${duree.toStringAsFixed(0)} min'
                      : 'Durée: ${duree.toStringAsFixed(0)} minutes',
                  style: textStyle,
                ),
              ],
            ),
          ];
        }
        break;
      case 'prestation_service':
        final unitePrix = champs['unite_prix']?.toString();
        if (unitePrix != null && unitePrix != 'forfait') {
          return [
            SizedBox(height: spacing),
            Row(
              children: [
                Icon(
                  Icons.info_outline,
                  size: iconSize,
                  color: AppColors.textSecondary,
                ),
                SizedBox(width: compact ? 6 : 4),
                Text('Unité: $unitePrix', style: textStyle),
              ],
            ),
          ];
        }
        break;
    }
    return [];
  }

  IconData _getServiceIcon(String? typeService) {
    switch (typeService?.toLowerCase()) {
      case 'vente_produit':
        return Icons.shopping_cart;
      case 'prise_rdv':
        return Icons.calendar_today;
      case 'prestation_service':
        return Icons.build;
      default:
        return Icons.work;
    }
  }

  Color _getServiceColor(String? typeService) {
    switch (typeService?.toLowerCase()) {
      case 'vente_produit':
        return Colors.blue;
      case 'prise_rdv':
        return AppColors.success;
      case 'prestation_service':
        return Colors.orange;
      default:
        return AppColors.veryfyBlue;
    }
  }

  String _getServiceTypeLabel(String? typeService) {
    switch (typeService?.toLowerCase()) {
      case 'vente_produit':
        return 'Vente de produit';
      case 'prise_rdv':
        return 'Prise de rendez-vous';
      case 'prestation_service':
        return 'Prestation de service';
      default:
        return 'Service';
    }
  }

  /// Construit l'URL complète d'une image depuis le chemin relatif
  String _buildImageUrl(String? cheminFichier) {
    if (cheminFichier == null || cheminFichier.isEmpty) {
      return '';
    }
    if (cheminFichier.startsWith('http')) {
      return cheminFichier;
    }
    return '${AppConfig.baseUrlImage}$cheminFichier';
  }

  /// Vérifie si un document est une image selon son extension
  bool _isImageDocument(Map<String, dynamic> document) {
    final extension = (document['extension'] ?? '').toString().toLowerCase();
    return ['jpg', 'jpeg', 'png', 'gif', 'webp', 'bmp'].contains(extension);
  }
}

class _TabBarDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;

  _TabBarDelegate({required this.child});

  @override
  double get minExtent => 49.0;

  @override
  double get maxExtent => 49.0;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return child;
  }

  @override
  bool shouldRebuild(_TabBarDelegate oldDelegate) {
    return false;
  }
}

/// Widget pour afficher un carousel d'images dans les cartes de service
class _ServiceImageCarousel extends StatefulWidget {
  final List<String> imageUrls;
  final IconData icon;
  final Color color;

  const _ServiceImageCarousel({
    required this.imageUrls,
    required this.icon,
    required this.color,
  });

  @override
  State<_ServiceImageCarousel> createState() => _ServiceImageCarouselState();
}

class _ServiceImageCarouselState extends State<_ServiceImageCarousel> {
  late PageController _pageController;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final imageUrls = widget.imageUrls;
    final hasImages = imageUrls.isNotEmpty;
    final imageCount = hasImages ? imageUrls.length : 1;

    return SizedBox(
      height: 280,
      width: double.infinity,
      child: Stack(
        children: [
          // PageView pour les images
          PageView.builder(
            controller: _pageController,
            onPageChanged: (index) {
              setState(() {
                _currentPage = index;
              });
            },
            itemCount: imageCount,
            itemBuilder: (context, index) {
              if (hasImages && index < imageUrls.length) {
                return Image.network(
                  imageUrls[index],
                  fit: BoxFit.cover,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Container(
                      color: AppColors.border,
                      child: Center(
                        child: CircularProgressIndicator(
                          value: loadingProgress.expectedTotalBytes != null
                              ? loadingProgress.cumulativeBytesLoaded /
                                    loadingProgress.expectedTotalBytes!
                              : null,
                        ),
                      ),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      color: AppColors.border,
                      child: Icon(widget.icon, size: 64, color: widget.color),
                    );
                  },
                );
              } else {
                // Aucune image disponible
                return Container(
                  color: AppColors.border,
                  child: Icon(widget.icon, size: 64, color: widget.color),
                );
              }
            },
          ),
          // Indicateurs de pagination (seulement si plusieurs images)
          if (hasImages && imageUrls.length > 1)
            Positioned(
              bottom: 8,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  imageUrls.length,
                  (index) => Container(
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: index == _currentPage
                          ? Colors.white
                          : Colors.white.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
