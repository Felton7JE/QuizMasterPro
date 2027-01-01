import 'package:flutter/material.dart';
import '../../../models/friend_model.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/neo_brutal_theme.dart';
import '../../../utils/format_utils.dart';
import '../../../widgets/neo/neo_widgets.dart';
import '../../../widgets/profile/cosmetic_avatar.dart';
import './friend_profile_modal.dart';

class FriendCard extends StatelessWidget {
  final FriendModel friend;
  final VoidCallback onRemove;

  const FriendCard({
    super.key,
    required this.friend,
    required this.onRemove,
  });

  void _showProfileModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => FriendProfileModal(
        friend: friend,
        onRemove: () {
          Navigator.pop(ctx);
          onRemove();
        },
      ),
    );
  }

  void _confirmRemove(BuildContext context, String displayName) {
    final nb = context.nb;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: nb.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: nb.border, width: 2.2),
        ),
        title: Text(
          'Remover Amigo',
          style: TextStyle(color: nb.ink, fontWeight: FontWeight.w900),
        ),
        content: Text(
          'Tens a certeza que queres remover $displayName da tua lista?',
          style: TextStyle(color: nb.mutedInk, fontWeight: FontWeight.w600),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Cancelar',
              style: TextStyle(color: nb.mutedInk, fontWeight: FontWeight.w700),
            ),
          ),
          NeoButton(
            label: 'Remover',
            variant: NeoButtonVariant.danger,
            height: 38,
            onPressed: () {
              Navigator.pop(ctx);
              onRemove();
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final displayName = FormatUtils.formatPublicUsername(friend.username);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: NeoCard(
        padding: const EdgeInsets.all(12),
        backgroundColor: nb.surface,
        onTap: () => _showProfileModal(context),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                button: true,
                label:
                    'Ver perfil de $displayName, nível ${friend.level}, ${friend.currentLeague}',
                onTap: () => _showProfileModal(context),
                child: ExcludeSemantics(
                  child: Row(
                    children: [
                      Stack(
                        children: [
                          CosmeticAvatar(
                            radius: 24,
                            avatarUrl: friend.avatar,
                            username: displayName,
                            isVip: false,
                          ),
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: Container(
                              width: 14,
                              height: 14,
                              decoration: BoxDecoration(
                                color: friend.isOnline
                                    ? AppColors.accentMint
                                    : nb.mutedInk,
                                shape: BoxShape.circle,
                                border:
                                    Border.all(color: nb.surface, width: 2),
                              ),
                            ),
                          ),
                        ],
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
                              'Nível ${friend.level} • ${friend.currentLeague}',
                              style: TextStyle(
                                color: nb.mutedInk,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Semantics(
              button: true,
              label: 'Remover $displayName dos amigos',
              onTap: () => _confirmRemove(context, displayName),
              child: Tooltip(
                message: 'Remover amigo',
                child: ExcludeSemantics(
                  child: InkWell(
                    onTap: () => _confirmRemove(context, displayName),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: AppColors.error.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: nb.border, width: 1.5),
                      ),
                      child: const Icon(
                        Icons.person_remove_rounded,
                        color: AppColors.error,
                        size: 19,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
