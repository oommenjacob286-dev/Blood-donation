import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// App-wide color palette and design constants
class AppColors {
  // Primary Blood Red Colors
  static const Color primary = Color(0xFFD32F2F); // Medical red
  static const Color primaryDark = Color(0xFFB71C1C);
  static const Color primaryLight = Color(0xFFEF5350);

  // Background & Surfaces
  static const Color background = Color(0xFFF8F9FA); // Light grey background
  static const Color surface = Color(0xFFFFFFFF);
  static const Color cardBackground = Color(0xFFFFFFFF);

  static const Color shadow = Color(0x1A000000);

  // Sidebar Colors
  static const Color sidebarBackground = Color(
    0xFF1A1A1A,
  ); // Dark sidebar for contrast
  static const Color sidebarSelected = Color(0xFFD32F2F);

  // Text Colors
  static const Color textPrimary = Color(0xFF212529);
  static const Color textSecondary = Color(0xFF6C757D);
  static const Color textLight = Color(0xFFFFFFFF);
  static const Color textHint = Color(0xFF9E9E9E);

  // Status Colors
  static const Color success = Color(0xFF2E7D32);
  static const Color error = Color(0xFFC62828);
  static const Color warning = Color(0xFFED6C02);
  static const Color info = Color(0xFF0288D1);
  static const Color accent = Color(0xFFFF6B6B);

  // Gradients
  static const Color gradientStart = Color(0xFFFF6B6B);
  static const Color gradientEnd = Color(0xFFE53935);

  // UI Element Colors
  static const Color border = Color(0xFFDEE2E6);
  static const Color divider = Color(0xFFE9ECEF);
}

class AppTheme {
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        primary: AppColors.primary,
        surface: AppColors.surface,
        error: AppColors.error,
      ),
      textTheme: GoogleFonts.interTextTheme(),
      scaffoldBackgroundColor: AppColors.background,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: AppColors.cardBackground,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.border, width: 1),
        ),
      ),
    );
  }
}

/// App-wide design constants
class AppConstants {
  static const double borderRadiusSmall = 8.0;
  static const double borderRadiusMedium = 12.0;
  static const double borderRadiusLarge = 20.0;

  static const double spacingSmall = 8.0;
  static const double spacingMedium = 16.0;
  static const double spacingLarge = 24.0;

  static const double spacingXLarge = 32.0;
  static const double spacingXSmall = 4.0;

  // Elevation
  static const double elevationMedium = 4.0;
  static const double elevationLow = 2.0;
  static const double elevationHigh = 8.0;
  static const double borderRadiusXLarge = 30.0;

  static const double sidebarWidth = 260.0;
}
