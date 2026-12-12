import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../neo/neo_button.dart';
import '../neo/neo_card.dart';
import '../neo/neo_icon_tile.dart';

/// Mostra o diálogo "Queres sair?" no padrão Neo-Brutalista Claro/Noturno.
Future<bool> showExitConfirmDialog(
  BuildContext context, {
  String title = 'Sair do jogo?',
  String message = 'Se saíres agora, perdes o progresso desta partida.',
  String confirmLabel = 'Sair',
  String cancelLabel = 'Continuar',
  IconData icon = Icons.exit_to_app_rounded,
  Color accentColor = AppColors.accentCoral,
}) async {
  HapticFeedback.lightImpact();
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierColor: Colors.black.withValues(alpha: 0.65),
    builder: (ctx) {
      final nb = ctx.nb;
      return TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.88, end: 1.0),
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutBack,
        builder: (context, scale, child) => Transform.scale(
          scale: scale,
          child: Opacity(opacity: scale.clamp(0.0, 1.0), child: child),
        ),
        child: Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24),
          child: NeoCard(
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
            borderRadius: 22,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                NeoIconTile(
                  icon: icon,
                  backgroundColor: accentColor,
                  size: 56,
                  iconSize: 28,
                  borderRadius: 16,
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: nb.ink,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: nb.mutedInk,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(
                      child: NeoButton(
                        label: cancelLabel,
                        variant: NeoButtonVariant.surface,
                        onPressed: () => Navigator.of(ctx).pop(false),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: NeoButton(
                        label: confirmLabel,
                        variant: NeoButtonVariant.danger,
                        onPressed: () => Navigator.of(ctx).pop(true),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
  return result ?? false;
}

/// Intercepta o botão voltar do sistema e solicita confirmação ao jogador.
class ExitConfirmScope extends StatelessWidget {
  final Widget child;
  final String title;
  final String message;
  final String confirmLabel;
  final String cancelLabel;
  final IconData icon;
  final Color accentColor;
  final VoidCallback? onConfirm;
  final VoidCallback? onBack;
  final bool enabled;

  const ExitConfirmScope({
    super.key,
    required this.child,
    this.title = 'Sair do jogo?',
    this.message = 'Se saíres agora, perdes o progresso desta partida.',
    this.confirmLabel = 'Sair',
    this.cancelLabel = 'Continuar',
    this.icon = Icons.exit_to_app_rounded,
    this.accentColor = AppColors.accentCoral,
    this.onConfirm,
    this.onBack,
    this.enabled = true,
  });

  Future<void> _handleBack(BuildContext context) async {
    if (onBack != null) {
      onBack!();
      return;
    }

    final confirmed = await showExitConfirmDialog(
      context,
      title: title,
      message: message,
      confirmLabel: confirmLabel,
      cancelLabel: cancelLabel,
      icon: icon,
      accentColor: accentColor,
    );
    if (!confirmed || !context.mounted) return;
    if (onConfirm != null) {
      onConfirm!();
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !enabled,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _handleBack(context);
      },
      child: child,
    );
  }
}
