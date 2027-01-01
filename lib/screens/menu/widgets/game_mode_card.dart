import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/core/auth_provider.dart';
import '../../../providers/economy/season_provider.dart';
import '../../../providers/solo/solo_provider.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/neo_brutal_theme.dart';
import '../../../utils/loading_helper.dart';
import '../../../widgets/neo/neo_button.dart';
import '../../../widgets/neo/neo_card.dart';
import '../../../widgets/neo/neo_icon_tile.dart';
import '../../../widgets/neo/neo_pill.dart';

/// Card reutilizável de modo de jogo com badge, atributos e ação tátil.
class GameModeCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final String players;
  final String duration;
  final String categories;
  final String? badge;
  final String gameMode;

  const GameModeCard({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.players,
    required this.duration,
    required this.categories,
    required this.gameMode,
    this.badge,
  });

  Color _accentForMode() {
    switch (gameMode) {
      case 'solo':
        return AppColors.accentGold;
      case 'season':
        return AppColors.accentPink;
      case 'study':
        return AppColors.accentMint;
      case 'free':
        return AppColors.accentSky;
      case 'team':
        return AppColors.accentSky;
      case 'duel':
        return AppColors.accentPink;
      case 'kahoot':
        return AppColors.accentGold;
      default:
        return AppColors.accentPink;
    }
  }

  (String label, NeoButtonVariant variant, VoidCallback Function(BuildContext))
      _resolveAction() {
    switch (gameMode) {
      case 'solo':
        return (
          'Jogar Solo',
          NeoButtonVariant.gold,
          (ctx) => () {
                LoadingHelper.navigateWithPreload(
                  context: ctx,
                  routeName: '/solo-map',
                  fetchData: () async {
                    final prov = ctx.read<SoloProvider>();
                    if (prov.mapData == null) {
                      await prov.fetchMapProgress();
                    }
                  },
                  extractImageUrls: () {
                    final data = ctx.read<SoloProvider>().mapData;
                    if (data == null) return [];
                    return data.levels.map((l) => l.bossAvatar).toList();
                  },
                );
              },
        );
      case 'season':
        return (
          'Ver Passe',
          NeoButtonVariant.primary,
          (ctx) => () {
                LoadingHelper.navigateWithPreload(
                  context: ctx,
                  routeName: '/season-pass',
                  fetchData: () async {
                    final prov = ctx.read<SeasonProvider>();
                    final userId = ctx.read<AuthProvider>().currentUser?.id;
                    if (userId != null && prov.seasonData == null) {
                      await prov.fetchSeasonProgress(userId);
                    }
                  },
                  extractImageUrls: () {
                    final data = ctx.read<SeasonProvider>().seasonData;
                    if (data == null) return [];
                    return [
                      data.bannerUrl,
                      data.mapBackgroundUrl,
                      data.lockedNodeIconUrl,
                      data.currentNodeIconUrl,
                      data.completedNodeIconUrl,
                      for (final reward in data.rewards) ...[
                        reward.freeRewardImageUrl,
                        reward.premiumRewardImageUrl,
                        reward.bossImageUrl,
                      ],
                    ];
                  },
                );
              },
        );
      case 'study':
        return (
          'Estudar com IA',
          NeoButtonVariant.mint,
          (ctx) => () => Navigator.pushNamed(ctx, '/study-mode'),
        );
      case 'free':
        return (
          'Jogar Agora',
          NeoButtonVariant.sky,
          (ctx) => () => Navigator.pushNamed(ctx, '/free-mode'),
        );
      default:
        return (
          'Criar Sala',
          NeoButtonVariant.primary,
          (ctx) => () => Navigator.pushNamed(
                ctx,
                '/create-room',
                arguments: {'gameMode': gameMode},
              ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final accent = _accentForMode();
    final (btnLabel, btnVariant, actionBuilder) = _resolveAction();
    final onTap = actionBuilder(context);

    return NeoCard(
      padding: const EdgeInsets.all(14),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  NeoIconTile(
                    icon: icon,
                    backgroundColor: accent,
                    size: 40,
                    iconSize: 20,
                  ),
                  const Spacer(),
                  if (badge != null)
                    NeoPill(
                      label: badge!,
                      backgroundColor: badge == 'Popular' || badge == 'Quente'
                          ? AppColors.accentGold
                          : AppColors.accentMint,
                      textColor: AppColors.onBrightInk,
                      fontSize: 10,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: nb.ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: nb.mutedInk,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  NeoPill(
                    label: players,
                    icon: Icons.group_rounded,
                    backgroundColor: nb.surfaceAlt,
                    fontSize: 10.5,
                  ),
                  NeoPill(
                    label: duration,
                    icon: Icons.timer_outlined,
                    backgroundColor: nb.surfaceAlt,
                    fontSize: 10.5,
                  ),
                  NeoPill(
                    label: categories,
                    icon: Icons.category_rounded,
                    backgroundColor: nb.surfaceAlt,
                    fontSize: 10.5,
                  ),
                ],
              ),
              if (constraints.hasBoundedHeight) const Spacer(),
              const SizedBox(height: 12),
              NeoButton(
                fullWidth: true,
                height: 42,
                variant: btnVariant,
                label: btnLabel,
                onPressed: onTap,
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Organiza cards de modo em lista no celular (sem corte por proporção) e grade em telas largas.
class GameModeGrid extends StatelessWidget {
  final List<Widget> children;

  const GameModeGrid({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width <= 600) {
      return Column(
        children: [
          for (int i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(height: 14),
            children[i],
          ],
        ],
      );
    }

    final textScale = MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.4);
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 14,
      mainAxisSpacing: 14,
      mainAxisExtent: (265 * textScale).ceilToDouble(),
      children: children,
    );
  }
}
