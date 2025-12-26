import 'package:flutter/material.dart';
import 'package:curved_navigation_bar/curved_navigation_bar.dart';
import '../styles/colors.dart';
import '../pages/home/home_page.dart';
import '../pages/services/services_page.dart';
import '../pages/enterprises/enterprises_page.dart';
import '../pages/payments/payments_page.dart';
import '../pages/reclamation/reclamation_page.dart';

class MainLayout extends StatefulWidget {
  const MainLayout({super.key});

  @override
  State<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends State<MainLayout> {
  int _currentIndex = 0;

  // Pages indexées par la barre de navigation
  final List<Widget> _pages = [
    const HomePage(),
    const ServicesPage(),
    const EnterprisesPage(),
    const PaymentsPage(),
    const ReclamationPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false, // Ne pas inclure le bottom car curved_navigation_bar le gère
        child: _pages[_currentIndex],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: CurvedNavigationBar(
          backgroundColor: Colors.transparent,
          color: AppColors.veryfyBlue,
          buttonBackgroundColor: AppColors.veryfyBlue,
          animationCurve: Curves.easeInOut,
          animationDuration: const Duration(milliseconds: 300),
          height: 60,
          index: _currentIndex,
          items: const [
            Icon(Icons.home, size: 28, color: Colors.white),
            Icon(Icons.list, size: 28, color: Colors.white),
            Icon(Icons.business, size: 28, color: Colors.white),
            Icon(Icons.account_balance_wallet, size: 28, color: Colors.white),
            Icon(Icons.report_problem, size: 28, color: Colors.white),
          ],
          onTap: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
        ),
      ),
    );
  }
}
