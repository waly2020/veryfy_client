import 'package:flutter/material.dart';

import '../../components/common/app_drawer.dart';
import '../../components/forms/create_request_dialog.dart';
import '../../services/request_service.dart';
import '../../services/session_manager.dart';
import '../../services/api_client.dart';
import '../../services/payment_service.dart';
import '../../pages/payment/payment_webview_page.dart';
import '../../styles/colors.dart';
import '../../styles/text_styles.dart';
import '../../styles/dimensions.dart';

class RequestsPage extends StatefulWidget {
  const RequestsPage({super.key});

  @override
  State<RequestsPage> createState() => _RequestsPageState();
}

class _RequestsPageState extends State<RequestsPage> {
  final RequestService _requestService = RequestService();
  final PaymentService _paymentService = PaymentService();
  final ScrollController _scrollController = ScrollController();

  List<Map<String, dynamic>> _requests = [];
  bool _isLoading = true;
  bool _isRefreshing = false;
  bool _isLoadingMore = false;
  String? _errorMessage;
  int? _currentClientId;
  int _perPage = 10; // Par défaut 10 demandes
  bool _hasMore = true; // Indique s'il y a plus de demandes à charger

  @override
  void initState() {
    super.initState();
    _loadRequests();
    // Écouter le scroll pour charger plus de demandes
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    // Charger plus de demandes quand on arrive près du bas
    if (_scrollController.position.pixels >= 
        _scrollController.position.maxScrollExtent - 200) {
      if (!_isLoadingMore && _hasMore && !_isLoading) {
        _loadMoreRequests();
      }
    }
  }

