import 'package:flutter/material.dart';

import '../../components/common/app_drawer.dart';
import '../../services/reclamation_service.dart';
import '../../services/session_manager.dart';
import '../../services/api_client.dart';
import '../../styles/colors.dart';
import '../../styles/dimensions.dart';
import '../../styles/text_styles.dart';

class ReclamationPage extends StatefulWidget {
  const ReclamationPage({super.key});

  @override
  State<ReclamationPage> createState() => _ReclamationPageState();
}

class _ReclamationPageState extends State<ReclamationPage> {
  final ReclamationService _reclamationService = ReclamationService();
  final ScrollController _scrollController = ScrollController();

  List<Map<String, dynamic>> _reclamations = [];
  bool _isLoading = true;
  bool _isRefreshing = false;
  bool _isLoadingMore = false;
  String? _errorMessage;
  int? _clientId;
  int _perPage = 10; // Par défaut 10 réclamations
  bool _hasMore = true; // Indique s'il y a plus de réclamations à charger

  @override
  void initState() {
    super.initState();
    _loadReclamations();
    // Écouter le scroll pour charger plus de réclamations
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    // Charger plus de réclamations quand on arrive près du bas
    if (_scrollController.position.pixels >= 
        _scrollController.position.maxScrollExtent - 200) {
      if (!_isLoadingMore && _hasMore && !_isLoading) {
        _loadMoreReclamations();
      }
    }
  }

