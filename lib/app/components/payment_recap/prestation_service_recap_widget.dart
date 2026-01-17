import 'package:flutter/material.dart';
import '../../styles/colors.dart';
import '../../styles/text_styles.dart';
import '../../styles/dimensions.dart';

/// Widget de récapitulatif pour les services de type prestation_service
/// Permet à l'utilisateur de sélectionner un jour/horaire et saisir l'adresse d'intervention
class PrestationServiceRecapWidget extends StatefulWidget {
  final Map<String, dynamic> service;
  final Map<String, dynamic> champs;
  final num montantTotal;
  final Function(String jour, Map<String, dynamic> creneau, Map<String, dynamic> adresseIntervention) onConfirm;
  final VoidCallback onCancel;

  const PrestationServiceRecapWidget({
    super.key,
    required this.service,
    required this.champs,
    required this.montantTotal,
    required this.onConfirm,
    required this.onCancel,
  });

  @override
  State<PrestationServiceRecapWidget> createState() =>
      _PrestationServiceRecapWidgetState();
}

class _PrestationServiceRecapWidgetState
    extends State<PrestationServiceRecapWidget> {
  final _formKey = GlobalKey<FormState>();
  final _rueController = TextEditingController();
  final _villeController = TextEditingController();
  final _communeController = TextEditingController();
  final _paysController = TextEditingController();
  
  String? _selectedJour;
  Map<String, dynamic>? _selectedCreneau;

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  void _initializeData() {
    // Initialiser le pays par défaut
    _paysController.text = 'Gabon';
    
    // Récupérer les jours de prestation disponibles
    final joursPrestation = widget.champs['jours_prestation'] as List?;
    if (joursPrestation != null && joursPrestation.isNotEmpty) {
      // Trouver le premier jour disponible
      for (var jourData in joursPrestation) {
        if (jourData is Map<String, dynamic>) {
          final disponible = jourData['disponible'] == true;
          final horaires = jourData['horaires'] as List?;
          if (disponible && horaires != null && horaires.isNotEmpty) {
            _selectedJour = jourData['jour']?.toString();
            // Sélectionner automatiquement le premier créneau
            if (horaires.isNotEmpty) {
              final premierCreneau = horaires.first;
              if (premierCreneau is Map<String, dynamic>) {
                _selectedCreneau = premierCreneau;
              }
            }
            break;
          }
        }
      }
    }
  }

  @override
  void dispose() {
    _rueController.dispose();
    _villeController.dispose();
    _communeController.dispose();
    _paysController.dispose();
    super.dispose();
  }

  String _getJourLabel(String jour) {
    final joursMap = {
      'lundi': 'Lundi',
      'mardi': 'Mardi',
      'mercredi': 'Mercredi',
      'jeudi': 'Jeudi',
      'vendredi': 'Vendredi',
      'samedi': 'Samedi',
      'dimanche': 'Dimanche',
    };
    return joursMap[jour.toLowerCase()] ?? jour;
  }

  void _handleConfirm() {
    if (_selectedJour == null || _selectedCreneau == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez sélectionner un jour et un horaire'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Construire l'adresse d'intervention
    final adresseIntervention = {
      'rue': _rueController.text.trim(),
      'ville': _villeController.text.trim(),
      'commune': _communeController.text.trim(),
      'pays': _paysController.text.trim().isNotEmpty
          ? _paysController.text.trim()
          : 'Gabon',
    };

    widget.onConfirm(
      _selectedJour!,
      _selectedCreneau!,
      adresseIntervention,
    );
  }

  @override
  Widget build(BuildContext context) {
    final joursPrestation = widget.champs['jours_prestation'] as List? ?? [];
    final unitePrix = widget.champs['unite_prix']?.toString() ?? 'forfait';

    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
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
                    Text(
                      widget.service['nom']?.toString() ?? 'Service',
                      style: AppTextStyles.bodyMedium.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (widget.service['description']?.toString() != null &&
                        widget.service['description'].toString().isNotEmpty) ...[
                      const SizedBox(height: AppDimensions.spacingS),
                      Text(
                        widget.service['description'].toString(),
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppDimensions.spacingM),
                    const Divider(),
                    const SizedBox(height: AppDimensions.spacingM),
                    // Prix
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Prix',
                          style: AppTextStyles.bodyMedium.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '${widget.montantTotal.toStringAsFixed(0)} FCFA',
                          style: AppTextStyles.bodyMedium.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppColors.veryfyBlue,
                          ),
                        ),
                      ],
                    ),
                    if (unitePrix != 'forfait') ...[
                      const SizedBox(height: AppDimensions.spacingS),
                      Text(
                        'Unité: $unitePrix',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppDimensions.spacingL),
              
              // Sélection du jour et horaire
              Text(
                'Sélectionner un horaire *',
                style: AppTextStyles.bodyMedium.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppDimensions.spacingM),
              
              if (joursPrestation.isEmpty)
                Container(
                  padding: const EdgeInsets.all(AppDimensions.spacingM),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.info_outline,
                        color: AppColors.textSecondary,
                        size: 20,
                      ),
                      const SizedBox(width: AppDimensions.spacingS),
                      Expanded(
                        child: Text(
                          'Aucun horaire disponible',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else
                ...joursPrestation.map((jourData) {
                  if (jourData is! Map<String, dynamic>) return const SizedBox.shrink();
                  
                  final jour = jourData['jour']?.toString() ?? '';
                  final disponible = jourData['disponible'] == true;
                  final horaires = jourData['horaires'] as List? ?? [];
                  final isSelected = _selectedJour != null &&
                      _selectedJour!.toLowerCase() == jour.toLowerCase();

                  return GestureDetector(
                    key: ValueKey('jour_$jour'),
                    behavior: HitTestBehavior.opaque,
                    onTap: disponible && horaires.isNotEmpty
                        ? () {
                            setState(() {
                              _selectedJour = jour;
                              // Sélectionner automatiquement le premier créneau du jour
                              if (horaires.isNotEmpty) {
                                final premierCreneau = horaires.first;
                                if (premierCreneau is Map<String, dynamic>) {
                                  _selectedCreneau = premierCreneau;
                                }
                              }
                            });
                          }
                        : null,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: AppDimensions.spacingM),
                      padding: const EdgeInsets.all(AppDimensions.spacingM),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.veryfyBlue.withValues(alpha: 0.1)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.veryfyBlue
                              : AppColors.border,
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              if (isSelected)
                                const Icon(
                                  Icons.check_circle,
                                  color: AppColors.veryfyBlue,
                                  size: 20,
                                )
                              else
                                Container(
                                  width: 20,
                                  height: 20,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: disponible
                                          ? AppColors.border
                                          : AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                              const SizedBox(width: AppDimensions.spacingM),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          _getJourLabel(jour),
                                          style: AppTextStyles.bodyMedium.copyWith(
                                            fontWeight: isSelected
                                                ? FontWeight.bold
                                                : FontWeight.w600,
                                            color: isSelected
                                                ? AppColors.veryfyBlue
                                                : (disponible
                                                      ? AppColors.textPrimary
                                                      : AppColors.textSecondary),
                                            fontSize: isSelected ? 15 : 14,
                                          ),
                                        ),
                                        const SizedBox(width: AppDimensions.spacingS),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: disponible
                                                ? AppColors.success.withValues(alpha: 0.1)
                                                : AppColors.error.withValues(alpha: 0.1),
                                            borderRadius: BorderRadius.circular(
                                              AppDimensions.radiusS,
                                            ),
                                          ),
                                          child: Text(
                                            disponible ? 'Disponible' : 'Indisponible',
                                            style: AppTextStyles.bodySmall.copyWith(
                                              color: disponible
                                                  ? AppColors.success
                                                  : AppColors.error,
                                              fontSize: 10,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (horaires.isNotEmpty) ...[
                                      const SizedBox(height: AppDimensions.spacingS),
                                      Wrap(
                                        spacing: AppDimensions.spacingS,
                                        runSpacing: AppDimensions.spacingS,
                                        children: horaires.map((horaire) {
                                          if (horaire is! Map<String, dynamic>) {
                                            return const SizedBox.shrink();
                                          }
                                          final debut = horaire['debut']?.toString() ?? '';
                                          final fin = horaire['fin']?.toString() ?? '';
                                          final creneauText = '$debut - $fin';
                                          final isCreneauSelected = isSelected &&
                                              _selectedCreneau != null &&
                                              _selectedCreneau!['debut']?.toString() == debut &&
                                              _selectedCreneau!['fin']?.toString() == fin;

                                          return GestureDetector(
                                            onTap: isSelected
                                                ? () {
                                                    setState(() {
                                                      _selectedCreneau = horaire;
                                                    });
                                                  }
                                                : null,
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: AppDimensions.spacingM,
                                                vertical: AppDimensions.spacingS,
                                              ),
                                              decoration: BoxDecoration(
                                                color: isCreneauSelected
                                                    ? AppColors.veryfyBlue
                                                    : (isSelected
                                                          ? AppColors.veryfyBlue.withValues(alpha: 0.1)
                                                          : AppColors.background),
                                                borderRadius: BorderRadius.circular(
                                                  AppDimensions.radiusS,
                                                ),
                                                border: Border.all(
                                                  color: isCreneauSelected
                                                      ? AppColors.veryfyBlue
                                                      : AppColors.border,
                                                ),
                                              ),
                                              child: Text(
                                                creneauText,
                                                style: AppTextStyles.bodySmall.copyWith(
                                                  color: isCreneauSelected
                                                      ? Colors.white
                                                      : AppColors.textPrimary,
                                                  fontWeight: isCreneauSelected
                                                      ? FontWeight.bold
                                                      : FontWeight.normal,
                                                ),
                                              ),
                                            ),
                                          );
                                        }).toList(),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              
              const SizedBox(height: AppDimensions.spacingL),
              
              // Adresse d'intervention
              Text(
                'Adresse d\'intervention *',
                style: AppTextStyles.bodyMedium.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppDimensions.spacingM),
              TextFormField(
                controller: _rueController,
                decoration: InputDecoration(
                  labelText: 'Rue / Adresse *',
                  hintText: 'Ex: 123 Avenue de la République',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                  ),
                  filled: true,
                  fillColor: Colors.white,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'La rue est requise';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppDimensions.spacingM),
              TextFormField(
                controller: _villeController,
                decoration: InputDecoration(
                  labelText: 'Ville *',
                  hintText: 'Ex: Libreville',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                  ),
                  filled: true,
                  fillColor: Colors.white,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'La ville est requise';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppDimensions.spacingM),
              TextFormField(
                controller: _communeController,
                decoration: InputDecoration(
                  labelText: 'Commune (optionnel)',
                  hintText: 'Ex: Akanda',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                  ),
                  filled: true,
                  fillColor: Colors.white,
                ),
              ),
              const SizedBox(height: AppDimensions.spacingM),
              TextFormField(
                controller: _paysController,
                decoration: InputDecoration(
                  labelText: 'Pays',
                  hintText: 'Ex: Gabon',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                  ),
                  filled: true,
                  fillColor: Colors.white,
                ),
              ),
              const SizedBox(height: AppDimensions.spacingXL),
              
              // Montant total
              Container(
                padding: const EdgeInsets.all(AppDimensions.spacingM),
                decoration: BoxDecoration(
                  color: AppColors.veryfyBlue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Montant total',
                      style: AppTextStyles.bodyMedium.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '${widget.montantTotal.toStringAsFixed(0)} FCFA',
                      style: AppTextStyles.titleMedium.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.veryfyBlue,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppDimensions.spacingL),
              
              // Boutons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: widget.onCancel,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppDimensions.spacingM,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppDimensions.radiusM),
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
                          borderRadius:
                              BorderRadius.circular(AppDimensions.radiusM),
                        ),
                      ),
                      child: Text(
                        'Commander maintenant',
                        style: AppTextStyles.bodyMedium,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
