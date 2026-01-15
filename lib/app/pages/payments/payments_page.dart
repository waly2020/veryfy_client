import 'package:flutter/material.dart';

import '../../components/common/app_drawer.dart';
import '../../services/payment_service.dart';
import '../../services/session_manager.dart';
import '../../services/api_client.dart';
import '../../styles/colors.dart';
import '../../styles/dimensions.dart';
import '../../styles/text_styles.dart';

class PaymentsPage extends StatefulWidget {
  const PaymentsPage({super.key});

  @override
  State<PaymentsPage> createState() => _PaymentsPageState();
}

class _PaymentsPageState extends State<PaymentsPage> {
  final PaymentService _paymentService = PaymentService();
  final ScrollController _scrollController = ScrollController();

  List<Map<String, dynamic>> _payments = [];
  bool _isLoading = true;
  bool _isRefreshing = false;
  bool _isLoadingMore = false;
  String? _errorMessage;
  int _currentPage = 1;
  int _perPage = 5; // Commencer avec 5 paiements
  bool _hasMore = true; // Indique s'il y a plus de paiements à charger

  @override
  void initState() {
    super.initState();
    _loadPayments();
    // Écouter le scroll pour charger plus de paiements
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    // Charger plus de paiements quand on arrive près du bas
    if (_scrollController.position.pixels >= 
        _scrollController.position.maxScrollExtent - 200) {
      if (!_isLoadingMore && _hasMore && !_isLoading) {
        _loadMorePayments();
      }
    }
  }

