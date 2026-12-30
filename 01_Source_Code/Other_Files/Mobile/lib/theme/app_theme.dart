import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  AppColors._();

  // Surfaces (crisp JanSparsh light canvas matching web dashboard)
  static const Color bgCanvas = Color(0xFFF4F6F9);
  static const Color bgWarm = Color(0xFFF7F9FC);
  static const Color bgVoiceTop = Color(0xFFF4F7FC);
  static const Color bgVoiceMid = Color(0xFFEEF3FA);
  static const Color bgVoiceBottom = Color(0xFFF9EDF4);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSoft = Color(0xFFEDF2FA);
  static const Color surfaceTint = Color(0xFFEAF1FB);
  static const Color border = Color(0xFFEDF1F7);
  static const Color borderStrong = Color(0xFFDCE4F0);

  // Typography & Obsidian dark chrome
  static const Color inkPrimary = Color(0xFF14161A);
  static const Color obsidian = Color(0xFF121316);
  static const Color inkSecondary = Color(0xFF6E7682);
  static const Color inkMuted = Color(0xFF9AA2AE);

  // JanSparsh signature pastel-blue / blush-pink / obsidian palette
  // (existing token names preserved so all screens adopt the new palette automatically)
  static const Color violet = Color(0xFF5A8BD6);
  static const Color violetDeep = Color(0xFF3B6EB5);
  static const Color violetSoft = Color(0xFFEAF1FB);
  static const Color magenta = Color(0xFFE5B3CE);
  static const Color magentaSoft = Color(0xFFF9EDF4);
  static const Color coral = Color(0xFF8FB3E8);
  static const Color peach = Color(0xFFF3C44E);
  static const Color lavenderGlow = Color(0xFFB7CFF2);

  // Semantic civic status (soft pastel fills matching reference UI)
  static const Color success = Color(0xFF3FB86A);
  static const Color successSoft = Color(0xFFE3F5E8);
  static const Color warning = Color(0xFFB57C0B);
  static const Color warningSoft = Color(0xFFFEF5DC);
  static const Color danger = Color(0xFF9B4875);
  static const Color dangerSoft = Color(0xFFF9EDF4);
  static const Color info = Color(0xFF3B6EB5);
  static const Color infoSoft = Color(0xFFEAF1FB);

  // Clean subtle gradients
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF121316), Color(0xFF1E2430), Color(0xFF5A8BD6)],
  );

  static const LinearGradient buttonGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFF121316), Color(0xFF1E232D)],
  );

  static const LinearGradient orbGradient = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [
      Color(0xFF8FB3E8),
      Color(0xFF5A8BD6),
      Color(0xFFE5B3CE),
      Color(0xFFF3C44E),
    ],
  );

  static const LinearGradient cardHeroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFFFFF), Color(0xFFF4F7FC), Color(0xFFEDF2FA)],
  );

  static const LinearGradient voiceBackdrop = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      bgVoiceTop,
      bgVoiceMid,
      bgVoiceBottom,
      Color(0xFFFFFFFF),
    ],
    stops: [0.0, 0.35, 0.72, 1.0],
  );

  static List<BoxShadow> softShadow({
    Color color = const Color(0xFF111827),
    double opacity = 0.045,
    double blur = 18,
    double y = 6,
  }) {
    return [
      BoxShadow(
        color: color.withValues(alpha: opacity),
        blurRadius: blur,
        offset: Offset(0, y),
        spreadRadius: 0,
      ),
    ];
  }

  static List<BoxShadow> cardShadow = [
    BoxShadow(
      color: const Color(0xFF111827).withValues(alpha: 0.035),
      blurRadius: 16,
      offset: const Offset(0, 4),
    ),
  ];

  static List<BoxShadow> orbShadow = [
    BoxShadow(
      color: const Color(0xFF8FB3E8).withValues(alpha: 0.32),
      blurRadius: 28,
      offset: const Offset(0, 14),
      spreadRadius: -4,
    ),
    BoxShadow(
      color: const Color(0xFFE5B3CE).withValues(alpha: 0.25),
      blurRadius: 22,
      offset: const Offset(-4, 8),
      spreadRadius: -4,
    ),
  ];
}

class AppTheme {
  AppTheme._();

  static ThemeData light() {
    final baseText = GoogleFonts.plusJakartaSansTextTheme();

    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.violet,
      brightness: Brightness.light,
      primary: AppColors.obsidian,
      secondary: AppColors.coral,
      surface: AppColors.surface,
      error: AppColors.danger,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.bgCanvas,
      textTheme: baseText.copyWith(
        displaySmall: baseText.displaySmall?.copyWith(
          color: AppColors.inkPrimary,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.8,
          height: 1.15,
        ),
        headlineMedium: baseText.headlineMedium?.copyWith(
          color: AppColors.inkPrimary,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
          height: 1.2,
        ),
        headlineSmall: baseText.headlineSmall?.copyWith(
          color: AppColors.inkPrimary,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
        ),
        titleLarge: baseText.titleLarge?.copyWith(
          color: AppColors.inkPrimary,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
        titleMedium: baseText.titleMedium?.copyWith(
          color: AppColors.inkPrimary,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
        ),
        bodyLarge: baseText.bodyLarge?.copyWith(
          color: AppColors.inkPrimary,
          height: 1.45,
        ),
        bodyMedium: baseText.bodyMedium?.copyWith(
          color: AppColors.inkSecondary,
          height: 1.45,
        ),
        labelLarge: baseText.labelLarge?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: AppColors.inkPrimary,
        centerTitle: true,
      ),
      // Borderless soft-elevation cards matching JanSparsh web dashboard
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide.none,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        hintStyle: const TextStyle(color: AppColors.inkMuted, fontSize: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.coral, width: 1.5),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.obsidian,
        contentTextStyle: const TextStyle(
          color: Colors.white,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
