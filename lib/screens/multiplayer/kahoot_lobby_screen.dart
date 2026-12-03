import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../config/api_config.dart';
import '../../models/room_model.dart';
import '../../providers/core/auth_provider.dart';
import '../../providers/core/websocket_provider.dart';
import '../../providers/economy/store_provider.dart';
import '../../providers/game/room_provider.dart';
import '../../services/api_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../../utils/format_utils.dart';
import '../../utils/snackbar_utils.dart';
import '../../widgets/core/exit_confirm_scope.dart';
import '../../widgets/core/loading_logo.dart';
import '../../widgets/economy/vip_badge_widget.dart';
import '../../widgets/neo/neo_widgets.dart';
import '../../widgets/profile/cosmetic_avatar.dart';

class KahootLobbyScreen extends StatefulWidget {
  const KahootLobbyScreen({super.key});

  @override
  State<KahootLobbyScreen> createState() => _KahootLobbyScreenState();
}

class _KahootLobbyScreenState extends State<KahootLobbyScreen> {
  RoomModel? _currentRoom;
  bool _isLoading = true;
  String? _error;
  Timer? _refreshTimer;
  bool _isStartingGame = false;

  @override
  void initState() {
    super.initState();
    _loadRoomData();
    WidgetsBinding.instance.addPostFrameCallback((_) => _connectWebSocket());
    _refreshTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted) {
        _refreshTimer?.cancel();
        return;
      }
      _refreshRoomData();
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    try {
      Provider.of<WebSocketProvider>(context, listen: false)
          .removeListener(_onWebSocketEvent);
    } catch (_) {}
    super.dispose();
  }

  Future<void> _loadRoomData() async {
    try {
      final roomProvider = Provider.of<RoomProvider>(context, listen: false);
      if (roomProvider.currentRoom != null) {
        setState(() {
          _currentRoom = roomProvider.currentRoom;
          _isLoading = false;
          _error = null;
        });
      } else {
        setState(() {
          _error = 'Sala não encontrada';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Erro ao carregar dados da sala: $e';
        _isLoading = false;
      });
    }
  }

  void _onWebSocketEvent() {
    if (!mounted) return;
    final wsProv = Provider.of<WebSocketProvider>(context, listen: false);
    final event = wsProv.lastGameStartedEvent;
    if (event == null) return;

    final auth = Provider.of<AuthProvider>(context, listen: false);
    final userId = auth.currentUser?.id ?? '';
    final playerCategory = event.playerCategories[userId];
    final gameId = event.gameId;

    wsProv.clearGameStartedEvent();
    _refreshTimer?.cancel();

    if (!mounted) return;
    Navigator.pushReplacementNamed(
      context,
      '/quiz-countdown',
      arguments: {
        'roomName': _currentRoom?.roomName,
        'categories': _currentRoom?.categories,
        'difficulty': _currentRoom?.difficulty.value,
        'maxPlayers': _currentRoom?.maxPlayers,
        'questionTime': _currentRoom?.questionTime,
        'questionCount': _currentRoom?.questionCount,
        'assignmentType': _currentRoom?.assignmentType,
        'gameId': gameId,
        'startsAt': event.startsAt.toIso8601String(),
        'playerCategory': playerCategory,
        'gameMode': 'KAHOOT',
      },
    );
  }

  void _connectWebSocket() {
    final roomCode = _currentRoom?.roomCode;
    if (roomCode == null || roomCode.isEmpty) return;

    final wsProv = Provider.of<WebSocketProvider>(context, listen: false);
    wsProv.connectToRoom(roomCode);
    wsProv.addListener(_onWebSocketEvent);
  }

  Future<void> _refreshRoomData() async {
    if (!mounted || _currentRoom == null) return;
    try {
      final roomProvider = Provider.of<RoomProvider>(context, listen: false);
      await roomProvider.refreshRoomDetails();
      if (mounted) {
        setState(() => _currentRoom = roomProvider.currentRoom);
      }
    } catch (_) {}
  }

  Future<void> _startGame() async {
    setState(() => _isStartingGame = true);
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final currentUser = authProvider.currentUser;

      if (currentUser == null) {
        if (mounted) AppSnackBar.showError(context, 'Usuário não autenticado');
        setState(() => _isStartingGame = false);
        return;
      }

      final roomProvider = Provider.of<RoomProvider>(context, listen: false);
      if (_currentRoom != null) {
        for (final player in _currentRoom!.players) {
          if (!player.isReady) {
            await roomProvider.setPlayerReady(player.userId);
          }
        }
        await roomProvider.refreshRoomDetails();
      }

      final success = await roomProvider.startGame(currentUser.id);
      if (!success && mounted) {
        setState(() => _isStartingGame = false);
        AppSnackBar.showError(
            context, roomProvider.error ?? 'Falha ao iniciar o jogo');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isStartingGame = false);
        AppSnackBar.showError(context, e.toString());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ExitConfirmScope(
      title: 'Sair da sala?',
      message: 'Se saíres agora, deixas a sala e os outros jogadores seguem sem ti.',
      confirmLabel: 'Sair da sala',
      icon: Icons.meeting_room_rounded,
      onConfirm: () {
        final auth = Provider.of<AuthProvider>(context, listen: false);
        Provider.of<WebSocketProvider>(context, listen: false).disconnect();
        Provider.of<RoomProvider>(context, listen: false)
            .leaveRoom(auth.currentUser?.id ?? '');
        Navigator.of(context).pushNamedAndRemoveUntil('/menu', (route) => false);
      },
      child: _buildScreen(context),
    );
  }

  Widget _buildScreen(BuildContext context) {
    final nb = context.nb;
    if (_isLoading) {
      return const NeoScaffold(body: Center(child: LoadingLogo(size: 60)));
    }

    if (_error != null || _currentRoom == null) {
      return NeoScaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline_rounded,
                  color: AppColors.accentCoral, size: 48),
              const SizedBox(height: 16),
              Text(
                _error ?? 'Erro desconhecido',
                style: TextStyle(color: nb.ink, fontSize: 16),
              ),
              const SizedBox(height: 20),
              NeoButton(
                label: 'Voltar ao Menu',
                onPressed: () {
                  final auth =
                      Provider.of<AuthProvider>(context, listen: false);
                  Provider.of<WebSocketProvider>(context, listen: false)
                      .disconnect();
                  Provider.of<RoomProvider>(context, listen: false)
                      .leaveRoom(auth.currentUser?.id ?? '');
                  Navigator.pushReplacementNamed(context, '/menu');
                },
              ),
            ],
          ),
        ),
      );
    }

    final authProvider = Provider.of<AuthProvider>(context);
    final currentUser = authProvider.currentUser;
    final hostPlayer = _currentRoom!.players.firstWhere(
      (p) => p.isHost || p.userId == _currentRoom!.hostId?.toString(),
      orElse: () => _currentRoom!.players.isNotEmpty
          ? _currentRoom!.players.first
          : PlayerInRoom(
              userId: '',
              username: 'Host',
              fullName: 'Host',
              isReady: false,
              isHost: true,
            ),
    );
    final isHost = hostPlayer.userId == currentUser?.id;
    final playerCount = _currentRoom!.players.length;
    final canStart = isHost && playerCount >= 2;

    return NeoScaffold(
      appBar: NeoAppBar(
        title: 'Lobby Arena',
        actions: [
          NeoPill(
            label: _currentRoom!.roomCode,
            icon: Icons.copy_rounded,
            backgroundColor: nb.pillGold,
            onTap: () {
              Clipboard.setData(ClipboardData(text: _currentRoom!.roomCode));
              AppSnackBar.showSuccess(
                  context, 'Código ${_currentRoom!.roomCode} copiado!');
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
          child: Column(
            children: [
              Text(
                _currentRoom!.roomName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: nb.ink,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              NeoStatRow(
                items: [
                  NeoStatItem(
                      value: '${_currentRoom!.questionTime}s',
                      label: 'Por Pergunta'),
                  NeoStatItem(
                      value: '${_currentRoom!.questionCount}',
                      label: 'Questões'),
                  NeoStatItem(
                    value:
                        FormatUtils.formatDifficulty(_currentRoom!.difficulty),
                    label: 'Dificuldade',
                  ),
                ],
              ),
              const SizedBox(height: 10),
              NeoPill(
                label: _currentRoom!.categories
                    .map(FormatUtils.formatCategory)
                    .join(', '),
                icon: Icons.category_rounded,
                backgroundColor: nb.pillPink,
              ),
              const SizedBox(height: 14),
              Expanded(
                child: NeoCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const NeoIconTile(
                            icon: Icons.groups_rounded,
                            backgroundColor: AppColors.accentGold,
                            size: 32,
                            iconSize: 17,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            '$playerCount Jogador${playerCount != 1 ? "es" : ""} na Sala',
                            style: TextStyle(
                              color: nb.ink,
                              fontWeight: FontWeight.w900,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: playerCount == 0
                            ? Center(
                                child: Text(
                                  'Nenhum jogador ainda...',
                                  style: TextStyle(color: nb.mutedInk),
                                ),
                              )
                            : ListView.separated(
                                itemCount: _currentRoom!.players.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 8),
                                itemBuilder: (_, index) {
                                  final player = _currentRoom!.players[index];
                                  final storeProvider =
                                      context.read<StoreProvider>();
                                  final bannerUrl = storeProvider
                                      .getBannerUrl(player.activeBannerId);
                                  final resolvedBanner =
                                      ApiConfig.resolveAssetUrl(bannerUrl);
                                  final displayName =
                                      FormatUtils.formatPublicUsername(
                                          player.username);

                                  return Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 10),
                                    decoration: BoxDecoration(
                                      color: nb.surfaceAlt,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                          color: nb.border, width: 1.5),
                                      image: resolvedBanner != null
                                          ? DecorationImage(
                                              image: CachedNetworkImageProvider(
                                                resolvedBanner,
                                                headers: ApiService.token !=
                                                        null
                                                    ? {
                                                        'Authorization':
                                                            'Bearer ${ApiService.token}'
                                                      }
                                                    : null,
                                              ),
                                              fit: BoxFit.cover,
                                              colorFilter: ColorFilter.mode(
                                                Colors.black
                                                    .withValues(alpha: 0.55),
                                                BlendMode.darken,
                                              ),
                                            )
                                          : null,
                                    ),
                                    child: Row(
                                      children: [
                                        CosmeticAvatar(
                                          radius: 18,
                                          avatarUrl: player.avatar,
                                          username: displayName,
                                          activeAvatarId: player.activeAvatarId,
                                          activeFrameId: player.activeFrameId,
                                          isVip: player.isVip,
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: VipUsernameText(
                                            username: displayName,
                                            isVip: player.isVip,
                                            style: TextStyle(
                                              color: resolvedBanner != null
                                                  ? Colors.white
                                                  : nb.ink,
                                              fontSize: 14,
                                            ),
                                          ),
                                        ),
                                        if (player.isHost)
                                          const NeoPill(
                                            label: 'Anfitrião',
                                            backgroundColor:
                                                AppColors.accentGold,
                                            textColor: AppColors.onBrightInk,
                                            fontSize: 10,
                                          ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              if (isHost)
                NeoButton(
                  fullWidth: true,
                  height: 52,
                  variant: canStart
                      ? NeoButtonVariant.primary
                      : NeoButtonVariant.surface,
                  isLoading: _isStartingGame,
                  label: canStart
                      ? 'INICIAR ARENA →'
                      : 'Aguardando jogadores (mín. 2)...',
                  onPressed: canStart && !_isStartingGame ? _startGame : null,
                )
              else
                NeoCard(
                  backgroundColor: nb.heroBg,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: AppColors.accentPink,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Aguardando o anfitrião iniciar...',
                        style: TextStyle(
                          color: nb.ink,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
