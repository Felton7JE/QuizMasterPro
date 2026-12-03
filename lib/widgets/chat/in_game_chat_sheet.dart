import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/store_item.dart';
import '../../providers/core/auth_provider.dart';
import '../../providers/economy/store_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../neo/neo_card.dart';
import '../neo/neo_icon_tile.dart';
import '../neo/neo_pill.dart';
import '../neo/neo_segmented_control.dart';

/// Modal para escolher e enviar emojis e frases durante a partida.
class InGameChatSheet extends StatefulWidget {
  final Function(String text, int? itemId) onSelectPhrase;
  final int cooldownSecondsRemaining;

  const InGameChatSheet({
    super.key,
    required this.onSelectPhrase,
    this.cooldownSecondsRemaining = 0,
  });

  @override
  State<InGameChatSheet> createState() => _InGameChatSheetState();
}

class _InGameChatSheetState extends State<InGameChatSheet> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final auth = context.watch<AuthProvider>();
    final store = context.watch<StoreProvider>();
    final user = auth.currentUser;
    final allItems = [...store.purchasedItems, ...store.availableItems];

    List<StoreItem> equippedPhrases = store.equippedPhrases;
    if (equippedPhrases.isEmpty && user?.activePhraseId != null) {
      final match = allItems.cast<StoreItem?>().firstWhere(
            (i) => i?.id == user!.activePhraseId && i?.type == 'TEXT_PHRASE',
            orElse: () => null,
          );
      if (match != null) equippedPhrases = [match];
    }

    List<StoreItem> equippedEmotes = store.equippedEmotes;
    if (equippedEmotes.isEmpty && user?.activeEmoteId != null) {
      final match = allItems.cast<StoreItem?>().firstWhere(
            (i) =>
                i?.id == user!.activeEmoteId &&
                (i?.type == 'EMOTE' || i?.type == 'EMOJI'),
            orElse: () => null,
          );
      if (match != null) equippedEmotes = [match];
    }

    final isCoolingDown = widget.cooldownSecondsRemaining > 0;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.72,
      ),
      decoration: BoxDecoration(
        color: nb.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        border: Border(
          top: BorderSide(color: nb.border, width: 2.2),
          left: BorderSide(color: nb.border, width: 2),
          right: BorderSide(color: nb.border, width: 2),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 14, 12),
            child: Column(
              children: [
                Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: nb.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const NeoIconTile(
                      icon: Icons.forum_rounded,
                      backgroundColor: AppColors.accentGold,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Reações & Frases',
                            style: TextStyle(
                              color: nb.ink,
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Text(
                            'Envie reações rápidas para os adversários',
                            style: TextStyle(
                              color: nb.mutedInk,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (isCoolingDown)
                      NeoPill(
                        label: '${widget.cooldownSecondsRemaining}s',
                        icon: Icons.timer_outlined,
                        backgroundColor: nb.pillGold,
                        tabularNumbers: true,
                      ),
                    IconButton(
                      icon: Icon(Icons.close_rounded, color: nb.ink),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                NeoSegmentedControl<int>(
                  selectedValue: _tab,
                  onChanged: (v) => setState(() => _tab = v),
                  items: [
                    NeoSegmentItem(
                      value: 0,
                      label: 'Emojis (${equippedEmotes.length}/10)',
                    ),
                    NeoSegmentItem(
                      value: 1,
                      label: 'Frases (${equippedPhrases.length}/5)',
                    ),
                  ],
                ),
              ],
            ),
          ),
          Divider(color: nb.divider, height: 1),
          Flexible(
            child: _tab == 0
                ? _buildEmojisGrid(context, equippedEmotes, isCoolingDown, nb)
                : _buildPhrasesList(context, equippedPhrases, isCoolingDown, nb),
          ),
        ],
      ),
    );
  }

  Widget _buildEmojisGrid(
    BuildContext context,
    List<StoreItem> equippedEmotes,
    bool isCoolingDown,
    NeoBrutalTheme nb,
  ) {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      shrinkWrap: true,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 5,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemCount: 10,
      itemBuilder: (context, index) {
        if (index >= equippedEmotes.length) {
          return Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: nb.surfaceAlt,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: nb.divider, width: 1.5),
            ),
            child: Text(
              '${index + 1}',
              style: TextStyle(
                color: nb.mutedInk,
                fontWeight: FontWeight.w800,
              ),
            ),
          );
        }
        final emote = equippedEmotes[index];
        return NeoCard(
          padding: EdgeInsets.zero,
          borderRadius: 14,
          backgroundColor: nb.heroBg,
          onTap: isCoolingDown
              ? null
              : () {
                  Navigator.pop(context);
                  widget.onSelectPhrase(emote.value, emote.id);
                },
          child: Center(
            child: Text(emote.value, style: const TextStyle(fontSize: 26)),
          ),
        );
      },
    );
  }

  Widget _buildPhrasesList(
    BuildContext context,
    List<StoreItem> equippedPhrases,
    bool isCoolingDown,
    NeoBrutalTheme nb,
  ) {
    if (equippedPhrases.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.chat_bubble_outline_rounded, size: 42, color: nb.mutedInk),
            const SizedBox(height: 10),
            Text(
              'Nenhuma frase equipada',
              style: TextStyle(
                color: nb.ink,
                fontWeight: FontWeight.w900,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Equipe frases na Loja ou no Perfil para usar em partidas.',
              textAlign: TextAlign.center,
              style: TextStyle(color: nb.mutedInk, fontSize: 12.5),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      shrinkWrap: true,
      itemCount: equippedPhrases.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final phrase = equippedPhrases[index];
        return NeoCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          onTap: isCoolingDown
              ? null
              : () {
                  Navigator.pop(context);
                  widget.onSelectPhrase(phrase.value, phrase.id);
                },
          child: Row(
            children: [
              const Icon(Icons.chat_rounded, color: AppColors.accentPink, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '"${phrase.value}"',
                  style: TextStyle(
                    color: nb.ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
