import 'package:flutter/material.dart';

import '../../components/common/app_drawer.dart';
import '../../services/auth_service.dart';
import '../../services/api_client.dart';
import '../../services/session_manager.dart';
import '../../styles/colors.dart';
import '../../styles/design_patterns.dart';
import '../../styles/dimensions.dart';
import '../../styles/text_styles.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final AuthService _authService = AuthService();
  Map<String, dynamic>? _user;
  bool _isLoggingOut = false;

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    final user = await SessionManager.getUser();
    if (!mounted) return;
    setState(() {
      _user = user;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      drawer: const AppDrawer(),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              _buildHeader(),
              const SizedBox(height: AppDimensions.spacingXL),
              _buildActions(),
              const SizedBox(height: AppDimensions.spacingXL),
            ],
          ),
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
      child: Column(
        children: [
          Text(
            'Mon Profil',
            style: AppTextStyles.titleLarge.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: AppDimensions.spacingL),
          CircleAvatar(
            radius: 50,
            backgroundImage: NetworkImage(PlaceholderImages.getProfileImage(0)),
            onBackgroundImageError: (_, __) {},
            backgroundColor: AppColors.background,
            child: Icon(
              Icons.person,
              size: 50,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppDimensions.spacingM),
          Text(
            _formatName(),
            style: AppTextStyles.titleLarge.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: AppDimensions.spacingS),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.phone,
                size: 16,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: AppDimensions.spacingS),
              Text(
                _user?['telephone']?.toString().trim().isNotEmpty == true
                    ? _user!['telephone'].toString()
                    : 'Téléphone non renseigné',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.spacingS),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.email,
                size: 16,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: AppDimensions.spacingS),
              Text(
                _user?['email']?.toString() ?? 'email non défini',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActions() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppDimensions.screenPadding),
      child: Column(
        children: [
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => _showEditProfileDialog(context),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.spacingXL,
                  vertical: AppDimensions.spacingM,
                ),
                side: BorderSide(color: AppColors.veryfyBlue),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                ),
              ),
              child: Text(
                'Modifier mon profil',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.veryfyBlue,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppDimensions.spacingM),
          _buildMenuItem(
            'Déconnexion',
            Icons.logout,
            _handleLogout,
            isDestructive: true,
          ),
        ],
      ),
    );
  }

  Widget _buildMenuItem(String title, IconData icon, VoidCallback onTap, {bool isDestructive = false}) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppDimensions.spacingS),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        leading: Icon(
          icon,
          color: isDestructive ? AppColors.error : AppColors.textPrimary,
        ),
        title: Text(
          title,
          style: AppTextStyles.bodyMedium.copyWith(
            color: isDestructive ? AppColors.error : AppColors.textPrimary,
          ),
        ),
        trailing: isDestructive && _isLoggingOut
            ? SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: isDestructive ? AppColors.error : AppColors.veryfyBlue,
                ),
              )
            : Icon(
                Icons.chevron_right,
                color: AppColors.textSecondary,
              ),
        onTap: isDestructive && _isLoggingOut ? null : onTap,
      ),
    );
  }

  Future<void> _handleLogout() async {
    if (_isLoggingOut) return;

    setState(() {
      _isLoggingOut = true;
    });

    try {
      debugPrint('[ProfilePage] Déconnexion en cours');
      await _authService.logout();
      if (!mounted) return;
      debugPrint('[ProfilePage] Déconnexion réussie');
      Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
    } on ApiException catch (e) {
      if (!mounted) return;
      debugPrint('[ProfilePage] ApiException pendant la déconnexion: ${e.message}');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: AppColors.error,
        ),
      );
    } catch (e) {
      if (!mounted) {
        return;
      }
      debugPrint('[ProfilePage] Erreur inattendue pendant la déconnexion: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Une erreur inattendue est survenue lors de la déconnexion.'),
          backgroundColor: AppColors.error,
        ),
      );
    }
    
    if (!mounted) return;
    setState(() {
      _isLoggingOut = false;
    });
  }

  void _showEditProfileDialog(BuildContext context) {
    if (_user == null) return;

    final clientId = _user!['id'] as int?;
    if (clientId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Impossible de récupérer votre ID utilisateur'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final nomController = TextEditingController(text: _user!['nom']?.toString() ?? '');
    final prenomController = TextEditingController(text: _user!['prenom']?.toString() ?? '');
    final emailController = TextEditingController(text: _user!['email']?.toString() ?? '');
    final telephoneController = TextEditingController(text: _user!['telephone']?.toString() ?? '');
    final adresseController = TextEditingController(text: _user!['adresse']?.toString() ?? '');
    final villeController = TextEditingController(text: _user!['ville']?.toString() ?? '');
    final passwordController = TextEditingController();
    final passwordConfirmationController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        bool isSubmitting = false;

        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
              child: Container(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.9,
                ),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(AppDimensions.radiusL),
                    topRight: Radius.circular(AppDimensions.radiusL),
                  ),
                ),
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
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
                              'Modifier mon profil',
                              style: AppTextStyles.titleLarge.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const Spacer(),
                            IconButton(
                              onPressed: isSubmitting ? null : () => Navigator.pop(sheetContext),
                              icon: const Icon(Icons.close),
                            ),
                          ],
                        ),
                      ),
                      Flexible(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(AppDimensions.screenPadding),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              TextFormField(
                                controller: nomController,
                                decoration: const InputDecoration(
                                  labelText: 'Nom',
                                  border: OutlineInputBorder(),
                                ),
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Le nom est requis';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: AppDimensions.spacingM),
                              TextFormField(
                                controller: prenomController,
                                decoration: const InputDecoration(
                                  labelText: 'Prénom',
                                  border: OutlineInputBorder(),
                                ),
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Le prénom est requis';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: AppDimensions.spacingM),
                              TextFormField(
                                controller: emailController,
                                decoration: const InputDecoration(
                                  labelText: 'Email',
                                  border: OutlineInputBorder(),
                                ),
                                keyboardType: TextInputType.emailAddress,
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'L\'email est requis';
                                  }
                                  if (!value.contains('@')) {
                                    return 'Email invalide';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: AppDimensions.spacingM),
                              TextFormField(
                                controller: telephoneController,
                                decoration: const InputDecoration(
                                  labelText: 'Téléphone',
                                  border: OutlineInputBorder(),
                                ),
                                keyboardType: TextInputType.phone,
                              ),
                              const SizedBox(height: AppDimensions.spacingM),
                              TextFormField(
                                controller: adresseController,
                                decoration: const InputDecoration(
                                  labelText: 'Adresse',
                                  border: OutlineInputBorder(),
                                ),
                                maxLines: 2,
                              ),
                              const SizedBox(height: AppDimensions.spacingM),
                              TextFormField(
                                controller: villeController,
                                decoration: const InputDecoration(
                                  labelText: 'Ville',
                                  border: OutlineInputBorder(),
                                ),
                              ),
                              const SizedBox(height: AppDimensions.spacingL),
                              const Divider(),
                              const SizedBox(height: AppDimensions.spacingM),
                              Text(
                                'Changer le mot de passe (optionnel)',
                                style: AppTextStyles.bodyMedium.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: AppDimensions.spacingM),
                              TextFormField(
                                controller: passwordController,
                                decoration: const InputDecoration(
                                  labelText: 'Nouveau mot de passe',
                                  border: OutlineInputBorder(),
                                ),
                                obscureText: true,
                                validator: (value) {
                                  if (value != null && value.isNotEmpty && value.length < 8) {
                                    return 'Le mot de passe doit contenir au moins 8 caractères';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: AppDimensions.spacingM),
                              TextFormField(
                                controller: passwordConfirmationController,
                                decoration: const InputDecoration(
                                  labelText: 'Confirmer le nouveau mot de passe',
                                  border: OutlineInputBorder(),
                                ),
                                obscureText: true,
                                validator: (value) {
                                  if (passwordController.text.isNotEmpty) {
                                    if (value == null || value != passwordController.text) {
                                      return 'Les mots de passe ne correspondent pas';
                                    }
                                  }
                                  return null;
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(AppDimensions.screenPadding),
                        decoration: BoxDecoration(
                          border: Border(
                            top: BorderSide(color: AppColors.border),
                          ),
                        ),
                        child: SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: isSubmitting
                                ? null
                                : () async {
                                    if (!formKey.currentState!.validate()) {
                                      return;
                                    }

                                    setModalState(() {
                                      isSubmitting = true;
                                    });

                                    try {
                                      await _authService.updateClient(
                                        clientId: clientId,
                                        nom: nomController.text.trim(),
                                        prenom: prenomController.text.trim(),
                                        email: emailController.text.trim(),
                                        telephone: telephoneController.text.trim().isEmpty
                                            ? null
                                            : telephoneController.text.trim(),
                                        adresse: adresseController.text.trim().isEmpty
                                            ? null
                                            : adresseController.text.trim(),
                                        ville: villeController.text.trim().isEmpty
                                            ? null
                                            : villeController.text.trim(),
                                        password: passwordController.text.trim().isEmpty
                                            ? null
                                            : passwordController.text.trim(),
                                        passwordConfirmation:
                                            passwordConfirmationController.text.trim().isEmpty
                                                ? null
                                                : passwordConfirmationController.text.trim(),
                                      );

                                      if (!mounted) return;
                                      Navigator.pop(sheetContext);
                                      await _loadUser();
                                      if (!mounted) return;
                                      final contextForSnackBar = this.context;
                                      if (!mounted) return;
                                      ScaffoldMessenger.of(contextForSnackBar).showSnackBar(
                                        const SnackBar(
                                          content: Text('Profil mis à jour avec succès'),
                                          backgroundColor: AppColors.success,
                                        ),
                                      );
                                    } on ApiException catch (e) {
                                      setModalState(() {
                                        isSubmitting = false;
                                      });
                                      if (!mounted) return;
                                      final contextForSnackBar = this.context;
                                      if (!mounted) return;
                                      ScaffoldMessenger.of(contextForSnackBar).showSnackBar(
                                        SnackBar(
                                          content: Text(e.message),
                                          backgroundColor: AppColors.error,
                                        ),
                                      );
                                    } catch (e) {
                                      setModalState(() {
                                        isSubmitting = false;
                                      });
                                      if (!mounted) return;
                                      final contextForSnackBar = this.context;
                                      if (!mounted) return;
                                      ScaffoldMessenger.of(contextForSnackBar).showSnackBar(
                                        const SnackBar(
                                          content: Text('Une erreur est survenue lors de la mise à jour'),
                                          backgroundColor: AppColors.error,
                                        ),
                                      );
                                    }
                                  },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.veryfyBlue,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: AppDimensions.spacingM),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                              ),
                            ),
                            child: isSubmitting
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                  )
                                : const Text(
                                    'Enregistrer',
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
          },
        );
      },
    );
  }

  String _formatName() {
    final nom = _user?['nom']?.toString();
    final prenom = _user?['prenom']?.toString();
    if (prenom != null && prenom.isNotEmpty && nom != null && nom.isNotEmpty) {
      return '$prenom $nom';
    }
    if (prenom != null && prenom.isNotEmpty) return prenom;
    if (nom != null && nom.isNotEmpty) return nom;
    return 'Utilisateur';
  }
}
