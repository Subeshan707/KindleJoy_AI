import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  AppColors._();

  // ── Soft Sensory-Safe Palette ────────────────────────────────────────────
  static const Color primary = Color(0xFF7B9FD4);        // soft sky blue
  static const Color primaryLight = Color(0xFFB8D4F0);
  static const Color primaryDark = Color(0xFF4A7AB5);
  static const Color secondary = Color(0xFF9DC8A8);      // soft sage green
  static const Color secondaryLight = Color(0xFFC8E6CC);
  static const Color accent = Color(0xFFE8A87C);         // warm peach
  static const Color accentPurple = Color(0xFFB39DDB);   // soft lavender

  // ── Emotions ─────────────────────────────────────────────────────────────
  static const Color emotionHappy = Color(0xFFFFD580);
  static const Color emotionSad = Color(0xFF90CAF9);
  static const Color emotionAngry = Color(0xFFFFAB91);
  static const Color emotionScared = Color(0xFFCE93D8);
  static const Color emotionTired = Color(0xFFA5D6A7);
  static const Color emotionOverwhelmed = Color(0xFFFFCC80);

  // ── Backgrounds ───────────────────────────────────────────────────────────
  static const Color background = Color(0xFFF7F9FC);
  static const Color backgroundCard = Color(0xFFFFFFFF);
  static const Color backgroundSoft = Color(0xFFEEF4FB);
  static const Color backgroundDark = Color(0xFF1E2A3A);

  // ── Text ─────────────────────────────────────────────────────────────────
  static const Color textPrimary = Color(0xFF2C3E50);
  static const Color textSecondary = Color(0xFF6B7C93);
  static const Color textLight = Color(0xFFFFFFFF);
  static const Color textMuted = Color(0xFFA0B0C0);

  // ── Status ───────────────────────────────────────────────────────────────
  static const Color success = Color(0xFF66BB6A);
  static const Color warning = Color(0xFFFFB74D);
  static const Color error = Color(0xFFEF9A9A);

  // ── Shadow ───────────────────────────────────────────────────────────────
  static const Color shadow = Color(0x1A4A7AB5);
}

class AppTheme {
  AppTheme._();

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: const ColorScheme.light(
        primary: AppColors.primary,
        secondary: AppColors.secondary,
        tertiary: AppColors.accent,
        surface: AppColors.backgroundCard,
        onPrimary: AppColors.textLight,
        onSecondary: AppColors.textPrimary,
        onSurface: AppColors.textPrimary,
        error: AppColors.error,
      ),
      scaffoldBackgroundColor: AppColors.background,
      textTheme: GoogleFonts.nunitoTextTheme().copyWith(
        displayLarge: GoogleFonts.nunito(
          fontSize: 32,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
        displayMedium: GoogleFonts.nunito(
          fontSize: 28,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
        headlineMedium: GoogleFonts.nunito(
          fontSize: 24,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
        titleLarge: GoogleFonts.nunito(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
        titleMedium: GoogleFonts.nunito(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
        bodyLarge: GoogleFonts.nunito(
          fontSize: 16,
          fontWeight: FontWeight.w400,
          color: AppColors.textPrimary,
        ),
        bodyMedium: GoogleFonts.nunito(
          fontSize: 14,
          fontWeight: FontWeight.w400,
          color: AppColors.textSecondary,
        ),
        labelLarge: GoogleFonts.nunito(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: AppColors.textLight,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(144, 72),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          elevation: 0,
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.textLight,
          textStyle: GoogleFonts.nunito(
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.backgroundCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.background,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.nunito(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
      ),
      iconTheme: const IconThemeData(color: AppColors.primary, size: 28),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.primary,
        linearTrackColor: AppColors.primaryLight,
      ),
    );
  }
}

// min touch target size constant (kept local to avoid circular imports)
const double kMinTouchTarget = 72.0;
