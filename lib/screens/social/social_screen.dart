import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:quizmaster_pro/widgets/core/loading_logo.dart';
import '../../providers/core/auth_provider.dart';
import '../../providers/social/friendship_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../../utils/format_utils.dart';
import '../../utils/snackbar_utils.dart';
import '../../widgets/core/app_bottom_nav_bar.dart';
import '../../widgets/neo/neo_widgets.dart';
import '../../widgets/profile/cosmetic_avatar.dart';
import './widgets/friend_card.dart';
import './widgets/friend_request_card.dart';

class SocialScreen extends StatefulWidget {
  final int initialTabIndex;
  const SocialScreen({super.key, this.initialTabIndex = 0});

  @override
  State<SocialScreen> createState() => _SocialScreenState();
}

class _SocialScreenState extends State<SocialScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 4,
      vsync: this,
      initialIndex: widget.initialTabIndex.clamp(0, 3),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  void _loadData() {
    final userId = context.read<AuthProvider>().currentUser?.id;
    if (userId != null) {
      final int parsedId = int.tryParse(userId) ?? 0;
      if (parsedId > 0) {
        final prov = context.read<FriendshipProvider>();
        prov.initPresence(parsedId);
        prov.fetchFriends(parsedId);
        prov.fetchPendingRequests(parsedId);
      }
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Widget _buildEmptyState(
    BuildContext context, {
    required IconData icon,
    required String message,
  }) {
    final nb = context.nb;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: NeoCard(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
          backgroundColor: nb.surface,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              NeoIconTile(
                icon: icon,
                backgroundColor: nb.surfaceAlt,
                iconColor: nb.mutedInk,
                size: 54,
                iconSize: 26,
              ),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: nb.mutedInk,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;

    return NeoScaffold(
      bottomNavigationBar: const AppBottomNavBar(),
      appBar: NeoAppBar(
        title: 'Social',
        bottom: TabBar(
          controller: _tabController,
          isScrollable: MediaQuery.of(context).size.width < 420,
          indicatorColor: AppColors.accentPink,
          indicatorWeight: 3,
          labelColor: nb.ink,
          unselectedLabelColor: nb.mutedInk,
          labelStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
          unselectedLabelStyle:
              const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
          tabs: const [
            Tab(text: 'Amigos'),
            Tab(text: 'Pedidos'),
            Tab(text: 'Notificações'),
            Tab(text: 'Adicionar'),
          ],
        ),
      ),
      body: Consumer<FriendshipProvider>(
        builder: (innerCtx, provider, child) {
          final userIdStr = context.read<AuthProvider>().currentUser?.id ?? '0';
          final userId = int.tryParse(userIdStr) ?? 0;

          return TabBarView(
            controller: _tabController,
            children: [
              // Tab 1: Amigos
              provider.isLoadingFriends
                  ? const Center(child: LoadingLogo(size: 60))
                  : provider.friends.isEmpty
                      ? _buildEmptyState(
                          context,
                          icon: Icons.group_outlined,
                          message:
                              'Ainda não tens amigos. Vai à aba "Adicionar"!',
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: provider.friends.length,
                          itemBuilder: (context, index) {
                            final friend = provider.friends[index];
                            return FriendCard(
                              friend: friend,
                              onRemove: () =>
                                  provider.removeFriend(userId, friend.id),
                            );
                          },
                        ),

              // Tab 2: Pedidos
              provider.isLoadingRequests
                  ? const Center(child: LoadingLogo(size: 60))
                  : DefaultTabController(
                      length: 2,
                      child: Column(
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              color: nb.surface,
                              border: Border(
                                bottom: BorderSide(color: nb.border, width: 1.5),
                              ),
                            ),
                            child: TabBar(
                              indicatorColor: AppColors.accentGold,
                              indicatorWeight: 3,
                              labelColor: nb.ink,
                              unselectedLabelColor: nb.mutedInk,
                              labelStyle: const TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 13,
                              ),
                              tabs: const [
                                Tab(text: 'Recebidos'),
                                Tab(text: 'Enviados'),
                              ],
                            ),
                          ),
                          Expanded(
                            child: TabBarView(
                              children: [
                                // Recebidos
                                provider.pendingRequests.isEmpty
                                    ? _buildEmptyState(
                                        context,
                                        icon: Icons.mark_email_read_outlined,
                                        message: 'Não tens pedidos pendentes.',
                                      )
                                    : ListView.builder(
                                        padding: const EdgeInsets.all(16),
                                        itemCount:
                                            provider.pendingRequests.length,
                                        itemBuilder: (context, index) {
                                          final request =
                                              provider.pendingRequests[index];
                                          return FriendRequestCard(
                                            request: request,
                                            onAccept: () =>
                                                provider.acceptRequest(
                                                    userId,
                                                    request.friendshipId!),
                                            onReject: () =>
                                                provider.rejectRequest(
                                                    userId,
                                                    request.friendshipId!),
                                          );
                                        },
                                      ),
                                // Enviados
                                provider.sentRequests.isEmpty
                                    ? _buildEmptyState(
                                        context,
                                        icon: Icons.outbox_outlined,
                                        message: 'Não tens pedidos enviados.',
                                      )
                                    : ListView.builder(
                                        padding: const EdgeInsets.all(16),
                                        itemCount:
                                            provider.sentRequests.length,
                                        itemBuilder: (context, index) {
                                          final request =
                                              provider.sentRequests[index];
                                          final publicName =
                                              FormatUtils.formatPublicUsername(
                                                  request.username);
                                          return Padding(
                                            padding: const EdgeInsets.only(
                                                bottom: 12),
                                            child: NeoCard(
                                              padding: const EdgeInsets.all(12),
                                              backgroundColor: nb.surface,
                                              child: Row(
                                                children: [
                                                  CosmeticAvatar(
                                                    radius: 20,
                                                    avatarUrl: request.avatar,
                                                    username: publicName,
                                                    isVip: false,
                                                  ),
                                                  const SizedBox(width: 12),
                                                  Expanded(
                                                    child: Text(
                                                      publicName,
                                                      style: TextStyle(
                                                        color: nb.ink,
                                                        fontWeight:
                                                            FontWeight.w900,
                                                        fontSize: 15,
                                                      ),
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                                  NeoButton(
                                                    label: 'Cancelar',
                                                    variant: NeoButtonVariant
                                                        .danger,
                                                    height: 36,
                                                    fontSize: 12,
                                                    onPressed: () =>
                                                        provider
                                                            .cancelSentRequest(
                                                                userId,
                                                                request
                                                                    .friendshipId!),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

              // Tab 3: Notificações
              _buildEmptyState(
                context,
                icon: Icons.notifications_none_rounded,
                message: 'Nenhuma notificação.',
              ),

              // Tab 4: Adicionar
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: NeoInputField(
                            controller: _searchController,
                            hintText: 'Pesquisar utilizador...',
                            prefixIcon: Icons.search_rounded,
                            onSubmitted: (value) => context
                                .read<FriendshipProvider>()
                                .searchUsers(value),
                          ),
                        ),
                        const SizedBox(width: 10),
                        NeoIconTile(
                          icon: Icons.arrow_forward_rounded,
                          semanticLabel: 'Pesquisar jogadores',
                          backgroundColor: AppColors.accentPink,
                          iconColor: Colors.white,
                          size: 48,
                          iconSize: 22,
                          onTap: () => context
                              .read<FriendshipProvider>()
                              .searchUsers(_searchController.text),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: provider.isLoadingSearch
                          ? const Center(child: LoadingLogo(size: 60))
                          : provider.searchResults.isEmpty
                              ? _buildEmptyState(
                                  context,
                                  icon: Icons.person_search_rounded,
                                  message:
                                      'Usa a barra de pesquisa para encontrar amigos.',
                                )
                              : ListView.builder(
                                  itemCount: provider.searchResults.length,
                                  itemBuilder: (context, index) {
                                    final user = provider.searchResults[index];
                                    final publicName =
                                        FormatUtils.formatPublicUsername(
                                            user.username);
                                    return Padding(
                                      padding:
                                          const EdgeInsets.only(bottom: 12),
                                      child: NeoCard(
                                        padding: const EdgeInsets.all(12),
                                        backgroundColor: nb.surface,
                                        child: Row(
                                          children: [
                                            CosmeticAvatar(
                                              radius: 24,
                                              avatarUrl: user.avatar,
                                              username: publicName,
                                              isVip: false,
                                            ),
                                            const SizedBox(width: 14),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    publicName,
                                                    style: TextStyle(
                                                      color: nb.ink,
                                                      fontWeight:
                                                          FontWeight.w900,
                                                      fontSize: 15,
                                                    ),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                  const SizedBox(height: 3),
                                                  Text(
                                                    'Nível ${user.level} • ${user.currentLeague}',
                                                    style: TextStyle(
                                                      color: nb.mutedInk,
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            NeoButton(
                                              label: 'Adicionar',
                                              semanticLabel:
                                                  'Adicionar $publicName aos amigos',
                                              variant: NeoButtonVariant.primary,
                                              height: 38,
                                              fontSize: 12.5,
                                              onPressed: () async {
                                                try {
                                                  await provider
                                                      .sendFriendRequest(
                                                          userId,
                                                          user.username);
                                                  if (!mounted) return;
                                                  AppSnackBar.showSuccess(
                                                    this.context,
                                                    'Pedido enviado com sucesso!',
                                                  );
                                                } catch (e) {
                                                  if (!mounted) return;
                                                  final errorMsg = e
                                                      .toString()
                                                      .replaceAll(
                                                          'Exception: ', '');
                                                  AppSnackBar.showError(
                                                    this.context,
                                                    errorMsg,
                                                  );
                                                }
                                              },
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
