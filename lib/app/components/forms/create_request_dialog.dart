import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

import '../../services/request_service.dart';
import '../../services/session_manager.dart';
import '../../services/api_client.dart';
import '../../styles/colors.dart';
import '../../styles/text_styles.dart';
import '../../styles/dimensions.dart';

class CreateRequestDialog extends StatefulWidget {
  final VoidCallback onRequestCreated;
  final String? title;
  final String defaultType;
  final int? defaultEntrepriseId;
  final int? defaultTacheId;

  const CreateRequestDialog({
    super.key,
    required this.onRequestCreated,
    this.title,
    this.defaultType = 'enrollement',
    this.defaultEntrepriseId,
    this.defaultTacheId,
  });

  @override
  State<CreateRequestDialog> createState() => _CreateRequestDialogState();

  /// Méthode statique pour afficher le formulaire dans une modal
  static Future<bool?> show(
    BuildContext context, {
    VoidCallback? onRequestCreated,
    String? title,
    String? defaultType,
    int? defaultEntrepriseId,
    int? defaultTacheId,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      isDismissible: true,
      enableDrag: true,
      builder: (context) => CreateRequestDialog(
        onRequestCreated: onRequestCreated ?? () {},
        title: title,
        defaultType: defaultType ?? 'enrollement',
        defaultEntrepriseId: defaultEntrepriseId,
        defaultTacheId: defaultTacheId,
      ),
    );
  }
}

class _CreateRequestDialogState extends State<CreateRequestDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titreController = TextEditingController();
  final _descriptionController = TextEditingController();
  final RequestService _requestService = RequestService();

  late String _selectedType;
  String _selectedPriorite = 'Normale';
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _selectedType = widget.defaultType;
  }

  @override
  void dispose() {
    _titreController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _buildContent(context);
  }

  Widget _buildContent(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(AppDimensions.radiusL),
            topRight: Radius.circular(AppDimensions.radiusL),
          ),
        ),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // En-tête
              Container(
                padding: const EdgeInsets.all(AppDimensions.screenPadding),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: AppColors.border),
                  ),
                ),
                child: Row(
                  children: [
                    Text(
                      widget.title ?? 'Nouvelle Demande',
                      style: AppTextStyles.titleLarge.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              // Contenu
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppDimensions.screenPadding),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Type de demande
                      Text(
                        'Type de demande',
                        style: AppTextStyles.bodyMedium.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: AppDimensions.spacingS),
                      Wrap(
                        spacing: AppDimensions.spacingS,
                        runSpacing: AppDimensions.spacingS,
                        children: ['intervention', 'enrollement', 'support'].map((type) {
                          final isSelected = _selectedType == type;
                          final labels = {
                            'intervention': 'Intervention',
                            'enrollement': 'Enrôlement',
                            'support': 'Support',
                          };
                          return GestureDetector(
                            onTap: () {
                              setState(() {
                                _selectedType = type;
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppDimensions.spacingM,
                                vertical: AppDimensions.spacingS,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected ? AppColors.primary : Colors.white,
                                borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                                border: Border.all(
                                  color: isSelected ? AppColors.primary : AppColors.border,
                                ),
                              ),
                              child: Text(
                                labels[type]!,
                                style: AppTextStyles.bodyMedium.copyWith(
                                  color: isSelected ? Colors.white : AppColors.textPrimary,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: AppDimensions.spacingL),
                      // Titre
                      TextFormField(
                        controller: _titreController,
                        decoration: InputDecoration(
                          labelText: 'Titre',
                          hintText: 'Ex: Besoin d\'un agent pour ma prestation',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Le titre est requis';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppDimensions.spacingL),
                      // Description
                      TextFormField(
                        controller: _descriptionController,
                        maxLines: 5,
                        decoration: InputDecoration(
                          labelText: 'Description',
                          hintText: 'Décrivez votre demande en détail...',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'La description est requise';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppDimensions.spacingL),
                      // Priorité
                      Text(
                        'Priorité',
                        style: AppTextStyles.bodyMedium.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: AppDimensions.spacingS),
                      Wrap(
                        spacing: AppDimensions.spacingS,
                        runSpacing: AppDimensions.spacingS,
                        children: ['Faible', 'Normale', 'Moyenne', 'Haute', 'Urgente'].map((priorite) {
                          final isSelected = _selectedPriorite == priorite;
                          return GestureDetector(
                            onTap: () {
                              setState(() {
                                _selectedPriorite = priorite;
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppDimensions.spacingM,
                                vertical: AppDimensions.spacingS,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected ? AppColors.primary : Colors.white,
                                borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                                border: Border.all(
                                  color: isSelected ? AppColors.primary : AppColors.border,
                                ),
                              ),
                              child: Text(
                                priorite,
                                style: AppTextStyles.bodyMedium.copyWith(
                                  color: isSelected ? Colors.white : AppColors.textPrimary,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ),
              // Bouton de soumission
              Container(
                padding: const EdgeInsets.all(AppDimensions.screenPadding),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border(
                    top: BorderSide(color: AppColors.border),
                  ),
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isSubmitting ? null : _handleSubmit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: AppDimensions.spacingM),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                      ),
                    ),
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Text(
                            'Créer la demande',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final user = await SessionManager.getUser();
      final clientId = user?['id'] as int?;

      if (clientId == null) {
        if (!mounted) return;
        setState(() {
          _isSubmitting = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Impossible de récupérer votre session. Veuillez vous reconnecter.'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      final prioriteValue = _selectedPriorite.toLowerCase();

      const statutValue = 'en_attente';

      debugPrint('[CreateRequestDialog] Creating request with payload: '
          '{client_id: $clientId, titre: ${_titreController.text.trim()}, '
          'type: $_selectedType, priorite: $prioriteValue, statut: $statutValue, '
          'entreprise_id: ${widget.defaultEntrepriseId}, tache_id: ${widget.defaultTacheId}}');

      await _requestService.createClientRequest(
        clientId: clientId,
        titre: _titreController.text.trim(),
        description: _descriptionController.text.trim(),
        typeDemande: _selectedType,
        priorite: prioriteValue,
        statut: statutValue,
        entrepriseId: widget.defaultEntrepriseId,
        tacheId: widget.defaultTacheId,
      );

      if (!mounted) return;

      widget.onRequestCreated();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Demande créée avec succès'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
      });
      debugPrint('[CreateRequestDialog] ApiException: ${e.message} | body: ${e.body}');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: Colors.red,
        ),
      );
    } catch (e, stack) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
      });
      debugPrint('[CreateRequestDialog] Unexpected error: $e');
      debugPrint(stack.toString());
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Une erreur inattendue est survenue.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}

