import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

import '../../styles/colors.dart';

class PaymentWebViewPage extends StatefulWidget {
  final String paymentUrl;
  final String? referenceTransaction;

  const PaymentWebViewPage({
    super.key,
    required this.paymentUrl,
    this.referenceTransaction,
  });

  @override
  State<PaymentWebViewPage> createState() => _PaymentWebViewPageState();
}

class _PaymentWebViewPageState extends State<PaymentWebViewPage> {
  bool _isLoading = true;
  double _progress = 0;
  Timer? _redirectTimer;
  bool _hasRedirected = false;

  @override
  void dispose() {
    // Annuler le timer si la page est détruite avant la fin du délai
    _redirectTimer?.cancel();
    _redirectTimer = null;
    super.dispose();
  }

  void _handlePaymentSuccess() {
    if (_hasRedirected) {
      return; // Éviter les redirections multiples
    }
    
    _hasRedirected = true;
    debugPrint('[PaymentWebView] Délai de 5 secondes avant redirection');
    
    // Créer un timer de 5 secondes
    _redirectTimer = Timer(const Duration(seconds: 5), () {
      if (!mounted) return;
      
      debugPrint('[PaymentWebView] Redirection vers /payments après 5 secondes');
      
      // Fermer la WebView
      Navigator.of(context).pop();
      
      // Naviguer vers la page des paiements
      Navigator.of(context).pushNamed('/payments');
      
      // Afficher un message de succès
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Paiement effectué avec succès !'),
          backgroundColor: AppColors.success,
          duration: Duration(seconds: 3),
        ),
      );
      
      // Nettoyer le timer
      _redirectTimer?.cancel();
      _redirectTimer = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Paiement'),
        backgroundColor: AppColors.veryfyBlue,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Stack(
        children: [
          InAppWebView(
            initialUrlRequest: URLRequest(url: WebUri(widget.paymentUrl)),
            initialSettings: InAppWebViewSettings(
              javaScriptEnabled: true,
              domStorageEnabled: true,
              useShouldOverrideUrlLoading: true,
              useOnLoadResource: true,
              cacheEnabled: true,
            ),
            onWebViewCreated: (controller) {
              // Controller créé et disponible si nécessaire
            },
            onLoadStart: (controller, url) {
              setState(() {
                _isLoading = true;
              });
            },
            onLoadStop: (controller, url) async {
              setState(() {
                _isLoading = false;
              });
            },
            onProgressChanged: (controller, progress) {
              setState(() {
                _progress = progress / 100;
              });
            },
            onReceivedError: (controller, request, error) {
              _showErrorDialog('Erreur de chargement: ${error.description}');
            },
            shouldOverrideUrlLoading: (controller, navigationAction) async {
              final uri = navigationAction.request.url;
              
              if (uri == null) {
                return NavigationActionPolicy.ALLOW;
              }
              
              final uriString = uri.toString();
              debugPrint('[PaymentWebView] URL détectée: $uriString');
              
              // Détecter l'URL spécifique de succès de Bamboo Pay
              if (uriString.contains('client.bamboopay-ga.com/pages/succes')) {
                debugPrint('[PaymentWebView] Page de succès Bamboo Pay détectée');
                // Ne pas bloquer le chargement de la page, mais démarrer le timer
                if (mounted && !_hasRedirected) {
                  _handlePaymentSuccess();
                }
                return NavigationActionPolicy.ALLOW; // Permettre le chargement de la page
              }
              
              // Détecter si c'est une URL de retour de paiement réussie (patterns supplémentaires)
              final uriStringLower = uriString.toLowerCase();
              final successPatterns = [
                '/bamboopay/return',
                '/api/bamboopay/return',
                'status=completed',
                'status=success',
                'status=paye',
                'success=true',
                'paiement/success',
                'payment/success',
              ];
              
              bool isSuccess = successPatterns.any((pattern) => uriStringLower.contains(pattern));
              
              if (isSuccess && !_hasRedirected) {
                debugPrint('[PaymentWebView] Paiement réussi détecté (autre pattern)');
                if (mounted) {
                  _handlePaymentSuccess();
                }
                return NavigationActionPolicy.ALLOW;
              }
              
              // Détecter les erreurs ou annulations
              final errorPatterns = [
                'status=cancelled',
                'status=canceled',
                'status=failed',
                'status=refused',
                'cancel=true',
                'error=true',
                'paiement/error',
                'payment/error',
                'payment/cancel',
              ];
              
              bool isError = errorPatterns.any((pattern) => uriStringLower.contains(pattern));
              
              if (isError) {
                debugPrint('[PaymentWebView] Erreur ou annulation détectée');
                // Annuler le timer si une erreur est détectée
                _redirectTimer?.cancel();
                _redirectTimer = null;
                // L'utilisateur a annulé ou une erreur s'est produite
                if (mounted) {
                  Navigator.of(context).pop(false); // false indique que le paiement n'a pas réussi
                }
                return NavigationActionPolicy.CANCEL;
              }
              
              return NavigationActionPolicy.ALLOW;
            },
          ),
          if (_isLoading)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: LinearProgressIndicator(
                value: _progress,
                backgroundColor: AppColors.border,
                valueColor: AlwaysStoppedAnimation<Color>(AppColors.veryfyBlue),
              ),
            ),
        ],
      ),
    );
  }

  void _showErrorDialog(String message) {
    if (!mounted) return;
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Erreur'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).pop(false);
            },
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }
}