  Future<void> _loadReclamations({bool isRefresh = false}) async {
    if (isRefresh) {
      setState(() {
        _isRefreshing = true;
        _errorMessage = null;
        _perPage = 10; // Réinitialiser à 10 lors du refresh
        _hasMore = true;
      });
    } else {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final user = await SessionManager.getUser();
      final clientId = user?['id'] as int?;

      if (clientId == null) {
        setState(() {
          _reclamations = [];
          _clientId = null;
          _isLoading = false;
          _isRefreshing = false;
          _errorMessage = "Utilisateur non authentifié";
        });
        return;
      }

      final reclamations = await _reclamationService.fetchClientReclamations(
        clientId: clientId, 
        page: 1, 
        perPage: _perPage,
      );

      if (!mounted) return;
      
      // Déterminer s'il y a plus de réclamations à charger
      final hasMoreReclamations = reclamations.length >= _perPage;
      
      setState(() {
        _reclamations = reclamations;
        _clientId = clientId;
        _hasMore = hasMoreReclamations;
        _isLoading = false;
        _isRefreshing = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
        _isRefreshing = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: AppColors.error,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Une erreur inattendue est survenue.';
        _isLoading = false;
        _isRefreshing = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Une erreur inattendue est survenue.'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _loadMoreReclamations() async {
    if (_isLoadingMore || !_hasMore) return;

    setState(() {
      _isLoadingMore = true;
    });

    try {
      final user = await SessionManager.getUser();
      final clientId = user?['id'] as int?;

      if (clientId == null) {
        setState(() {
          _isLoadingMore = false;
        });
        return;
      }

      // Augmenter per_page de 5 pour charger plus de réclamations
      final newPerPage = _perPage + 5;

      final reclamations = await _reclamationService.fetchClientReclamations(
        clientId: clientId,
        page: 1, // Toujours page 1, on augmente juste per_page
        perPage: newPerPage,
      );

      if (!mounted) return;
      
      // Déterminer s'il y a plus de réclamations à charger
      final hasMoreReclamations = reclamations.length >= newPerPage;
      
      setState(() {
        _reclamations = reclamations;
        _perPage = newPerPage;
        _hasMore = hasMoreReclamations;
        _isLoadingMore = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingMore = false;
      });
      debugPrint('[ReclamationPage] Erreur lors du chargement de plus de réclamations: $e');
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
                      onRefresh: () => _loadReclamations(isRefresh: true),
                      child: _buildList(),
                    ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          _showCreateReclamationSheet(context);
        },
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Nouvelle réclamation'),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(AppDimensions.screenPadding),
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
            'Réclamations',
            style: AppTextStyles.titleLarge.copyWith(fontWeight: FontWeight.bold),
          ),
          const Spacer(),
          IconButton(
            onPressed: _isRefreshing ? null : () => _loadReclamations(isRefresh: true),
            icon: _isRefreshing
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.veryfyBlue,
                    ),
                  )
                : const Icon(Icons.refresh, color: AppColors.textPrimary),
          ),
        ],
      ),
    );
  }

  Widget _buildList() {
    if (_reclamations.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: MediaQuery.of(context).size.height * 0.5,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.feedback_outlined, size: 80, color: AppColors.textSecondary),
                  const SizedBox(height: AppDimensions.spacingM),
                  Text(
                    _errorMessage ?? 'Aucune réclamation',
                    style: AppTextStyles.titleMedium.copyWith(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: AppDimensions.spacingS),
                  Text(
                    'Vous pouvez soumettre une réclamation à tout moment.',
                    style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
                    textAlign: TextAlign.center,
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
      padding: const EdgeInsets.all(AppDimensions.screenPadding),
      itemCount: _reclamations.length + (_isLoadingMore ? 1 : 0),
      itemBuilder: (context, index) {
        // Afficher l'indicateur de chargement en bas
        if (index == _reclamations.length) {
          return const Padding(
            padding: EdgeInsets.all(AppDimensions.spacingM),
            child: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }
        
        final reclamation = _reclamations[index];
        return _buildComplaintCard(reclamation);
      },
    );
  }

  Widget _buildComplaintCard(Map<String, dynamic> reclamation) {
    final status = (reclamation['statut'] ?? '').toString();
    final statusData = _getStatusData(status);
    final title = (reclamation['objet_reclamation'] ?? reclamation['title'] ?? 'Réclamation').toString();
    final description = (reclamation['description'] ?? '').toString();
    final category = (reclamation['type_reclamation'] ?? reclamation['category'] ?? 'Réclamation').toString();
    final createdAt = (reclamation['created_at'] ?? reclamation['date_creation'] ?? reclamation['createdAt'] ?? '').toString();
    final reference = (reclamation['reference'] ?? 'REC-${reclamation['id'] ?? ''}').toString();
    final priorite = (reclamation['priorite'] ?? '').toString();

    return Container(
      margin: const EdgeInsets.only(bottom: AppDimensions.spacingM),
      padding: const EdgeInsets.all(AppDimensions.spacingM),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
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
              Expanded(
                child: Text(
                  title,
                  style: AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
              if (statusData.label.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusData.color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppDimensions.radiusL),
                  ),
                  child: Text(
                    statusData.label,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: statusData.color,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppDimensions.spacingS),
          Text(
            description.isNotEmpty ? description : 'Aucune description fournie.',
            style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppDimensions.spacingS),
          Row(
            children: [
              Chip(
                label: Text(
                  priorite.isNotEmpty ? priorite.toUpperCase() : category,
                  style: AppTextStyles.bodySmall.copyWith(color: AppColors.veryfyBlue),
                ),
                backgroundColor: AppColors.veryfyBlue.withValues(alpha: 0.1),
                visualDensity: VisualDensity.compact,
              ),
              const Spacer(),
              Icon(Icons.calendar_today, size: 14, color: AppColors.textSecondary),
              const SizedBox(width: 4),
              Text(
                createdAt.isNotEmpty ? _formatDate(createdAt) : 'Date inconnue',
                style: AppTextStyles.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.spacingS),
          Row(
            children: [
              Icon(Icons.confirmation_number_outlined, size: 14, color: AppColors.textSecondary),
              const SizedBox(width: 4),
              Text(
                'Réf : $reference',
                style: AppTextStyles.bodySmall,
              ),
              const Spacer(),
              TextButton(
                onPressed: () {
                  // TODO: afficher le détail de la réclamation / historique
                },
                child: Text(
                  'Voir le détail',
                  style: AppTextStyles.link.copyWith(color: AppColors.veryfyBlue),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showCreateReclamationSheet(BuildContext context) async {
    if (_clientId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez vous connecter pour créer une réclamation.'),
        ),
      );
      return;
    }

    final sujetController = TextEditingController();
    final descriptionController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    const priorites = ['faible', 'moyenne', 'haute', 'critique'];
    String selectedPriorite = 'moyenne';

    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        bool isSubmitting = false;

        return StatefulBuilder(
          builder: (context, setModalState) {
            // Capturer le context du State parent dans le StatefulBuilder
            final stateParentContext = this.context;
            return Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.of(sheetContext).viewInsets.bottom),
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(AppDimensions.radiusL),
                    topRight: Radius.circular(AppDimensions.radiusL),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppDimensions.screenPadding),
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'Nouvelle réclamation',
                              style: AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const Spacer(),
                            IconButton(
                              onPressed: isSubmitting ? null : () => Navigator.of(sheetContext).pop(false),
                              icon: const Icon(Icons.close),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppDimensions.spacingM),
                        TextFormField(
                          controller: sujetController,
                          decoration: const InputDecoration(
                            labelText: 'Sujet de la réclamation',
                            hintText: 'Expliquez brièvement votre problème',
                          ),
                          maxLength: 80,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Veuillez saisir le sujet de la réclamation';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: AppDimensions.spacingM),
                        TextFormField(
                          controller: descriptionController,
                          decoration: const InputDecoration(
                            labelText: 'Description',
                            hintText: 'Décrivez votre problème en détail',
                          ),
                          maxLines: 4,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Veuillez décrire votre réclamation';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: AppDimensions.spacingM),
                        DropdownButtonFormField<String>(
                          initialValue: selectedPriorite,
                          decoration: const InputDecoration(
                            labelText: 'Priorité',
                          ),
                          items: priorites
                              .map(
                                (value) => DropdownMenuItem(
                                  value: value,
                                  child: Text(value[0].toUpperCase() + value.substring(1)),
                                ),
                              )
                              .toList(),
                          onChanged: isSubmitting
                              ? null
                              : (value) {
                                  if (value != null) {
                                    setModalState(() {
                                      selectedPriorite = value;
                                    });
                                  }
                                },
                        ),
                        const SizedBox(height: AppDimensions.spacingM),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: isSubmitting
                                ? null
                                : () async {
                                    if (!formKey.currentState!.validate()) {
                                      return;
                                    }

                                    setModalState(() {
                                      isSubmitting = true;
                                    });

                                    try {
                                      await _reclamationService.createClientReclamation(
                                        clientId: _clientId!,
                                        objet: sujetController.text.trim(),
                                        description: descriptionController.text.trim(),
                                        priorite: selectedPriorite,
                                      );

                                      Navigator.of(sheetContext).pop(true);
                                    } on ApiException catch (e) {
                                      setModalState(() {
                                        isSubmitting = false;
                                      });
                                      if (!mounted) return;
                                      ScaffoldMessenger.of(stateParentContext).showSnackBar(
                                        SnackBar(
                                          content: Text(e.message),
                                          backgroundColor: AppColors.error,
                                        ),
                                      );
                                    } catch (e) {
                                      setModalState(() {
                                        isSubmitting = false;
                                      });
                                      if (!mounted) return;
                                      ScaffoldMessenger.of(stateParentContext).showSnackBar(
                                        const SnackBar(
                                          content: Text('Impossible d\'envoyer la réclamation pour le moment.'),
                                          backgroundColor: AppColors.error,
                                        ),
                                      );
                                    }
                                  },
                            child: isSubmitting
                                ? const SizedBox(
                                    height: 18,
                                    width: 18,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                  )
                                : const Text('Envoyer la réclamation'),
                          ),
                        ),
                        const SizedBox(height: AppDimensions.spacingS),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    if (created == true && mounted) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Réclamation envoyée avec succès'),
        ),
      );
      _loadReclamations(isRefresh: true);
    }
  }

  _ComplaintStatusData _getStatusData(String status) {
    final normalized = status.toLowerCase();
    switch (normalized) {
      case 'nouvelle':
      case 'nouveau':
        return _ComplaintStatusData('Nouvelle', AppColors.veryfyBlue);
      case 'en_cours':
        return _ComplaintStatusData('En cours', Colors.orange);
      case 'resolue':
      case 'résolue':
        return _ComplaintStatusData('Résolue', AppColors.success);
      case 'rejetee':
      case 'rejetée':
        return _ComplaintStatusData('Rejetée', AppColors.error);
      default:
        return _ComplaintStatusData(status, AppColors.textSecondary);
    }
  }

  String _formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      return '${date.day}/${date.month}/${date.year}';
    } catch (_) {
      return dateString;
    }
  }
}

class _ComplaintStatusData {
  final String label;
  final Color color;

  const _ComplaintStatusData(this.label, this.color);
}


