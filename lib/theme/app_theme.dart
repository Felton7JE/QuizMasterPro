import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_colors.dart';
import 'neo_brutal_theme.dart';

/// Construtor central do `ThemeData` para Modo Claro e Modo Noturno.
class AppTheme {
  AppTheme._();

  static ThemeData light() => _build(NeoBrutalTheme.light);

  static ThemeData dark() => _build(NeoBrutalTheme.dark);

  static ThemeData _build(NeoBrutalTheme nb) {
    final isDark = nb.isDark;
    final colorScheme = ColorScheme(
      brightness: nb.brightness,
      primary: AppColors.accentPink,
      onPrimary: Colors.white,
      secondary: AppColors.accentGold,
      onSecondary: AppColors.onBrightInk,
      tertiary: AppColors.accentSky,
      onTertiary: AppColors.onBrightInk,
      error: AppColors.accentCoral,
      onError: AppColors.onBrightInk,
      surface: nb.surface,
      onSurface: nb.ink,
      outline: nb.border,
      surfaceContainerHighest: nb.surfaceAlt,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: nb.brightness,
      colorScheme: colorScheme,
      primaryColor: AppColors.accentPink,
      scaffoldBackgroundColor: nb.background,
      extensions: [nb],
      appBarTheme: AppBarTheme(
        backgroundColor: nb.background,
        foregroundColor: nb.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle:
            isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        iconTheme: IconThemeData(color: nb.ink),
        titleTextStyle: TextStyle(
          color: nb.ink,
          fontSize: 18,
          fontWeight: FontWeight.w900,
          letterSpacing: -0.2,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: nb.divider,
        thickness: 1,
        space: 1,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: nb.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: nb.border, width: 2),
        ),
        titleTextStyle: TextStyle(
          color: nb.ink,
          fontSize: 19,
          fontWeight: FontWeight.w900,
        ),
        contentTextStyle: TextStyle(
          color: nb.mutedInk,
          fontSize: 14,
          height: 1.45,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: nb.surface,
        contentTextStyle: TextStyle(
          color: nb.ink,
          fontWeight: FontWeight.w700,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: nb.border, width: 2),
        ),
        behavior: SnackBarBehavior.floating,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: nb.surface,
        hintStyle: TextStyle(color: nb.mutedInk),
        labelStyle: TextStyle(color: nb.mutedInk, fontWeight: FontWeight.w700),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: nb.border, width: 1.8),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: nb.border, width: 1.8),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.accentPink, width: 2.2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.accentCoral, width: 2),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.accentPink,
          foregroundColor: Colors.white,
          elevation: 0,
          textStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: nb.border, width: 2),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: nb.ink,
          side: BorderSide(color: nb.border, width: 1.8),
          textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.accentPink,
          textStyle: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          return Colors.white;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.accentPink;
          }
          return nb.surfaceAlt;
        }),
        trackOutlineColor: WidgetStatePropertyAll(nb.border),
      ),
      textTheme: TextTheme(
        displaySmall: TextStyle(
          color: nb.ink,
          fontWeight: FontWeight.w900,
          letterSpacing: -0.5,
        ),
        headlineMedium: TextStyle(
          color: nb.ink,
          fontWeight: FontWeight.w900,
          letterSpacing: -0.3,
        ),
        titleLarge: TextStyle(
          color: nb.ink,
          fontWeight: FontWeight.w900,
        ),
        titleMedium: TextStyle(
          color: nb.ink,
          fontWeight: FontWeight.w800,
        ),
        bodyLarge: TextStyle(
          color: nb.ink,
          fontWeight: FontWeight.w600,
        ),
        bodyMedium: TextStyle(
          color: nb.mutedInk,
          fontWeight: FontWeight.w500,
        ),
        labelLarge: TextStyle(
          color: nb.ink,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  /// Estilo numérico tabular para cronômetros, placares e moedas.
  static TextStyle tabular(TextStyle base) => base.copyWith(
        fontFeatures: const [FontFeature.tabularFigures()],
      );
}
