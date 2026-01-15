import 'package:flutter/material.dart';
import '../../components/common/app_drawer.dart';
import '../../services/task_service.dart';
import '../../services/session_manager.dart';
import '../../services/api_client.dart';
import '../../styles/colors.dart';
import '../../styles/text_styles.dart';
import '../../styles/dimensions.dart';
import '../task/task_details_page.dart';

class ServicesPage extends StatefulWidget {
  const ServicesPage({super.key});

  @override
  State<ServicesPage> createState() => _ServicesPageState();
}

class _ServicesPageState extends State<ServicesPage> {
  final TaskService _taskService = TaskService();
  final ScrollController _scrollController = ScrollController();

  List<Map<String, dynamic>> _tasks = [];
  bool _isLoading = true;
  bool _isRefreshing = false;
  bool _isLoadingMore = false;
  String? _errorMessage;
  int? _currentClientId;
  int _perPage = 10; // Par défaut 10 tâches
  bool _hasMore = true; // Indique s'il y a plus de tâches à charger

  @override
  void initState() {
    super.initState();
    _loadTasks();
    // Écouter le scroll pour charger plus de tâches
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    // Charger plus de tâches quand on arrive près du bas
    if (_scrollController.position.pixels >= 
        _scrollController.position.maxScrollExtent - 200) {
      if (!_isLoadingMore && _hasMore && !_isLoading) {
        _loadMoreTasks();
      }
    }
  }

