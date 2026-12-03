import 'package:flutter/material.dart';

/// Paleta central de marca e acentos semânticos do MeuQuiz+.
///
/// Para cores dependentes de tema (fundo, superfície, texto, borda e sombra),
/// utilize `context.nb` (`NeoBrutalTheme`) em vez de constantes fixas.
class AppColors {
  AppColors._();

  // ─── Acentos de Marca (Neo-Brutalismo Editorial) ─────────────────────────
  static const Color accentPink = Color(0xFFFF3B7F);
  static const Color accentPinkSoft = Color(0xFFFF4D8D);
  static const Color accentGold = Color(0xFFFFBE0B);
  static const Color accentMint = Color(0xFF4ADE80);
  static const Color accentLime = Color(0xFF65D01E);
  static const Color accentSky = Color(0xFF38BDF8);
  static const Color accentCoral = Color(0xFFFB7185);
  static const Color onBrightInk = Color(0xFF141418);

  // ─── Aliases Semânticos (compatibilidade com código legado) ─────────────
  static const Color primary = accentPink;
  static const Color secondary = accentGold;
  static const Color warning = accentGold;
  static const Color success = accentMint;
  static const Color error = accentCoral;
  static const Color info = accentSky;

  // Fallback neutro escuro caso algum módulo legado ainda leia estaticamente.
  static const Color background = Color(0xFF121217);
  static const Color surface = Color(0xFF1E1E26);
  static const Color border = Color(0xFFDDD7CB);
}
