import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';

/// Estados visuais da carta de resposta no quiz.
enum NeoAnswerState {
  idle,
  selected,
  correct,
  wrong,
  dimmed,
}

/// Botão-carta tátil para alternativas A/B/C/D nos modos de quiz.
class NeoAnswerOption extends StatefulWidget {
  final String letter;
  final String text;
  final NeoAnswerState state;
  final VoidCallback? onTap;
  final String? trailingText;

  const NeoAnswerOption({
    super.key,
    required this.letter,
    required this.text,
    this.state = NeoAnswerState.idle,
    this.onTap,
    this.trailingText,
  });

  @override
  State<NeoAnswerOption> createState() => _NeoAnswerOptionState();
}

class _NeoAnswerOptionState extends State<NeoAnswerOption> {
  bool _pressed = false;

  String _buildSemanticLabel() {
    final base = 'Opção ${widget.letter}: ${widget.text}';
    final statusSuffix = switch (widget.state) {
      NeoAnswerState.idle => '',
      NeoAnswerState.selected => ', selecionada',
      NeoAnswerState.correct => ', correta',
      NeoAnswerState.wrong => ', incorreta',
      NeoAnswerState.dimmed => '',
    };
    final trailing =
        (widget.trailingText != null && widget.trailingText!.isNotEmpty)
            ? ', ${widget.trailingText}'
            : '';
    return '$base$statusSuffix$trailing';
  }

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final isLocked = widget.onTap == null;

    Color bg = nb.surface;
    Color fg = nb.ink;
    Color letterBg = nb.letterBg;
    Color letterFg = nb.ink;
    IconData? statusIcon;

    switch (widget.state) {
      case NeoAnswerState.idle:
        break;
      case NeoAnswerState.selected:
        bg = AppColors.accentGold;
        fg = AppColors.onBrightInk;
        letterBg = Colors.white;
        letterFg = AppColors.onBrightInk;
        break;
      case NeoAnswerState.correct:
        bg = AppColors.accentMint;
        fg = AppColors.onBrightInk;
        letterBg = Colors.white;
        letterFg = AppColors.onBrightInk;
        statusIcon = Icons.check_rounded;
        break;
      case NeoAnswerState.wrong:
        bg = AppColors.accentCoral;
        fg = AppColors.onBrightInk;
        letterBg = Colors.white;
        letterFg = AppColors.onBrightInk;
        statusIcon = Icons.close_rounded;
        break;
      case NeoAnswerState.dimmed:
        bg = nb.surfaceAlt;
        fg = nb.mutedInk;
        letterBg = nb.surface;
        letterFg = nb.mutedInk;
        break;
    }

    final isDepressed =
        _pressed || widget.state != NeoAnswerState.idle;

    final card = AnimatedOpacity(
      duration: const Duration(milliseconds: 160),
      opacity: widget.state == NeoAnswerState.dimmed ? 0.55 : 1.0,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(0, isDepressed ? 2 : 0, 0),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: widget.state == NeoAnswerState.idle ? nb.border : AppColors.onBrightInk,
            width: 2,
          ),
          boxShadow: nb.buttonShadow(pressed: isDepressed),
        ),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: letterBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: widget.state == NeoAnswerState.idle
                      ? nb.border
                      : AppColors.onBrightInk,
                  width: 1.6,
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                widget.letter,
                style: TextStyle(
                  color: letterFg,
                  fontWeight: FontWeight.w900,
                  fontSize: 14,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                widget.text,
                style: TextStyle(
                  color: fg,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  height: 1.25,
                ),
              ),
            ),
            if (widget.trailingText != null) ...[
              const SizedBox(width: 8),
              Text(
                widget.trailingText!,
                style: TextStyle(
                  color: fg,
                  fontWeight: FontWeight.w900,
                  fontSize: 12,
                ),
              ),
            ],
            if (statusIcon != null) ...[
              const SizedBox(width: 8),
              Icon(statusIcon, color: fg, size: 22),
            ],
          ],
        ),
      ),
    );

    final interactiveCard = isLocked
        ? card
        : GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (_) => setState(() => _pressed = true),
            onTapUp: (_) {
              setState(() => _pressed = false);
              HapticFeedback.lightImpact();
              widget.onTap?.call();
            },
            onTapCancel: () => setState(() => _pressed = false),
            child: card,
          );

    return Semantics(
      button: !isLocked,
      enabled: !isLocked,
      selected: widget.state == NeoAnswerState.selected ? true : null,
      label: _buildSemanticLabel(),
      onTap: isLocked ? null : widget.onTap,
      child: ExcludeSemantics(
        child: interactiveCard,
      ),
    );
  }
}
