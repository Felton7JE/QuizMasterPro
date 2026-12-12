import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../theme/neo_brutal_theme.dart';

/// Cartão físico Neo-Brutalista com borda definida e sombra sólida deslocada.
///
/// Quando [onTap] é informado, aplica animação tátil de afundamento ao tocar.
class NeoCard extends StatefulWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? backgroundColor;
  final Color? borderColor;
  final Color? shadowColor;
  final double borderRadius;
  final double borderWidth;
  final VoidCallback? onTap;
  final bool enableHaptic;
  final String? semanticLabel;

  const NeoCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.backgroundColor,
    this.borderColor,
    this.shadowColor,
    this.borderRadius = 18,
    this.borderWidth = 2,
    this.onTap,
    this.enableHaptic = true,
    this.semanticLabel,
  });

  @override
  State<NeoCard> createState() => _NeoCardState();
}

class _NeoCardState extends State<NeoCard> {
  bool _isPressed = false;

  void _setPressed(bool value) {
    if (widget.onTap == null || _isPressed == value) return;
    setState(() => _isPressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final bg = widget.backgroundColor ?? nb.surface;
    final border = widget.borderColor ?? nb.border;
    final shadow = widget.shadowColor ?? nb.shadow;

    final card = AnimatedContainer(
      duration: const Duration(milliseconds: 90),
      curve: Curves.easeOut,
      transform: Matrix4.translationValues(
        _isPressed ? 2 : 0,
        _isPressed ? 3 : 0,
        0,
      ),
      padding: widget.padding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(widget.borderRadius),
        border: Border.all(color: border, width: widget.borderWidth),
        boxShadow: nb.cardShadow(pressed: _isPressed, color: shadow),
      ),
      child: widget.child,
    );

    if (widget.onTap == null) {
      if (widget.semanticLabel != null) {
        return Semantics(
          label: widget.semanticLabel,
          child: ExcludeSemantics(child: card),
        );
      }
      return card;
    }

    final gesture = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _setPressed(true),
      onTapUp: (_) {
        _setPressed(false);
        if (widget.enableHaptic) HapticFeedback.selectionClick();
        widget.onTap?.call();
      },
      onTapCancel: () => _setPressed(false),
      child: card,
    );

    if (widget.semanticLabel != null) {
      return Semantics(
        button: true,
        label: widget.semanticLabel,
        onTap: widget.onTap,
        child: ExcludeSemantics(child: gesture),
      );
    }

    return Semantics(
      container: true,
      onTap: widget.onTap,
      child: gesture,
    );
  }
}
