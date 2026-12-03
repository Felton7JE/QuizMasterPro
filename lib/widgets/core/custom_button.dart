import 'package:flutter/material.dart';
import '../neo/neo_button.dart';

/// Wrapper compatível que delega ao [NeoButton] tátil do novo Design System.
class CustomButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isPrimary;
  final IconData? icon;
  final bool isLarge;

  const CustomButton({
    super.key,
    required this.text,
    this.onPressed,
    this.isPrimary = true,
    this.icon,
    this.isLarge = false,
  });

  @override
  Widget build(BuildContext context) {
    final isSmall = MediaQuery.of(context).size.width < 600;
    return NeoButton(
      label: text,
      onPressed: onPressed,
      variant: isPrimary ? NeoButtonVariant.primary : NeoButtonVariant.surface,
      icon: icon,
      height: isLarge ? (isSmall ? 50 : 54) : (isSmall ? 44 : 48),
      fontSize: isLarge ? 15 : 13.5,
    );
  }
}
