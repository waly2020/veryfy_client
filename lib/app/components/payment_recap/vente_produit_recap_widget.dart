import 'package:flutter/material.dart';
import '../../styles/colors.dart';
import '../../styles/text_styles.dart';
import '../../styles/dimensions.dart';

/// Widget de récapitulatif pour les services de type vente_produit
/// Permet à l'utilisateur de saisir son adresse de livraison
class VenteProduitRecapWidget extends StatefulWidget {
  final Map<String, dynamic> service;
  final Map<String, dynamic> champs;
  final Function(Map<String, dynamic> adresseLivraison, num montantTotal)
      onConfirm;

  const VenteProduitRecapWidget({
    super.key,
    required this.service,
    required this.champs,
    required this.onConfirm,
  });

  @override
  State<VenteProduitRecapWidget> createState() =>
      _VenteProduitRecapWidgetState();
}

class _VenteProduitRecapWidgetState extends State<VenteProduitRecapWidget> {
  final _formKey = GlobalKey<FormState>();
  final _rueController = TextEditingController();
  final _villeController = TextEditingController();
  final _communeController = TextEditingController();
  final _paysController = TextEditingController();

  bool _livraisonSouhaitee = false;
  num? _fraisLivraison;
  num? _prixUnitaire;
  num? _montantTotal;
  bool _livraisonDisponible = false;

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  void _initializeData() {
    // Récupérer les données du service
    _prixUnitaire = _parseToNum(widget.champs['prix_unitaire']);
    final livraison = widget.champs['livraison'] as Map<String, dynamic>?;
    _livraisonDisponible =
        livraison != null && livraison['disponible'] == true;

    if (_livraisonDisponible && livraison != null) {
      _livraisonSouhaitee = true;
      _fraisLivraison = _parseToNum(livraison['frais_livraison']) ?? 0;
    }

    // Calculer le montant initial
    _updateMontantTotal();
  }

