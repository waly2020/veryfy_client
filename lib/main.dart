import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'app/styles/theme.dart';
import 'app/pages/auth/login_page.dart';
import 'app/layouts/main_layout.dart';
import 'app/services/session_manager.dart';
import 'app/pages/payments/payments_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialiser Firebase
  try {
    await Firebase.initializeApp();
  } catch (e) {
    debugPrint('Erreur lors de l\'initialisation de Firebase: $e');
    // Continuer même si Firebase n'est pas initialisé (pour le développement)
  }
  
  runApp(const VeryfyApp());
}

class VeryfyApp extends StatelessWidget {
  const VeryfyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'veryfy',
      theme: AppTheme.lightTheme,
      home: const SessionGate(),
      debugShowCheckedModeBanner: false,
      routes: {
        '/main': (context) => const MainLayout(),
        '/login': (context) => const LoginPage(),
        '/payments': (context) => const PaymentsPage(),
      },
    );
  }
}

class SessionGate extends StatefulWidget {
  const SessionGate({super.key});

  @override
  State<SessionGate> createState() => _SessionGateState();
}

class _SessionGateState extends State<SessionGate> {
  bool _isLoading = true;
  bool _isLoggedIn = false;

  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  Future<void> _checkSession() async {
    final isLoggedIn = await SessionManager.isLoggedIn();
    if (!mounted) return;
    setState(() {
      _isLoggedIn = isLoggedIn;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return _isLoggedIn ? const MainLayout() : const LoginPage();
  }
}