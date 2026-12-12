import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';

/// Variantes visuais oficiais para botões táteis do MeuQuiz+.
enum NeoButtonVariant {
  primary,
  gold,
  mint,
  sky,
  danger,
  surface,
}

/// Botão tátil 3D com borda sólida e afundamento mecânico ao toque.
class NeoButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final NeoButtonVariant variant;
  final IconData? icon;
  final bool isLoading;
  final bool fullWidth;
  final double height;
  final double borderRadius;
  final double fontSize;
  final EdgeInsetsGeometry? padding;
  final String? semanticLabel;

  const NeoButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = NeoButtonVariant.primary,
    this.icon,
    this.isLoading = false,
    this.fullWidth = false,
    this.height = 48,
    this.borderRadius = 14,
    this.fontSize = 14,
    this.padding,
    this.semanticLabel,
  });

  @override
  State<NeoButton> createState() => _NeoButtonState();
}

class _NeoButtonState extends State<NeoButton> {
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null && !widget.isLoading;

  (Color bg, Color fg) _resolveColors(NeoBrutalTheme nb) {
    switch (widget.variant) {
      case NeoButtonVariant.primary:
        return (AppColors.accentPink, Colors.white);
      case NeoButtonVariant.gold:
        return (AppColors.accentGold, AppColors.onBrightInk);
      case NeoButtonVariant.mint:
        return (AppColors.accentMint, AppColors.onBrightInk);
      case NeoButtonVariant.sky:
        return (AppColors.accentSky, AppColors.onBrightInk);
      case NeoButtonVariant.danger:
        return (AppColors.accentCoral, AppColors.onBrightInk);
      case NeoButtonVariant.surface:
        return (nb.surface, nb.ink);
    }
  }

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final (bg, fg) = _resolveColors(nb);
    final effectiveBg = _enabled ? bg : nb.surfaceAlt;
    final effectiveFg = _enabled ? fg : nb.mutedInk;
    final effectiveBorder = _enabled ? nb.border : nb.divider;

    final button = AnimatedContainer(
      duration: const Duration(milliseconds: 80),
      curve: Curves.easeOut,
      height: widget.height,
      width: widget.fullWidth ? double.infinity : null,
      transform: Matrix4.translationValues(0, (_pressed && _enabled) ? 3 : 0, 0),
      padding: widget.padding ?? const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(
        color: effectiveBg,
        borderRadius: BorderRadius.circular(widget.borderRadius),
        border: Border.all(color: effectiveBorder, width: 2),
        boxShadow: _enabled
            ? nb.buttonShadow(pressed: _pressed)
            : const [],
      ),
      child: Center(
        widthFactor: widget.fullWidth ? null : 1,
        child: widget.isLoading
            ? SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: effectiveFg,
                ),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (widget.icon != null) ...[
                    Icon(widget.icon, color: effectiveFg, size: widget.fontSize + 4),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(
                      widget.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: effectiveFg,
                        fontSize: widget.fontSize,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );

    return Semantics(
      button: true,
      enabled: _enabled,
      label: widget.semanticLabel ??
          (widget.isLoading ? '${widget.label}, a carregar' : widget.label),
      onTap: _enabled ? widget.onPressed : null,
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: _enabled ? (_) => setState(() => _pressed = true) : null,
          onTapUp: _enabled
              ? (_) {
                  setState(() => _pressed = false);
                  HapticFeedback.lightImpact();
                  widget.onPressed?.call();
                }
              : null,
          onTapCancel:
              _enabled ? () => setState(() => _pressed = false) : null,
          child: button,
        ),
      ),
    );
  }
}
