import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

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
              const SizedBox(height: AppDimensions.spacingL),
              _buildStats(),
              const SizedBox(height: AppDimensions.spacingL),
              _buildQuickActions(),
              const SizedBox(height: AppDimensions.spacingL),
              _buildMenu(),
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
          Row(
            children: [
              Text(
                'Mon Profil',
                style: AppTextStyles.titleLarge.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: () {
                  // TODO: Naviguer vers page paramètres
                },
                icon: Icon(
                  Icons.settings,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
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
          const SizedBox(height: AppDimensions.spacingL),
          OutlinedButton(
            onPressed: () {
              // TODO: Naviguer vers l'édition de profil
            },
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
        ],
      ),
    );
  }

  Widget _buildStats() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppDimensions.screenPadding),
      child: Row(
        children: [
          Expanded(
            child: _buildStatCard(
              'Missions',
              '12',
              Icons.work,
              Colors.blue,
            ),
          ),
          const SizedBox(width: AppDimensions.spacingM),
          Expanded(
            child: _buildStatCard(
              'En cours',
              '3',
              Icons.hourglass_empty,
              Colors.orange,
            ),
          ),
          const SizedBox(width: AppDimensions.spacingM),
          Expanded(
            child: _buildStatCard(
              'Terminées',
              '9',
              Icons.check_circle,
              AppColors.success,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(AppDimensions.spacingM),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 32),
          const SizedBox(height: AppDimensions.spacingS),
          Text(
            value,
            style: AppTextStyles.titleLarge.copyWith(
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppDimensions.screenPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Actions rapides',
            style: AppTextStyles.titleMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: AppDimensions.spacingM),
          Row(
            children: [
              Expanded(
                child: _buildActionButton(
                  'Mes missions',
                  Icons.assignment,
                  Colors.blue,
                ),
              ),
              const SizedBox(width: AppDimensions.spacingM),
              Expanded(
                child: _buildActionButton(
                  'Mes favoris',
                  Icons.favorite,
                  AppColors.error,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.spacingM),
          Row(
            children: [
              Expanded(
                child: _buildActionButton(
                  'Historique',
                  Icons.history,
                  Colors.purple,
                ),
              ),
              const SizedBox(width: AppDimensions.spacingM),
              Expanded(
                child: _buildActionButton(
                  'Aide & Support',
                  Icons.help_outline,
                  Colors.teal,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton(String label, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(AppDimensions.spacingM),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 32),
          const SizedBox(height: AppDimensions.spacingS),
          Text(
            label,
            style: AppTextStyles.bodyMedium.copyWith(
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildMenu() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppDimensions.screenPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Paramètres',
            style: AppTextStyles.titleMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: AppDimensions.spacingM),
          _buildMenuItem(
            'Informations personnelles',
            Icons.person_outline,
            () {},
          ),
          _buildMenuItem(
            'Adresses',
            Icons.location_on_outlined,
            () {},
          ),
          _buildMenuItem(
            'Moyens de paiement',
            Icons.payment,
            () {},
          ),
          _buildMenuItem(
            'Notifications',
            Icons.notifications_outlined,
            () {},
          ),
          _buildMenuItem(
            'Confidentialité',
            Icons.lock_outline,
            () {},
          ),
          _buildMenuItem(
            'Langue',
            Icons.language,
            () {},
          ),
          _buildMenuItem(
            'À propos',
            Icons.info_outline,
            () {},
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
            color: Colors.black.withOpacity(0.05),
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
      if (!mounted) return;
      debugPrint('[ProfilePage] Erreur inattendue pendant la déconnexion: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Une erreur inattendue est survenue lors de la déconnexion.'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (!mounted) return;
      setState(() {
        _isLoggingOut = false;
      });
    }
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
