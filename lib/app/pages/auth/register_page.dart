import 'package:flutter/material.dart';
import '../../services/api_client.dart';
import '../../services/auth_service.dart';
import '../../styles/colors.dart';
import '../../styles/text_styles.dart';
import '../../styles/dimensions.dart';
import 'login_page.dart';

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
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  String _selectedClientType = 'particulier';
  bool _isPasswordVisible = false;
  bool _isSubmitting = false;
  final _authService = AuthService();

  @override
  void dispose() {
    _nameController.dispose();
    _firstNameController.dispose();
    _emailController.dispose();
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
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: MediaQuery.of(context).size.height - 
                          MediaQuery.of(context).padding.top - 
                          MediaQuery.of(context).padding.bottom - 
                          (AppDimensions.screenPadding * 2),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Titre d'accueil
                  _buildWelcomeTitle(),
                  
                  const SizedBox(height: AppDimensions.spacingXXL),
                  
                  // Champ Nom
                  _buildNameField(),

                  const SizedBox(height: AppDimensions.spacingL),
                  
                  // Champ Prénom
                  _buildFirstNameField(),
                  
                  const SizedBox(height: AppDimensions.spacingL),
                  
                  // Champ Email
                  _buildEmailField(),
                  
                  const SizedBox(height: AppDimensions.spacingL),
                  
                  // Champ Mot de passe
                  _buildPasswordField(),
                  
                  const SizedBox(height: AppDimensions.spacingXL),

                  // Champ confirmation mot de passe
                  _buildPasswordConfirmationField(),

                  const SizedBox(height: AppDimensions.spacingXL),

                  // Sélecteur de type de client
                  _buildClientTypeField(),
                  
                  // Bouton d'inscription
                  _buildRegisterButton(),
                  
                  const SizedBox(height: AppDimensions.spacingL),
                  
                  // Lien de connexion
                  _buildLoginLink(),
                  
                  const SizedBox(height: AppDimensions.spacingXXL),
                  
                  // Bouton Google
                  _buildGoogleButton(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWelcomeTitle() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Inscrivez-vous,',
          style: AppTextStyles.titleLarge.copyWith(
            color: AppColors.primary,
            fontSize: 28,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: AppDimensions.spacingS),
        Text(
          'et découvrez les prestataires',
          style: AppTextStyles.titleLarge.copyWith(
            color: AppColors.textPrimary,
            fontSize: 24,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: AppDimensions.spacingS),
        Text(
          'de confiances.',
          style: AppTextStyles.titleLarge.copyWith(
            color: AppColors.textPrimary,
            fontSize: 24,
            fontWeight: FontWeight.w500,
          ),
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
          style: AppTextStyles.labelMedium,
        ),
        const SizedBox(height: AppDimensions.spacingS),
        TextFormField(
          controller: _nameController,
          keyboardType: TextInputType.name,
          decoration: InputDecoration(
            hintText: 'Septa',
            hintStyle: AppTextStyles.hint,
          ),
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
          'Email address',
          style: AppTextStyles.labelMedium,
        ),
        const SizedBox(height: AppDimensions.spacingS),
        TextFormField(
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(
            hintText: 'septa.git@gmail.com',
            hintStyle: AppTextStyles.hint,
          ),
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

  Widget _buildPasswordField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Mot de passe',
          style: AppTextStyles.labelMedium,
        ),
        const SizedBox(height: AppDimensions.spacingS),
        TextFormField(
          controller: _passwordController,
          obscureText: !_isPasswordVisible,
          decoration: InputDecoration(
            hintText: '•••••••••••••••',
            hintStyle: AppTextStyles.hint,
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
            if (value.length < 6) {
              return 'Le mot de passe doit contenir au moins 6 caractères';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildRegisterButton() {
    return ElevatedButton(
      onPressed: _isSubmitting ? null : _handleRegister,
      child: _isSubmitting
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
            )
          : const Text('Créer un compte'),
    );
  }

  Widget _buildLoginLink() {
    return RichText(
      textAlign: TextAlign.center,
      text: TextSpan(
        style: AppTextStyles.bodyMedium,
        children: [
          const TextSpan(
            text: 'Vous avez déjà un compte ? ',
            style: TextStyle(color: AppColors.textPrimary),
          ),
          WidgetSpan(
            child: GestureDetector(
              onTap: _navigateToLogin,
              child: Text(
                'Connectez-vous ici',
                style: AppTextStyles.link.copyWith(
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGoogleButton() {
    return OutlinedButton.icon(
      onPressed: _handleGoogleRegister,
      icon: _buildGoogleIcon(),
      label: const Text(
        'Connexion avec Google',
        style: TextStyle(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w500,
        ),
      ),
      style: OutlinedButton.styleFrom(
        side: const BorderSide(color: AppColors.border),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusM),
        ),
        minimumSize: const Size(double.infinity, AppDimensions.buttonHeight),
      ),
    );
  }

  Widget _buildGoogleIcon() {
    return Container(
      width: 20,
      height: 20,
      decoration: const BoxDecoration(
        image: DecorationImage(
          image: NetworkImage(
            'https://developers.google.com/identity/images/g-logo.png',
          ),
          fit: BoxFit.contain,
        ),
      ),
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
      await _authService.registerClient(
        nom: _nameController.text.trim(),
        prenom: _firstNameController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text,
        passwordConfirmation: _confirmPasswordController.text,
        type: _selectedClientType,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Compte créé avec succès !'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pushReplacementNamed(context, '/main');
    } on ApiException catch (e) {
      _showError(e.message);
    } catch (e) {
      _showError('Une erreur est survenue. Veuillez réessayer.');
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  Widget _buildFirstNameField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Prénom',
          style: AppTextStyles.labelMedium,
        ),
        const SizedBox(height: AppDimensions.spacingS),
        TextFormField(
          controller: _firstNameController,
          keyboardType: TextInputType.name,
          decoration: InputDecoration(
            hintText: 'Pauline',
            hintStyle: AppTextStyles.hint,
          ),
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

  Widget _buildPasswordConfirmationField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Confirmez le mot de passe',
          style: AppTextStyles.labelMedium,
        ),
        const SizedBox(height: AppDimensions.spacingS),
        TextFormField(
          controller: _confirmPasswordController,
          obscureText: true,
          decoration: InputDecoration(
            hintText: '•••••••••••••••',
            hintStyle: AppTextStyles.hint,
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
          style: AppTextStyles.labelMedium,
        ),
        const SizedBox(height: AppDimensions.spacingS),
        DropdownButtonFormField<String>(
          value: _selectedClientType,
          decoration: const InputDecoration(),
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

  void _handleGoogleRegister() {
    // TODO: Implémenter l'inscription Google
    print('Inscription Google');
  }

  void _navigateToLogin() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const LoginPage()),
    );
  }
}
