import 'package:flutter/material.dart';
import '../../styles/colors.dart';
import '../../styles/text_styles.dart';
import '../../styles/dimensions.dart';
import 'verify_2fa_page.dart';
import 'verify_email_2fa_page.dart';

class ForgotPasswordChooseMethodPage extends StatelessWidget {
  final String email;
  final String? phoneNumber;
  final Map<String, dynamic> clientData;

  const ForgotPasswordChooseMethodPage({
    super.key,
    required this.email,
    this.phoneNumber,
    required this.clientData,
  });

  @override
  Widget build(BuildContext context) {
    final hasPhone = phoneNumber != null && phoneNumber!.isNotEmpty;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppDimensions.screenPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: AppDimensions.spacingXL),
              
              // Titre
              Text(
                'Choisir la méthode de vérification',
                style: AppTextStyles.titleLarge.copyWith(
                  color: AppColors.veryfyBlue,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              
              const SizedBox(height: AppDimensions.spacingS),
              
              // Description
              Text(
                'Sélectionnez comment vous souhaitez recevoir le code de vérification',
                style: AppTextStyles.bodyLarge.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              
              const SizedBox(height: AppDimensions.spacingXXL),
              
              // Option Email (toujours disponible)
              _buildMethodCard(
                context: context,
                icon: Icons.email,
                title: 'Par email',
                subtitle: email,
                onTap: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) => VerifyEmail2FAPage(
                        email: email,
                        clientData: clientData,
                        isPasswordReset: true,
                      ),
                    ),
                  );
                },
              ),
              
              // Option Téléphone (si disponible)
              if (hasPhone) ...[
                const SizedBox(height: AppDimensions.spacingL),
                _buildMethodCard(
                  context: context,
                  icon: Icons.phone,
                  title: 'Par SMS',
                  subtitle: phoneNumber!,
                  onTap: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (context) => Verify2FAPage(
                          email: email,
                          phoneNumber: phoneNumber!,
                          clientData: clientData,
                          isPasswordReset: true,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMethodCard({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppDimensions.radiusM),
      child: Container(
        padding: const EdgeInsets.all(AppDimensions.spacingL),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppDimensions.radiusM),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.veryfyBlue.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppDimensions.radiusM),
              ),
              child: Icon(
                icon,
                color: AppColors.veryfyBlue,
                size: 28,
              ),
            ),
            const SizedBox(width: AppDimensions.spacingL),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.bodyLarge.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios,
              color: AppColors.textSecondary,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
