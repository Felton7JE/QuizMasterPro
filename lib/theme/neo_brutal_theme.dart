import 'package:flutter/material.dart';

/// Tokens visuais do sistema Neo-Brutalista Editorial para Claro e Noturno.
@immutable
class NeoBrutalTheme extends ThemeExtension<NeoBrutalTheme> {
  final Brightness brightness;
  final Color background;
  final Color gridLine;
  final Color surface;
  final Color surfaceAlt;
  final Color heroBg;
  final Color ink;
  final Color mutedInk;
  final Color border;
  final Color shadow;
  final Color divider;
  final Color pillPink;
  final Color pillGold;
  final Color pillBlue;
  final Color pillGreen;
  final Color letterBg;

  const NeoBrutalTheme({
    required this.brightness,
    required this.background,
    required this.gridLine,
    required this.surface,
    required this.surfaceAlt,
    required this.heroBg,
    required this.ink,
    required this.mutedInk,
    required this.border,
    required this.shadow,
    required this.divider,
    required this.pillPink,
    required this.pillGold,
    required this.pillBlue,
    required this.pillGreen,
    required this.letterBg,
  });

  bool get isDark => brightness == Brightness.dark;

  static const NeoBrutalTheme light = NeoBrutalTheme(
    brightness: Brightness.light,
    background: Color(0xFFFAF8F5),
    gridLine: Color(0x0A18181B),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFF4F4F5),
    heroBg: Color(0xFFFFF8E1),
    ink: Color(0xFF18181B),
    mutedInk: Color(0xFF52525B),
    border: Color(0xFF18181B),
    shadow: Color(0xFF18181B),
    divider: Color(0xFFE4E4E7),
    pillPink: Color(0xFFFFE4EE),
    pillGold: Color(0xFFFFF3C4),
    pillBlue: Color(0xFFE0F2FE),
    pillGreen: Color(0xFFDCFCE7),
    letterBg: Color(0xFFFAF8F5),
  );

  static const NeoBrutalTheme dark = NeoBrutalTheme(
    brightness: Brightness.dark,
    background: Color(0xFF121217),
    gridLine: Color(0x0CF4F1EA),
    surface: Color(0xFF1E1E26),
    surfaceAlt: Color(0xFF282833),
    heroBg: Color(0xFF231E15),
    ink: Color(0xFFF5F2EB),
    mutedInk: Color(0xFFA4A1AE),
    border: Color(0xFFDDD7CB),
    shadow: Color(0xFF524F5E),
    divider: Color(0xFF2E2E3A),
    pillPink: Color(0xFF3B1B29),
    pillGold: Color(0xFF332915),
    pillBlue: Color(0xFF162B3A),
    pillGreen: Color(0xFF142C1F),
    letterBg: Color(0xFF2A2A35),
  );

  /// Sombra sólida padrão para cards (zero blur).
  List<BoxShadow> cardShadow({bool pressed = false, Color? color}) {
    return [
      BoxShadow(
        color: color ?? shadow,
        offset: pressed ? const Offset(1, 1) : const Offset(3, 4),
        blurRadius: 0,
      ),
    ];
  }

  /// Sombra sólida inferior para botões táteis (zero blur).
  List<BoxShadow> buttonShadow({bool pressed = false, Color? color}) {
    return [
      BoxShadow(
        color: color ?? shadow,
        offset: pressed ? const Offset(0, 1) : const Offset(0, 4),
        blurRadius: 0,
      ),
    ];
  }

  /// Sombra compacta para pílulas e badges pequenos.
  List<BoxShadow> pillShadow({Color? color}) {
    return [
      BoxShadow(
        color: color ?? shadow,
        offset: const Offset(2, 2),
        blurRadius: 0,
      ),
    ];
  }

  @override
  NeoBrutalTheme copyWith({
    Brightness? brightness,
    Color? background,
    Color? gridLine,
    Color? surface,
    Color? surfaceAlt,
    Color? heroBg,
    Color? ink,
    Color? mutedInk,
    Color? border,
    Color? shadow,
    Color? divider,
    Color? pillPink,
    Color? pillGold,
    Color? pillBlue,
    Color? pillGreen,
    Color? letterBg,
  }) {
    return NeoBrutalTheme(
      brightness: brightness ?? this.brightness,
      background: background ?? this.background,
      gridLine: gridLine ?? this.gridLine,
      surface: surface ?? this.surface,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      heroBg: heroBg ?? this.heroBg,
      ink: ink ?? this.ink,
      mutedInk: mutedInk ?? this.mutedInk,
      border: border ?? this.border,
      shadow: shadow ?? this.shadow,
      divider: divider ?? this.divider,
      pillPink: pillPink ?? this.pillPink,
      pillGold: pillGold ?? this.pillGold,
      pillBlue: pillBlue ?? this.pillBlue,
      pillGreen: pillGreen ?? this.pillGreen,
      letterBg: letterBg ?? this.letterBg,
    );
  }

  @override
  NeoBrutalTheme lerp(ThemeExtension<NeoBrutalTheme>? other, double t) {
    if (other is! NeoBrutalTheme) return this;
    return NeoBrutalTheme(
      brightness: t < 0.5 ? brightness : other.brightness,
      background: Color.lerp(background, other.background, t)!,
      gridLine: Color.lerp(gridLine, other.gridLine, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceAlt: Color.lerp(surfaceAlt, other.surfaceAlt, t)!,
      heroBg: Color.lerp(heroBg, other.heroBg, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      mutedInk: Color.lerp(mutedInk, other.mutedInk, t)!,
      border: Color.lerp(border, other.border, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      pillPink: Color.lerp(pillPink, other.pillPink, t)!,
      pillGold: Color.lerp(pillGold, other.pillGold, t)!,
      pillBlue: Color.lerp(pillBlue, other.pillBlue, t)!,
      pillGreen: Color.lerp(pillGreen, other.pillGreen, t)!,
      letterBg: Color.lerp(letterBg, other.letterBg, t)!,
    );
  }
}

/// Acesso direto aos tokens Neo-Brutalistas via `context.nb`.
extension NeoBrutalThemeContext on BuildContext {
  NeoBrutalTheme get nb {
    final ext = Theme.of(this).extension<NeoBrutalTheme>();
    if (ext != null) return ext;
    return Theme.of(this).brightness == Brightness.dark
        ? NeoBrutalTheme.dark
        : NeoBrutalTheme.light;
  }
}
