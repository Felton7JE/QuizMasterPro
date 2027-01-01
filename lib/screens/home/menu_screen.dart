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
import '../../widgets/core/app_bottom_nav_bar.dart';
import '../../widgets/core/app_logo_text.dart';
import '../../widgets/core/exit_confirm_scope.dart';
import '../../widgets/neo/neo_widgets.dart';
import '../../widgets/profile/cosmetic_avatar.dart';
import '../menu/widgets/recent_activity_section.dart';
import '../menu/widgets/user_gamification_header.dart';
import '../menu/widgets/welcome_section.dart';

class MenuScreen extends StatefulWidget {
  final bool embedded;

  const MenuScreen({super.key, this.embedded = false});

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
    if (widget.embedded) {
      return _buildScreen(context);
    }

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
        titleWidget: const FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: AppLogoText(fontSize: 19),
        ),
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
          const SizedBox(width: 4),
          IconButton(
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
            icon: Icon(Icons.people_alt_rounded, color: nb.ink, size: 21),
            tooltip: 'Amigos',
            onPressed: () =>
                Navigator.pushNamed(context, '/social', arguments: 0),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
            icon: Icon(Icons.settings_rounded, color: nb.ink, size: 21),
            tooltip: 'Configurações',
            onPressed: () => Navigator.pushNamed(context, '/settings'),
          ),
          const SizedBox(width: 4),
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
              return Semantics(
                button: true,
                label: 'Abrir perfil de ${user.username}',
                onTap: () => Navigator.pushNamed(context, '/profile'),
                child: ExcludeSemantics(
                  child: InkWell(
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
                  ),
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
            const RecentActivitySection(),
          ],
        ),
      ),
      bottomNavigationBar: widget.embedded
          ? null
          : AppBottomNavBar(
              activeIndex: 0,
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
        '/study-mode',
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
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            mainAxisExtent: (118 *
                    MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.5))
                .ceilToDouble(),
          ),
          itemBuilder: (context, index) {
            final (title, subtitle, icon, color, route) = modes[index];
            return NeoCard(
              onTap: () => Navigator.pushNamed(context, route),
              semanticLabel: '$title. $subtitle',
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
}
