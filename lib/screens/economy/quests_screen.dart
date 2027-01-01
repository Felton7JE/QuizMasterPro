import 'package:flutter/material.dart';
import '../../widgets/core/app_bottom_nav_bar.dart';
import 'package:provider/provider.dart';
import '../../providers/economy/mission_provider.dart';
import '../../providers/economy/store_provider.dart';
import '../../providers/core/auth_provider.dart';
import '../../models/mission_model.dart';
import '../../models/title_model.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../../utils/snackbar_utils.dart';
import '../../widgets/economy/reward_claim_dialog.dart';
import '../../widgets/neo/neo_widgets.dart';
import 'package:quizmaster_pro/widgets/core/loading_logo.dart';

class QuestsScreen extends StatefulWidget {
  final bool embedded;

  const QuestsScreen({super.key, this.embedded = false});

  @override
  State<QuestsScreen> createState() => _QuestsScreenState();
}

class _QuestsScreenState extends State<QuestsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MissionProvider>().fetchMissions();
      context.read<StoreProvider>().loadAllData();
    });
  }

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    return DefaultTabController(
      length: 4,
      child: NeoScaffold(
        bottomNavigationBar:
            widget.embedded ? null : const AppBottomNavBar(activeIndex: 3),
        appBar: NeoAppBar(
          showBack: false,
          title: 'Desafios & Títulos',
          actions: [
            IconButton(
              tooltip: 'Atualizar',
              icon: Icon(Icons.refresh_rounded, color: nb.ink),
              onPressed: () {
                context.read<MissionProvider>().fetchMissions();
                context.read<StoreProvider>().loadAllData();
              },
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(48),
            child: Container(
              decoration: BoxDecoration(
                color: nb.surface,
                border: Border(
                  top: BorderSide(color: nb.divider, width: 1.5),
                  bottom: BorderSide(color: nb.border, width: 2),
                ),
              ),
              child: TabBar(
                indicatorColor: AppColors.accentPink,
                indicatorWeight: 3,
                labelColor: nb.ink,
                unselectedLabelColor: nb.mutedInk,
                labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                isScrollable: MediaQuery.of(context).size.width < 380,
                tabs: const [
                  Tab(text: 'Diárias'),
                  Tab(text: 'Mensais'),
                  Tab(text: 'Conquistas'),
                  Tab(text: 'Títulos'),
                ],
              ),
            ),
          ),
        ),
        body: Consumer<MissionProvider>(
          builder: (context, missionProvider, child) {
            if (missionProvider.isLoading && missionProvider.missions.isEmpty) {
              return const Center(child: LoadingLogo(size: 56));
            }

            if (missionProvider.error != null && missionProvider.missions.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: NeoCard(
                    backgroundColor: nb.surface,
                    borderColor: AppColors.accentCoral,
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const NeoIconTile(
                          icon: Icons.error_outline_rounded,
                          backgroundColor: AppColors.accentCoral,
                          size: 52,
                          iconSize: 28,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Erro ao carregar missões:\n${missionProvider.error}',
                          style: TextStyle(color: nb.ink, fontWeight: FontWeight.w700),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        NeoButton(
                          label: 'Tentar Novamente',
                          icon: Icons.refresh_rounded,
                          onPressed: () => missionProvider.fetchMissions(),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }

            final dailyMissions = missionProvider.missions.where((m) => m.type == 'DAILY').toList();
            final monthlyMissions = missionProvider.missions.where((m) => m.type == 'MONTHLY').toList();
            final milestoneMissions = missionProvider.missions.where((m) => m.type == 'MILESTONE').toList();

            return TabBarView(
              children: [
                _buildMissionList(dailyMissions),
                _buildMissionList(monthlyMissions),
                _buildMissionList(milestoneMissions),
                _buildTitlesTab(context),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildMissionList(List<MissionModel> missions) {
    final nb = context.nb;
    if (missions.isEmpty) {
      return Center(
        child: NeoCard(
          backgroundColor: nb.surface,
          child: Text(
            'Nenhum desafio nesta categoria.',
            style: TextStyle(color: nb.mutedInk, fontWeight: FontWeight.w700),
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        await Future.wait([
          context.read<MissionProvider>().fetchMissions(),
          context.read<StoreProvider>().loadAllData(),
        ]);
      },
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: missions.length,
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: _buildQuestCard(context, missions[index]),
          );
        },
      ),
    );
  }

  Widget _buildQuestCard(BuildContext context, MissionModel mission) {
    final nb = context.nb;
    final rawPercent = mission.targetValue > 0 ? (mission.currentValue / mission.targetValue) : 0.0;
    final percent = rawPercent.clamp(0.0, 1.0);
    final canClaim = mission.isCompleted && !mission.rewardClaimed;

    return NeoCard(
      backgroundColor: nb.surface,
      borderColor: canClaim ? AppColors.accentGold : nb.border,
      borderWidth: canClaim ? 2.5 : 2,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  mission.title,
                  style: TextStyle(
                    color: nb.ink,
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Wrap(
                alignment: WrapAlignment.end,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6,
                runSpacing: 6,
                children: [
                  if (mission.rewardCoins > 0)
                    NeoPill(
                      label: '+${mission.rewardCoins}',
                      icon: Icons.monetization_on_rounded,
                      backgroundColor: AppColors.accentGold,
                      textColor: AppColors.onBrightInk,
                      iconColor: AppColors.onBrightInk,
                      tabularNumbers: true,
                    ),
                  if (mission.rewardItemName != null)
                    NeoPill(
                      label:
                          '${mission.rewardItemType == 'EMOTE' || mission.rewardItemType == 'EMOJI' ? (mission.rewardItemValue ?? '✨') : '💬'} ${mission.rewardItemName!}',
                      backgroundColor: AppColors.accentSky,
                      textColor: AppColors.onBrightInk,
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            mission.description,
            style: TextStyle(color: nb.mutedInk, fontSize: 13, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 12,
                  decoration: BoxDecoration(
                    color: nb.background,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: nb.border, width: 1.5),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: percent,
                      child: Container(
                        color: mission.isCompleted ? AppColors.accentMint : AppColors.accentPink,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '${mission.currentValue}/${mission.targetValue}',
                style: TextStyle(
                  color: nb.ink,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          if (canClaim) ...[
            const SizedBox(height: 14),
            NeoButton(
              label: 'Coletar Recompensa',
              icon: Icons.card_giftcard_rounded,
              variant: NeoButtonVariant.gold,
              fullWidth: true,
              height: 46,
              onPressed: () async {
                final provider = context.read<MissionProvider>();
                final success = await provider.claimReward(mission.id);
                if (success) {
                  if (context.mounted) {
                    context.read<StoreProvider>().loadAllData();
                    RewardClaimDialog.show(
                      context,
                      RewardItemData(
                        title: 'Missão Concluída!',
                        subtitle: mission.title,
                        coins: mission.rewardCoins,
                        itemName: mission.rewardItemName,
                        itemIcon: mission.rewardItemType == 'EMOTE' ||
                                mission.rewardItemType == 'EMOJI'
                            ? (mission.rewardItemValue ?? '✨')
                            : '💬',
                        mainIcon: Icons.emoji_events_rounded,
                        mainColor: AppColors.accentGold,
                      ),
                    );
                  }
                } else if (context.mounted) {
                  AppSnackBar.showError(
                    context,
                    'Erro ao coletar recompensa: ${provider.error}',
                  );
                }
              },
            ),
          ] else if (mission.isCompleted && mission.rewardClaimed) ...[
            const SizedBox(height: 12),
            const Align(
              alignment: Alignment.centerRight,
              child: NeoPill(
                label: 'COLETADO',
                icon: Icons.check_circle_rounded,
                backgroundColor: AppColors.accentMint,
                textColor: AppColors.onBrightInk,
                iconColor: AppColors.onBrightInk,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTitlesTab(BuildContext context) {
    final nb = context.nb;
    return Consumer2<StoreProvider, AuthProvider>(
      builder: (context, storeProv, authProv, child) {
        if (storeProv.isLoading && storeProv.availableTitles.isEmpty) {
          return const Center(child: LoadingLogo(size: 56));
        }

        final allTitles = storeProv.availableTitles;
        final earnedTitles = storeProv.earnedTitles;
        final activeTitleId = authProv.currentUser?.activeTitleId;

        if (allTitles.isEmpty && earnedTitles.isEmpty) {
          return Center(
            child: NeoCard(
              backgroundColor: nb.surface,
              child: Text(
                'Nenhum título disponível.',
                style: TextStyle(color: nb.mutedInk, fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: allTitles.isNotEmpty ? allTitles.length : earnedTitles.length,
          itemBuilder: (context, index) {
            final TitleModel title = allTitles.isNotEmpty ? allTitles[index] : earnedTitles[index];
            final isUnlocked = earnedTitles.any((t) => t.id == title.id);
            final isEquipped = activeTitleId == title.id;

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: NeoCard(
                backgroundColor: nb.surface,
                borderColor: isEquipped
                    ? AppColors.accentGold
                    : isUnlocked
                        ? AppColors.accentSky
                        : nb.border,
                borderWidth: isEquipped ? 2.5 : 2,
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    NeoIconTile(
                      icon: isEquipped
                          ? Icons.military_tech_rounded
                          : isUnlocked
                              ? Icons.emoji_events_rounded
                              : Icons.lock_outline_rounded,
                      backgroundColor: isEquipped
                          ? AppColors.accentGold
                          : isUnlocked
                              ? AppColors.accentSky
                              : nb.surfaceAlt,
                      iconColor: (isEquipped || isUnlocked) ? AppColors.onBrightInk : nb.mutedInk,
                      size: 44,
                      iconSize: 22,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title.name,
                            style: TextStyle(
                              color: isUnlocked ? nb.ink : nb.mutedInk,
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            title.description.isNotEmpty
                                ? title.description
                                : 'Conquiste para desbloquear',
                            style: TextStyle(
                              color: nb.mutedInk,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    if (isEquipped)
                      NeoButton(
                        label: 'Equipado',
                        height: 38,
                        fontSize: 12,
                        variant: NeoButtonVariant.gold,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        onPressed: () async {
                          final ok = await storeProv.unequipTitle();
                          if (context.mounted && ok) {
                            AppSnackBar.showInfo(context, 'Título desequipado!');
                          }
                        },
                      )
                    else if (isUnlocked)
                      NeoButton(
                        label: 'Equipar',
                        height: 38,
                        fontSize: 12,
                        variant: NeoButtonVariant.primary,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        onPressed: () async {
                          final ok = await storeProv.equipTitle(title);
                          if (context.mounted && ok) {
                            RewardClaimDialog.show(
                              context,
                              RewardItemData(
                                title: 'Título Equipado!',
                                subtitle: 'Você está usando o título "${title.name}"!',
                                mainIcon: Icons.military_tech_rounded,
                                mainColor: AppColors.accentGold,
                              ),
                            );
                          }
                        },
                      )
                    else
                      NeoPill(
                        label: 'Bloqueado',
                        backgroundColor: nb.surfaceAlt,
                        textColor: nb.mutedInk,
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
