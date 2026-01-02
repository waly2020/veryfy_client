import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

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
  String _selectedFilter = 'Toutes';
  String? _selectedType;

  final List<String> _filters = ['Toutes', 'En attente', 'En cours', 'Terminées', 'Annulées', 'Payées'];
  final List<String> _types = ['Tous les types', 'Enrôlement', 'Support', 'Intervention'];

  final RequestService _requestService = RequestService();
  final PaymentService _paymentService = PaymentService();

  List<Map<String, dynamic>> _requests = [];
  bool _isLoading = true;
  bool _isRefreshing = false;
  String? _errorMessage;
  int? _currentClientId;

  @override
  void initState() {
    super.initState();
    _loadRequests();
  }

  Future<void> _loadRequests({bool isRefresh = false}) async {
    debugPrint('[RequestsPage] Load requests triggered | isRefresh=$isRefresh');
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
      final clientId = user?['id'] as int?;
      debugPrint('[RequestsPage] Session user found? ${clientId != null} | clientId=$clientId');

      if (clientId == null) {
        setState(() {
          _requests = [];
          _currentClientId = null;
          _isLoading = false;
          _isRefreshing = false;
          _errorMessage = "Utilisateur non authentifié";
        });
        debugPrint('[RequestsPage] Aborting load: utilisateur non authentifié');
        return;
      }

      final requests = await _requestService.fetchClientRequests(clientId: clientId, page: 1, perPage: 50);
      debugPrint('[RequestsPage] API returned ${requests.length} demandes');

      if (!mounted) return;
      setState(() {
        _requests = requests;
        _currentClientId = clientId;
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
      debugPrint('[RequestsPage] ApiException: ${e.message} | body: ${e.body}');
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Impossible de récupérer vos demandes.';
        _isLoading = false;
        _isRefreshing = false;
      });
      debugPrint('[RequestsPage] Unexpected error while loading demandes: $e');
    }
  }

  List<Map<String, dynamic>> get _filteredRequests {
    var filtered = _requests;
    debugPrint('[RequestsPage] Applying filters | statut=$_selectedFilter | type=${_selectedType ?? 'Tous les types'}');

    if (_selectedFilter != 'Toutes') {
      final statusMap = {
        'En attente': 'en_attente',
        'En cours': 'en_cours',
        'Terminées': 'terminee',
        'Annulées': 'annulee',
        'Payées': 'payee',
      };
      final status = statusMap[_selectedFilter];
      if (status != null) {
        filtered = filtered.where((req) => (req['statut'] ?? '').toString().toLowerCase() == status).toList();
        debugPrint('[RequestsPage] Filtered by statut=$status | remaining=${filtered.length}');
      }
    }

    if (_selectedType != null && _selectedType != 'Tous les types') {
      final typeMap = {
        'Enrôlement': 'enrollement',
        'Support': 'support',
        'Intervention': 'intervention',
      };
      final type = typeMap[_selectedType];
      if (type != null) {
        filtered = filtered.where((req) => (req['type_demande'] ?? '').toString().toLowerCase() == type).toList();
        debugPrint('[RequestsPage] Filtered by type=$type | remaining=${filtered.length}');
      }
    }

    debugPrint('[RequestsPage] Filter result count=${filtered.length}');
    return filtered;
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
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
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
                    color: AppColors.veryfyBlue.withOpacity(0.1),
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
          const SizedBox(height: AppDimensions.spacingS),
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
              itemCount: _types.length,
              itemBuilder: (context, index) {
                final type = _types[index];
                final isSelected = _selectedType == type ||
                    (_selectedType == null && type == 'Tous les types');

                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedType = type == 'Tous les types' ? null : type;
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
                        type,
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

  Widget _buildRequestsList() {
    final filtered = _filteredRequests;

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
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.screenPadding,
        vertical: AppDimensions.spacingS,
      ),
      itemCount: filtered.length,
      itemBuilder: (context, index) {
        final request = filtered[index];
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
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.1),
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
                    color: AppColors.veryfyBlue.withOpacity(0.1),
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
    debugPrint('[RequestsPage] _handlePayRequest appelé');
    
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
      debugPrint('[RequestsPage] Initiation paiement pour demande $demandeId');
      debugPrint('[RequestsPage] Montant: $montant');
      debugPrint('[RequestsPage] Client ID: $clientId');
      debugPrint('[RequestsPage] Entreprise ID: $entrepriseId');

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

      debugPrint('[RequestsPage] Payment data reçue: $paymentData');

      // Fermer l'indicateur de chargement
      if (!mounted) return;
      Navigator.pop(context);

      final redirectUrl = paymentData['redirect_url'] as String?;
      final referenceTransaction = paymentData['reference_transaction'] as String?;
      
      debugPrint('[RequestsPage] Redirect URL: $redirectUrl');
      debugPrint('[RequestsPage] Reference transaction: $referenceTransaction');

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
      debugPrint('[RequestsPage] Exception lors de l\'initiation du paiement: $e');
      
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

