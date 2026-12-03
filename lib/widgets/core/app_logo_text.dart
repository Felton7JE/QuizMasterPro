import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';

/// Marca tipográfica unificada do MeuQuiz+ com selo `+` em destaque editorial.
class AppLogoText extends StatelessWidget {
  final double fontSize;
  final TextAlign textAlign;
  final Color? textColor;

  const AppLogoText({
    super.key,
    this.fontSize = 22.0,
    this.textAlign = TextAlign.left,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final ink = textColor ?? nb.ink;
    final align = switch (textAlign) {
      TextAlign.center => MainAxisAlignment.center,
      TextAlign.right || TextAlign.end => MainAxisAlignment.end,
      _ => MainAxisAlignment.start,
    };

    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: align,
      children: [
        Text(
          'MEU QUIZ',
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
            color: ink,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(width: 6),
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: fontSize * 0.28,
            vertical: fontSize * 0.04,
          ),
          decoration: BoxDecoration(
            color: AppColors.accentGold,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: nb.border, width: 1.6),
            boxShadow: nb.pillShadow(),
          ),
          child: Text(
            '+',
            style: TextStyle(
              fontSize: fontSize * 0.86,
              fontWeight: FontWeight.w900,
              color: AppColors.onBrightInk,
              height: 1.05,
            ),
          ),
        ),
      ],
    );
  }

  /// Mantém suporte para uso embutido em `RichText` legado.
  static InlineSpan getSpan({double fontSize = 22.0, Color? textColor}) {
    return TextSpan(
      style: TextStyle(
        fontSize: fontSize,
        fontWeight: FontWeight.w900,
        letterSpacing: -0.3,
      ),
      children: [
        TextSpan(
          text: 'MEU QUIZ ',
          style: TextStyle(color: textColor),
        ),
        const TextSpan(
          text: '+',
          style: TextStyle(
            color: AppColors.accentGold,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }
}
