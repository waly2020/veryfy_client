import 'dart:convert';

import 'package:flutter/material.dart';

import '../../config/app_config.dart';
import '../../services/api_client.dart';
import '../../services/enterprise_service.dart';
import '../../services/payment_service.dart';
import '../../services/session_manager.dart';
import '../payment/payment_webview_page.dart';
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
  final _paymentService = PaymentService();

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
            // Image de fond (logo de l'entreprise si disponible)
            Builder(
              builder: (context) {
                String? imageUrl;
                if (_logoUrl != null && _logoUrl!.isNotEmpty) {
                  // Construire l'URL complète du logo
                  imageUrl = _logoUrl!.startsWith('http') 
                      ? _logoUrl 
                      : '${AppConfig.baseUrlImage}${_logoUrl}';
                } else {
                  // Fallback sur l'image de l'enterpriseData ou placeholder
                  imageUrl = widget.enterpriseData['image'] as String? ?? 
                      'https://placehold.co/400x300/FF5722/FFFFFF.png?text=${Uri.encodeComponent(_enterpriseName)}';
                }
                
                return Image.network(
                  imageUrl!,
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
                        _getServiceIcon(service['type_service']?.toString()),
                        _getServiceColor(service['type_service']?.toString()),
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

  Widget _buildReservationModal() {
    final service = _selectedService!;
    final typeService = service['type_service']?.toString() ?? '';
    final champs = _parseChampsPersonnalises(service);
    final nomService = service['nom']?.toString() ?? 'Service';
    final description = service['description']?.toString() ?? '';
    
    // Calculer le montant total selon le type de service
    num? montantTotal;
    String prixLabel = 'Montant';
    String prixText = '';
    num? fraisLivraison; // Pour afficher les frais de livraison séparément
    
    switch (typeService) {
      case 'vente_produit':
        final prixUnitaire = _parseToNum(champs['prix_unitaire']);
        // Par défaut, on prend une quantité de 1
        final quantite = 1;
        if (prixUnitaire != null) {
          num total = prixUnitaire * quantite;
          // Ajouter frais de livraison si applicable
          final livraison = champs['livraison'] as Map<String, dynamic>?;
          if (livraison != null && livraison['disponible'] == true) {
            fraisLivraison = _parseToNum(livraison['frais_livraison']);
            if (fraisLivraison != null && fraisLivraison > 0) {
              total += fraisLivraison;
            }
          }
          montantTotal = total;
          prixText = '${prixUnitaire.toStringAsFixed(0)} FCFA';
          prixLabel = 'Prix unitaire';
        }
        break;
      case 'prise_rdv':
        final rdvPayant = champs['rdv_payant'] as bool? ?? false;
        if (rdvPayant) {
          final prixRdv = _parseToNum(champs['prix_rdv']);
          if (prixRdv != null) {
            montantTotal = prixRdv;
            prixText = '${prixRdv.toStringAsFixed(0)} FCFA';
            prixLabel = 'Prix du rendez-vous';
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
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ],
                // Afficher les frais de livraison pour vente_produit si applicable
                if (typeService == 'vente_produit' && fraisLivraison != null && fraisLivraison > 0) ...[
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
                          color: AppColors.primary,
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
                          color: AppColors.primary,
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
                  onPressed: () => _handlePaymentConfirmation(
                    typeService,
                    champs,
                    montantTotal,
                    service,
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: AppDimensions.spacingM),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                    ),
                  ),
                  child: Text(
                    _getReservationConfirmButtonText(typeService),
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

  List<Widget> _buildReservationServiceDetails(String typeService, Map<String, dynamic> champs) {
    switch (typeService) {
      case 'vente_produit':
        final stock = _parseToNum(champs['quantite_disponible'] ?? champs['stock_actuel']);
        final livraison = champs['livraison'] as Map<String, dynamic>?;
        return [
          if (stock != null) ...[
            Row(
              children: [
                Icon(Icons.inventory_2, size: 16, color: AppColors.textSecondary),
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
                Icon(Icons.local_shipping, size: 16, color: AppColors.textSecondary),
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
        final location = champs['location'] as Map<String, dynamic>?;
        return [
          if (duree != null) ...[
            Row(
              children: [
                Icon(Icons.access_time, size: 16, color: AppColors.textSecondary),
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
                Icon(Icons.location_on, size: 16, color: AppColors.textSecondary),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    location['type'] == 'domicile' 
                        ? 'À domicile'
                        : location['type'] == 'bureau'
                            ? 'Au bureau'
                            : 'Domicile ou bureau',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ];
      case 'prestation_service':
        final unitePrix = champs['unite_prix']?.toString();
        if (unitePrix != null && unitePrix != 'forfait') {
          return [
            Row(
              children: [
                Icon(Icons.info_outline, size: 16, color: AppColors.textSecondary),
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

  Future<void> _handlePaymentConfirmation(
    String typeService,
    Map<String, dynamic> champsPersonnalises,
    num? montantTotal,
    Map<String, dynamic> service,
  ) async {
    debugPrint('[EnterpriseDetailsPage] _handlePaymentConfirmation appelé');
    debugPrint('[EnterpriseDetailsPage] Type service: $typeService');
    debugPrint('[EnterpriseDetailsPage] Montant total: $montantTotal');
    debugPrint('[EnterpriseDetailsPage] Service: $service');
    
    if (montantTotal == null && typeService != 'prise_rdv') {
      debugPrint('[EnterpriseDetailsPage] Erreur: montantTotal est null');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Impossible de déterminer le montant du paiement'),
          backgroundColor: Colors.red,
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
    debugPrint('[EnterpriseDetailsPage] User récupéré: $user');
    final clientId = user?['id'] as int?;
    debugPrint('[EnterpriseDetailsPage] Client ID: $clientId');
    
    final serviceId = service['id'] as int?;
    debugPrint('[EnterpriseDetailsPage] Service ID: $serviceId');
    
    if (serviceId == null) {
      debugPrint('[EnterpriseDetailsPage] Erreur: serviceId est null');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Informations de service invalides'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    
    if (clientId == null) {
      debugPrint('[EnterpriseDetailsPage] Erreur: clientId est null');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vous devez être connecté pour effectuer un paiement'),
          backgroundColor: Colors.red,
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
    debugPrint('[EnterpriseDetailsPage] Payer name: $payerName');
    debugPrint('[EnterpriseDetailsPage] Phone: $phone');

    // Fermer la modal
    Navigator.pop(context);

    // Afficher un indicateur de chargement
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(),
      ),
    );

    try {
      debugPrint('[EnterpriseDetailsPage] Appel initiatePayment avec:');
      debugPrint('[EnterpriseDetailsPage] - montant: $montantTotal');
      debugPrint('[EnterpriseDetailsPage] - serviceId: $serviceId');
      debugPrint('[EnterpriseDetailsPage] - entrepriseId: null');
      debugPrint('[EnterpriseDetailsPage] - clientId: $clientId');
      debugPrint('[EnterpriseDetailsPage] - description: ${service['nom']?.toString()}');
      debugPrint('[EnterpriseDetailsPage] - payerName: $payerName');
      debugPrint('[EnterpriseDetailsPage] - phone: $phone');
      debugPrint('[EnterpriseDetailsPage] - raisonSociale: $raisonSociale');
      
      // S'assurer que le montant est valide
      final montantFinal = montantTotal ?? 0.0;
      if (montantFinal <= 0 && typeService != 'prise_rdv') {
        debugPrint('[EnterpriseDetailsPage] Erreur: montant final invalide: $montantFinal');
        if (!mounted) return;
        Navigator.pop(context); // Fermer le dialog de chargement
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Le montant doit être supérieur à 0'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
      
      debugPrint('[EnterpriseDetailsPage] Montant final à envoyer: $montantFinal');
      
      // Initier le paiement (entreprise_id est null car c'est le client qui paie)
      final paymentData = await _paymentService.initiatePayment(
        montant: montantFinal,
        serviceId: serviceId,
        entrepriseId: null, // Le client paie, donc pas d'entreprise_id
        clientId: clientId,
        description: service['nom']?.toString(),
        payerName: payerName,
        phone: phone,
        raisonSociale: raisonSociale, // Requis par Bamboo Pay
      );

      debugPrint('[EnterpriseDetailsPage] Payment data reçue: $paymentData');

      // Fermer l'indicateur de chargement
      if (!mounted) return;
      Navigator.pop(context);

      final redirectUrl = paymentData['redirect_url'] as String?;
      final referenceTransaction = paymentData['reference_transaction'] as String?;
      final paymentId = paymentData['paiement']?['id'] as int?;
      
      debugPrint('[EnterpriseDetailsPage] Redirect URL: $redirectUrl');
      debugPrint('[EnterpriseDetailsPage] Reference transaction: $referenceTransaction');
      debugPrint('[EnterpriseDetailsPage] Payment ID: $paymentId');

      if (redirectUrl == null || redirectUrl.isEmpty) {
        debugPrint('[EnterpriseDetailsPage] Erreur: redirectUrl est null ou vide');
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Erreur: URL de redirection non disponible'),
            backgroundColor: Colors.red,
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
      debugPrint('[EnterpriseDetailsPage] Exception lors de l\'initiation du paiement: $e');
      debugPrint('[EnterpriseDetailsPage] Type d\'exception: ${e.runtimeType}');
      
      if (e is ApiException) {
        debugPrint('[EnterpriseDetailsPage] ApiException - Message: ${e.message}');
        debugPrint('[EnterpriseDetailsPage] ApiException - Status code: ${e.statusCode}');
        debugPrint('[EnterpriseDetailsPage] ApiException - Body: ${e.body}');
      } else {
        debugPrint('[EnterpriseDetailsPage] Stack trace: ${StackTrace.current}');
      }
      
      // Fermer l'indicateur de chargement
      if (!mounted) return;
      Navigator.pop(context);

      // Afficher l'erreur
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors de l\'initiation du paiement: ${e.toString()}'),
          backgroundColor: Colors.red,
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Images du service si disponibles
            ..._buildServiceImages(service),
            Row(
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
                      // Afficher le type de service
                      Text(
                        _getServiceTypeLabel(service['type_service']?.toString()),
                        style: AppTextStyles.bodySmall.copyWith(
                          color: color,
                          fontWeight: FontWeight.w600,
                        ),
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
                      // Afficher les infos spécifiques selon le type
                      ..._buildServiceSpecificInfo(service),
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
          ],
        ),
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
  List<Widget> _buildServiceSpecificInfo(Map<String, dynamic> service) {
    final typeService = service['type_service']?.toString() ?? '';
    final champs = _parseChampsPersonnalises(service);
    
    switch (typeService) {
      case 'vente_produit':
        final stock = _parseToNum(champs['quantite_disponible'] ?? champs['stock_actuel']);
        if (stock != null) {
          return [
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.inventory_2, size: 14, color: AppColors.textSecondary),
                const SizedBox(width: 4),
                Text(
                  'Stock: ${stock.toStringAsFixed(0)}',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                  ),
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
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.access_time, size: 14, color: AppColors.textSecondary),
                const SizedBox(width: 4),
                Text(
                  'Durée: ${duree.toStringAsFixed(0)} min',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                  ),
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
            const SizedBox(height: 4),
            Text(
              'Unité: $unitePrix',
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondary,
                fontSize: 11,
              ),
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
        return Colors.green;
      case 'prestation_service':
        return Colors.orange;
      default:
        return AppColors.primary;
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

  /// Construit les widgets pour afficher les images du service
  List<Widget> _buildServiceImages(Map<String, dynamic> service) {
    final documents = service['documents'] as List<dynamic>?;
    if (documents == null || documents.isEmpty) {
      return [];
    }

    // Filtrer seulement les documents images
    final imageDocuments = documents
        .whereType<Map<String, dynamic>>()
        .where((doc) => _isImageDocument(doc))
        .toList();

    if (imageDocuments.isEmpty) {
      return [];
    }

    // Prendre seulement les 3 premières images
    final imagesToShow = imageDocuments.take(3).toList();

    return [
      const SizedBox(height: AppDimensions.spacingS),
      SizedBox(
        height: 120,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          itemCount: imagesToShow.length,
          itemBuilder: (context, index) {
            final doc = imagesToShow[index];
            final cheminFichier = doc['chemin_fichier']?.toString();
            if (cheminFichier == null || cheminFichier.isEmpty) {
              return const SizedBox.shrink();
            }

            final imageUrl = _buildImageUrl(cheminFichier);

            return Container(
              width: 120,
              height: 120,
              margin: EdgeInsets.only(
                right: index < imagesToShow.length - 1 ? AppDimensions.spacingS : 0,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppDimensions.radiusS),
                border: Border.all(color: AppColors.border),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppDimensions.radiusS),
                child: Image.network(
                  imageUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      color: AppColors.border,
                      child: const Icon(
                        Icons.broken_image,
                        color: AppColors.textSecondary,
                      ),
                    );
                  },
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
                          strokeWidth: 2,
                        ),
                      ),
                    );
                  },
                ),
              ),
            );
          },
        ),
      ),
      const SizedBox(height: AppDimensions.spacingM),
    ];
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