  void _updateMontantTotal() {
    if (_prixUnitaire != null) {
      num total = _prixUnitaire!;
      if (_livraisonSouhaitee &&
          _fraisLivraison != null &&
          _fraisLivraison! > 0) {
        total += _fraisLivraison!;
      }
      setState(() {
        _montantTotal = total;
      });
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

  @override
  void dispose() {
    _rueController.dispose();
    _villeController.dispose();
    _communeController.dispose();
    _paysController.dispose();
    super.dispose();
  }

  void _handleConfirm() {
    if (_livraisonSouhaitee) {
      // Valider le formulaire si la livraison est souhaitée
      if (!_formKey.currentState!.validate()) {
        return;
      }
    }

    Map<String, dynamic>? adresseLivraison;
    if (_livraisonSouhaitee) {
      adresseLivraison = {
        'rue': _rueController.text.trim(),
        'ville': _villeController.text.trim(),
        'commune': _communeController.text.trim(),
        'pays': _paysController.text.trim().isNotEmpty
            ? _paysController.text.trim()
            : 'Bénin',
      };
    }

    widget.onConfirm(adresseLivraison ?? {}, _montantTotal ?? 0);
  }

  @override
  Widget build(BuildContext context) {
    final nomService = widget.service['nom']?.toString() ?? 'Service';
    final description = widget.service['description']?.toString() ?? '';
    final stock = _parseToNum(
      widget.champs['quantite_disponible'] ??
          widget.champs['stock_actuel'],
    );

    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
          // Informations du service
          Container(
            padding: const EdgeInsets.all(AppDimensions.spacingM),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(AppDimensions.radiusM),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.shopping_cart,
                      color: Colors.blue,
                      size: 24,
                    ),
                    const SizedBox(width: AppDimensions.spacingM),
                    Expanded(
                      child: Text(
                        nomService,
                        style: AppTextStyles.bodyMedium.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                if (description.isNotEmpty) ...[
                  const SizedBox(height: AppDimensions.spacingS),
                  Text(
                    description,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: AppDimensions.spacingM),
                const Divider(),
                const SizedBox(height: AppDimensions.spacingM),
                // Stock
                if (stock != null) ...[
                  Row(
                    children: [
                      const Icon(
                        Icons.inventory_2,
                        size: 16,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Stock disponible: ${stock.toStringAsFixed(0)}',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.spacingS),
                ],
                // Livraison disponible
                if (_livraisonDisponible) ...[
                  Row(
                    children: [
                      const Icon(
                        Icons.local_shipping,
                        size: 16,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          'Livraison disponible',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.spacingM),
                ],
                // Prix unitaire
                if (_prixUnitaire != null) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Prix unitaire',
                        style: AppTextStyles.bodyMedium.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '${_prixUnitaire!.toStringAsFixed(0)} FCFA',
                        style: AppTextStyles.bodyMedium.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.veryfyBlue,
                        ),
                      ),
                    ],
                  ),
                ],
                // Frais de livraison
                if (_livraisonSouhaitee &&
                    _fraisLivraison != null &&
                    _fraisLivraison! > 0) ...[
                  const SizedBox(height: AppDimensions.spacingS),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Frais de livraison',
                        style: AppTextStyles.bodyMedium.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '${_fraisLivraison!.toStringAsFixed(0)} FCFA',
                        style: AppTextStyles.bodyMedium.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.veryfyBlue,
                        ),
                      ),
                    ],
                  ),
                ],
                // Montant total
                if (_montantTotal != null && _montantTotal! > 0) ...[
                  const SizedBox(height: AppDimensions.spacingS),
                  const Divider(),
                  const SizedBox(height: AppDimensions.spacingS),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Montant total',
                        style: AppTextStyles.bodyMedium.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${_montantTotal!.toStringAsFixed(0)} FCFA',
                        style: AppTextStyles.bodyMedium.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.veryfyBlue,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppDimensions.spacingL),
          // Formulaire d'adresse de livraison
          if (_livraisonDisponible) ...[
            Container(
              padding: const EdgeInsets.all(AppDimensions.spacingM),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                border: Border.all(color: AppColors.border),
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Checkbox(
                          value: _livraisonSouhaitee,
                          onChanged: (value) {
                            setState(() {
                              _livraisonSouhaitee = value ?? false;
                              _updateMontantTotal();
                            });
                          },
                        ),
                        Expanded(
                          child: Text(
                            'Je souhaite une livraison',
                            style: AppTextStyles.bodyMedium.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (_livraisonSouhaitee) ...[
                      const SizedBox(height: AppDimensions.spacingM),
                      const Divider(),
                      const SizedBox(height: AppDimensions.spacingM),
                      Text(
                        'Adresse de livraison',
                        style: AppTextStyles.bodyMedium.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: AppDimensions.spacingM),
                      // Rue
                      TextFormField(
                        controller: _rueController,
                        decoration: InputDecoration(
                          labelText: 'Rue *',
                          hintText: 'Ex: 123 Avenue de la Paix',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(
                              AppDimensions.radiusM,
                            ),
                          ),
                        ),
                        validator: (value) {
                          if (_livraisonSouhaitee &&
                              (value == null || value.trim().isEmpty)) {
                            return 'La rue est obligatoire';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppDimensions.spacingM),
                      // Ville
                      TextFormField(
                        controller: _villeController,
                        decoration: InputDecoration(
                          labelText: 'Ville *',
                          hintText: 'Ex: Cotonou',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(
                              AppDimensions.radiusM,
                            ),
                          ),
                        ),
                        validator: (value) {
                          if (_livraisonSouhaitee &&
                              (value == null || value.trim().isEmpty)) {
                            return 'La ville est obligatoire';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppDimensions.spacingM),
                      // Commune
                      TextFormField(
                        controller: _communeController,
                        decoration: InputDecoration(
                          labelText: 'Commune',
                          hintText: 'Ex: 6e arrondissement',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(
                              AppDimensions.radiusM,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppDimensions.spacingM),
                      // Pays
                      TextFormField(
                        controller: _paysController,
                        decoration: InputDecoration(
                          labelText: 'Pays',
                          hintText: 'Ex: Bénin',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(
                              AppDimensions.radiusM,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppDimensions.spacingL),
          ],
          // Boutons d'action
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppDimensions.spacingM,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusM,
                      ),
                    ),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  child: Text(
                    'Annuler',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppDimensions.spacingM),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: _handleConfirm,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.veryfyBlue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      vertical: AppDimensions.spacingM,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusM,
                      ),
                    ),
                  ),
                  child: const Text('Payer maintenant'),
                ),
              ),
            ],
          ),
        ],
        ),
      ),
    );
  }
}
