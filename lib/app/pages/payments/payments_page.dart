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

  List<Map<String, dynamic>> _payments = [];
  bool _isLoading = true;
  bool _isRefreshing = false;
  String? _errorMessage;
  int _currentPage = 1;

  @override
  void initState() {
    super.initState();
    _loadPayments();
  }

  Future<void> _loadPayments({bool isRefresh = false}) async {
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
        perPage: 20,
      );

      if (!mounted) return;
      setState(() {
        _payments = (result['paiements'] as List<dynamic>?)
                ?.map((p) => p as Map<String, dynamic>)
                .toList() ?? [];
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
            color: Colors.black.withOpacity(0.05),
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
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppDimensions.screenPadding),
      itemCount: _payments.length,
      itemBuilder: (context, index) {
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
            color: Colors.black.withOpacity(0.03),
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
                        color: _getPaymentTypeColor(typePaiement).withOpacity(0.1),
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
                        color: statusData.color.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(AppDimensions.radiusL),
                        border: Border.all(
                          color: statusData.color.withOpacity(0.3),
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
                        onPressed: () {
                          // TODO: Afficher le reçu
                        },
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
}

class _PaymentStatusData {
  final String label;
  final Color color;

  const _PaymentStatusData(this.label, this.color);
}