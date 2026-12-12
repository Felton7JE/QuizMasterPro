import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';

/// Pílula VIP compacta e legível sem cobrir avatares ou truncar títulos.
class VipBadge extends StatelessWidget {
  final double scale;
  final bool showLabel;

  const VipBadge({
    super.key,
    this.scale = 1.0,
    this.showLabel = true,
  });

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 6 * scale,
        vertical: 2 * scale,
      ),
      decoration: BoxDecoration(
        color: AppColors.accentGold,
        borderRadius: BorderRadius.circular(7 * scale),
        border: Border.all(color: nb.border, width: 1.4),
        boxShadow: nb.pillShadow(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.workspace_premium_rounded,
            size: 12 * scale,
            color: AppColors.onBrightInk,
          ),
          if (showLabel) ...[
            SizedBox(width: 2 * scale),
            Text(
              'VIP',
              style: TextStyle(
                color: AppColors.onBrightInk,
                fontSize: 9.5 * scale,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.4,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Micro-badge VIP para listas, lobbies e cantos de avatares.
class VipInlineBadge extends StatelessWidget {
  final double scale;

  const VipInlineBadge({super.key, this.scale = 1.0});

  @override
  Widget build(BuildContext context) {
    return VipBadge(scale: 0.85 * scale, showLabel: false);
  }
}

/// Nome de usuário com destaque VIP limpo e legível em Claro e Noturno.
class VipUsernameText extends StatelessWidget {
  final String username;
  final bool isVip;
  final TextStyle? style;
  final bool showBadge;
  final MainAxisSize mainAxisSize;

  const VipUsernameText({
    super.key,
    required this.username,
    this.isVip = false,
    this.style,
    this.showBadge = true,
    this.mainAxisSize = MainAxisSize.min,
  });

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final baseStyle = (style ??
            TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: nb.ink,
            ))
        .copyWith(color: style?.color ?? nb.ink);

    if (!isVip) {
      return Text(
        username,
        style: baseStyle,
        overflow: TextOverflow.ellipsis,
      );
    }

    return MergeSemantics(
      child: Row(
        mainAxisSize: mainAxisSize,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Flexible(
            child: Text(
              username,
              style: baseStyle.copyWith(fontWeight: FontWeight.w900),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (showBadge) ...[
            const SizedBox(width: 6),
            const VipBadge(scale: 0.85),
          ],
        ],
      ),
    );
  }
}
