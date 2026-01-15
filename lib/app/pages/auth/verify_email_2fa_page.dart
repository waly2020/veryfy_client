import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/auth_service.dart';
import '../../services/api_client.dart';
import '../../styles/colors.dart';
import '../../styles/text_styles.dart';
import '../../styles/dimensions.dart';
import 'reset_password_page.dart';

class VerifyEmail2FAPage extends StatefulWidget {
  final String email;
  final Map<String, dynamic> clientData;
  final bool isPasswordReset;

  const VerifyEmail2FAPage({
    super.key,
    required this.email,
    required this.clientData,
    this.isPasswordReset = false,
  });

  @override
  State<VerifyEmail2FAPage> createState() => _VerifyEmail2FAPageState();
}

class _VerifyEmail2FAPageState extends State<VerifyEmail2FAPage> {
  final AuthService _authService = AuthService();
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;

  bool _isLoading = false;
  bool _isEmailSent = false;
  bool _isVerifying = false;
  String? _errorMessage;
  User? _firebaseUser;

  @override
  void initState() {
    super.initState();
    _sendVerificationEmail();
  }

  /// Envoie le lien de vérification par email via Firebase
  Future<void> _sendVerificationEmail() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Vérifier d'abord si l'utilisateur existe déjà dans Firebase
      final signInMethods = await _firebaseAuth.fetchSignInMethodsForEmail(widget.email);
      
      if (signInMethods.isNotEmpty) {
        // L'utilisateur existe déjà dans Firebase
        // On ne peut pas créer un nouveau compte, donc on ne peut pas utiliser cette méthode
        // Suggérer d'utiliser SMS ou retourner en arrière
        setState(() {
          _isLoading = false;
          _errorMessage = 'Cet email est déjà utilisé dans Firebase. Veuillez utiliser la méthode SMS si disponible.';
        });
        return;
      }