  Future<void> _loadPayments({bool isRefresh = false}) async {
    if (isRefresh) {
      setState(() {
        _isRefreshing = true;
        _errorMessage = null;
        _currentPage = 1;
        _perPage = 5; // Réinitialiser à 5 lors du refresh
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
          _payments = [];
          _isLoading = false;
          _isRefreshing = false;
          _errorMessage = "Utilisateur non authentifié";
        });
        return;
      }

      final result = await _paymentService.fetchClientPayments(
        clientId: clientId,
        page: _currentPage,
        perPage: _perPage,
      );

      if (!mounted) return;
      
      final newPayments = (result['paiements'] as List<dynamic>?)
              ?.map((p) => p as Map<String, dynamic>)
              .toList() ?? [];
      
      final pagination = result['pagination'] as Map<String, dynamic>? ?? {};
      final currentPage = pagination['current_page'] as int? ?? 1;
      final lastPage = pagination['last_page'] as int? ?? 1;
      final total = pagination['total'] as int? ?? 0;
      
      setState(() {
        if (isRefresh) {
          _payments = newPayments;
        } else {
          _payments = newPayments;
        }
        _hasMore = currentPage < lastPage && _payments.length < total;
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
        SnackBar(
          content: const Text('Une erreur inattendue est survenue.'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _loadMorePayments() async {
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

      // Augmenter per_page de 5 pour charger plus de paiements
      final newPerPage = _perPage + 5;

      final result = await _paymentService.fetchClientPayments(
        clientId: clientId,
        page: 1, // Toujours page 1, on augmente juste per_page
        perPage: newPerPage,
      );

      if (!mounted) return;
      
      final allPayments = (result['paiements'] as List<dynamic>?)
              ?.map((p) => p as Map<String, dynamic>)
              .toList() ?? [];
      
      final pagination = result['pagination'] as Map<String, dynamic>? ?? {};
      final total = pagination['total'] as int? ?? 0;
      
      setState(() {
        _payments = allPayments;
        _perPage = newPerPage;
        _hasMore = allPayments.length < total;
        _isLoadingMore = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingMore = false;
      });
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
                      onRefresh: () => _loadPayments(isRefresh: true),
                      color: AppColors.veryfyBlue,
                      child: _buildPaymentsList(),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(AppDimensions.screenPadding),
      decoration: BoxDecoration(
        color: AppColors.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Text(
            'Mes paiements',
            style: AppTextStyles.titleLarge.copyWith(
              fontWeight: FontWeight.bold,
              color: AppColors.veryfyBlue,
            ),
          ),
          const Spacer(),
          IconButton(
            onPressed: _isRefreshing ? null : () => _loadPayments(isRefresh: true),
            icon: _isRefreshing
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.veryfyBlue,
                    ),
                  )
                : const Icon(Icons.refresh, color: AppColors.veryfyBlue),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentsList() {
    if (_payments.isEmpty) {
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
                    Icons.account_balance_wallet_outlined,
                    size: 80,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(height: AppDimensions.spacingM),
                  Text(
                    _errorMessage ?? 'Aucun paiement enregistré',
                    style: AppTextStyles.titleMedium.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppDimensions.spacingS),
                  Text(
                    'Vos paiements apparaîtront ici une fois effectués.',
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
      padding: const EdgeInsets.all(AppDimensions.screenPadding),
      itemCount: _payments.length + (_isLoadingMore ? 1 : 0),
      itemBuilder: (context, index) {
        // Afficher l'indicateur de chargement en bas
        if (index == _payments.length) {
          return const Padding(
            padding: EdgeInsets.all(AppDimensions.spacingM),
            child: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }
        
        final payment = _payments[index];
        return _buildPaymentCard(payment);
      },
    );
  }

  Widget _buildPaymentCard(Map<String, dynamic> payment) {
    final status = (payment['statut'] ?? 'en_attente').toString();
    final amount = _parseToNum(payment['montant']) ?? 0;
    final identifier = (payment['reference_transaction'] ?? payment['id'] ?? '---').toString();
    final method = (payment['methode_paiement'] ?? 'Non spécifié').toString();
    final date = (payment['date_paiement'] ?? payment['created_at'] ?? '').toString();
    final typePaiement = (payment['type_paiement'] ?? '').toString();
    
    // Déterminer la description selon le type de paiement
    // Priorité : recu_paiement > service/demande > description
    String description = payment['description']?.toString() ?? 'Paiement';
    final recuPaiement = payment['recu_paiement'] as Map<String, dynamic>?;
    final service = payment['service'] as Map<String, dynamic>?;
    final demande = payment['demande'] as Map<String, dynamic>?;
    
    if (recuPaiement != null) {
      // Utiliser le nom du reçu si disponible
      description = recuPaiement['nom']?.toString() ?? 
                    recuPaiement['titre']?.toString() ?? 
                    description;
    } else if (typePaiement == 'service' && service != null) {
      description = service['nom']?.toString() ?? description;
    } else if (typePaiement == 'demande_agent' && demande != null) {
      description = demande['titre']?.toString() ?? description;
    }

    final statusData = _getStatusData(status);
    final isPaid = statusData.label == 'Payé' || statusData.label == 'Remboursé';
    
    // Récupérer le type de service depuis recu_paiement
    final recuPaiementCard = payment['recu_paiement'] as Map<String, dynamic>?;
    final typeService = recuPaiementCard?['type_service']?.toString();

    return Container(
      margin: const EdgeInsets.only(bottom: AppDimensions.spacingM),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
        border: Border.all(
          color: AppColors.border,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppDimensions.radiusM),
          onTap: isPaid
              ? () {
                  // TODO: Afficher le détail du paiement ou le reçu
                }
              : null,
          child: Padding(
            padding: const EdgeInsets.all(AppDimensions.spacingM),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Ligne principale avec description et statut
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Icône de type de paiement
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: _getPaymentTypeColor(typePaiement).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(AppDimensions.radiusS),
                      ),
                      child: Icon(
                        _getPaymentTypeIcon(typePaiement),
                        color: _getPaymentTypeColor(typePaiement),
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: AppDimensions.spacingM),
                    // Description et détails
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            description,
                            style: AppTextStyles.bodyLarge.copyWith(
                              fontWeight: FontWeight.w600,
                              color: AppColors.veryfyBlueDeep,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          // Référence et date sur une ligne
                          Row(
                            children: [
                              Icon(
                                Icons.receipt_long_outlined,
                                size: 14,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  identifier,
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: AppDimensions.spacingS),
                              Icon(
                                Icons.calendar_today_outlined,
                                size: 14,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                date.isNotEmpty ? _formatDate(date) : '--/--/----',
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    // Badge de statut
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: statusData.color.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(AppDimensions.radiusL),
                        border: Border.all(
                          color: statusData.color.withValues(alpha: 0.3),
                          width: 1,
                        ),
                      ),
                      child: Text(
                        statusData.label,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: statusData.color,
                          fontWeight: FontWeight.w600,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppDimensions.spacingM),
                const Divider(height: 1),
                const SizedBox(height: AppDimensions.spacingM),
                // Montant et actions
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Montant',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${amount.toStringAsFixed(0)} FCFA',
                          style: AppTextStyles.titleMedium.copyWith(
                            color: AppColors.veryfyBlue,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    if (isPaid)
                      TextButton.icon(
                        onPressed: () => _showReceiptModal(payment),
                        icon: const Icon(Icons.receipt_long, size: 18),
                        label: const Text('Voir reçu'),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.veryfyBlue,
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppDimensions.spacingM,
                            vertical: AppDimensions.spacingS,
                          ),
                        ),
                      ),
                  ],
                ),
                // Type de service depuis recu_paiement si disponible
                if (typeService != null && typeService.isNotEmpty) ...[
                  const SizedBox(height: AppDimensions.spacingS),
                  Row(
                    children: [
                      Icon(
                        _getServiceTypeIcon(typeService),
                        size: 14,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          _getServiceTypeLabel(typeService),
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                // Méthode de paiement si disponible
                if (method != 'null' && method.isNotEmpty && method != 'Non spécifié') ...[
                  const SizedBox(height: AppDimensions.spacingS),
                  Row(
                    children: [
                      Icon(
                        Icons.payments_outlined,
                        size: 14,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Méthode : $method',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  IconData _getPaymentTypeIcon(String typePaiement) {
    switch (typePaiement.toLowerCase()) {
      case 'service':
        return Icons.shopping_cart_outlined;
      case 'demande_agent':
        return Icons.support_agent_outlined;
      default:
        return Icons.payment_outlined;
    }
  }

  Color _getPaymentTypeColor(String typePaiement) {
    switch (typePaiement.toLowerCase()) {
      case 'service':
        return AppColors.veryfyBlue;
      case 'demande_agent':
        return AppColors.warning;
      default:
        return AppColors.info;
    }
  }

  IconData _getServiceTypeIcon(String typeService) {
    switch (typeService.toLowerCase()) {
      case 'vente_produit':
        return Icons.shopping_cart_outlined;
      case 'prise_rdv':
        return Icons.calendar_today_outlined;
      case 'prestation_service':
        return Icons.build_outlined;
      default:
        return Icons.work_outline;
    }
  }

  String _getServiceTypeLabel(String typeService) {
    switch (typeService.toLowerCase()) {
      case 'vente_produit':
        return 'Vente de produit';
      case 'prise_rdv':
        return 'Prise de rendez-vous';
      case 'prestation_service':
        return 'Prestation de service';
      default:
        return typeService;
    }
  }
  
  num? _parseToNum(dynamic value) {
    if (value == null) return null;
    if (value is num) return value;
    if (value is String) {
      return num.tryParse(value);
    }
    return null;
  }

  _PaymentStatusData _getStatusData(String status) {
    final normalized = status.toLowerCase();
    switch (normalized) {
      case 'confirmé':
      case 'confirme':
      case 'paye':
      case 'payé':
        return _PaymentStatusData('Payé', AppColors.success);
      case 'en_attente':
      case 'pending':
        return _PaymentStatusData('En attente', AppColors.warning);
      case 'remboursé':
      case 'rembourse':
      case 'refund':
        return _PaymentStatusData('Remboursé', Colors.blue);
      case 'echoue':
      case 'échoué':
      case 'failed':
      case 'refuse':
      case 'refusé':
        return _PaymentStatusData('Refusé', AppColors.error);
      case 'annule':
      case 'annulé':
      case 'cancelled':
        return _PaymentStatusData('Annulé', AppColors.textSecondary);
      default:
        return _PaymentStatusData(status, AppColors.textSecondary);
    }
  }

  String _formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
    } catch (e) {
      return dateString;
    }
  }

  void _showReceiptModal(Map<String, dynamic> payment) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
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
        child: SingleChildScrollView(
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
              // En-tête du reçu
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Reçu de paiement',
                    style: AppTextStyles.titleLarge.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: AppDimensions.spacingL),
              // Informations générales du paiement
              _buildReceiptGeneralInfo(payment),
              const SizedBox(height: AppDimensions.spacingL),
              // Contenu du reçu selon le type
              _buildReceiptContent(payment),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReceiptGeneralInfo(Map<String, dynamic> payment) {
    final reference = payment['reference_transaction']?.toString() ?? '---';
    final datePaiement = payment['date_paiement']?.toString() ?? payment['created_at']?.toString() ?? '';
    final montant = _parseToNum(payment['montant']) ?? 0;
    final statut = payment['statut']?.toString() ?? '';
    final methode = payment['methode_paiement']?.toString();
    final statusData = _getStatusData(statut);

    return Container(
      padding: const EdgeInsets.all(AppDimensions.spacingM),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Référence',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              Text(
                reference,
                style: AppTextStyles.bodyMedium.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.spacingS),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Date',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              Text(
                datePaiement.isNotEmpty ? _formatDate(datePaiement) : '--/--/----',
                style: AppTextStyles.bodyMedium,
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.spacingS),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Statut',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: statusData.color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusS),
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
          if (methode != null && methode.isNotEmpty && methode != 'null') ...[
            const SizedBox(height: AppDimensions.spacingS),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Méthode',
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  methode,
                  style: AppTextStyles.bodyMedium,
                ),
              ],
            ),
          ],
          const SizedBox(height: AppDimensions.spacingM),
          const Divider(),
          const SizedBox(height: AppDimensions.spacingM),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Montant total',
                style: AppTextStyles.titleMedium.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '${montant.toStringAsFixed(0)} FCFA',
                style: AppTextStyles.titleMedium.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.veryfyBlue,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildReceiptContent(Map<String, dynamic> payment) {
    final recuPaiement = payment['recu_paiement'] as Map<String, dynamic>?;
    
    if (recuPaiement == null) {
      return Container(
        padding: const EdgeInsets.all(AppDimensions.spacingM),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(AppDimensions.radiusM),
        ),
        child: Center(
          child: Text(
            'Aucun détail de reçu disponible',
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ),
      );
    }

    final typePaiement = recuPaiement['type_paiement']?.toString() ?? '';
    
    switch (typePaiement) {
      case 'demande_agent':
        return _buildDemandeAgentReceipt(recuPaiement);
      case 'service':
        final typeService = recuPaiement['type_service']?.toString() ?? '';
        switch (typeService) {
          case 'vente_produit':
            return _buildVenteProduitReceipt(recuPaiement);
          case 'prise_rdv':
            return _buildPriseRdvReceipt(recuPaiement);
          case 'prestation_service':
            return _buildPrestationServiceReceipt(recuPaiement);
          default:
            return _buildGenericServiceReceipt(recuPaiement);
        }
      case 'abonnement':
        return _buildAbonnementReceipt(recuPaiement);
      case 'prestation':
        return _buildPrestationReceipt(recuPaiement);
      default:
        return _buildGenericReceipt(recuPaiement);
    }
  }

  Widget _buildDemandeAgentReceipt(Map<String, dynamic> recu) {
    final demande = recu['demande'] as Map<String, dynamic>? ?? {};
    final montantDemande = _parseToNum(recu['montant_demande']) ?? 0;
    final dateDemande = recu['date_demande']?.toString() ?? '';

    return Container(
      padding: const EdgeInsets.all(AppDimensions.spacingM),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Détails de la demande',
            style: AppTextStyles.titleMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: AppDimensions.spacingM),
          _buildReceiptRow('Titre', demande['titre']?.toString() ?? ''),
          _buildReceiptRow('Description', demande['description']?.toString() ?? ''),
          _buildReceiptRow('Type', demande['type_demande']?.toString() ?? ''),
          _buildReceiptRow('Priorité', demande['priorite']?.toString() ?? ''),
          if (dateDemande.isNotEmpty)
            _buildReceiptRow('Date de demande', _formatReceiptDate(dateDemande)),
          const SizedBox(height: AppDimensions.spacingM),
          const Divider(),
          const SizedBox(height: AppDimensions.spacingM),
          _buildReceiptRow('Montant', '${montantDemande.toStringAsFixed(0)} FCFA', isBold: true),
        ],
      ),
    );
  }

  Widget _buildVenteProduitReceipt(Map<String, dynamic> recu) {
    final quantite = recu['quantite_commandee'] ?? 0;
    final prixUnitaire = _parseToNum(recu['prix_unitaire']) ?? 0;
    final prixTotalHt = _parseToNum(recu['prix_total_ht']) ?? 0;
    final livraison = recu['livraison'] as Map<String, dynamic>?;
    final livraisonSouhaitee = livraison?['souhaitee'] == true;
    final fraisLivraison = _parseToNum(livraison?['frais_livraison']) ?? 0;
    final totalTtc = _parseToNum(recu['total_ttc']) ?? 0;
    final dateCommande = recu['date_commande']?.toString() ?? '';

    return Container(
      padding: const EdgeInsets.all(AppDimensions.spacingM),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Détails de la commande',
            style: AppTextStyles.titleMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: AppDimensions.spacingM),
          _buildReceiptRow('Quantité commandée', quantite.toString()),
          _buildReceiptRow('Prix unitaire', '${prixUnitaire.toStringAsFixed(0)} FCFA'),
          _buildReceiptRow('Prix total HT', '${prixTotalHt.toStringAsFixed(0)} FCFA'),
          if (livraisonSouhaitee) ...[
            const SizedBox(height: AppDimensions.spacingS),
            const Divider(),
            const SizedBox(height: AppDimensions.spacingS),
            Text(
              'Livraison',
              style: AppTextStyles.bodyMedium.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: AppDimensions.spacingS),
            _buildReceiptRow('Frais de livraison', '${fraisLivraison.toStringAsFixed(0)} FCFA'),
            if (livraison?['adresse_livraison'] != null) ...[
              const SizedBox(height: AppDimensions.spacingS),
              _buildAddressInfo(livraison!['adresse_livraison'] as Map<String, dynamic>),
            ],
          ],
          if (dateCommande.isNotEmpty) ...[
            const SizedBox(height: AppDimensions.spacingM),
            _buildReceiptRow('Date de commande', _formatReceiptDate(dateCommande)),
          ],
          const SizedBox(height: AppDimensions.spacingM),
          const Divider(),
          const SizedBox(height: AppDimensions.spacingM),
          _buildReceiptRow('Total TTC', '${totalTtc.toStringAsFixed(0)} FCFA', isBold: true),
        ],
      ),
    );
  }

  Widget _buildPriseRdvReceipt(Map<String, dynamic> recu) {
    final rendezVous = recu['rendez_vous'] as Map<String, dynamic>?;
    final prixRdv = _parseToNum(recu['prix_rdv']) ?? 0;
    final totalTtc = _parseToNum(recu['total_ttc']) ?? 0;
    final dateReservation = recu['date_reservation']?.toString() ?? '';

    return Container(
      padding: const EdgeInsets.all(AppDimensions.spacingM),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Détails du rendez-vous',
            style: AppTextStyles.titleMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: AppDimensions.spacingM),
          if (rendezVous != null) ...[
            if (rendezVous['date'] != null)
              _buildReceiptRow('Date', rendezVous['date']?.toString() ?? ''),
            if (rendezVous['heure_debut'] != null && rendezVous['heure_fin'] != null)
              _buildReceiptRow('Heure', '${rendezVous['heure_debut']} - ${rendezVous['heure_fin']}'),
            if (rendezVous['duree_minutes'] != null)
              _buildReceiptRow('Durée', '${rendezVous['duree_minutes']} minutes'),
            if (rendezVous['location'] != null) ...[
              const SizedBox(height: AppDimensions.spacingS),
              _buildLocationInfo(rendezVous['location'] as Map<String, dynamic>),
            ],
            if (rendezVous['frais_deplacement'] != null) ...[
              const SizedBox(height: AppDimensions.spacingS),
              _buildReceiptRow('Frais de déplacement', '${_parseToNum(rendezVous['frais_deplacement'])?.toStringAsFixed(0) ?? 0} FCFA'),
            ],
          ],
          if (prixRdv > 0) ...[
            const SizedBox(height: AppDimensions.spacingM),
            const Divider(),
            const SizedBox(height: AppDimensions.spacingM),
            _buildReceiptRow('Prix du rendez-vous', '${prixRdv.toStringAsFixed(0)} FCFA'),
          ],
          if (totalTtc > 0)
            _buildReceiptRow('Total TTC', '${totalTtc.toStringAsFixed(0)} FCFA', isBold: true),
          if (dateReservation.isNotEmpty)
            _buildReceiptRow('Date de réservation', _formatReceiptDate(dateReservation)),
        ],
      ),
    );
  }

  Widget _buildPrestationServiceReceipt(Map<String, dynamic> recu) {
    final detailsPrestation = recu['details_prestation'] as Map<String, dynamic>?;
    final intervention = recu['intervention'] as Map<String, dynamic>?;
    final prixBase = _parseToNum(recu['prix_base']) ?? 0;
    final prixOptions = _parseToNum(recu['prix_options']) ?? 0;
    final prixTotalHt = _parseToNum(recu['prix_total_ht']) ?? 0;
    final totalTtc = _parseToNum(recu['total_ttc']) ?? 0;
    final dateCommande = recu['date_commande']?.toString() ?? '';

    return Container(
      padding: const EdgeInsets.all(AppDimensions.spacingM),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Détails de la prestation',
            style: AppTextStyles.titleMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: AppDimensions.spacingM),
          if (detailsPrestation != null) ...[
            _buildReceiptRow('Unité de prix', detailsPrestation['unite_prix']?.toString() ?? ''),
            if (detailsPrestation['quantite'] != null)
              _buildReceiptRow('Quantité', detailsPrestation['quantite'].toString()),
            if (detailsPrestation['surface_m2'] != null)
              _buildReceiptRow('Surface', '${detailsPrestation['surface_m2']} m²'),
            if (detailsPrestation['prix_unitaire'] != null)
              _buildReceiptRow('Prix unitaire', '${_parseToNum(detailsPrestation['prix_unitaire'])?.toStringAsFixed(0) ?? 0} FCFA'),
            if (detailsPrestation['options_supplementaires'] != null && 
                detailsPrestation['options_supplementaires'] is List &&
                (detailsPrestation['options_supplementaires'] as List).isNotEmpty) ...[
              const SizedBox(height: AppDimensions.spacingS),
              Text(
                'Options supplémentaires',
                style: AppTextStyles.bodyMedium.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: AppDimensions.spacingS),
              ...(detailsPrestation['options_supplementaires'] as List).map((option) {
                final opt = option as Map<String, dynamic>? ?? {};
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppDimensions.spacingS),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        opt['nom']?.toString() ?? '',
                        style: AppTextStyles.bodySmall,
                      ),
                      Text(
                        '${_parseToNum(opt['prix'])?.toStringAsFixed(0) ?? 0} FCFA',
                        style: AppTextStyles.bodySmall.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ],
          if (intervention != null) ...[
            const SizedBox(height: AppDimensions.spacingS),
            const Divider(),
            const SizedBox(height: AppDimensions.spacingS),
            if (intervention['date_prestation'] != null)
              _buildReceiptRow('Date de prestation', intervention['date_prestation']?.toString() ?? ''),
            if (intervention['heure_debut'] != null && intervention['heure_fin'] != null)
              _buildReceiptRow('Heure', '${intervention['heure_debut']} - ${intervention['heure_fin']}'),
            if (intervention['adresse_intervention'] != null) ...[
              const SizedBox(height: AppDimensions.spacingS),
              _buildAddressInfo(intervention['adresse_intervention'] as Map<String, dynamic>),
            ],
          ],
          if (dateCommande.isNotEmpty)
            _buildReceiptRow('Date de commande', _formatReceiptDate(dateCommande)),
          const SizedBox(height: AppDimensions.spacingM),
          const Divider(),
          const SizedBox(height: AppDimensions.spacingM),
          if (prixBase > 0)
            _buildReceiptRow('Prix de base', '${prixBase.toStringAsFixed(0)} FCFA'),
          if (prixOptions > 0)
            _buildReceiptRow('Options', '${prixOptions.toStringAsFixed(0)} FCFA'),
          _buildReceiptRow('Prix total HT', '${prixTotalHt.toStringAsFixed(0)} FCFA'),
          _buildReceiptRow('Total TTC', '${totalTtc.toStringAsFixed(0)} FCFA', isBold: true),
        ],
      ),
    );
  }

  Widget _buildAbonnementReceipt(Map<String, dynamic> recu) {
    final abonnement = recu['abonnement'] as Map<String, dynamic>? ?? {};
    final prixTotal = _parseToNum(recu['prix_total_abonnement']) ?? 0;
    final totalTtc = _parseToNum(recu['total_ttc']) ?? 0;
    final dateSouscription = recu['date_souscription']?.toString() ?? '';

    return Container(
      padding: const EdgeInsets.all(AppDimensions.spacingM),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Détails de l\'abonnement',
            style: AppTextStyles.titleMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: AppDimensions.spacingM),
          _buildReceiptRow('Type', abonnement['type']?.toString() ?? ''),
          _buildReceiptRow('Durée', '${abonnement['duree_mois'] ?? 0} mois'),
          _buildReceiptRow('Prix mensuel', '${_parseToNum(abonnement['prix_mensuel'])?.toStringAsFixed(0) ?? 0} FCFA'),
          if (abonnement['date_debut'] != null)
            _buildReceiptRow('Date de début', abonnement['date_debut']?.toString() ?? ''),
          if (abonnement['date_fin'] != null)
            _buildReceiptRow('Date de fin', abonnement['date_fin']?.toString() ?? ''),
          if (abonnement['frequence_prestation'] != null)
            _buildReceiptRow('Fréquence', abonnement['frequence_prestation']?.toString() ?? ''),
          if (dateSouscription.isNotEmpty)
            _buildReceiptRow('Date de souscription', _formatReceiptDate(dateSouscription)),
          const SizedBox(height: AppDimensions.spacingM),
          const Divider(),
          const SizedBox(height: AppDimensions.spacingM),
          _buildReceiptRow('Prix total', '${prixTotal.toStringAsFixed(0)} FCFA'),
          _buildReceiptRow('Total TTC', '${totalTtc.toStringAsFixed(0)} FCFA', isBold: true),
        ],
      ),
    );
  }

  Widget _buildPrestationReceipt(Map<String, dynamic> recu) {
    return _buildPrestationServiceReceipt(recu);
  }

  Widget _buildGenericServiceReceipt(Map<String, dynamic> recu) {
    return Container(
      padding: const EdgeInsets.all(AppDimensions.spacingM),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Détails du service',
            style: AppTextStyles.titleMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: AppDimensions.spacingM),
          ...recu.entries.where((entry) => 
            entry.key != 'type_paiement' && 
            entry.value != null &&
            entry.value.toString().isNotEmpty
          ).map((entry) => _buildReceiptRow(
            entry.key,
            entry.value.toString(),
          )),
        ],
      ),
    );
  }

  Widget _buildGenericReceipt(Map<String, dynamic> recu) {
    return Container(
      padding: const EdgeInsets.all(AppDimensions.spacingM),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Détails du paiement',
            style: AppTextStyles.titleMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: AppDimensions.spacingM),
          ...recu.entries.where((entry) => 
            entry.value != null &&
            entry.value.toString().isNotEmpty
          ).map((entry) => _buildReceiptRow(
            entry.key,
            entry.value.toString(),
          )),
        ],
      ),
    );
  }

  Widget _buildReceiptRow(String label, String value, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimensions.spacingS),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              style: AppTextStyles.bodyMedium.copyWith(
                fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
                color: isBold ? AppColors.veryfyBlue : AppColors.textPrimary,
              ),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddressInfo(Map<String, dynamic> address) {
    final parts = <String>[];
    if (address['rue'] != null && address['rue'].toString().isNotEmpty) {
      parts.add(address['rue'].toString());
    }
    if (address['ville'] != null && address['ville'].toString().isNotEmpty) {
      parts.add(address['ville'].toString());
    }
    if (address['commune'] != null && address['commune'].toString().isNotEmpty) {
      parts.add(address['commune'].toString());
    }
    if (address['pays'] != null && address['pays'].toString().isNotEmpty) {
      parts.add(address['pays'].toString());
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Adresse',
          style: AppTextStyles.bodyMedium.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          parts.isEmpty ? 'Non spécifiée' : parts.join(', '),
          style: AppTextStyles.bodySmall.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildLocationInfo(Map<String, dynamic> location) {
    final type = location['type']?.toString() ?? '';
    String locationText = '';
    
    switch (type) {
      case 'domicile':
        locationText = 'À domicile';
        break;
      case 'bureau':
        locationText = 'Au bureau';
        break;
      case 'les_deux':
        locationText = 'Bureau ou Domicile';
        break;
      default:
        locationText = type;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildReceiptRow('Lieu', locationText),
        if (location['adresse'] != null && location['adresse'].toString().isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(left: AppDimensions.spacingM),
            child: Text(
              location['adresse'].toString(),
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
      ],
    );
  }

  String _formatReceiptDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year} à ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return dateString;
    }
  }
}

class _PaymentStatusData {
  final String label;
  final Color color;

  const _PaymentStatusData(this.label, this.color);
}