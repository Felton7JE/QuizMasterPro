import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:toastification/toastification.dart';
import '../theme/app_colors.dart';
import '../theme/neo_brutal_theme.dart';

/// Tipos visuais de notificação flutuante no padrão Neo-Brutalista Editorial.
enum NeoToastKind { success, error, warning, info, reward }

/// Gerenciador central de notificações táteis (toasts) do MeuQuiz+.
class AppSnackBar {
  AppSnackBar._();

  static void showSuccess(
    BuildContext context,
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    HapticFeedback.lightImpact();
    _show(
      context,
      kind: NeoToastKind.success,
      message: message,
      actionLabel: actionLabel,
      onAction: onAction,
      duration: const Duration(seconds: 3),
    );
  }

  static void showError(
    BuildContext context,
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    HapticFeedback.heavyImpact();
    _show(
      context,
      kind: NeoToastKind.error,
      message: message,
      actionLabel: actionLabel,
      onAction: onAction,
      duration: const Duration(seconds: 4),
    );
  }

  static void showInfo(
    BuildContext context,
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    HapticFeedback.selectionClick();
    _show(
      context,
      kind: NeoToastKind.info,
      message: message,
      actionLabel: actionLabel,
      onAction: onAction,
      duration: const Duration(seconds: 3),
    );
  }

  static void showWarning(
    BuildContext context,
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    HapticFeedback.mediumImpact();
    _show(
      context,
      kind: NeoToastKind.warning,
      message: message,
      actionLabel: actionLabel,
      onAction: onAction,
      duration: const Duration(seconds: 4),
    );
  }

  static void showReward(
    BuildContext context,
    String message, {
    String? subtitle,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    HapticFeedback.mediumImpact();
    _show(
      context,
      kind: NeoToastKind.reward,
      message: message,
      subtitle: subtitle,
      actionLabel: actionLabel,
      onAction: onAction,
      duration: const Duration(seconds: 4),
    );
  }

  static void _show(
    BuildContext context, {
    required NeoToastKind kind,
    required String message,
    String? subtitle,
    String? actionLabel,
    VoidCallback? onAction,
    required Duration duration,
  }) {
    try {
      toastification.dismissAll();
      toastification.showCustom(
        context: context,
        alignment: Alignment.topCenter,
        animationDuration: const Duration(milliseconds: 240),
        autoCloseDuration: duration,
        builder: (toastContext, item) {
          return SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: _NeoToastCard(
                kind: kind,
                message: message,
                subtitle: subtitle,
                actionLabel: actionLabel,
                onAction: onAction,
                onDismiss: () => toastification.dismiss(item),
              ),
            ),
          );
        },
      );
    } catch (e) {
      debugPrint('Aviso: Não foi possível mostrar notificação: $e');
    }
  }
}

class _NeoToastCard extends StatefulWidget {
  final NeoToastKind kind;
  final String message;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback onDismiss;

  const _NeoToastCard({
    required this.kind,
    required this.message,
    this.subtitle,
    this.actionLabel,
    this.onAction,
    required this.onDismiss,
  });

  @override
  State<_NeoToastCard> createState() => _NeoToastCardState();
}

class _NeoToastCardState extends State<_NeoToastCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shakeController;
  late final Animation<double> _shakeOffset;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
    );
    _shakeOffset = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0, end: -7), weight: 20),
      TweenSequenceItem(tween: Tween(begin: -7, end: 7), weight: 25),
      TweenSequenceItem(tween: Tween(begin: 7, end: -4), weight: 25),
      TweenSequenceItem(tween: Tween(begin: -4, end: 3), weight: 15),
      TweenSequenceItem(tween: Tween(begin: 3, end: 0), weight: 15),
    ]).animate(CurvedAnimation(parent: _shakeController, curve: Curves.easeOut));

    if (widget.kind == NeoToastKind.error) {
      _shakeController.forward();
    }
  }

  @override
  void dispose() {
    _shakeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final (Color badgeColor, IconData icon, Color cardBg, Color borderColor, Color textColor, Color subColor) =
        switch (widget.kind) {
      NeoToastKind.success => (
          AppColors.accentMint,
          Icons.check_rounded,
          nb.surface,
          AppColors.accentMint,
          nb.ink,
          nb.mutedInk,
        ),
      NeoToastKind.error => (
          AppColors.accentCoral,
          Icons.close_rounded,
          nb.surface,
          AppColors.accentCoral,
          nb.ink,
          nb.mutedInk,
        ),
      NeoToastKind.warning => (
          AppColors.accentGold,
          Icons.priority_high_rounded,
          nb.heroBg,
          AppColors.accentGold,
          nb.ink,
          nb.mutedInk,
        ),
      NeoToastKind.info => (
          AppColors.accentSky,
          Icons.info_outline_rounded,
          nb.surface,
          AppColors.accentSky,
          nb.ink,
          nb.mutedInk,
        ),
      NeoToastKind.reward => (
          Colors.white,
          Icons.emoji_events_rounded,
          AppColors.accentGold,
          AppColors.onBrightInk,
          AppColors.onBrightInk,
          const Color(0xFF27272A),
        ),
    };

    return AnimatedBuilder(
      animation: _shakeOffset,
      builder: (context, child) => Transform.translate(
        offset: Offset(_shakeOffset.value, 0),
        child: child,
      ),
      child: Semantics(
        container: true,
        child: Material(
          color: Colors.transparent,
          child: GestureDetector(
            excludeFromSemantics: true,
            onTap: widget.onDismiss,
            child: Container(
              constraints: const BoxConstraints(maxWidth: 460),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderColor, width: 2),
                boxShadow: nb.cardShadow(),
              ),
              child: Row(
                children: [
                  ExcludeSemantics(
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: badgeColor,
                        borderRadius: BorderRadius.circular(10),
                        border:
                            Border.all(color: AppColors.onBrightInk, width: 1.6),
                        boxShadow: const [
                          BoxShadow(
                            color: AppColors.onBrightInk,
                            offset: Offset(2, 2),
                            blurRadius: 0,
                          ),
                        ],
                      ),
                      child: Icon(icon, color: AppColors.onBrightInk, size: 18),
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Semantics(
                      liveRegion: true,
                      container: true,
                      label: (widget.subtitle != null &&
                              widget.subtitle!.trim().isNotEmpty)
                          ? '${widget.message}. ${widget.subtitle}'
                          : widget.message,
                      child: ExcludeSemantics(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.message,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: textColor,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                height: 1.25,
                              ),
                            ),
                            if (widget.subtitle != null &&
                                widget.subtitle!.trim().isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                widget.subtitle!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: subColor,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (widget.actionLabel != null && widget.onAction != null) ...[
                    const SizedBox(width: 8),
                    Semantics(
                      button: true,
                      label: widget.actionLabel!,
                      onTap: () {
                        widget.onDismiss();
                        widget.onAction?.call();
                      },
                      child: ExcludeSemantics(
                        child: GestureDetector(
                          onTap: () {
                            widget.onDismiss();
                            widget.onAction?.call();
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: widget.kind == NeoToastKind.reward
                                  ? AppColors.accentPink
                                  : nb.surfaceAlt,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: nb.border, width: 1.5),
                            ),
                            child: Text(
                              widget.actionLabel!,
                              style: TextStyle(
                                color: widget.kind == NeoToastKind.reward
                                    ? Colors.white
                                    : nb.ink,
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
