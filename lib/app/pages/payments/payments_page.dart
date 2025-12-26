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
        // Pagination disponible dans result['pagination'] si nécessaire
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
          backgroundColor: Colors.red,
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
          backgroundColor: Colors.red,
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
            'Mes paiements',
            style: AppTextStyles.titleLarge.copyWith(fontWeight: FontWeight.bold),
          ),
          const Spacer(),
          IconButton(
            onPressed: _isRefreshing ? null : () => _loadPayments(isRefresh: true),
            icon: _isRefreshing
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.primary,
                    ),
                  )
                : const Icon(Icons.refresh, color: AppColors.textPrimary),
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
                  const Icon(Icons.account_balance_wallet, size: 80, color: AppColors.textSecondary),
                  const SizedBox(height: AppDimensions.spacingM),
                  Text(
                    _errorMessage ?? 'Aucun paiement enregistré',
                    style: AppTextStyles.titleMedium.copyWith(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: AppDimensions.spacingS),
                  Text(
                    'Vos paiements apparaîtront ici une fois effectués.',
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
    String description = payment['description']?.toString() ?? 'Paiement';
    final service = payment['service'] as Map<String, dynamic>?;
    final demande = payment['demande'] as Map<String, dynamic>?;
    final entreprise = payment['entreprise'] as Map<String, dynamic>?;
    
    if (typePaiement == 'service' && service != null) {
      description = service['nom']?.toString() ?? description;
    } else if (typePaiement == 'demande_agent' && demande != null) {
      description = demande['titre']?.toString() ?? description;
    }

    final statusData = _getStatusData(status);

    return Container(
      margin: const EdgeInsets.only(bottom: AppDimensions.spacingM),
      padding: const EdgeInsets.all(AppDimensions.spacingM),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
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
                  description,
                  style: AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.bold),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AppDimensions.spacingS),
              if (statusData.label.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusData.color.withOpacity(0.1),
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
            '${amount.toStringAsFixed(0)} FCFA',
            style: AppTextStyles.titleMedium.copyWith(color: AppColors.primary),
          ),
          const SizedBox(height: AppDimensions.spacingS),
          Row(
            children: [
              Icon(Icons.receipt_long, size: 14, color: AppColors.textSecondary),
              const SizedBox(width: 4),
              Text(
                identifier,
                style: AppTextStyles.bodySmall,
              ),
              const Spacer(),
              Icon(Icons.calendar_today, size: 14, color: AppColors.textSecondary),
              const SizedBox(width: 4),
              Text(
                date.isNotEmpty ? _formatDate(date) : 'Date inconnue',
                style: AppTextStyles.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.spacingS),
          // Type de paiement et entreprise
          if (typePaiement.isNotEmpty || entreprise != null) ...[
            Row(
              children: [
                Icon(
                  typePaiement == 'service' 
                    ? Icons.shopping_cart 
                    : typePaiement == 'demande_agent'
                      ? Icons.support_agent
                      : Icons.payment,
                  size: 14,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    typePaiement == 'service' 
                      ? 'Service'
                      : typePaiement == 'demande_agent'
                        ? 'Demande d\'agent'
                        : typePaiement,
                    style: AppTextStyles.bodySmall,
                  ),
                ),
                if (entreprise != null)
                  Text(
                    entreprise['nom']?.toString() ?? '',
                    style: AppTextStyles.bodySmall.copyWith(
                      fontWeight: FontWeight.w500,
                      color: AppColors.primary,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppDimensions.spacingS),
          ],
          // Méthode de paiement
          Row(
            children: [
              Icon(Icons.payments_outlined, size: 14, color: AppColors.textSecondary),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  method != 'null' && method.isNotEmpty 
                    ? 'Méthode : $method'
                    : 'Méthode non spécifiée',
                  style: AppTextStyles.bodySmall,
                ),
              ),
              if (statusData.label == 'Payé' || statusData.label == 'Remboursé')
                TextButton(
                  onPressed: () {
                    // TODO: afficher le reçu
                  },
                  child: Text(
                    'Voir le reçu',
                    style: AppTextStyles.link.copyWith(color: AppColors.primary),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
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
        return _PaymentStatusData('Payé', Colors.green);
      case 'en_attente':
      case 'pending':
        return _PaymentStatusData('En attente', Colors.orange);
      case 'remboursé':
      case 'rembourse':
      case 'refund':
        return _PaymentStatusData('Remboursé', Colors.blue);
      case 'echoue':
      case 'échoué':
      case 'failed':
      case 'refuse':
      case 'refusé':
        return _PaymentStatusData('Refusé', Colors.red);
      case 'annule':
      case 'annulé':
      case 'cancelled':
        return _PaymentStatusData('Annulé', Colors.grey);
      default:
        return _PaymentStatusData(status, AppColors.textSecondary);
    }
  }

  String _formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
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


