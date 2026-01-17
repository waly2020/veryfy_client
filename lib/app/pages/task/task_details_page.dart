import 'package:flutter/material.dart';

import '../../services/task_service.dart';
import '../../services/api_client.dart';
import '../../services/session_manager.dart';
import '../../styles/colors.dart';
import '../../styles/text_styles.dart';
import '../../styles/dimensions.dart';
import '../../components/forms/create_request_dialog.dart';
import '../../config/app_config.dart';

class TaskDetailsPage extends StatefulWidget {
  final int taskId;
  final Map<String, dynamic> taskData;

  const TaskDetailsPage({
    super.key,
    required this.taskId,
    required this.taskData,
  });

  @override
  State<TaskDetailsPage> createState() => _TaskDetailsPageState();
}

class _TaskDetailsPageState extends State<TaskDetailsPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TaskService _taskService = TaskService();

  Map<String, dynamic> _task = {};
  List<Map<String, dynamic>> _checklists = [];
  List<Map<String, dynamic>> _commentaires = [];
  List<Map<String, dynamic>> _documents = [];

  bool _isLoading = true;
  bool _isRefreshing = false;
  String? _errorMessage;
  
  final TextEditingController _commentController = TextEditingController();
  bool _isSubmittingComment = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this, initialIndex: 0);
    _loadTask();
  }

  Future<void> _loadTask({bool isRefresh = false}) async {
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
      final taskResponse = await _taskService.fetchTaskDetail(widget.taskId);

      if (!mounted) return;
      setState(() {
        _task = {
          ...widget.taskData,
          ...taskResponse,
        };
        _checklists = List<Map<String, dynamic>>.from((_task['checklists'] ?? const []) as List);
        _commentaires = List<Map<String, dynamic>>.from((_task['commentaires'] ?? const []) as List);
        _documents = List<Map<String, dynamic>>.from((_task['documents'] ?? const []) as List);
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
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Impossible de récupérer la tâche.';
        _isLoading = false;
        _isRefreshing = false;
      });
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _commentController.dispose();
    super.dispose();
  }

  Color _getStatusColor(String? statut) {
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

  String _getStatusLabel(String? statut) {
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
        return statut ?? 'Statut inconnu';
    }
  }

  Color _getPriorityColor(String? priorite) {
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

  String _getPriorityLabel(String? priorite) {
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
        return priorite ?? 'Non définie';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_task.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          backgroundColor: AppColors.veryfyBlue,
          title: const Text('Détails de la tâche'),
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 80, color: AppColors.textSecondary),
              const SizedBox(height: AppDimensions.spacingM),
              Text(
                _errorMessage ?? 'Impossible de charger la tâche.',
                style: AppTextStyles.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    final statusColor = _getStatusColor((_task['statut'] ?? '').toString());
    
    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        onRefresh: () => _loadTask(isRefresh: true),
        child: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 200,
            pinned: true,
            backgroundColor: statusColor,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                  (_task['titre'] ?? 'Tâche').toString(),
                style: AppTextStyles.titleMedium.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                      colors: [statusColor, statusColor.withValues(alpha: 0.7)],
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.work,
                      size: 60,
                      color: Colors.white.withValues(alpha: 0.8),
                    ),
                    const SizedBox(height: AppDimensions.spacingS),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppDimensions.spacingM,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(AppDimensions.radiusL),
                      ),
                      child: Text(
                          _getStatusLabel((_task['statut'] ?? '').toString()),
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
              actions: [
                IconButton(
                  icon: _isRefreshing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.refresh, color: Colors.white),
                  onPressed: _isRefreshing ? null : () => _loadTask(isRefresh: true),
                ),
                IconButton(
                  icon: const Icon(Icons.person_add, color: Colors.white),
                  onPressed: () => _showRequestAgentDialog(context),
                  tooltip: 'Demander un agent',
                ),
              ],
            ),
          SliverToBoxAdapter(
            child: Column(
              children: [
                Container(
                  color: Colors.white,
                  child: TabBar(
                    controller: _tabController,
                    labelColor: AppColors.veryfyBlue,
                    unselectedLabelColor: AppColors.textSecondary,
                    indicatorColor: AppColors.veryfyBlue,
                    tabs: const [
                      Tab(text: 'Suivi'),
                      Tab(text: 'Détails'),
                      Tab(text: 'Équipe'),
                      Tab(text: 'Documents'),
                    ],
                  ),
                ),
                Container(
                  height: MediaQuery.of(context).size.height * 0.65,
                  color: AppColors.background,
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                        _buildTrackingTab(_task),
                        _buildDetailsTab(_task),
                        _buildTeamTab(_task),
                        _buildDocumentsTab(_task),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
        ),
      ),
    );
  }

  void _showRequestAgentDialog(BuildContext context) {
    CreateRequestDialog.show(
      context,
      title: 'Demander un agent',
      defaultType: 'intervention',
      defaultTacheId: widget.taskId,
      onRequestCreated: () {
        _loadTask(isRefresh: true);
      },
    );
  }

  Widget _buildTrackingTab(Map<String, dynamic> task) {
    return Column(
      children: [
        // Zone de contenu scrollable (progression, commentaires)
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppDimensions.screenPadding),
            children: [
              _buildSectionTitle('Progression'),
              const SizedBox(height: AppDimensions.spacingM),
              ..._checklists.map(_buildChecklistItem),
              const SizedBox(height: AppDimensions.spacingL),
              _buildSectionTitle('Discussion'),
              const SizedBox(height: AppDimensions.spacingM),
              // Liste des commentaires (conversation)
              if (_commentaires.isEmpty)
                Container(
                  padding: const EdgeInsets.all(AppDimensions.spacingL),
                  child: Center(
                    child: Text(
                      'Aucun commentaire pour le moment.\nSoyez le premier à commenter !',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textSecondary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              else
                ..._commentaires.map(_buildCommentItem),
              // Espace en bas pour éviter que le champ de saisie cache le dernier commentaire
              const SizedBox(height: 100),
            ],
          ),
        ),
        // Champ de saisie fixé en bas (comme WhatsApp/Facebook)
        _buildAddCommentForm(),
      ],
    );
  }

  Widget _buildAddCommentForm() {
    return Container(
      padding: EdgeInsets.only(
        left: AppDimensions.screenPadding,
        right: AppDimensions.screenPadding,
        top: AppDimensions.spacingS,
        bottom: MediaQuery.of(context).padding.bottom + AppDimensions.spacingS,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: AppColors.border, width: 1),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            // Champ de texte
            Expanded(
              child: SizedBox(
                height: 50,
                child: TextField(
                  controller: _commentController,
                  maxLines: null,
                  minLines: 1,
                  maxLength: 1000,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _submitComment(),
                  decoration: InputDecoration(
                    hintText: 'Écrivez un commentaire...',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide(color: AppColors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide(color: AppColors.veryfyBlue, width: 2),
                    ),
                    filled: true,
                    fillColor: AppColors.background,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppDimensions.spacingM,
                      vertical: AppDimensions.spacingS,
                    ),
                    counterText: '',
                  ),
                  style: AppTextStyles.bodyMedium,
                ),
              ),
            ),
            const SizedBox(width: AppDimensions.spacingS),
            // Bouton d'envoi
            Container(
              decoration: BoxDecoration(
                color: AppColors.veryfyBlue,
                shape: BoxShape.circle,
              ),
              child: IconButton(
                onPressed: _isSubmittingComment ? null : _submitComment,
                icon: _isSubmittingComment
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Icon(
                        Icons.send,
                        color: Colors.white,
                      ),
                padding: const EdgeInsets.all(AppDimensions.spacingM),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submitComment() async {
    final contenu = _commentController.text.trim();
    if (contenu.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez saisir un commentaire'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (contenu.length > 1000) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Le commentaire ne peut pas dépasser 1000 caractères'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() {
      _isSubmittingComment = true;
    });

    try {
      // Récupérer les informations du client connecté
      final user = await SessionManager.getUser();
      final clientId = user?['id'] as int?;

      if (clientId == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Vous devez être connecté pour ajouter un commentaire'),
            backgroundColor: AppColors.error,
          ),
        );
        setState(() {
          _isSubmittingComment = false;
        });
        return;
      }

      // Ajouter le commentaire
      await _taskService.addCommentToTask(
        taskId: widget.taskId,
        contenu: contenu,
        commentableType: 'App\\Models\\Client',
        commentableId: clientId,
      );

      // Vider le champ de saisie
      _commentController.clear();

      // Rafraîchir la tâche pour récupérer les nouveaux commentaires
      await _loadTask(isRefresh: true);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Commentaire ajouté avec succès'),
          backgroundColor: AppColors.success,
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: AppColors.error,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Impossible d\'ajouter le commentaire'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmittingComment = false;
        });
      }
    }
  }

  Widget _buildChecklistItem(Map<String, dynamic> checklist) {
    final isDone = checklist['termine'] == true;
    return Container(
      margin: const EdgeInsets.only(bottom: AppDimensions.spacingS),
      padding: const EdgeInsets.all(AppDimensions.spacingS),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(
            isDone ? Icons.check_circle : Icons.radio_button_unchecked,
            color: isDone ? AppColors.success : AppColors.textSecondary,
          ),
          const SizedBox(width: AppDimensions.spacingM),
          Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
                Text(
                  (checklist['titre'] ?? 'Tâche').toString(),
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if ((checklist['description'] ?? '').toString().isNotEmpty)
                  Text((checklist['description'] ?? '').toString(), style: AppTextStyles.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCommentItem(Map<String, dynamic> comment) {
    final content = (comment['contenu'] ?? '').toString();
    final createdAt = (comment['created_at'] ?? '').toString();
    final authorType = (comment['commentable_type'] ?? '').toString().split('\\').last;

    return Container(
      margin: const EdgeInsets.only(bottom: AppDimensions.spacingS),
      padding: const EdgeInsets.all(AppDimensions.spacingM),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.person, size: 18, color: AppColors.veryfyBlue),
              const SizedBox(width: AppDimensions.spacingS),
              Text(authorType, style: AppTextStyles.bodySmall),
              const Spacer(),
              Text(_formatDate(createdAt), style: AppTextStyles.bodySmall),
            ],
          ),
          const SizedBox(height: AppDimensions.spacingS),
          Text(content, style: AppTextStyles.bodyMedium),
        ],
      ),
    );
  }

  Widget _buildDetailsTab(Map<String, dynamic> task) {
    final priorityColor = _getPriorityColor((task['priorite'] ?? '').toString());
    final entreprise = task['entreprise'] as Map<String, dynamic>?;
    final client = task['client'] as Map<String, dynamic>?;

    return ListView(
      padding: const EdgeInsets.all(AppDimensions.screenPadding),
      children: [
          _buildSectionTitle('Informations principales'),
          const SizedBox(height: AppDimensions.spacingS),
          Container(
            padding: const EdgeInsets.all(AppDimensions.spacingM),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppDimensions.radiusM),
            ),
            child: Column(
              children: [
                _buildDetailRow(
                  Icons.business,
                  'Entreprise',
                (entreprise?['nom'] ?? 'Entreprise inconnue').toString(),
                ),
                const Divider(height: AppDimensions.spacingL),
                _buildDetailRow(
                  Icons.flag,
                  'Priorité',
                _getPriorityLabel((task['priorite'] ?? '').toString()),
                  color: priorityColor,
                ),
                const Divider(height: AppDimensions.spacingL),
                _buildDetailRow(
                  Icons.location_on,
                  'Adresse complète',
                '${task['adresse'] ?? 'Adresse inconnue'}, ${task['ville'] ?? 'Ville inconnue'}',
                ),
                const Divider(height: AppDimensions.spacingL),
                _buildDetailRow(
                  Icons.calendar_today,
                  'Date de début',
                _formatDate((task['date_debut'] ?? '').toString()),
                ),
                const Divider(height: AppDimensions.spacingL),
                _buildDetailRow(
                  Icons.event,
                  'Date de fin',
                _formatDate((task['date_fin'] ?? '').toString()),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppDimensions.spacingL),
          _buildSectionTitle('Description'),
          const SizedBox(height: AppDimensions.spacingS),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppDimensions.spacingM),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppDimensions.radiusM),
            ),
            child: Text(
            (task['description'] ?? 'Aucune description disponible.').toString(),
              style: AppTextStyles.bodyMedium,
            ),
          ),
          const SizedBox(height: AppDimensions.spacingL),
          _buildSectionTitle('Client'),
          const SizedBox(height: AppDimensions.spacingS),
          Container(
            padding: const EdgeInsets.all(AppDimensions.spacingM),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppDimensions.radiusM),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 25,
                  backgroundColor: AppColors.veryfyBlue.withValues(alpha: 0.1),
                  child: Text(
                  client != null
                      ? '${client['prenom']?.toString().substring(0, 1) ?? ''}${client['nom']?.toString().substring(0, 1) ?? ''}'.toUpperCase()
                      : '?',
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
                      client != null
                          ? '${client['prenom'] ?? ''} ${client['nom'] ?? ''}'.trim()
                          : 'Client inconnu',
                      style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.bold),
                    ),
                    if (client != null && (client['email'] ?? '').toString().isNotEmpty)
                      Text((client['email'] ?? '').toString(), style: AppTextStyles.bodySmall),
                    ],
                  ),
                ),
              ],
                        ),
                      ),
                    ],
    );
  }

  Widget _buildTeamTab(Map<String, dynamic> task) {
    final employers = ((task['employers'] ?? task['employés']) as List?) ?? const [];
    final agents = (task['agents'] as List?) ?? const [];

    return ListView(
      padding: const EdgeInsets.all(AppDimensions.screenPadding),
        children: [
            _buildSectionTitle('Employés assignés'),
        const SizedBox(height: AppDimensions.spacingM),
        _buildParticipantsList(
          participants: employers,
          emptyLabel: 'Aucun employé assigné.',
          icon: Icons.engineering,
        ),
            const SizedBox(height: AppDimensions.spacingL),
            _buildSectionTitle('Agents Veryfy'),
                  const SizedBox(height: AppDimensions.spacingM),
        _buildParticipantsList(
          participants: agents,
          emptyLabel: 'Aucun agent assigné.',
          icon: Icons.verified_user,
        ),
      ],
    );
  }

  Widget _buildParticipantsList({
    required List<dynamic> participants,
    required String emptyLabel,
    required IconData icon,
  }) {
    if (participants.isEmpty) {
      return Text(emptyLabel, style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary));
    }

    return Column(
      children: participants
          .map((participant) => _buildParticipantCard((participant as Map).cast<String, dynamic>(), icon))
          .toList(),
    );
  }

  Widget _buildDocumentsTab(Map<String, dynamic> task) {
    return ListView(
      padding: const EdgeInsets.all(AppDimensions.screenPadding),
        children: [
        _buildSectionTitle('Documents liés'),
                    const SizedBox(height: AppDimensions.spacingM),
        if (_documents.isEmpty)
          Text('Aucun document disponible.', style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary))
        else
          ..._documents.map(_buildDocumentItem),
      ],
    );
  }

  Widget _buildDocumentItem(Map<String, dynamic> document) {
    final description = (document['description'] ?? '').toString();
    final type = (document['type_document'] ?? '').toString();
    final extension = (document['extension'] ?? '').toString().toLowerCase();
    final cheminFichier = (document['chemin_fichier'] ?? '').toString();
    final isImage = _isImageExtension(extension);
    
    return Container(
      margin: const EdgeInsets.only(bottom: AppDimensions.spacingS),
      padding: const EdgeInsets.all(AppDimensions.spacingM),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isImage && cheminFichier.isNotEmpty)
            Container(
              width: double.infinity,
              height: 200,
              margin: const EdgeInsets.only(bottom: AppDimensions.spacingM),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppDimensions.radiusS),
                border: Border.all(color: AppColors.border),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppDimensions.radiusS),
                child: Image.network(
                  _buildImageUrl(cheminFichier),
                  fit: BoxFit.cover,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Center(
                      child: CircularProgressIndicator(
                        value: loadingProgress.expectedTotalBytes != null
                            ? loadingProgress.cumulativeBytesLoaded /
                                loadingProgress.expectedTotalBytes!
                            : null,
                      ),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      color: AppColors.background,
                      child: const Center(
                        child: Icon(
                          Icons.broken_image,
                          color: AppColors.textSecondary,
                          size: 48,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                isImage ? Icons.image : Icons.insert_drive_file,
                color: AppColors.veryfyBlue,
              ),
              const SizedBox(width: AppDimensions.spacingM),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      type.isNotEmpty ? type.toUpperCase() : 'Document',
                      style: AppTextStyles.bodyMedium.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (description.isNotEmpty) ...[
                      const SizedBox(height: AppDimensions.spacingS / 2),
                      Text(
                        description,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              TextButton(
                onPressed: () {
                  // TODO: afficher ou télécharger le document
                },
                child: Text(
                  'Ouvrir',
                  style: AppTextStyles.link.copyWith(color: AppColors.veryfyBlue),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
  
  bool _isImageExtension(String extension) {
    const imageExtensions = ['jpg', 'jpeg', 'png', 'gif', 'webp', 'bmp'];
    return imageExtensions.contains(extension);
  }
  
  String _buildImageUrl(String cheminFichier) {
    if (cheminFichier.isEmpty) return '';
    
    // Si le chemin commence déjà par "storage/", on le retire
    String path = cheminFichier;
    if (path.startsWith('storage/')) {
      path = path.substring(8); // Retire "storage/"
    }
    
    // Concaténer avec baseUrlImage
    return '${AppConfig.baseUrlImage}$path';
  }

  Widget _buildParticipantCard(Map<String, dynamic> participant, IconData icon) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppDimensions.spacingS),
      padding: const EdgeInsets.all(AppDimensions.spacingM),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
      ),
      child: Row(
            children: [
              CircleAvatar(
                backgroundColor: AppColors.veryfyBlue.withValues(alpha: 0.1),
            child: Icon(icon, color: AppColors.veryfyBlue),
                ),
          const SizedBox(width: AppDimensions.spacingM),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                  '${participant['prenom'] ?? ''} ${participant['nom'] ?? ''}'.trim(),
                  style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.bold),
                ),
                if ((participant['poste'] ?? '').toString().isNotEmpty)
                  Text((participant['poste'] ?? '').toString(), style: AppTextStyles.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: AppTextStyles.titleMedium.copyWith(
        fontWeight: FontWeight.bold,
        color: AppColors.textPrimary,
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value, {Color? color}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: color ?? AppColors.textSecondary),
        const SizedBox(width: AppDimensions.spacingS),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: AppTextStyles.bodySmall.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textPrimary),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _formatDate(String dateString) {
    if (dateString.isEmpty) return 'Date inconnue';
    try {
      final date = DateTime.parse(dateString);
      return '${date.day}/${date.month}/${date.year}';
    } catch (_) {
      return dateString;
    }
  }
}

