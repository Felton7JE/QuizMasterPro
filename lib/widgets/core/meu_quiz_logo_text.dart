import 'package:flutter/material.dart';
import 'app_logo_text.dart';

/// Alias compatível com telas que importavam `MeuQuizLogoText`.
class MeuQuizLogoText extends StatelessWidget {
  final double fontSize;
  final Color? textColor;
  final TextAlign textAlign;

  const MeuQuizLogoText({
    super.key,
    this.fontSize = 24.0,
    this.textColor,
    this.textAlign = TextAlign.start,
  });

  @override
  Widget build(BuildContext context) {
    return AppLogoText(
      fontSize: fontSize,
      textColor: textColor,
      textAlign: textAlign,
    );
  }
}
