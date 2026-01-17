import 'package:flutter/material.dart';
import 'package:country_picker/country_picker.dart';
import '../../services/api_client.dart';
import '../../services/auth_service.dart';
import '../../styles/colors.dart';
import '../../styles/text_styles.dart';
import '../../styles/dimensions.dart';
import 'login_page.dart';
import 'verify_2fa_page.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _firstNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _dateOfBirthController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  String _selectedClientType = 'particulier';
  Country _selectedCountry = Country.parse('GA'); // Gabon par défaut
  bool _isPasswordVisible = false;
  bool _isConfirmPasswordVisible = false;
  bool _isSubmitting = false;
  final _authService = AuthService();

  @override
  void dispose() {
    _nameController.dispose();
    _firstNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _dateOfBirthController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppDimensions.screenPadding),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Logo Veryfy
                _buildLogo(),
                
                const SizedBox(height: AppDimensions.spacingXXL),
                
                // Titre d'accueil
                _buildWelcomeTitle(),
                
                const SizedBox(height: AppDimensions.spacingXL),
                
                // Champ Prénom
                _buildFirstNameField(),

                const SizedBox(height: AppDimensions.spacingL),
                
                // Champ Nom
                _buildNameField(),
                
                const SizedBox(height: AppDimensions.spacingL),
                
                // Champ Email
                _buildEmailField(),
                
                const SizedBox(height: AppDimensions.spacingL),
                
                // Champ Téléphone
                _buildPhoneField(),
                
                const SizedBox(height: AppDimensions.spacingL),
                
                // Champ Date de naissance
                _buildDateOfBirthField(),
                
                const SizedBox(height: AppDimensions.spacingL),
                
                // Champ Mot de passe
                _buildPasswordField(),
                
                const SizedBox(height: AppDimensions.spacingL),

                // Champ confirmation mot de passe
                _buildPasswordConfirmationField(),

                const SizedBox(height: AppDimensions.spacingL),

                // Sélecteur de type de client
                _buildClientTypeField(),
                
                const SizedBox(height: AppDimensions.spacingXL),
                
                // Bouton d'inscription
                _buildRegisterButton(),
                
                const SizedBox(height: AppDimensions.spacingXL),
                
                // Lien de connexion
                _buildLoginLink(),
                
                SizedBox(height: MediaQuery.of(context).padding.bottom),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLogo() {
    return Center(
      child: Container(
        width: 80,
        height: 80,
        decoration: BoxDecoration(
          color: AppColors.veryfyBlue,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Icon(
          Icons.verified_user,
          color: Colors.white,
          size: 40,
        ),
      ),
    );
  }

  Widget _buildWelcomeTitle() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Créer un compte',
          style: AppTextStyles.titleLarge.copyWith(
            color: AppColors.veryfyBlue,
            fontSize: 32,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: AppDimensions.spacingS),
        Text(
          'Rejoignez-nous dès aujourd\'hui',
          style: AppTextStyles.bodyLarge.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildFirstNameField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Prénom',
          style: AppTextStyles.labelMedium.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppDimensions.spacingS),
        TextFormField(
          controller: _firstNameController,
          keyboardType: TextInputType.name,
          style: AppTextStyles.bodyMedium,
          decoration: _inputDecoration(hint: 'Jean'),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Veuillez saisir votre prénom';
            }
            if (value.length < 2) {
              return 'Le prénom doit contenir au moins 2 caractères';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildNameField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Nom',
          style: AppTextStyles.labelMedium.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppDimensions.spacingS),
        TextFormField(
          controller: _nameController,
          keyboardType: TextInputType.name,
          style: AppTextStyles.bodyMedium,
          decoration: _inputDecoration(hint: 'Dupont'),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Veuillez saisir votre nom';
            }
            if (value.length < 2) {
              return 'Le nom doit contenir au moins 2 caractères';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildEmailField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Email',
          style: AppTextStyles.labelMedium.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppDimensions.spacingS),
        TextFormField(
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          style: AppTextStyles.bodyMedium,
          decoration: _inputDecoration(hint: 'votre@email.com'),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Veuillez saisir votre email';
            }
            if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value)) {
              return 'Veuillez saisir un email valide';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildPhoneField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Téléphone',
          style: AppTextStyles.labelMedium.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppDimensions.spacingS),
        TextFormField(
          controller: _phoneController,
          keyboardType: TextInputType.phone,
          style: AppTextStyles.bodyMedium,
          decoration: _inputDecoration(
            hint: 'XX XX XX XX',
            prefixIcon: InkWell(
              onTap: () {
                FocusScope.of(context).unfocus();
                showCountryPicker(
                  context: context,
                  showPhoneCode: true,
                  favorite: ['GA', 'BJ', 'FR', 'SN', 'CI', 'TG'], // Pays favoris
                  countryListTheme: CountryListThemeData(
                    flagSize: 25,
                    backgroundColor: AppColors.surface,
                    textStyle: AppTextStyles.bodyMedium,
                    bottomSheetHeight: MediaQuery.of(context).size.height * 0.7,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(AppDimensions.radiusM),
                      topRight: Radius.circular(AppDimensions.radiusM),
                    ),
                    inputDecoration: InputDecoration(
                      labelText: 'Rechercher un pays',
                      hintText: 'Tapez pour rechercher...',
                      prefixIcon: const Icon(Icons.search),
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
                        borderSide: const BorderSide(color: AppColors.veryfyBlue, width: 2),
                      ),
                    ),
                    searchTextStyle: AppTextStyles.bodyMedium,
                  ),
                  onSelect: (Country country) {
                    setState(() {
                      _selectedCountry = country;
                    });
                  },
                );
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: AppDimensions.spacingS),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _selectedCountry.flagEmoji,
                      style: const TextStyle(fontSize: 20),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _selectedCountry.phoneCode,
                      style: AppTextStyles.bodyMedium.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.arrow_drop_down,
                      color: AppColors.textSecondary,
                      size: 18,
                    ),
                    Container(
                      width: 1,
                      height: 24,
                      margin: const EdgeInsets.symmetric(horizontal: AppDimensions.spacingS),
                      color: AppColors.border,
                    ),
                  ],
                ),
              ),
            ),
          ),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Le numéro est requis';
            }
            // Validation : au moins 6 chiffres (sans espaces)
            final digitsOnly = value.replaceAll(RegExp(r'[\s\-\(\)]'), '');
            if (digitsOnly.length < 6) {
              return 'Numéro trop court';
            }
            if (!RegExp(r'^[\d\s\-\(\)]+$').hasMatch(value)) {
              return 'Caractères invalides';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildDateOfBirthField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Date de naissance',
          style: AppTextStyles.labelMedium.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppDimensions.spacingS),
        TextFormField(
          controller: _dateOfBirthController,
          readOnly: true,
          style: AppTextStyles.bodyMedium,
          decoration: _inputDecoration(
            hint: 'JJ/MM/AAAA',
            suffixIcon: const Icon(Icons.calendar_today, color: AppColors.textSecondary),
          ),
          onTap: () {
            // Retirer le focus du champ pour éviter les conflits
            FocusScope.of(context).unfocus();
            _selectDateOfBirth();
          },
          validator: (value) {
            // Optionnel, pas de validation stricte
            return null;
          },
        ),
      ],
    );
  }

  Future<void> _selectDateOfBirth() async {
    try {
      final DateTime? picked = await showDatePicker(
        context: context,
        initialDate: DateTime.now().subtract(const Duration(days: 365 * 18)),
        firstDate: DateTime(1900),
        lastDate: DateTime.now(),
        builder: (BuildContext context, Widget? child) {
          return Theme(
            data: Theme.of(context).copyWith(
              colorScheme: ColorScheme.light(
                primary: AppColors.veryfyBlue,
                onPrimary: Colors.white,
                surface: Colors.white,
                onSurface: AppColors.textPrimary,
              ),
              dialogTheme: DialogThemeData(
                backgroundColor: Colors.white,
              ),
            ),
            child: child ?? const SizedBox.shrink(),
          );
        },
      );
      
      if (picked != null && mounted) {
        final formattedDate = '${picked.day.toString().padLeft(2, '0')}/${picked.month.toString().padLeft(2, '0')}/${picked.year}';
        setState(() {
          _dateOfBirthController.text = formattedDate;
        });
      }
    } catch (e) {
      debugPrint('Erreur lors de la sélection de la date: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Erreur lors de la sélection de la date'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDimensions.radiusM),
            ),
          ),
        );
      }
    }
  }

  Widget _buildPasswordField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Mot de passe',
          style: AppTextStyles.labelMedium.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppDimensions.spacingS),
        TextFormField(
          controller: _passwordController,
          obscureText: !_isPasswordVisible,
          style: AppTextStyles.bodyMedium,
          decoration: _inputDecoration(
            hint: '••••••••',
            suffixIcon: IconButton(
              icon: Icon(
                _isPasswordVisible ? Icons.visibility : Icons.visibility_off,
                color: AppColors.textSecondary,
              ),
              onPressed: () {
                setState(() {
                  _isPasswordVisible = !_isPasswordVisible;
                });
              },
            ),
          ),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Veuillez saisir votre mot de passe';
            }
            if (value.length < 8) {
              return 'Le mot de passe doit contenir au moins 8 caractères';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildPasswordConfirmationField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Confirmer le mot de passe',
          style: AppTextStyles.labelMedium.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppDimensions.spacingS),
        TextFormField(
          controller: _confirmPasswordController,
          obscureText: !_isConfirmPasswordVisible,
          style: AppTextStyles.bodyMedium,
          decoration: _inputDecoration(
            hint: '••••••••',
            suffixIcon: IconButton(
              icon: Icon(
                _isConfirmPasswordVisible ? Icons.visibility : Icons.visibility_off,
                color: AppColors.textSecondary,
              ),
              onPressed: () {
                setState(() {
                  _isConfirmPasswordVisible = !_isConfirmPasswordVisible;
                });
              },
            ),
          ),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Veuillez confirmer votre mot de passe';
            }
            if (value != _passwordController.text) {
              return 'Les mots de passe ne correspondent pas';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildClientTypeField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Type de compte',
          style: AppTextStyles.labelMedium.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppDimensions.spacingS),
        DropdownButtonFormField<String>(
          initialValue: _selectedClientType,
          style: AppTextStyles.bodyMedium,
          decoration: _inputDecoration(hint: 'Sélectionnez un type'),
          dropdownColor: AppColors.surface,
          items: const [
            DropdownMenuItem(
              value: 'particulier',
              child: Text('Particulier'),
            ),
            DropdownMenuItem(
              value: 'entreprise',
              child: Text('Entreprise'),
            ),
          ],
          onChanged: (value) {
            if (value != null) {
              setState(() {
                _selectedClientType = value;
              });
            }
          },
        ),
      ],
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    Widget? suffixIcon,
    Widget? prefixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: AppTextStyles.hint,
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
        borderSide: const BorderSide(color: AppColors.veryfyBlue, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
        borderSide: const BorderSide(color: AppColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
        borderSide: const BorderSide(color: AppColors.error, width: 2),
      ),
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.spacingM,
        vertical: AppDimensions.spacingM,
      ),
    );
  }

  Widget _buildRegisterButton() {
    return SizedBox(
      height: 56,
      child: ElevatedButton(
        onPressed: _isSubmitting ? null : _handleRegister,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.veryfyBlue,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radiusM),
          ),
          elevation: 0,
        ),
        child: _isSubmitting
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : Text(
                'Créer mon compte',
                style: AppTextStyles.bodyLarge.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
      ),
    );
  }

  Widget _buildLoginLink() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'Déjà un compte ? ',
          style: AppTextStyles.bodyMedium.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        GestureDetector(
          onTap: _navigateToLogin,
          child: Text(
            'Se connecter',
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.veryfyBlue,
              fontWeight: FontWeight.w600,
              decoration: TextDecoration.underline,
            ),
          ),
        ),
      ],
    );
  }

  void _handleRegister() {
    if (_formKey.currentState!.validate()) {
      _submitRegisterForm();
    }
  }

  Future<void> _submitRegisterForm() async {
    setState(() {
      _isSubmitting = true;
    });

    try {
      // Formater la date de naissance pour l'API (format YYYY-MM-DD)
      String? dateNaissance;
      if (_dateOfBirthController.text.isNotEmpty) {
        final parts = _dateOfBirthController.text.split('/');
        if (parts.length == 3) {
          dateNaissance = '${parts[2]}-${parts[1]}-${parts[0]}';
        }
      }

      // Combiner le code pays et le numéro de téléphone
      final phoneNumber = '${_selectedCountry.phoneCode}${_phoneController.text.trim().replaceAll(RegExp(r'[\s\-\(\)]'), '')}';

      final client = await _authService.registerClient(
        nom: _nameController.text.trim(),
        prenom: _firstNameController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text,
        passwordConfirmation: _confirmPasswordController.text,
        type: _selectedClientType,
        telephone: phoneNumber,
        dateNaissance: dateNaissance,
        // agentId et entrepriseId ne sont pas envoyés car c'est le client qui crée son propre compte
      );

      if (!mounted) return;
      
      // Rediriger vers la page de vérification 2FA
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => Verify2FAPage(
            email: _emailController.text.trim(),
            phoneNumber: phoneNumber,
            clientData: client,
          ),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radiusM),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Une erreur est survenue. Veuillez réessayer.'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radiusM),
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  void _navigateToLogin() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const LoginPage()),
    );
  }
}