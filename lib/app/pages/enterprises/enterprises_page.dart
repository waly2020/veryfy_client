import 'package:flutter/material.dart';

import '../../components/common/app_drawer.dart';
import '../../services/enterprise_service.dart';
import '../../config/app_config.dart';
import '../../styles/colors.dart';
import '../../styles/text_styles.dart';
import '../../styles/dimensions.dart';
import '../enterprise/enterprise_details_page.dart';

class EnterprisesPage extends StatefulWidget {
  const EnterprisesPage({super.key});

  @override
  State<EnterprisesPage> createState() => _EnterprisesPageState();
}

class _EnterprisesPageState extends State<EnterprisesPage> {
  final _enterpriseService = EnterpriseService();
  final ScrollController _scrollController = ScrollController();

  List<Map<String, dynamic>> _enterprises = [];
  bool _isLoading = true;
  bool _isRefreshing = false;
  bool _isLoadingMore = false;
  int _perPage = 10; // Par défaut 10 entreprises
  bool _hasMore = true; // Indique s'il y a plus d'entreprises à charger

  @override
  void initState() {
    super.initState();
    _fetchEnterprises();
    // Écouter le scroll pour charger plus d'entreprises
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    // Charger plus d'entreprises quand on arrive près du bas
    if (_scrollController.position.pixels >= 
        _scrollController.position.maxScrollExtent - 200) {
      if (!_isLoadingMore && _hasMore && !_isLoading) {
        _loadMoreEnterprises();
      }
    }
  }

  Future<void> _fetchEnterprises({bool isRefresh = false}) async {
    if (isRefresh) {
      setState(() {
        _isRefreshing = true;
        _perPage = 10; // Réinitialiser à 10 lors du refresh
        _hasMore = true;
      });
    } else {
      setState(() {
        _isLoading = true;
      });
    }

    try {
      final result = await _enterpriseService.fetchEnterprises(page: 1, perPage: _perPage);
      // La nouvelle structure est : {success: true, data: [...], pagination: {...}}
      final rawList = (result['data'] as List?) ?? [];
      final enterprises = rawList
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      
      if (!mounted) return;
      
      // Déterminer s'il y a plus d'entreprises à charger
      final hasMoreEnterprises = enterprises.length >= _perPage;
      
      setState(() {
        _enterprises = enterprises;
        _hasMore = hasMoreEnterprises;
        _isLoading = false;
        _isRefreshing = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _enterprises = [];
        _isLoading = false;
        _isRefreshing = false;
      });
    }
  }

  Future<void> _loadMoreEnterprises() async {
    if (_isLoadingMore || !_hasMore) return;

    setState(() {
      _isLoadingMore = true;
    });

    try {
      // Augmenter per_page de 5 pour charger plus d'entreprises
      final newPerPage = _perPage + 5;

      final result = await _enterpriseService.fetchEnterprises(page: 1, perPage: newPerPage);
      // La nouvelle structure est : {success: true, data: [...], pagination: {...}}
      final rawList = (result['data'] as List?) ?? [];
      final enterprises = rawList
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();

      if (!mounted) return;
      
      // Déterminer s'il y a plus d'entreprises à charger
      final hasMoreEnterprises = enterprises.length >= newPerPage;
      
      setState(() {
        _enterprises = enterprises;
        _perPage = newPerPage;
        _hasMore = hasMoreEnterprises;
        _isLoadingMore = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingMore = false;
      });
      debugPrint('[EnterprisesPage] Erreur lors du chargement de plus d\'entreprises: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      drawer: const AppDrawer(),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : RefreshIndicator(
                      onRefresh: () => _fetchEnterprises(isRefresh: true),
                      child: _buildEnterprisesList(),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.screenPadding,
        vertical: AppDimensions.spacingS,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Text(
            'Entreprises',
            style: AppTextStyles.titleLarge.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const Spacer(),
          IconButton(
            onPressed: _isRefreshing ? null : () => _fetchEnterprises(isRefresh: true),
            icon: _isRefreshing
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.veryfyBlue,
                    ),
                  )
                : Icon(
                    Icons.refresh,
                    color: AppColors.textPrimary,
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildEnterprisesList() {
    final filtered = _enterprises.where((enterprise) => enterprise['actif'] != false).toList();

    if (filtered.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: MediaQuery.of(context).size.height * 0.5,
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.domain_disabled,
                    size: 80,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(height: AppDimensions.spacingM),
                  Text(
                    'Aucune entreprise',
                    style: AppTextStyles.titleMedium.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return ListView.builder(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.screenPadding,
        vertical: AppDimensions.spacingS,
      ),
      itemCount: filtered.length + (_isLoadingMore ? 1 : 0),
      itemBuilder: (context, index) {
        // Afficher l'indicateur de chargement en bas
        if (index == filtered.length) {
          return const Padding(
            padding: EdgeInsets.all(AppDimensions.spacingM),
            child: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }
        
        final enterprise = filtered[index];
        return _buildEnterpriseCard(enterprise);
      },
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
    final secteur = enterprise['secteur_activite']?.toString() ?? 'Secteur non renseigné';
    final ville = enterprise['ville']?.toString() ?? 'Ville non renseignée';
    final verifie = enterprise['verifie'] == true;
    final logo = enterprise['logo'] as String?;
    final logoUrl = _buildLogoUrl(logo);
    final rating = enterprise['rating'] is num ? (enterprise['rating'] as num).toDouble() : null;
    final reviewCount =
        enterprise['reviewCount'] is num ? (enterprise['reviewCount'] as num).toInt() : null;

    return GestureDetector(
      onTap: () {
        final enterpriseData = Map<String, dynamic>.from(enterprise)
          ..putIfAbsent('description', () => 'Description non disponible');

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => EnterpriseDetailsPage(
              enterpriseData: enterpriseData,
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: AppDimensions.spacingS),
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
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 3,
                          ),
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
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 3,
                            ),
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
            Padding(
              padding: const EdgeInsets.all(AppDimensions.spacingS),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          nom,
                          style: AppTextStyles.titleMedium.copyWith(
                            fontWeight: FontWeight.bold,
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
                        Icons.work_outline,
                        size: 14,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        secteur,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(width: AppDimensions.spacingS),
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
                  Text(
                    enterprise['description']?.toString() ?? 'Service de qualité professionnelle',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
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
                  if (enterprise['zones_geographiques'] is List &&
                      (enterprise['zones_geographiques'] as List).isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: (enterprise['zones_geographiques'] as List)
                          .map((zone) => Chip(
                                label: Text(
                                  zone.toString(),
                                  style: AppTextStyles.bodySmall.copyWith(fontSize: 10),
                                ),
                                padding: EdgeInsets.zero,
                                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                backgroundColor: AppColors.background,
                                visualDensity: VisualDensity.compact,
                              ))
                          .toList(),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

