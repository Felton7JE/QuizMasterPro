import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/store_item.dart';
import '../../providers/core/auth_provider.dart';
import '../../providers/economy/store_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../neo/neo_card.dart';
import '../neo/neo_pill.dart';
import '../neo/neo_segmented_control.dart';

/// Barra compacta de reações rápidas (Emojis & Frases) durante as partidas.
class InGameQuickChatBar extends StatefulWidget {
  final Function(String text, int? itemId) onSelect;
  final int cooldownSecondsRemaining;
  final int totalCooldownSeconds;
  final VoidCallback? onOpenFullSheet;

  const InGameQuickChatBar({
    super.key,
    required this.onSelect,
    this.cooldownSecondsRemaining = 0,
    this.totalCooldownSeconds = 5,
    this.onOpenFullSheet,
  });

  @override
  State<InGameQuickChatBar> createState() => _InGameQuickChatBarState();
}

class _InGameQuickChatBarState extends State<InGameQuickChatBar>
    with SingleTickerProviderStateMixin {
  int _selectedTab = 0;
  bool _isExpanded = false;
  late final AnimationController _animController;
  late final Animation<double> _expandAnimation;

  static const List<String> _defaultEmojis = ['⚡', '🔥', '😂', '😎', '🤯'];
  static const List<String> _defaultPhrases = [
    'Boa sorte!',
    'Muito fácil!',
    'GG!',
    'Por pouco!',
  ];

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
    _expandAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutBack,
    );
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _toggleExpanded() {
    setState(() {
      _isExpanded = !_isExpanded;
      if (_isExpanded) {
        _animController.forward();
      } else {
        _animController.reverse();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final auth = context.watch<AuthProvider>();
    final store = context.watch<StoreProvider>();
    final user = auth.currentUser;
    final isCoolingDown = widget.cooldownSecondsRemaining > 0;

    final purchasedEmotes = store.purchasedItems
        .where((i) => i.type == 'EMOTE' || i.type == 'EMOJI')
        .toList();
    final purchasedPhrases =
        store.purchasedItems.where((i) => i.type == 'TEXT_PHRASE').toList();

    StoreItem? fallbackEmote;
    if (user?.activeEmoteId != null) {
      fallbackEmote = purchasedEmotes
          .cast<StoreItem?>()
          .firstWhere((i) => i?.id == user!.activeEmoteId, orElse: () => null);
    }

    StoreItem? fallbackPhrase;
    if (user?.activePhraseId != null) {
      fallbackPhrase = purchasedPhrases
          .cast<StoreItem?>()
          .firstWhere((i) => i?.id == user!.activePhraseId, orElse: () => null);
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        SizeTransition(
          sizeFactor: _expandAnimation,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: NeoCard(
              padding: const EdgeInsets.all(10),
              borderRadius: 18,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: NeoSegmentedControl<int>(
                          selectedValue: _selectedTab,
                          onChanged: (v) => setState(() => _selectedTab = v),
                          items: const [
                            NeoSegmentItem(value: 0, label: 'Emojis'),
                            NeoSegmentItem(value: 1, label: 'Frases'),
                          ],
                        ),
                      ),
                      if (widget.onOpenFullSheet != null) ...[
                        const SizedBox(width: 8),
                        NeoPill(
                          label: 'Mais',
                          icon: Icons.open_in_new_rounded,
                          onTap: widget.onOpenFullSheet,
                          fontSize: 11,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 44,
                    child: _selectedTab == 0
                        ? _buildEmojiRow(
                            store.equippedEmotes,
                            fallbackEmote,
                            isCoolingDown,
                            nb,
                          )
                        : _buildPhraseRow(
                            store.equippedPhrases,
                            fallbackPhrase,
                            isCoolingDown,
                            nb,
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
        NeoPill(
          label: isCoolingDown
              ? '${widget.cooldownSecondsRemaining}s'
              : (_isExpanded ? 'Fechar' : 'Reagir'),
          icon: isCoolingDown
              ? Icons.timer_outlined
              : (_isExpanded
                  ? Icons.keyboard_arrow_down_rounded
                  : Icons.emoji_emotions_rounded),
          backgroundColor: isCoolingDown ? nb.surfaceAlt : AppColors.accentGold,
          textColor: isCoolingDown ? nb.mutedInk : AppColors.onBrightInk,
          iconColor: isCoolingDown ? nb.mutedInk : AppColors.onBrightInk,
          tabularNumbers: true,
          onTap: _toggleExpanded,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        ),
      ],
    );
  }

  Widget _buildEmojiRow(
    List<StoreItem> equipped,
    StoreItem? fallback,
    bool isCoolingDown,
    NeoBrutalTheme nb,
  ) {
    final entries = <(String value, int? id, bool eq)>[
      if (equipped.isNotEmpty)
        ...equipped.map((e) => (e.value, e.id, true))
      else if (fallback != null)
        (fallback.value, fallback.id, true)
      else
        ..._defaultEmojis.map((e) => (e, null, false)),
    ];

    return ListView.separated(
      scrollDirection: Axis.horizontal,
      itemCount: entries.length,
      separatorBuilder: (_, __) => const SizedBox(width: 8),
      itemBuilder: (_, i) {
        final item = entries[i];
        return Semantics(
          button: !isCoolingDown,
          enabled: !isCoolingDown,
          label: 'Enviar reação ${item.$1}',
          onTap: isCoolingDown
              ? null
              : () {
                  widget.onSelect(item.$1, item.$2);
                  _toggleExpanded();
                },
          child: ExcludeSemantics(
            child: GestureDetector(
              onTap: isCoolingDown
                  ? null
                  : () {
                      widget.onSelect(item.$1, item.$2);
                      _toggleExpanded();
                    },
              child: Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: item.$3 ? nb.pillGold : nb.surfaceAlt,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: nb.border, width: 1.5),
                ),
                child: Text(item.$1, style: const TextStyle(fontSize: 22)),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPhraseRow(
    List<StoreItem> equipped,
    StoreItem? fallback,
    bool isCoolingDown,
    NeoBrutalTheme nb,
  ) {
    final entries = <(String value, int? id, bool eq)>[
      if (equipped.isNotEmpty)
        ...equipped.map((e) => (e.value, e.id, true))
      else if (fallback != null)
        (fallback.value, fallback.id, true)
      else
        ..._defaultPhrases.map((e) => (e, null, false)),
    ];

    return ListView.separated(
      scrollDirection: Axis.horizontal,
      itemCount: entries.length,
      separatorBuilder: (_, __) => const SizedBox(width: 8),
      itemBuilder: (_, i) {
        final item = entries[i];
        return Center(
          child: NeoPill(
            label: item.$1,
            backgroundColor: item.$3 ? nb.pillPink : nb.surfaceAlt,
            onTap: isCoolingDown
                ? null
                : () {
                    widget.onSelect(item.$1, item.$2);
                    _toggleExpanded();
                  },
          ),
        );
      },
    );
  }
}