  Future<void> _loadTasks({bool isRefresh = false}) async {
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
      _currentClientId = user?['id'] as int?;

      if (_currentClientId == null) {
        setState(() {
          _tasks = [];
          _isLoading = false;
          _isRefreshing = false;
          _errorMessage = "Utilisateur non authentifié";
        });
        return;
      }

      final tasks = await _taskService.fetchClientTasks(
        clientId: _currentClientId!, 
        page: 1, 
        perPage: _perPage,
      );

      if (!mounted) return;
      
      // Déterminer s'il y a plus de tâches à charger
      // Si on reçoit exactement _perPage tâches, on suppose qu'il y en a peut-être plus
      final hasMoreTasks = tasks.length >= _perPage;
      
      setState(() {
        _tasks = tasks;
        _hasMore = hasMoreTasks;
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

  Future<void> _loadMoreTasks() async {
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

      // Augmenter per_page de 5 pour charger plus de tâches
      final newPerPage = _perPage + 5;

      final tasks = await _taskService.fetchClientTasks(
        clientId: clientId,
        page: 1, // Toujours page 1, on augmente juste per_page
        perPage: newPerPage,
      );

      if (!mounted) return;
      
      // Déterminer s'il y a plus de tâches à charger
      final hasMoreTasks = tasks.length >= newPerPage;
      
      setState(() {
        _tasks = tasks;
        _perPage = newPerPage;
        _hasMore = hasMoreTasks;
        _isLoadingMore = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingMore = false;
      });
      debugPrint('[ServicesPage] Erreur lors du chargement de plus de tâches: $e');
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
                      onRefresh: () => _loadTasks(isRefresh: true),
                      child: _buildTasksList(),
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
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Text(
                'Mes Prestations',
                style: AppTextStyles.titleLarge.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              if (_currentClientId != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.spacingS,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.veryfyBlue.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppDimensions.radiusS),
                  ),
                  child: Text(
                    'Client #$_currentClientId',
                    style: AppTextStyles.bodySmall.copyWith(color: AppColors.veryfyBlue, fontWeight: FontWeight.w600),
                  ),
                ),
              const SizedBox(width: AppDimensions.spacingS),
              IconButton(
                onPressed: _isRefreshing ? null : () => _loadTasks(isRefresh: true),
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
          if (_errorMessage != null) ...[
            const SizedBox(height: AppDimensions.spacingS),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                _errorMessage!,
                style: AppTextStyles.bodySmall.copyWith(color: AppColors.error),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTasksList() {
    if (_tasks.isEmpty) {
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
                    Icons.work_outline,
                    size: 80,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(height: AppDimensions.spacingM),
                  Text(
                    _errorMessage ?? 'Aucune prestation',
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
      itemCount: _tasks.length + (_isLoadingMore ? 1 : 0),
      itemBuilder: (context, index) {
        // Afficher l'indicateur de chargement en bas
        if (index == _tasks.length) {
          return const Padding(
            padding: EdgeInsets.all(AppDimensions.spacingM),
            child: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }
        
        final task = _tasks[index];
        return _buildTaskCard(task);
      },
    );
  }

  Widget _buildTaskCard(Map<String, dynamic> task) {
    final statut = (task['statut'] ?? '').toString();
    final priorite = (task['priorite'] ?? '').toString();
    final entreprise = task['entreprise'] as Map<String, dynamic>?;
    final ville = (task['ville'] ?? '').toString();
    final dateDebut = (task['date_debut'] ?? task['created_at'] ?? '').toString();
    final employers = (task['employers'] as List?) ?? const [];
    final agents = (task['agents'] as List?) ?? const [];

    final statusColor = _getStatusColor(statut);
    final statusLabel = _getStatusLabel(statut);
    final priorityColor = _getPriorityColor(priorite);

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => TaskDetailsPage(
              taskId: task['id'] is int ? task['id'] as int : int.tryParse('${task['id']}') ?? 0,
              taskData: task,
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: AppDimensions.spacingS),
        padding: const EdgeInsets.all(AppDimensions.spacingS),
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
            Row(
              children: [
                Expanded(
                  child: Text(
                    (task['titre'] ?? 'Prestation').toString(),
                    style: AppTextStyles.titleMedium.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (statusLabel.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(AppDimensions.radiusS),
                    ),
                    child: Text(
                      statusLabel,
                      style: TextStyle(
                        fontSize: 10,
                        color: statusColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              (task['description'] ?? 'Aucune description').toString(),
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
                  Icons.business,
                  size: 12,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 3),
                Expanded(
                  child: Text(
                    (entreprise?['nom'] ?? 'Entreprise inconnue').toString(),
                    style: AppTextStyles.bodySmall.copyWith(
                      fontSize: 10,
                      color: AppColors.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: AppDimensions.spacingS),
                if (priorite.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: priorityColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(AppDimensions.radiusS),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.flag,
                          size: 10,
                          color: priorityColor,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          _getPriorityLabel(priorite),
                          style: TextStyle(
                            fontSize: 10,
                            color: priorityColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  Icons.location_on,
                  size: 12,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 3),
                Text(
                  ville.isNotEmpty ? ville : 'Ville non spécifiée',
                  style: AppTextStyles.bodySmall.copyWith(
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
                ),
                const Spacer(),
                Icon(
                  Icons.calendar_today,
                  size: 12,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 3),
                Text(
                  dateDebut.isNotEmpty ? _formatDate(dateDebut) : 'Date non définie',
                  style: AppTextStyles.bodySmall.copyWith(
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            if (employers.isNotEmpty || agents.isNotEmpty) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  if (employers.isNotEmpty) ...[
                    Icon(
                      Icons.person_outline,
                      size: 12,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      '${employers.length} employé${employers.length > 1 ? 's' : ''}',
                      style: AppTextStyles.bodySmall.copyWith(
                        fontSize: 10,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                  if (agents.isNotEmpty) ...[
                    if (employers.isNotEmpty) const SizedBox(width: AppDimensions.spacingS),
                    Icon(
                      Icons.verified_user,
                      size: 12,
                      color: AppColors.veryfyBlue,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      '${agents.length} agent${agents.length > 1 ? 's' : ''}',
                      style: AppTextStyles.bodySmall.copyWith(
                        fontSize: 10,
                        color: AppColors.veryfyBlue,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Color _getStatusColor(String statut) {
    switch (statut) {
      case 'en_attente':
        return Colors.orange;
      case 'en_cours':
        return Colors.blue;
      case 'terminee':
        return AppColors.success;
      case 'annulee':
        return AppColors.error;
      default:
        return AppColors.textSecondary;
    }
  }

  String _getStatusLabel(String statut) {
    switch (statut) {
      case 'en_attente':
        return 'En attente';
      case 'en_cours':
        return 'En cours';
      case 'terminee':
        return 'Terminée';
      case 'annulee':
        return 'Annulée';
      default:
        return statut;
    }
  }

  Color _getPriorityColor(String priorite) {
    switch (priorite) {
      case 'urgente':
        return AppColors.error;
      case 'haute':
        return Colors.orange;
      case 'normale':
        return Colors.blue;
      case 'basse':
        return Colors.grey;
      default:
        return AppColors.textSecondary;
    }
  }

  String _getPriorityLabel(String priorite) {
    switch (priorite) {
      case 'urgente':
        return 'Urgente';
      case 'haute':
        return 'Haute';
      case 'normale':
        return 'Normale';
      case 'basse':
        return 'Basse';
      default:
        return priorite;
    }
  }

  String _formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return dateString;
    }
  }
}