      // L'utilisateur n'existe pas, créer un compte temporaire
      final userCredential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: widget.email,
        password: 'temp_password_${DateTime.now().millisecondsSinceEpoch}',
      );

      _firebaseUser = userCredential.user;

      // Envoyer le lien de vérification par email
      await _firebaseUser?.sendEmailVerification();

      setState(() {
        _isEmailSent = true;
        _isLoading = false;
      });

      debugPrint('[VerifyEmail2FA] Email de vérification envoyé à ${widget.email}');
    } on FirebaseAuthException catch (e) {
      debugPrint('[VerifyEmail2FA] Erreur Firebase Auth: ${e.message}');
      
      if (e.code == 'email-already-in-use') {
        // Double vérification au cas où fetchSignInMethodsForEmail n'aurait pas fonctionné
        setState(() {
          _isLoading = false;
          _errorMessage = 'Cet email est déjà utilisé dans Firebase. Veuillez utiliser la méthode SMS si disponible.';
        });
      } else {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Erreur lors de l\'envoi du lien: ${e.message}';
        });
      }
    } catch (e) {
      debugPrint('[VerifyEmail2FA] Erreur lors de l\'envoi du lien: $e');
      setState(() {
        _isLoading = false;
        _errorMessage = 'Erreur lors de l\'envoi du lien. Veuillez réessayer.';
      });
    }
  }

  /// Vérifie si l'email a été vérifié dans Firebase
  Future<void> _checkEmailVerification() async {
    if (_firebaseUser == null) {
      setState(() {
        _errorMessage = 'Erreur: Utilisateur Firebase introuvable';
      });
      return;
    }

    setState(() {
      _isVerifying = true;
      _errorMessage = null;
    });

    try {
      // Recharger l'utilisateur pour obtenir le statut de vérification à jour
      await _firebaseUser!.reload();
      _firebaseUser = _firebaseAuth.currentUser;

      if (_firebaseUser != null && _firebaseUser!.emailVerified) {
        // L'email est vérifié, obtenir le token
        final firebaseToken = await _firebaseUser!.getIdToken();
        
        // Se déconnecter de Firebase
        await _firebaseAuth.signOut();

        if (widget.isPasswordReset) {
          // Pour la réinitialisation du mot de passe, rediriger vers la page de reset
          if (!mounted) return;
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => ResetPasswordPage(
                email: widget.email,
              ),
            ),
          );
        } else {
          // Appeler l'API pour activer le compte
          await _authService.verify2FA(
            email: widget.email,
            firebaseToken: firebaseToken,
          );

          if (!mounted) return;

          // Afficher le message de succès
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Compte activé avec succès !'),
              backgroundColor: AppColors.success,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppDimensions.radiusM),
              ),
            ),
          );

          // Rediriger vers la page principale
          Navigator.pushNamedAndRemoveUntil(context, '/main', (route) => false);
        }
      } else {
        if (!mounted) return;
        setState(() {
          _isVerifying = false;
          _errorMessage = 'L\'email n\'a pas encore été vérifié. Veuillez cliquer sur le lien dans votre boîte mail.';
        });
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isVerifying = false;
        _errorMessage = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isVerifying = false;
        _errorMessage = 'Une erreur est survenue. Veuillez réessayer.';
      });
      debugPrint('[VerifyEmail2FA] Erreur inattendue: $e');
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppDimensions.screenPadding),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: MediaQuery.of(context).size.height -
                        MediaQuery.of(context).padding.top -
                        MediaQuery.of(context).padding.bottom -
                        (AppDimensions.screenPadding * 2),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: AppDimensions.spacingXL),
                
                // Titre et description en haut
                _buildHeader(),
                
                const SizedBox(height: AppDimensions.spacingXXL),
                
                // Instructions
                if (_isEmailSent) _buildInstructions(),
                
                if (_isLoading) ...[
                  const SizedBox(height: AppDimensions.spacingXL),
                  const Center(
                    child: CircularProgressIndicator(),
                  ),
                  const SizedBox(height: AppDimensions.spacingM),
                  Text(
                    'Envoi du lien par email en cours...',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
                
                if (_errorMessage != null) ...[
                  const SizedBox(height: AppDimensions.spacingM),
                  _buildErrorMessage(),
                ],
                
                const SizedBox(height: AppDimensions.spacingXL),
                
                // Bouton de vérification
                if (_isEmailSent) _buildVerifyButton(),
                
                // Bouton de renvoi
                if (_isEmailSent) ...[
                  const SizedBox(height: AppDimensions.spacingM),
                  _buildResendButton(),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Icône email
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: AppColors.veryfyBlue.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Icon(
            Icons.email,
            color: AppColors.veryfyBlue,
            size: 40,
          ),
        ),
        
        const SizedBox(height: AppDimensions.spacingXL),
        
        // Titre
        Text(
          'Vérification 2FA',
          textAlign: TextAlign.center,
          style: AppTextStyles.titleLarge.copyWith(
            color: AppColors.veryfyBlue,
            fontSize: 28,
            fontWeight: FontWeight.bold,
          ),
        ),
        
        const SizedBox(height: AppDimensions.spacingS),
        
        // Description
        Text(
          'Lien envoyé à ${widget.email}',
          textAlign: TextAlign.center,
          style: AppTextStyles.bodyMedium.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildInstructions() {
    return Container(
      padding: const EdgeInsets.all(AppDimensions.spacingL),
      decoration: BoxDecoration(
        color: AppColors.veryfyBlue.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
        border: Border.all(
          color: AppColors.veryfyBlue.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.info_outline,
                color: AppColors.veryfyBlue,
                size: 24,
              ),
              const SizedBox(width: AppDimensions.spacingM),
              Expanded(
                child: Text(
                  'Instructions',
                  style: AppTextStyles.bodyLarge.copyWith(
                    color: AppColors.veryfyBlue,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.spacingM),
          Text(
            '1. Ouvrez votre boîte mail',
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppDimensions.spacingS),
          Text(
            '2. Cliquez sur le lien de vérification dans l\'email',
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppDimensions.spacingS),
          Text(
            '3. Revenez sur cette page et cliquez sur "J\'ai vérifié mon email"',
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVerifyButton() {
    return SizedBox(
      height: 56,
      child: ElevatedButton(
        onPressed: _isVerifying ? null : _checkEmailVerification,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.veryfyBlue,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radiusM),
          ),
          elevation: 0,
        ),
        child: _isVerifying
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : Text(
                'J\'ai vérifié mon email',
                style: AppTextStyles.bodyLarge.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
      ),
    );
  }

  Widget _buildResendButton() {
    return TextButton(
      onPressed: _isLoading ? null : _sendVerificationEmail,
      child: Text(
        'Renvoyer le lien',
        style: AppTextStyles.link.copyWith(
          color: AppColors.veryfyBlue,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildErrorMessage() {
    return Container(
      padding: const EdgeInsets.all(AppDimensions.spacingM),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppColors.error, size: 20),
          const SizedBox(width: AppDimensions.spacingS),
          Expanded(
            child: Text(
              _errorMessage!,
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }
}
