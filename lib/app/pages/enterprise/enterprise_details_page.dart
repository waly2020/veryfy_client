import 'package:flutter/material.dart';

import '../../services/enterprise_service.dart';
import '../../styles/colors.dart';
import '../../styles/text_styles.dart';
import '../../styles/dimensions.dart';

class EnterpriseDetailsPage extends StatefulWidget {
  final Map<String, dynamic> enterpriseData;

  const EnterpriseDetailsPage({
    super.key,
    required this.enterpriseData,
  });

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

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      setState(() {});
    });
    _fullEnterpriseData = Map<String, dynamic>.from(widget.enterpriseData);
    _normalizeAllFields();
    _fetchEnterpriseDetail();
  }

  Future<void> _fetchEnterpriseDetail() async {
    final rawId = _fullEnterpriseData['id'];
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

    _fetchEnterpriseStats(enterpriseId);
    _fetchEnterpriseEmployees(enterpriseId);
    _fetchEnterpriseServices(enterpriseId);

    try {
      final response = await _enterpriseService.fetchEnterpriseDetail(enterpriseId);
      if (!mounted) return;
      setState(() {
        _fullEnterpriseData = {
          ..._fullEnterpriseData,
          ...response,
        };
        _normalizeAllFields();
        _isLoadingDetail = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoadingDetail = false;
      });
    }
  }

  Future<void> _fetchEnterpriseStats(int enterpriseId) async {
    try {
      final response = await _enterpriseService.fetchEnterpriseDashboard(enterpriseId);
      if (!mounted) return;
      setState(() {
        _dashboardData = response;
        _isLoadingStats = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _dashboardData = null;
        _isLoadingStats = false;
      });
    }
  }

  Future<void> _fetchEnterpriseEmployees(int enterpriseId) async {
    try {
      final employees = await _enterpriseService.fetchEnterpriseEmployees(enterpriseId);
      if (!mounted) return;
      setState(() {
        _enterpriseEmployees = employees;
        _isLoadingEmployers = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _enterpriseEmployees = const [];
        _isLoadingEmployers = false;
      });
    }
  }

  Future<void> _fetchEnterpriseServices(int enterpriseId) async {
    try {
      final services = await _enterpriseService.fetchEnterpriseServices(enterpriseId);
      if (!mounted) return;
      setState(() {
        _enterpriseServices = services;
        _isLoadingServices = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _enterpriseServices = const [];
        _isLoadingServices = false;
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
            if (item is Map<String, dynamic>) return Map<String, dynamic>.from(item);
            if (item is Map) return Map<String, dynamic>.from(item.cast<dynamic, dynamic>());
            return <String, dynamic>{};
          })
          .where((item) => item.isNotEmpty)
          .toList();
      _fullEnterpriseData[key] = normalized.isNotEmpty ? normalized : fallback();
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
        'chemin_fichier': 'https://placehold.co/400x300/4A90E2/FFFFFF.png?text=Équipe+1',
        'description': 'Photo de l\'équipe',
      },
      {
        'id': 2,
        'type_document': 'photo',
        'chemin_fichier': 'https://placehold.co/400x300/27AE60/FFFFFF.png?text=Travaux',
        'description': 'Photos de nos travaux',
      },
      {
        'id': 3,
        'type_document': 'photo',
        'chemin_fichier': 'https://placehold.co/400x300/E74C3C/FFFFFF.png?text=Avant',
        'description': 'Avant intervention',
      },
      {
        'id': 4,
        'type_document': 'photo',
        'chemin_fichier': 'https://placehold.co/400x300/9B59B6/FFFFFF.png?text=Après',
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
        'created_at': DateTime.now().subtract(const Duration(days: 2)).toIso8601String(),
      },
      {
        'id': 2,
        'note': 4,
        'client': {'nom': 'Martin', 'prenom': 'Jean'},
        'created_at': DateTime.now().subtract(const Duration(days: 7)).toIso8601String(),
      },
      {
        'id': 3,
        'note': 5,
        'client': {'nom': 'Leroy', 'prenom': 'Sophie'},
        'created_at': DateTime.now().subtract(const Duration(days: 14)).toIso8601String(),
      },
      {
        'id': 4,
        'note': 4,
        'client': {'nom': 'Dupont', 'prenom': 'Pierre'},
        'created_at': DateTime.now().subtract(const Duration(days: 30)).toIso8601String(),
      },
    ];
  }

  // Getter pour les propriétés calculées
  String get _enterpriseName => _fullEnterpriseData['nom'] as String? ?? 'Entreprise';
  bool get _isVerified => _fullEnterpriseData['verifie'] as bool? ?? false;
  String? get _logoUrl => _fullEnterpriseData['logo'] as String?;
  String? get _description => _fullEnterpriseData['description'] as String?;
  String? get _telephone => _fullEnterpriseData['telephone'] as String?;
  String? get _email => _fullEnterpriseData['email'] as String?;
  String? get _secteurActivite => _fullEnterpriseData['secteur_activite'] as String?;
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

  int get _statTotalTasks => (_statsOverview['total_taches'] as num?)?.toInt() ?? 0;
  int get _statTasksTerminees => (_statsOverview['taches_terminees'] as num?)?.toInt() ?? 0;
  int get _statTotalEmployees => (_statsOverview['total_employes'] as num?)?.toInt() ?? 0;
  int get _statTotalServices => (_statsOverview['total_services'] as num?)?.toInt() ?? 0;

  double get _rating {
    final notes = _fullEnterpriseData['notes'] as List<dynamic>? ?? [];
    if (notes.isEmpty) return 0.0;
    final sum = notes.map((n) => (n as Map)['note'] as int? ?? 0).fold(0, (a, b) => a + b);
    return sum / notes.length;
  }
  
  int get _reviewCount => (_fullEnterpriseData['notes'] as List<dynamic>? ?? []).length;
  
  List<Map<String, dynamic>> get _services {
    if (!_isLoadingServices && _enterpriseServices.isNotEmpty) {
      return _enterpriseServices;
    }
    final value = _fullEnterpriseData['services'];
    if (value is List) {
      return value
          .whereType<dynamic>()
          .map<Map<String, dynamic>>((item) =>
              item is Map<String, dynamic> ? item : Map<String, dynamic>.from((item as Map).cast()))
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
          .map<Map<String, dynamic>>((item) =>
              item is Map<String, dynamic> ? item : Map<String, dynamic>.from((item as Map).cast()))
          .toList();
    }
    return const [];
  }
  
  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: NestedScrollView(
        headerSliverBuilder: (BuildContext context, bool innerBoxIsScrolled) {
          return <Widget>[
            _buildSliverAppBar(),
            SliverPersistentHeader(
              pinned: true,
              delegate: _TabBarDelegate(
                child: Container(
                  color: Colors.white,
                  child: _buildTabBar(),
                ),
              ),
            ),
          ];
        },
        body: _buildTabBarView(),
      ),
    );
  }

  Widget _buildSliverAppBar() {
    return SliverAppBar(
      expandedHeight: 300.0,
      floating: false,
      pinned: true,
      backgroundColor: AppColors.primary,
      leading: Container(
        margin: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.9),
          shape: BoxShape.circle,
        ),
        child: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: AppColors.textPrimary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      actions: [
        Container(
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.9),
            shape: BoxShape.circle,
          ),
          child: IconButton(
            icon: const Icon(Icons.more_vert, color: AppColors.textPrimary, size: 20),
            onPressed: () {
              // TODO: Implémenter le menu
            },
          ),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        title: const SizedBox.shrink(),
        background: Stack(
          fit: StackFit.expand,
          children: [
            // Image de fond
            Image.network(
              _logoUrl ?? widget.enterpriseData['image'] as String? ?? 'https://placehold.co/400x300/FF5722/FFFFFF.png?text=${Uri.encodeComponent(_enterpriseName)}',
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
                    Colors.black.withOpacity(0.3),
                    Colors.black.withOpacity(0.1),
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
                          '${_rating.toStringAsFixed(1)} (${_reviewCount} avis)',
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
      margin: const EdgeInsets.symmetric(horizontal: AppDimensions.screenPadding),
      child: Column(
        children: [
          TabBar(
            controller: _tabController,
            indicatorColor: AppColors.primary,
            labelColor: AppColors.primary,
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
          Container(
            height: 1,
            color: AppColors.border,
          ),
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
    return Padding(
      padding: const EdgeInsets.all(AppDimensions.screenPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section À propos
          _buildSectionTitle('À propos'),
          const SizedBox(height: AppDimensions.spacingM),
          
          Container(
            padding: const EdgeInsets.all(AppDimensions.spacingM),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppDimensions.radiusM),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Text(
              _description ?? 'Aucune description disponible.',
              style: AppTextStyles.bodyMedium,
            ),
          ),
          
          if (_secteurActivite != null) ...[
            const SizedBox(height: AppDimensions.spacingM),
            Container(
              padding: const EdgeInsets.all(AppDimensions.spacingM),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Icon(Icons.work, color: AppColors.primary, size: 20),
                  const SizedBox(width: AppDimensions.spacingS),
                  Text(
                    'Secteur: $_secteurActivite',
                    style: AppTextStyles.bodyMedium.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
          
          if (_zonesGeographiques.isNotEmpty) ...[
            const SizedBox(height: AppDimensions.spacingM),
            Container(
              padding: const EdgeInsets.all(AppDimensions.spacingM),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.location_on, color: AppColors.primary, size: 20),
                      const SizedBox(width: AppDimensions.spacingS),
                      Text(
                        'Zones d\'intervention',
                        style: AppTextStyles.bodyMedium.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.spacingS),
                  Wrap(
                    spacing: AppDimensions.spacingS,
                    children: _zonesGeographiques.map((zone) => Chip(
                      label: Text(zone),
                      backgroundColor: AppColors.primary.withOpacity(0.1),
                      labelStyle: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.primary,
                      ),
                    )).toList(),
                  ),
                ],
              ),
            ),
          ],
          
          const SizedBox(height: AppDimensions.spacingXL),
          
          // Section Statistiques
          _buildSectionTitle('Nos Statistiques'),
          const SizedBox(height: AppDimensions.spacingM),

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
          
          // Section Équipe
          _buildSectionTitle('Notre Équipe'),
          const SizedBox(height: AppDimensions.spacingM),
          
          Container(
            padding: const EdgeInsets.all(AppDimensions.spacingM),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppDimensions.radiusM),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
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
                            if (i > 0) const SizedBox(height: AppDimensions.spacingM),
                            _buildTeamMember(
                              _employers[i]['prenom']?.toString() ?? '',
                              _employers[i]['nom']?.toString() ?? '',
                              _employers[i]['poste']?.toString() ?? 'Employé',
                              (_employers[i]['specialites'] as List?)?.map((e) => e.toString()).toList() ?? [],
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

    return Stack(
      children: [
        SingleChildScrollView(
          padding: EdgeInsets.only(
            left: AppDimensions.screenPadding,
            right: AppDimensions.screenPadding,
            top: AppDimensions.screenPadding,
            bottom: 100 + MediaQuery.of(context).padding.bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionTitle('Nos Services'),
              const SizedBox(height: AppDimensions.spacingM),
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
                ...services.map((service) => Padding(
                      padding: const EdgeInsets.only(bottom: AppDimensions.spacingM),
                      child: _buildServiceCard(
                        service,
                        service['nom']?.toString() ?? 'Service',
                        service['description']?.toString() ?? '',
                        _formatServicePrice(service),
                        _getServiceIcon(service['categorie']?.toString()),
                        _getServiceColor(service['categorie']?.toString()),
                      ),
                    )),
              const SizedBox(height: AppDimensions.spacingL),
            ],
          ),
        ),
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: _buildBookingButton(),
        ),
      ],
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
            color: Colors.black.withOpacity(0.1),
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
            child: const Icon(
              Icons.person,
              color: AppColors.textSecondary,
            ),
          ),
          
          const SizedBox(width: AppDimensions.spacingM),
          
          // Informations
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                  const Text(
                  'Service client',
                  style: AppTextStyles.bodyMedium,
                ),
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
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
            child: IconButton(
              onPressed: () {
                if (_telephone != null) {
                  // TODO: Lancer l'appel avec _telephone
                }
              },
              icon: const Icon(
                Icons.phone,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBookingButton() {
    return SafeArea(
      top: false,
      child: Container(
        width: double.infinity,
        margin: EdgeInsets.only(
          left: AppDimensions.screenPadding,
          right: AppDimensions.screenPadding,
          top: AppDimensions.spacingM,
          bottom: AppDimensions.screenPadding,
        ),
        child: ElevatedButton(
          onPressed: _selectedService != null ? () => _showReservationModal() : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: _selectedService != null ? AppColors.primary : AppColors.textSecondary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: AppDimensions.spacingM),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDimensions.radiusM),
            ),
            disabledBackgroundColor: AppColors.border,
            disabledForegroundColor: AppColors.textSecondary,
          ),
          child: Text(
            _selectedService != null ? 'Réserver maintenant' : 'Sélectionnez un service',
            style: AppTextStyles.bodyLarge,
          ),
        ),
      ),
    );
  }
  
  void _showReservationModal() {
    if (_selectedService == null) return;
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _buildReservationModal(),
    );
  }
  
  Widget _buildReservationModal() {
    final service = _selectedService!;
    final prixMin = _parseToNum(service['prix_minimum']);
    final prixMax = _parseToNum(service['prix_maximum']);
    final unite = service['unite_prix'] as String?;
    final nomService = service['nom']?.toString() ?? 'Service';
    final description = service['description']?.toString() ?? '';
    
    String prixText;
    if (prixMin != null && prixMax != null) {
      if (prixMin == prixMax) {
        prixText = '${prixMin.toStringAsFixed(0)} FCFA${unite != null ? ' / $unite' : ''}';
      } else {
        prixText = '${prixMin.toStringAsFixed(0)} - ${prixMax.toStringAsFixed(0)} FCFA${unite != null ? ' / $unite' : ''}';
      }
    } else if (prixMin != null) {
      prixText = 'À partir de ${prixMin.toStringAsFixed(0)} FCFA${unite != null ? ' / $unite' : ''}';
    } else {
      prixText = 'Prix sur demande';
    }
    
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      padding: EdgeInsets.only(
        left: AppDimensions.screenPadding,
        right: AppDimensions.screenPadding,
        top: AppDimensions.screenPadding,
        bottom: MediaQuery.of(context).padding.bottom + AppDimensions.screenPadding,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Barre de glissement
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: AppDimensions.spacingM),
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          // Titre
          Text(
            'Récapitulatif de réservation',
            style: AppTextStyles.titleLarge.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: AppDimensions.spacingL),
          // Informations de l'entreprise
          Container(
            padding: const EdgeInsets.all(AppDimensions.spacingM),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(AppDimensions.radiusM),
            ),
            child: Row(
              children: [
                Icon(Icons.business, color: AppColors.primary, size: 24),
                const SizedBox(width: AppDimensions.spacingM),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _enterpriseName,
                        style: AppTextStyles.bodyMedium.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (_telephone != null || _email != null)
                        Text(
                          _telephone ?? _email ?? '',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppDimensions.spacingM),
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
                      _getServiceIcon(service['categorie']?.toString()),
                      color: _getServiceColor(service['categorie']?.toString()),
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Prix par unité',
                      style: AppTextStyles.bodyMedium.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      prixText,
                      style: AppTextStyles.bodyMedium.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppDimensions.spacingL),
          // Boutons d'action
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: AppDimensions.spacingM),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppDimensions.radiusM),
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
                    Navigator.pop(context);
                    // TODO: Traiter la réservation
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: AppDimensions.spacingM),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                    ),
                  ),
                  child: const Text(
                    'Confirmer la réservation',
                    style: AppTextStyles.bodyMedium,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Méthodes utilitaires pour les sections
  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: AppTextStyles.titleMedium.copyWith(
        fontWeight: FontWeight.bold,
        color: AppColors.primary,
      ),
    );
  }

  Widget _buildStatCard(String value, String label, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(AppDimensions.spacingM),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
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

  Widget _buildTeamMember(String prenom, String nom, String poste, List<dynamic> specialites) {
    final fullName = '$prenom $nom';
    final initials = '${prenom.isNotEmpty ? prenom[0] : ''}${nom.isNotEmpty ? nom[0] : ''}';
    
    return Row(
      children: [
        CircleAvatar(
          radius: 30,
          backgroundColor: AppColors.primary.withOpacity(0.1),
          child: Text(
            initials.toUpperCase(),
            style: AppTextStyles.titleMedium.copyWith(
              color: AppColors.primary,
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
                  children: specialites.take(3).map((spec) => Chip(
                    label: Text(
                      spec.toString(),
                      style: const TextStyle(fontSize: 10),
                    ),
                    padding: EdgeInsets.zero,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                  )).toList(),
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
    final isSelected = _selectedService != null &&
        _selectedService!['id'] == service['id'];
    
    return InkWell(
      onTap: () {
        setState(() {
          _selectedService = isSelected ? null : service;
        });
      },
      borderRadius: BorderRadius.circular(AppDimensions.radiusM),
      child: Container(
        padding: const EdgeInsets.all(AppDimensions.spacingM),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary.withOpacity(0.1) : Colors.white,
          borderRadius: BorderRadius.circular(AppDimensions.radiusM),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(AppDimensions.radiusS),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: AppDimensions.spacingM),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: AppTextStyles.bodyMedium.copyWith(
                            fontWeight: FontWeight.w600,
                            color: isSelected ? AppColors.primary : AppColors.textPrimary,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (isSelected)
                        Icon(
                          Icons.check_circle,
                          color: AppColors.primary,
                          size: 20,
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    price,
                    style: AppTextStyles.bodySmall.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                      fontSize: 12,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  String _formatServicePrice(Map<String, dynamic> service) {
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
  
  IconData _getServiceIcon(String? categorie) {
    switch (categorie?.toLowerCase()) {
      case 'nettoyage':
        return Icons.cleaning_services;
      case 'plomberie':
        return Icons.plumbing;
      case 'électricité':
      case 'electricite':
        return Icons.electrical_services;
      case 'jardinage':
        return Icons.local_florist;
      case 'peinture':
        return Icons.format_paint;
      case 'construction':
        return Icons.build;
      case 'déménagement':
      case 'demenagement':
        return Icons.local_shipping;
      default:
        return Icons.work;
    }
  }
  
  Color _getServiceColor(String? categorie) {
    switch (categorie?.toLowerCase()) {
      case 'nettoyage':
        return Colors.blue;
      case 'plomberie':
        return Colors.green;
      case 'électricité':
      case 'electricite':
        return Colors.orange;
      case 'jardinage':
        return Colors.green.shade700;
      case 'peinture':
        return Colors.purple;
      case 'construction':
        return Colors.brown;
      case 'déménagement':
      case 'demenagement':
        return Colors.indigo;
      default:
        return AppColors.primary;
    }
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
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return child;
  }

  @override
  bool shouldRebuild(_TabBarDelegate oldDelegate) {
    return false;
  }
}
