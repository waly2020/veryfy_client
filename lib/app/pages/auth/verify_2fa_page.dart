import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:smart_auth/smart_auth.dart';
import '../../services/auth_service.dart';
import '../../services/api_client.dart';
import '../../styles/colors.dart';
import '../../styles/text_styles.dart';
import '../../styles/dimensions.dart';
import 'reset_password_page.dart';

class Verify2FAPage extends StatefulWidget {
  final String email;
  final String phoneNumber;
  final Map<String, dynamic> clientData;
  final bool isPasswordReset;

  const Verify2FAPage({
    super.key,
    required this.email,
    required this.phoneNumber,
    required this.clientData,
    this.isPasswordReset = false,
  });

  @override
  State<Verify2FAPage> createState() => _Verify2FAPageState();
}

class _Verify2FAPageState extends State<Verify2FAPage> {
  final AuthService _authService = AuthService();
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;
  final SmartAuth _smartAuth = SmartAuth.instance;

  final List<TextEditingController> _controllers = List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());

  String? _verificationId;
  bool _isLoading = false;
  bool _isCodeSent = false;
  bool _isVerifying = false;
  String? _errorMessage;
  int? _resendToken;
  bool _isDisposed = false;

  @override
  void initState() {
    super.initState();
    _sendVerificationCode();
    _startSmsListener();
  }

  @override
  void dispose() {
    _isDisposed = true;
    
    // Nettoyer les listeners SMS avant de détruire le widget
    try {
      _smartAuth.removeUserConsentApiListener();
      _smartAuth.removeSmsRetrieverApiListener();
    } catch (e) {
      debugPrint('[Verify2FA] Erreur lors du nettoyage des listeners: $e');
    }
    
    for (var controller in _controllers) {
      controller.dispose();
    }
    for (var focusNode in _focusNodes) {
      focusNode.dispose();
    }
    super.dispose();
  }

  /// Démarre l'écoute SMS avec Smart Auth
  Future<void> _startSmsListener() async {
    if (!mounted || _isDisposed) return;
    try {
      // Utiliser SMS User Consent API pour Android
      final res = await _smartAuth.getSmsWithUserConsentApi();
      if (!mounted || _isDisposed) return;
      
      if (res.hasData && res.requireData.code != null) {
        final code = res.requireData.code!;
        if (code.length == 6 && mounted && !_isDisposed) {
          _fillCodeFromSms(code);
        }
      } else if (res.isCanceled) {
        debugPrint('[Verify2FA] Utilisateur a annulé la vérification SMS');
      }
    } catch (e) {
      debugPrint('[Verify2FA] Erreur Smart Auth: $e');
      // Continuer même si Smart Auth échoue
    }
  }

  /// Remplit automatiquement les champs avec le code reçu par SMS
  void _fillCodeFromSms(String code) {
    if (!mounted || _isDisposed) return;
    for (int i = 0; i < code.length && i < 6; i++) {
      _controllers[i].text = code[i];
    }
    // Vérifier automatiquement si le code est complet
    if (code.length == 6 && mounted && !_isDisposed) {
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted && !_isDisposed) {
          _verifyCode();
        }
      });
    }
  }

  /// Envoie le code SMS de vérification via Firebase
  Future<void> _sendVerificationCode() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Le numéro de téléphone est déjà formaté avec le code pays depuis register_page
      // On s'assure juste qu'il commence par +
      String phoneNumber = widget.phoneNumber.trim();
      if (!phoneNumber.startsWith('+')) {
        phoneNumber = '+$phoneNumber';
      }

      await _firebaseAuth.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        verificationCompleted: (PhoneAuthCredential credential) async {
          if (!mounted || _isDisposed) return;
          // Auto-vérification sur Android
          debugPrint('[Verify2FA] Vérification automatique réussie');
          await _verifyCodeWithCredential(credential);
        },
        verificationFailed: (FirebaseAuthException e) {
          if (!mounted || _isDisposed) return;
          debugPrint('[Verify2FA] Erreur de vérification: ${e.message}');
          setState(() {
            _isLoading = false;
            _errorMessage = 'Erreur lors de l\'envoi du code: ${e.message}';
          });
        },
        codeSent: (String verificationId, int? resendToken) {
          if (!mounted || _isDisposed) return;
          debugPrint('[Verify2FA] Code SMS envoyé à $phoneNumber');
          setState(() {
            _verificationId = verificationId;
            _resendToken = resendToken;
            _isCodeSent = true;
            _isLoading = false;
          });
          // Ne pas redémarrer l'écoute SMS ici car elle est déjà active depuis initState
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          if (!mounted || _isDisposed) return;
          debugPrint('[Verify2FA] Timeout de récupération automatique');
          setState(() {
            _verificationId = verificationId;
          });
        },
        timeout: const Duration(seconds: 60),
      );
    } catch (e) {
      debugPrint('[Verify2FA] Erreur lors de l\'envoi du code: $e');
      setState(() {
        _isLoading = false;
        _errorMessage = 'Erreur lors de l\'envoi du code. Veuillez réessayer.';
      });
    }
  }

  /// Vérifie le code SMS et active le compte
  Future<void> _verifyCode([PhoneAuthCredential? credential]) async {
    final code = _getCodeFromControllers();
    if (code.length != 6) {
      setState(() {
        _errorMessage = 'Veuillez saisir le code complet';
      });
      return;
    }

    await _verifyCodeWithCredential(credential, smsCode: code);
  }

  /// Vérifie le code avec Firebase
  Future<void> _verifyCodeWithCredential(PhoneAuthCredential? credential, {String? smsCode}) async {
    setState(() {
      _isVerifying = true;
      _errorMessage = null;
    });

    try {
      PhoneAuthCredential phoneCredential;
      
      if (credential != null) {
        phoneCredential = credential;
      } else {
        if (_verificationId == null) {
          setState(() {
            _isVerifying = false;
            _errorMessage = 'Erreur: ID de vérification manquant';
          });
          return;
        }

        phoneCredential = PhoneAuthProvider.credential(
          verificationId: _verificationId!,
          smsCode: smsCode ?? _getCodeFromControllers(),
        );
      }

      // Vérifier le code avec Firebase
      final userCredential = await _firebaseAuth.signInWithCredential(phoneCredential);
      final firebaseToken = await userCredential.user?.getIdToken();

      // Se déconnecter de Firebase car on n'a pas besoin de créer un compte Firebase
      // On utilise juste Firebase pour vérifier le numéro de téléphone
      await _firebaseAuth.signOut();

      // Nettoyer les listeners SMS avant de naviguer
      _isDisposed = true;
      try {
        _smartAuth.removeUserConsentApiListener();
        _smartAuth.removeSmsRetrieverApiListener();
      } catch (e) {
        debugPrint('[Verify2FA] Erreur lors du nettoyage des listeners: $e');
      }

      if (widget.isPasswordReset) {
        // Pour la réinitialisation du mot de passe, rediriger vers la page de reset
        // La vérification 2FA Firebase est déjà faite, on peut maintenant reset le mot de passe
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
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isVerifying = false;
        _errorMessage = e.message;
      });
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _isVerifying = false;
        _errorMessage = 'Code invalide. Veuillez réessayer.';
      });
      debugPrint('[Verify2FA] Erreur Firebase Auth: ${e.message}');
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isVerifying = false;
        _errorMessage = 'Une erreur est survenue. Veuillez réessayer.';
      });
      debugPrint('[Verify2FA] Erreur inattendue: $e');
    }
  }

  /// Récupère le code complet depuis les controllers
  String _getCodeFromControllers() {
    return _controllers.map((controller) => controller.text).join();
  }

  /// Gère la saisie dans un champ OTP
  void _onCodeChanged(String value, int index) {
    if (!mounted) return;
    if (value.length > 1) {
      // Si plusieurs caractères sont collés, les répartir
      final chars = value.split('');
      for (int i = 0; i < chars.length && (index + i) < 6; i++) {
        _controllers[index + i].text = chars[i];
      }
      // Déplacer le focus sur le dernier champ rempli
      if (index + chars.length < 6) {
        _focusNodes[index + chars.length].requestFocus();
      } else {
        _focusNodes[5].unfocus();
        // Vérifier automatiquement si le code est complet
        Future.delayed(const Duration(milliseconds: 300), () {
          if (mounted) {
            _verifyCode();
          }
        });
      }
    } else if (value.isNotEmpty) {
      // Passer au champ suivant
      if (index < 5) {
        _focusNodes[index + 1].requestFocus();
      } else {
        _focusNodes[index].unfocus();
        // Vérifier automatiquement si le code est complet
        Future.delayed(const Duration(milliseconds: 300), () {
          if (mounted) {
            _verifyCode();
          }
        });
      }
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
                
                // Inputs OTP au centre
                if (_isCodeSent) _buildOtpInputs(),
                
                if (_isLoading) ...[
                  const SizedBox(height: AppDimensions.spacingXL),
                  const Center(
                    child: CircularProgressIndicator(),
                  ),
                  const SizedBox(height: AppDimensions.spacingM),
                  Text(
                    'Envoi du code SMS en cours...',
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
                if (_isCodeSent) _buildVerifyButton(),
                
                // Bouton de renvoi
                if (_isCodeSent && _resendToken != null) ...[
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
          'Code envoyé à ${widget.phoneNumber}',
          textAlign: TextAlign.center,
          style: AppTextStyles.bodyMedium.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildOtpInputs() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(6, (index) {
            return Container(
              width: 50,
              height: 60,
              margin: EdgeInsets.only(
                right: index < 5 ? AppDimensions.spacingS : 0,
              ),
              child: TextField(
                controller: _controllers[index],
                focusNode: _focusNodes[index],
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                maxLength: 1,
                style: AppTextStyles.titleLarge.copyWith(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
                decoration: InputDecoration(
                  counterText: '',
                  filled: true,
                  fillColor: AppColors.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                    borderSide: const BorderSide(
                      color: AppColors.veryfyBlue,
                      width: 2,
                    ),
                  ),
                  errorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                    borderSide: const BorderSide(color: AppColors.error),
                  ),
                  focusedErrorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                    borderSide: const BorderSide(
                      color: AppColors.error,
                      width: 2,
                    ),
                  ),
                ),
                onChanged: (value) => _onCodeChanged(value, index),
                onSubmitted: (_) {
                  if (index < 5) {
                    _focusNodes[index + 1].requestFocus();
                  } else {
                    _focusNodes[index].unfocus();
                    _verifyCode();
                  }
                },
                onTap: () {
                  // Sélectionner tout le texte au clic
                  _controllers[index].selection = TextSelection(
                    baseOffset: 0,
                    extentOffset: _controllers[index].text.length,
                  );
                },
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildVerifyButton() {
    return SizedBox(
      height: 56,
      child: ElevatedButton(
        onPressed: _isVerifying ? null : _verifyCode,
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
                'Vérifier',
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
      onPressed: _isLoading ? null : _sendVerificationCode,
      child: Text(
        'Renvoyer le code',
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
