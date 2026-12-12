import 'package:flutter/material.dart';
import '../../../models/friend_model.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/neo_brutal_theme.dart';
import '../../../utils/format_utils.dart';
import '../../../widgets/neo/neo_widgets.dart';
import '../../../widgets/profile/cosmetic_avatar.dart';

class FriendRequestCard extends StatelessWidget {
  final FriendModel request;
  final VoidCallback onAccept;
  final VoidCallback onReject;

  const FriendRequestCard({
    super.key,
    required this.request,
    required this.onAccept,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final displayName = FormatUtils.formatPublicUsername(request.username);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: NeoCard(
        padding: const EdgeInsets.all(12),
        backgroundColor: nb.surface,
        child: Row(
          children: [
            CosmeticAvatar(
              radius: 24,
              avatarUrl: request.avatar,
              username: displayName,
              isVip: false,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    displayName,
                    style: TextStyle(
                      color: nb.ink,
                      fontWeight: FontWeight.w900,
                      fontSize: 15.5,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Nível ${request.level} • Quer ser teu amigo',
                    style: TextStyle(
                      color: nb.mutedInk,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                NeoIconTile(
                  icon: Icons.check_rounded,
                  semanticLabel: 'Aceitar pedido de $displayName',
                  backgroundColor: AppColors.accentMint,
                  iconColor: AppColors.onBrightInk,
                  size: 38,
                  iconSize: 20,
                  onTap: onAccept,
                ),
                const SizedBox(width: 8),
                NeoIconTile(
                  icon: Icons.close_rounded,
                  semanticLabel: 'Recusar pedido de $displayName',
                  backgroundColor: AppColors.error,
                  iconColor: Colors.white,
                  size: 38,
                  iconSize: 20,
                  onTap: onReject,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
