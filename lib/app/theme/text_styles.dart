// ===== Shared text styles =====
import 'package:flutter/material.dart';
import 'app_colors.dart';

class AppTextStyles {
  AppTextStyles._();

  static const String family = 'Vazirmatn';

  static const TextStyle display = TextStyle(
    fontFamily: family,
    fontSize: 28,
    fontWeight: FontWeight.w900,
    color: AppColors.textPrimary,
    height: 1.3,
  );

  static const TextStyle h1 = TextStyle(
    fontFamily: family,
    fontSize: 23,
    fontWeight: FontWeight.w800,
    color: AppColors.textPrimary,
    height: 1.3,
  );

  static const TextStyle h2 = TextStyle(
    fontFamily: family,
    fontSize: 19,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
    height: 1.4,
  );

  static const TextStyle body = TextStyle(
    fontFamily: family,
    fontSize: 15,
    color: AppColors.textPrimary,
    height: 1.7,
  );

  static const TextStyle bodyMuted = TextStyle(
    fontFamily: family,
    fontSize: 13,
    color: AppColors.textSecondary,
    height: 1.6,
  );

  static const TextStyle caption = TextStyle(
    fontFamily: family,
    fontSize: 11,
    color: AppColors.textMuted,
    height: 1.5,
  );

  static const TextStyle button = TextStyle(
    fontFamily: family,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    color: AppColors.bg,
    height: 1.2,
  );
}
