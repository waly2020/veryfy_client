import 'package:flutter/material.dart';

import '../../components/common/app_drawer.dart';
import '../../services/enterprise_service.dart';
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
  final TextEditingController _searchController = TextEditingController();
  String _selectedFilter = 'Toutes';
  String? _selectedSector;

  final List<String> _filters = ['Toutes', 'Vérifiées', 'Non vérifiées'];

  final List<String> _sectors = [
    'Tous les secteurs',
    'Nettoyage',
    'Plomberie',
    'Électricité',
    'Jardinage',
    'Peinture',
    'Construction',
    'Déménagement',
  ];

  final _enterpriseService = EnterpriseService();
  List<Map<String, dynamic>> _enterprises = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchEnterprises();
  }

  Future<void> _fetchEnterprises() async {
    try {
      final result = await _enterpriseService.fetchEnterprises(page: 1, perPage: 20);
      final rawList = (result['data'] as List?) ?? [];
      final enterprises = rawList
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      if (!mounted) return;
      setState(() {
        _enterprises = enterprises;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _enterprises = [];
        _isLoading = false;
      });
    }
  }

  // Données filtrées
  List<Map<String, dynamic>> get _filteredEnterprises {
    var filtered = _enterprises.where((enterprise) => enterprise['actif'] != false).toList();

    if (_selectedFilter == 'Vérifiées') {
      filtered = filtered.where((e) => e['verifie'] == true).toList();
    } else if (_selectedFilter == 'Non vérifiées') {
      filtered = filtered.where((e) => e['verifie'] != true).toList();
    }

    if (_selectedSector != null && _selectedSector != 'Tous les secteurs') {
      filtered = filtered
          .where((e) => e['secteur_activite']?.toString().toLowerCase() ==
              _selectedSector!.toLowerCase())
          .toList();
    }

    if (_searchController.text.isNotEmpty) {
      final searchLower = _searchController.text.toLowerCase();
      filtered = filtered.where((e) {
        final nom = e['nom']?.toString().toLowerCase() ?? '';
        final secteur = e['secteur_activite']?.toString().toLowerCase() ?? '';
        final ville = e['ville']?.toString().toLowerCase() ?? '';
        final description = e['description']?.toString().toLowerCase() ?? '';
        return nom.contains(searchLower) ||
            secteur.contains(searchLower) ||
            ville.contains(searchLower) ||
            description.contains(searchLower);
      }).toList();
    }

    return filtered;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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
                  : _buildEnterprisesList(),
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
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Text(
                'Entreprises',
                style: AppTextStyles.titleLarge.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              Icon(
                Icons.filter_list,
                color: AppColors.textPrimary,
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.spacingS),
          Container(
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(AppDimensions.radiusM),
              border: Border.all(color: AppColors.border),
            ),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Rechercher une entreprise...',
                hintStyle: AppTextStyles.hint,
                prefixIcon: Icon(Icons.search, color: AppColors.textSecondary, size: 20),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.spacingS,
                  vertical: AppDimensions.spacingS,
                ),
              ),
              onChanged: (value) {
                setState(() {});
              },
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 28,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _filters.map((filter) {
                  final isSelected = _selectedFilter == filter;
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedFilter = filter;
                      });
                    },
                    child: Container(
                      margin: const EdgeInsets.only(right: 4),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppDimensions.spacingS,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected ? AppColors.veryfyBlue : Colors.white,
                        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                        border: Border.all(
                          color: isSelected ? AppColors.veryfyBlue : AppColors.border,
                        ),
                      ),
                      child: Text(
                        filter,
                        style: TextStyle(
                          fontSize: 8,
                          color: isSelected ? Colors.white : AppColors.textPrimary,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: 28,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _sectors.length,
              itemBuilder: (context, index) {
                final sector = _sectors[index];
                final isSelected = _selectedSector == sector ||
                    (_selectedSector == null && sector == 'Tous les secteurs');

                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedSector = sector == 'Tous les secteurs' ? null : sector;
                    });
                  },
                  child: Container(
                    margin: const EdgeInsets.only(right: 4),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.veryfyBlue : Colors.white,
                      borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                      border: Border.all(
                        color: isSelected ? AppColors.veryfyBlue : AppColors.border,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        sector,
                        style: TextStyle(
                          fontSize: 8,
                          color: isSelected ? Colors.white : AppColors.textPrimary,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEnterprisesList() {
    final filtered = _filteredEnterprises;

    if (filtered.isEmpty) {
      return Center(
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
              'Aucune entreprise trouvée',
              style: AppTextStyles.titleMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.screenPadding,
        vertical: AppDimensions.spacingS,
      ),
      itemCount: filtered.length,
      itemBuilder: (context, index) {
        final enterprise = filtered[index];
        return _buildEnterpriseCard(enterprise);
      },
    );
  }

  Widget _buildEnterpriseCard(Map<String, dynamic> enterprise) {
    final nom = enterprise['nom']?.toString() ?? 'Entreprise';
    final secteur = enterprise['secteur_activite']?.toString() ?? 'Secteur non renseigné';
    final ville = enterprise['ville']?.toString() ?? 'Ville non renseignée';
    final verifie = enterprise['verifie'] == true;
    final imageUrl = enterprise['image']?.toString();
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
              color: Colors.black.withOpacity(0.05),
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
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 3,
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

