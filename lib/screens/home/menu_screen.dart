import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../providers/core/auth_provider.dart';
import '../../providers/core/theme_provider.dart';
import '../../providers/economy/store_provider.dart';
import '../../services/app_audio_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../../utils/loading_helper.dart';
import '../../widgets/core/app_logo_text.dart';
import '../../widgets/core/exit_confirm_scope.dart';
import '../../widgets/neo/neo_widgets.dart';
import '../../widgets/profile/cosmetic_avatar.dart';
import '../menu/widgets/quick_action_card.dart';
import '../menu/widgets/recent_activity_section.dart';
import '../menu/widgets/user_gamification_header.dart';
import '../menu/widgets/welcome_section.dart';

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  bool _musicStarted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_musicStarted) {
      _musicStarted = true;
      context.read<AppAudioService>().playMenuMusic();
    }
  }

  void _openStore(BuildContext context) {
    LoadingHelper.navigateWithPreload(
      context: context,
      routeName: '/store',
      fetchData: () async {
        final prov = context.read<StoreProvider>();
        if (prov.availableItems.isEmpty && prov.availableTitles.isEmpty) {
          await prov.loadAllData();
        }
      },
      extractImageUrls: () {
        final prov = context.read<StoreProvider>();
        return [
          ...prov.availableItems.map((e) => e.value),
          ...prov.purchasedItems.map((e) => e.value),
        ];
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ExitConfirmScope(
      title: 'Sair do MeuQuiz+?',
      message: 'Tens a certeza que queres fechar a aplicação?',
      confirmLabel: 'Fechar app',
      cancelLabel: 'Ficar',
      icon: Icons.power_settings_new_rounded,
      onConfirm: () => SystemNavigator.pop(),
      child: _buildScreen(context),
    );
  }

  Widget _buildScreen(BuildContext context) {
    final nb = context.nb;
    final themeProvider = context.watch<ThemeProvider>();

    return NeoScaffold(
      appBar: NeoAppBar(
        showBack: false,
        titleWidget: const AppLogoText(fontSize: 19),
        actions: [
          NeoPill(
            label: themeProvider.isDarkMode ? 'Noite' : 'Dia',
            icon: themeProvider.isDarkMode
                ? Icons.dark_mode_rounded
                : Icons.light_mode_rounded,
            backgroundColor: nb.surface,
            iconColor: AppColors.accentGold,
            fontSize: 11,
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            onTap: themeProvider.toggleTheme,
          ),
          const SizedBox(width: 6),
          IconButton(
            icon: Icon(Icons.people_alt_rounded, color: nb.ink, size: 22),
            tooltip: 'Amigos',
            onPressed: () =>
                Navigator.pushNamed(context, '/social', arguments: 0),
          ),
          Consumer<AuthProvider>(
            builder: (context, authProvider, child) {
              final user = authProvider.currentUser;
              if (user == null) {
                return NeoPill(
                  label: 'Entrar',
                  backgroundColor: AppColors.accentGold,
                  textColor: AppColors.onBrightInk,
                  onTap: () => Navigator.pushNamed(context, '/login'),
                );
              }
              return InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => Navigator.pushNamed(context, '/profile'),
                child: CosmeticAvatar(
                  radius: 19,
                  avatarUrl: user.avatar,
                  username: user.username,
                  activeAvatarId: user.activeAvatarId,
                  activeFrameId: user.activeFrameId,
                  isVip: user.isVip,
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const UserGamificationHeader(),
            const SizedBox(height: 14),
            const WelcomeSection(),
            const SizedBox(height: 22),
            _buildModesBentoGrid(context, nb),
            const SizedBox(height: 22),
            _buildQuickActionsGrid(context, nb),
            const SizedBox(height: 22),
            const RecentActivitySection(),
          ],
        ),
      ),
      bottomNavigationBar: _NeoBottomBar(
        onOpenStore: () => _openStore(context),
      ),
    );
  }

  Widget _buildModesBentoGrid(BuildContext context, NeoBrutalTheme nb) {
    final modes = [
      (
        'Modos Solo',
        'Aventura & Passe',
        Icons.person_rounded,
        AppColors.accentGold,
        '/solo_modes',
      ),
      (
        'Online & Salas',
        '1v1, Equipa & Arena',
        Icons.public_rounded,
        AppColors.accentPink,
        '/online_modes',
      ),
      (
        'Estudo IA',
        'Flashcards & PDFs',
        Icons.school_rounded,
        AppColors.accentLime,
        '/study_modes',
      ),
      (
        'Modo Livre',
        'Treino & Sobrevivência',
        Icons.bolt_rounded,
        AppColors.accentSky,
        '/free-mode',
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Modos de Jogo',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w900,
            color: nb.ink,
          ),
        ),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: modes.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.32,
          ),
          itemBuilder: (context, index) {
            final (title, subtitle, icon, color, route) = modes[index];
            return NeoCard(
              onTap: () => Navigator.pushNamed(context, route),
              padding: const EdgeInsets.all(13),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  NeoIconTile(
                    icon: icon,
                    backgroundColor: color,
                    size: 40,
                    iconSize: 20,
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: nb.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: nb.mutedInk,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildQuickActionsGrid(BuildContext context, NeoBrutalTheme nb) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Ações Rápidas',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w900,
            color: nb.ink,
          ),
        ),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: MediaQuery.of(context).size.width > 600 ? 4 : 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.55,
          children: const [
            QuickActionCard(
              icon: Icons.assignment_turned_in_rounded,
              title: 'Missões',
              description: 'Prêmios diários',
              route: '/quests',
            ),
            QuickActionCard(
              icon: Icons.storefront_rounded,
              title: 'Loja',
              description: 'Selos & Cristais',
              route: '/store',
            ),
            QuickActionCard(
              icon: Icons.emoji_events_rounded,
              title: 'Ranking',
              description: 'Pódio global',
              route: '/ranking',
            ),
            QuickActionCard(
              icon: Icons.settings_rounded,
              title: 'Ajustes',
              description: 'Tema & Áudio',
              route: '/settings',
            ),
          ],
        ),
      ],
    );
  }
}

class _NeoBottomBar extends StatelessWidget {
  final VoidCallback onOpenStore;

  const _NeoBottomBar({required this.onOpenStore});

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    return Container(
      decoration: BoxDecoration(
        color: nb.surface,
        border: Border(top: BorderSide(color: nb.border, width: 2)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              _BottomItem(
                icon: Icons.home_rounded,
                label: 'Início',
                isActive: true,
                onTap: () {},
              ),
              _BottomItem(
                icon: Icons.map_rounded,
                label: 'Jornada',
                onTap: () => Navigator.pushNamed(context, '/solo-map'),
              ),
              _BottomItem(
                icon: Icons.leaderboard_rounded,
                label: 'Ranking',
                onTap: () => Navigator.pushNamed(context, '/ranking'),
              ),
              _BottomItem(
                icon: Icons.storefront_rounded,
                label: 'Loja',
                onTap: onOpenStore,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _BottomItem({
    required this.icon,
    required this.label,
    this.isActive = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 3),
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: isActive
              ? BoxDecoration(
                  color: nb.pillPink,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: nb.border, width: 1.5),
                  boxShadow: nb.pillShadow(),
                )
              : null,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 20,
                color: isActive ? nb.ink : nb.mutedInk,
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isActive ? FontWeight.w900 : FontWeight.w700,
                  color: isActive ? nb.ink : nb.mutedInk,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