  Future<void> _loadRequests({bool isRefresh = false}) async {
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
          _requests = [];
          _currentClientId = null;
          _isLoading = false;
          _isRefreshing = false;
          _errorMessage = "Utilisateur non authentifié";
        });
        return;
      }

      final requests = await _requestService.fetchClientRequests(
        clientId: clientId, 
        page: 1, 
        perPage: _perPage,
      );

      if (!mounted) return;
      
      // Déterminer s'il y a plus de demandes à charger
      final hasMoreRequests = requests.length >= _perPage;
      
      setState(() {
        _requests = requests;
        _currentClientId = clientId;
        _hasMore = hasMoreRequests;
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
        _errorMessage = 'Impossible de récupérer vos demandes.';
        _isLoading = false;
        _isRefreshing = false;
      });
    }
  }

  Future<void> _loadMoreRequests() async {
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

      // Augmenter per_page de 5 pour charger plus de demandes
      final newPerPage = _perPage + 5;

      final requests = await _requestService.fetchClientRequests(
        clientId: clientId,
        page: 1, // Toujours page 1, on augmente juste per_page
        perPage: newPerPage,
      );

      if (!mounted) return;
      
      // Déterminer s'il y a plus de demandes à charger
      final hasMoreRequests = requests.length >= newPerPage;
      
      setState(() {
        _requests = requests;
        _perPage = newPerPage;
        _hasMore = hasMoreRequests;
        _isLoadingMore = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingMore = false;
      });
    }
  }

  String _formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      final now = DateTime.now();
      final difference = now.difference(date);

      if (difference.inDays > 7) {
        return 'Il y a ${difference.inDays} jours';
      } else if (difference.inDays > 0) {
        return 'Il y a ${difference.inDays} jour${difference.inDays > 1 ? 's' : ''}';
      } else if (difference.inHours > 0) {
        return 'Il y a ${difference.inHours} heure${difference.inHours > 1 ? 's' : ''}';
      } else if (difference.inMinutes > 0) {
        return 'Il y a ${difference.inMinutes} min';
      } else {
        return "À l'instant";
      }
    } catch (_) {
      return dateString;
    }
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
      case 'payee':
        return Colors.purple;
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
      case 'payee':
        return 'Payée';
      default:
        return statut ?? 'Inconnu';
    }
  }

  IconData _getTypeIcon(String? type) {
    switch (type) {
      case 'enrollement':
        return Icons.person_add;
      case 'support':
        return Icons.help_outline;
      case 'intervention':
        return Icons.build;
      default:
        return Icons.description;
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
                      onRefresh: () => _loadRequests(isRefresh: true),
                      child: _buildRequestsList(),
                    ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showCreateRequestDialog(context),
        backgroundColor: AppColors.veryfyBlue,
        child: const Icon(Icons.add, color: Colors.white),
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
            'Mes Demandes',
            style: AppTextStyles.titleLarge.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          if (_currentClientId != null) ...[
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: AppDimensions.spacingS, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.veryfyBlue.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppDimensions.radiusS),
              ),
              child: Text(
                'Client #$_currentClientId',
                style: AppTextStyles.bodySmall.copyWith(color: AppColors.veryfyBlue, fontWeight: FontWeight.w600),
              ),
            ),
          ],
          const SizedBox(width: AppDimensions.spacingS),
          IconButton(
            onPressed: _isRefreshing ? null : () => _loadRequests(isRefresh: true),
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

  Widget _buildRequestsList() {
    if (_requests.isEmpty) {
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
                    Icons.inbox_outlined,
                    size: 80,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(height: AppDimensions.spacingM),
                  Text(
                    _errorMessage ?? 'Aucune demande',
                    style: AppTextStyles.titleMedium.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppDimensions.spacingS),
                  Text(
                    'Créez une nouvelle demande en appuyant sur le bouton +',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textSecondary,
                    ),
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
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.screenPadding,
        vertical: AppDimensions.spacingS,
      ),
      itemCount: _requests.length + (_isLoadingMore ? 1 : 0),
      itemBuilder: (context, index) {
        // Afficher l'indicateur de chargement en bas
        if (index == _requests.length) {
          return const Padding(
            padding: EdgeInsets.all(AppDimensions.spacingM),
            child: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }
        
        final request = _requests[index];
        return _buildRequestCard(request);
      },
    );
  }

  Widget _buildRequestCard(Map<String, dynamic> request) {
    final statusRaw = (request['statut'] ?? '').toString().toLowerCase();
    final typeRaw = (request['type_demande'] ?? '').toString().toLowerCase();
    final statusColor = _getStatusColor(statusRaw);
    final statusLabel = _getStatusLabel(statusRaw);
    final typeIcon = _getTypeIcon(typeRaw);

    return Container(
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
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusS),
                ),
                child: Icon(
                  typeIcon,
                  color: statusColor,
                  size: 18,
                ),
              ),
              const SizedBox(width: AppDimensions.spacingS),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (request['titre'] ?? 'Demande').toString(),
                      style: AppTextStyles.titleMedium.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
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
                        const SizedBox(width: AppDimensions.spacingS),
                        Text(
                          _formatDate((request['date_creation'] ?? request['created_at'] ?? '').toString()),
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            (request['description'] ?? '').toString(),
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textSecondary,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusS),
                ),
                child: Text(
                  'Priorité: ${(request['priorite'] ?? 'Normale').toString().capitalize()}',
                  style: AppTextStyles.bodySmall.copyWith(
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: AppDimensions.spacingS),
              if (request['agent'] != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.veryfyBlue.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppDimensions.radiusS),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.person,
                        size: 12,
                        color: AppColors.veryfyBlue,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        'Agent assigné',
                        style: AppTextStyles.bodySmall.copyWith(
                          fontSize: 10,
                          color: AppColors.veryfyBlue,
                        ),
                      ),
                    ],
                  ),
                ),
              if (request['prix_fixe'] != null) ...[
                const Spacer(),
                Text(
                  '${request['prix_fixe']} FCFA',
                  style: AppTextStyles.bodySmall.copyWith(
                    fontSize: 10,
                    color: AppColors.veryfyBlue,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ],
          ),
          if (request['entreprise'] != null) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  Icons.business,
                  size: 12,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 4),
                Text(
                  'Entreprise: ${request['entreprise']['nom']}',
                  style: AppTextStyles.bodySmall.copyWith(
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ],
          // Bouton Payer (si agent et prix_fixe sont présents et statut n'est pas payee)
          if (_canPayRequest(request)) ...[
            const SizedBox(height: AppDimensions.spacingS),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => _handlePayRequest(request),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.veryfyBlue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                  ),
                ),
                child: Text(
                  'Payer ${_formatPrice(request['prix_fixe'])}',
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  bool _canPayRequest(Map<String, dynamic> request) {
    final statut = (request['statut'] ?? '').toString().toLowerCase();
    final hasAgent = request['agent_id'] != null || request['agent'] != null;
    final hasPrix = request['prix_fixe'] != null;
    final isNotPayee = statut != 'payee';
    
    return hasAgent && hasPrix && isNotPayee;
  }

  String _formatPrice(dynamic prix) {
    if (prix == null) return '';
    if (prix is num) {
      return '${prix.toStringAsFixed(0)} FCFA';
    }
    if (prix is String) {
      try {
        final numValue = num.parse(prix);
        return '${numValue.toStringAsFixed(0)} FCFA';
      } catch (_) {
        return '$prix FCFA';
      }
    }
    return '$prix FCFA';
  }

  Future<void> _handlePayRequest(Map<String, dynamic> request) async {
    final demandeId = request['id'] as int?;
    final prixFixe = request['prix_fixe'];
    
    if (demandeId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Informations de demande invalides'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    num? montant;
    if (prixFixe is num) {
      montant = prixFixe;
    } else if (prixFixe is String) {
      montant = num.tryParse(prixFixe);
    }

    if (montant == null || montant <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Le montant de la demande est invalide'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    // Récupérer les informations du client connecté
    final user = await SessionManager.getUser();
    final clientId = user?['id'] as int?;
    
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
        raisonSociale = '$prenom $nom';
      } else if (nom != null) {
        payerName = nom;
        raisonSociale = nom;
      } else if (prenom != null) {
        payerName = prenom;
        raisonSociale = prenom;
      }
      phone = user['telephone']?.toString();
    }

    final entrepriseId = request['entreprise_id'] is int
        ? request['entreprise_id'] as int?
        : (request['entreprise'] is Map<String, dynamic>
            ? (request['entreprise']['id'] as int?)
            : null);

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
      final paymentData = await _paymentService.initiatePaymentForDemande(
        montant: montant,
        demandeId: demandeId,
        demande: request,
        entrepriseId: entrepriseId,
        clientId: clientId,
        description: request['titre']?.toString(),
        payerName: payerName,
        phone: phone,
        raisonSociale: raisonSociale,
      );

      // Fermer l'indicateur de chargement
      if (!mounted) return;
      Navigator.pop(context);

      final redirectUrl = paymentData['redirect_url'] as String?;
      final referenceTransaction = paymentData['reference_transaction'] as String?;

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

      // Rafraîchir les demandes après le paiement
      if (!mounted) return;
      _loadRequests(isRefresh: true);
    } catch (e) {
      // Fermer l'indicateur de chargement
      if (!mounted) return;
      Navigator.pop(context);

      // Afficher l'erreur
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors de l\'initiation du paiement: ${e.toString()}'),
          backgroundColor: AppColors.error,
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  void _showCreateRequestDialog(BuildContext context) async {
    final created = await CreateRequestDialog.show(context);
    if (created == true) {
      _loadRequests(isRefresh: true);
    }
  }
}

extension on String {
  String capitalize() => isEmpty ? this : '${this[0].toUpperCase()}${substring(1)}';
}

