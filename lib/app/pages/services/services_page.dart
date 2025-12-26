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
  final TextEditingController _searchController = TextEditingController();
  String _selectedFilter = 'Toutes';

  final List<String> _filters = ['Toutes', 'En attente', 'En cours', 'Terminées', 'Annulées'];

  final TaskService _taskService = TaskService();

  List<Map<String, dynamic>> _tasks = [];
  bool _isLoading = true;
  bool _isRefreshing = false;
  String? _errorMessage;
  int? _currentClientId;

  List<Map<String, dynamic>> get _filteredTasks {
    var filtered = _tasks;

    if (_searchController.text.isNotEmpty) {
      final query = _searchController.text.toLowerCase();
      filtered = filtered.where((task) {
        final titre = (task['titre'] ?? '').toString().toLowerCase();
        final description = (task['description'] ?? '').toString().toLowerCase();
        final entrepriseName = ((task['entreprise']?['nom']) ?? '').toString().toLowerCase();
        final ville = (task['ville'] ?? '').toString().toLowerCase();
        return titre.contains(query) ||
            description.contains(query) ||
            entrepriseName.contains(query) ||
            ville.contains(query);
      }).toList();
    }

    if (_selectedFilter != 'Toutes') {
      final statusMap = {
        'En attente': 'en_attente',
        'En cours': 'en_cours',
        'Terminées': 'terminee',
        'Annulées': 'annulee',
      };
      final status = statusMap[_selectedFilter];
      if (status != null) {
        filtered = filtered.where((task) => task['statut'] == status).toList();
      }
    }

    return filtered;
  }

  @override
  void initState() {
    super.initState();
    _loadTasks();
  }

  Future<void> _loadTasks({bool isRefresh = false}) async {
    if (isRefresh) {
      setState(() {
        _isRefreshing = true;
        _errorMessage = null;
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

      final tasks = await _taskService.fetchClientTasks(clientId: _currentClientId!, page: 1, perPage: 50);

      if (!mounted) return;
      setState(() {
        _tasks = tasks;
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
                    color: AppColors.veryfyBlue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(AppDimensions.radiusS),
                  ),
                  child: Text(
                    'Client #$_currentClientId',
                    style: AppTextStyles.bodySmall.copyWith(color: AppColors.veryfyBlue, fontWeight: FontWeight.w600),
                  ),
                ),
              const SizedBox(width: AppDimensions.spacingS),
              Icon(
                Icons.filter_list,
                color: AppColors.textPrimary,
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
                hintText: 'Rechercher une prestation...',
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
    final filtered = _filteredTasks;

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
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.screenPadding,
        vertical: AppDimensions.spacingS,
      ),
      itemCount: filtered.length,
      itemBuilder: (context, index) {
        final task = filtered[index];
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
              color: Colors.black.withOpacity(0.05),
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
                      color: statusColor.withOpacity(0.1),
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
                      color: priorityColor.withOpacity(0.1),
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
