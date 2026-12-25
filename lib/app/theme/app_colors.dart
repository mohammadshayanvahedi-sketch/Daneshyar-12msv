// ===== App color palette and theme constants =====
// Centralized colors for the dark glass UI. Each subject has a signature color.
import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Base background — deep navy/space
  static const Color bg = Color(0xFF090B18);
  static const Color bgAlt = Color(0xFF0E1122);
  static const Color panel = Color(0xFF15182B);
  static const Color panelAlt = Color(0xFF1A1E36);
  static const Color stroke = Color(0xFF292B49);

  // Brand identity — neon purple/blue
  static const Color purple = Color(0xFF9B7BFF);
  static const Color blue = Color(0xFF4CD7FF);
  static const Color purpleDark = Color(0xFF5B47A8);

  // Accent yellow for symbol glow effects (e.g., math radicals)
  static const Color glowYellow = Color(0xFFFFD93D);
  static const Color glowYellowSoft = Color(0xFFFFE57A);

  // Glass overlay
  static Color glassFill = Colors.white.withOpacity(0.04);
  static Color glassBorder = Colors.white.withOpacity(0.10);

  // Text
  static const Color textPrimary = Color(0xFFF7F5FF);
  static const Color textSecondary = Color(0xFFAAA9C6);
  static const Color textMuted = Color(0xFF6F7099);

  // Status
  static const Color success = Color(0xFF52E0B5);
  static const Color warning = Color(0xFFFFC66D);
  static const Color danger = Color(0xFFFF6B81);

  // Subject signature colors — used for accents on subject cards.
  static const Color biology = Color(0xFF52E0B5);
  static const Color chemistry = Color(0xFF64C8FF);
  static const Color physics = Color(0xFFFFC66D);
  static const Color math = Color(0xFFB69BFF);
  static const Color persian = Color(0xFFFF8EB6);
  static const Color arabic = Color(0xFF7CE6E6);
  static const Color english = Color(0xFF8DE7A8);

  // Background themes — selectable in settings.
  static const List<List<Color>> bgThemes = [
    [Color(0xFF090B18), Color(0xFF15182B), Color(0xFF1B1F3A)], // Purple-blue (default)
    [Color(0xFF070A12), Color(0xFF0E1322), Color(0xFF10182B)], // Midnight navy
    [Color(0xFF1A0F08), Color(0xFF2B1A0A), Color(0xFF3A2410)], // Golden-dark
    [Color(0xFF06150F), Color(0xFF0B2218), Color(0xFF103024)], // Forest dark
  ];
}

/// Returns the signature color for a subject by its id.
Color subjectColor(String id) {
  switch (id) {
    case 'biology':
      return AppColors.biology;
    case 'chemistry':
      return AppColors.chemistry;
    case 'physics':
      return AppColors.physics;
    case 'math':
      return AppColors.math;
    case 'persian':
      return AppColors.persian;
    case 'arabic':
      return AppColors.arabic;
    case 'english':
      return AppColors.english;
    default:
      return AppColors.purple;
  }
}
