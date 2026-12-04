import 'package:flutter/material.dart';

/// Palet SodiScan Redesign 2026: navy sebagai identitas, kanvas abu kebiruan, dan garis tipis.
/// Hijau, oranye, dan merah sengaja tidak ada di sini karena khusus untuk status risiko
/// (lihat `risk_status_badge.dart`).
class AppColors {
  static const Color navy950 = Color(0xFF081428);
  static const Color navy900 = Color(0xFF0D1F3F);
  static const Color navy800 = Color(0xFF142B52);
  static const Color navy700 = Color(0xFF1F3D6E);
  static const Color navy500 = Color(0xFF4A6490);
  static const Color navy100 = Color(0xFFDFE6F1);
  static const Color navy50 = Color(0xFFEEF2F8);

  static const Color canvas = Color(0xFFF5F7FA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color line = Color(0xFFE5E9F0);

  static const Color ink = Color(0xFF0F172A);
  static const Color muted = Color(0xFF5B6475);
  static const Color placeholder = Color(0xFF8A93A3);
  static const Color chevron = Color(0xFFB3BAC6);
  static const Color switchOff = Color(0xFFD5DBE5);

  static const Color danger = Color(0xFFB02222);
  static const Color dangerSoft = Color(0xFFFDEAEA);

  /// Gradasi kartu ringkasan harian (150°): navy terang di kiri atas ke navy gelap.
  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment(-0.5, -1),
    end: Alignment(0.5, 1),
    colors: [Color(0xFF23447A), navy800, navy900],
    stops: [0, 0.48, 1],
  );

  /// Gradasi ikon aplikasi / logo.
  static const LinearGradient logoGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [navy700, navy900, navy950],
    stops: [0, 0.55, 1],
  );
}

class AppRadius {
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 28;
}

/// Bayangan lembut untuk elemen yang mengambang (bottom nav, kartu ringkasan).
const List<BoxShadow> floatingShadow = [
  BoxShadow(color: Color(0x400D1F3F), blurRadius: 34, offset: Offset(0, 14), spreadRadius: -12),
];

ThemeData buildAppTheme() {
  final colorScheme = ColorScheme.fromSeed(
    seedColor: AppColors.navy900,
    primary: AppColors.navy900,
    onPrimary: Colors.white,
    primaryContainer: AppColors.navy50,
    onPrimaryContainer: AppColors.navy800,
    secondary: AppColors.navy700,
    secondaryContainer: AppColors.navy50,
    onSecondaryContainer: AppColors.navy800,
    surface: AppColors.surface,
    onSurface: AppColors.ink,
    onSurfaceVariant: AppColors.muted,
    surfaceContainerHighest: AppColors.navy50,
    outline: AppColors.navy100,
    outlineVariant: AppColors.line,
    error: AppColors.danger,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: colorScheme);
  final textTheme = base.textTheme
      .apply(bodyColor: AppColors.ink, displayColor: AppColors.navy900)
      .copyWith(
        headlineMedium: base.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -1),
        headlineSmall: base.textTheme.headlineSmall?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
          color: AppColors.navy900,
        ),
        titleLarge: base.textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
          color: AppColors.navy900,
        ),
        titleMedium: base.textTheme.titleMedium?.copyWith(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.1,
          color: AppColors.navy900,
        ),
        titleSmall: base.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700, color: AppColors.ink),
        bodyMedium: base.textTheme.bodyMedium?.copyWith(height: 1.4),
        bodySmall: base.textTheme.bodySmall?.copyWith(color: AppColors.muted, height: 1.4),
        labelLarge: base.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600, letterSpacing: 0),
      );
  final inputRadius = BorderRadius.circular(AppRadius.md);
  final buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md));
  final buttonText = textTheme.labelLarge?.copyWith(fontSize: 15);

  return base.copyWith(
    colorScheme: colorScheme,
    textTheme: textTheme,
    scaffoldBackgroundColor: AppColors.canvas,
    splashFactory: InkSparkle.splashFactory,
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.canvas,
      foregroundColor: AppColors.navy900,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleSpacing: 4,
      titleTextStyle: textTheme.titleLarge?.copyWith(fontSize: 17, fontWeight: FontWeight.w600),
      iconTheme: const IconThemeData(color: AppColors.navy900),
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: BorderSide(color: AppColors.line.withValues(alpha: 0.8)),
      ),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: AppColors.navy800,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      horizontalTitleGap: 12,
      titleTextStyle: textTheme.titleSmall?.copyWith(fontSize: 15, fontWeight: FontWeight.w600),
      subtitleTextStyle: textTheme.bodySmall,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? AppColors.navy900 : AppColors.switchOff,
      ),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    dividerTheme: const DividerThemeData(color: AppColors.line, thickness: 1, space: 1),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      prefixIconColor: AppColors.muted,
      suffixIconColor: AppColors.muted,
      suffixStyle: textTheme.bodyMedium?.copyWith(color: AppColors.muted, fontWeight: FontWeight.w600),
      hintStyle: textTheme.bodyLarge?.copyWith(color: AppColors.placeholder),
      helperStyle: textTheme.bodySmall,
      border: OutlineInputBorder(borderRadius: inputRadius),
      enabledBorder: OutlineInputBorder(
        borderRadius: inputRadius,
        borderSide: const BorderSide(color: AppColors.line),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: inputRadius,
        borderSide: const BorderSide(color: AppColors.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: inputRadius,
        borderSide: const BorderSide(color: AppColors.navy700, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: inputRadius,
        borderSide: const BorderSide(color: Color(0xFFE04646)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: inputRadius,
        borderSide: const BorderSide(color: Color(0xFFE04646), width: 2),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: buttonShape,
        textStyle: buttonText,
        elevation: 0,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 52),
        shape: buttonShape,
        foregroundColor: AppColors.navy900,
        side: const BorderSide(color: AppColors.line),
        backgroundColor: AppColors.surface,
        textStyle: buttonText,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.navy800,
        minimumSize: const Size(0, 48),
        textStyle: textTheme.labelLarge?.copyWith(fontSize: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.sm)),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.surface,
      selectedColor: AppColors.navy900,
      showCheckmark: false,
      side: WidgetStateBorderSide.resolveWith(
        (states) => BorderSide(color: states.contains(WidgetState.selected) ? AppColors.navy900 : AppColors.line),
      ),
      shape: const StadiumBorder(),
      labelStyle: textTheme.labelLarge?.copyWith(
        fontSize: 13,
        color: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.selected) ? Colors.white : AppColors.navy900,
        ),
      ),
      iconTheme: const IconThemeData(color: AppColors.navy800, size: 18),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.xl)),
      titleTextStyle: textTheme.titleLarge?.copyWith(fontSize: 18),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: AppColors.line,
      dragHandleSize: Size(40, 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl))),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.navy900,
      linearTrackColor: AppColors.navy50,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.navy950,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
      contentTextStyle: textTheme.bodyMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w500),
      actionTextColor: const Color(0xFF9CC0FF),
    ),
  );
}
