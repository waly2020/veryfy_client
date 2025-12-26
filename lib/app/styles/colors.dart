import 'package:flutter/material.dart';

class AppColors {
  // Nouvelle palette Veryfy
  static const Color veryfyBlue = Color(0xFF0B1F3A);
  static const Color veryfyBlueDeep = Color(0xFF07101E);
  static const Color veryfyRed = Color(0xFFC7182A);
  static const Color veryfyCream = Color(0xFFF7F4EF);
  
  // Couleurs principales (aliases pour compatibilité)
  static const Color primary = veryfyBlue;
  static const Color primaryDark = veryfyBlueDeep;
  static const Color accent = veryfyRed;
  
  // Couleurs de fond
  static const Color background = veryfyCream;
  static const Color surface = Color(0xFFFFFFFF); // Blanc pour les cartes
  
  // Couleurs de texte
  static const Color textPrimary = veryfyBlueDeep;
  static const Color textSecondary = Color(0xFF6B7280); // Gris moyen
  static const Color textHint = Color(0xFF9CA3AF); // Gris clair (placeholders)
  
  // Couleurs d'état
  static const Color success = Color(0xFF10B981); // Vert
  static const Color error = veryfyRed;
  static const Color warning = Color(0xFFF59E0B); // Orange
  static const Color info = veryfyBlue;
  
  // Couleurs de bordure
  static const Color border = Color(0xFFE5E7EB); // Gris clair
  static const Color borderFocus = veryfyBlue;
  
  // Couleurs de bouton
  static const Color buttonPrimary = veryfyBlue;
  static const Color buttonSecondary = Color(0xFFFFFFFF);
  static const Color buttonText = Color(0xFFFFFFFF); // Blanc sur bouton bleu
  static const Color buttonTextSecondary = veryfyBlueDeep;
  
  // Couleurs Google
  static const Color googleBlue = Color(0xFF4285F4);
  static const Color googleRed = Color(0xFFEA4335);
  static const Color googleYellow = Color(0xFFFBBC05);
  static const Color googleGreen = Color(0xFF34A853);
}
