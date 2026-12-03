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

class DuelLobbyScreen extends StatefulWidget {
  const DuelLobbyScreen({super.key});

  @override
  State<DuelLobbyScreen> createState() => _DuelLobbyScreenState();
}

class _DuelLobbyScreenState extends State<DuelLobbyScreen> {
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
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _refreshRoomData(),
    );
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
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

  void _connectWebSocket() {
    final roomCode = _currentRoom?.roomCode;
    if (roomCode == null || roomCode.isEmpty) return;

    final wsProv = Provider.of<WebSocketProvider>(context, listen: false);
    final auth = Provider.of<AuthProvider>(context, listen: false);

    wsProv.connectToRoom(roomCode);

    wsProv.addListener(() {
      if (!mounted) return;
      final event = wsProv.lastGameStartedEvent;
      if (event == null) return;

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
        },
      );
    });
  }

  Future<void> _refreshRoomData() async {
    if (_currentRoom == null) return;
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
      }
    } catch (e) {
      if (mounted) AppSnackBar.showError(context, e.toString());
      setState(() => _isStartingGame = false);
    }
  }

  void _copyCode(String code) {
    Clipboard.setData(ClipboardData(text: code));
    AppSnackBar.showSuccess(context, 'Código $code copiado!');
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
      return const NeoScaffold(
        body: Center(child: LoadingLogo(size: 60)),
      );
    }

    if (_error != null || _currentRoom == null) {
      return NeoScaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline_rounded,
                    color: AppColors.accentCoral, size: 48),
                const SizedBox(height: 14),
                Text(
                  _error ?? 'Erro desconhecido',
                  style: TextStyle(
                      color: nb.ink, fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 20),
                NeoButton(
                  label: 'Voltar ao Menu',
                  onPressed: () =>
                      Navigator.pushReplacementNamed(context, '/menu'),
                ),
              ],
            ),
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
    final challengerPlayer = _currentRoom!.players.firstWhere(
      (p) => p.userId != hostPlayer.userId,
      orElse: () => PlayerInRoom(
        userId: '',
        username: 'Aguardando...',
        fullName: 'Aguardando...',
        isReady: false,
        isHost: false,
      ),
    );

    final isRoomFull = _currentRoom!.players.length >= 2;
    final canStart = isHost && isRoomFull;
    final categoryLabel = _currentRoom!.categories
        .map(FormatUtils.formatCategory)
        .join(', ');

    return NeoScaffold(
      appBar: NeoAppBar(
        title: 'Lobby Duelo',
        actions: [
          NeoPill(
            label: _currentRoom!.roomCode,
            icon: Icons.copy_rounded,
            backgroundColor: nb.pillGold,
            onTap: () => _copyCode(_currentRoom!.roomCode),
          ),
        ],
      ),
      body: SafeArea(
        child: Consumer<WebSocketProvider>(
          builder: (context, wsProvider, _) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
              child: Column(
                children: [
                  if (!wsProvider.isConnected)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: NeoCard(
                        backgroundColor: AppColors.accentGold,
                        borderColor: AppColors.onBrightInk,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.wifi_off_rounded,
                                color: AppColors.onBrightInk, size: 18),
                            SizedBox(width: 8),
                            Text(
                              'Reconectando à sala...',
                              style: TextStyle(
                                color: AppColors.onBrightInk,
                                fontWeight: FontWeight.w900,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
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
                  const SizedBox(height: 4),
                  Text(
                    'Toque no código acima para copiar e convidar',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: nb.mutedInk,
                    ),
                  ),
                  const SizedBox(height: 14),
                  NeoStatRow(
                    items: [
                      NeoStatItem(
                          value: '${_currentRoom!.questionTime}s',
                          label: 'Por Pergunta'),
                      NeoStatItem(
                          value: '${_currentRoom!.questionCount}',
                          label: 'Questões'),
                      NeoStatItem(
                        value: FormatUtils.formatDifficulty(
                            _currentRoom!.difficulty),
                        label: 'Dificuldade',
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    alignment: WrapAlignment.center,
                    children: [
                      NeoPill(
                        label: categoryLabel,
                        icon: Icons.category_rounded,
                        backgroundColor: nb.pillPink,
                      ),
                      if (_currentRoom!.entryFee != null &&
                          _currentRoom!.entryFee! > 0)
                        NeoPill(
                          label: 'Aposta ${_currentRoom!.entryFee} 🪙',
                          backgroundColor: AppColors.accentGold,
                          textColor: AppColors.onBrightInk,
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Expanded(
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _buildPlayerCard(
                                context: context,
                                nb: nb,
                                player: hostPlayer,
                                isHost: true,
                                isEmpty: false,
                                tintBg: nb.pillBlue,
                                accent: AppColors.accentSky,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: _buildPlayerCard(
                                context: context,
                                nb: nb,
                                player: challengerPlayer,
                                isHost: false,
                                isEmpty: !isRoomFull,
                                tintBg: nb.pillPink,
                                accent: AppColors.accentPink,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: AppColors.accentGold,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.onBrightInk,
                              width: 2.2,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: AppColors.onBrightInk,
                                offset: Offset(2, 3),
                                blurRadius: 0,
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: const Text(
                            'VS',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: AppColors.onBrightInk,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (isHost)
                    NeoButton(
                      fullWidth: true,
                      height: 52,
                      variant: canStart
                          ? NeoButtonVariant.primary
                          : NeoButtonVariant.surface,
                      isLoading: _isStartingGame,
                      label: canStart
                          ? 'INICIAR DUELO →'
                          : 'Aguardando Desafiante...',
                      onPressed: canStart && !_isStartingGame ? _startGame : null,
                    )
                  else
                    NeoCard(
                      backgroundColor: nb.heroBg,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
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
                              fontSize: 13.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildPlayerCard({
    required BuildContext context,
    required NeoBrutalTheme nb,
    required PlayerInRoom player,
    required bool isHost,
    required bool isEmpty,
    required Color tintBg,
    required Color accent,
  }) {
    final storeProvider = context.read<StoreProvider>();
    final bannerUrl =
        isEmpty ? null : storeProvider.getBannerUrl(player.activeBannerId);
    final resolvedBanner = ApiConfig.resolveAssetUrl(bannerUrl);
    final displayName =
        FormatUtils.formatPublicUsername(player.username, fallback: 'Jogador');

    return NeoCard(
      backgroundColor: isEmpty ? nb.surfaceAlt : tintBg,
      borderColor: isEmpty ? nb.divider : nb.border,
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (resolvedBanner != null)
              Positioned.fill(
                child: CachedNetworkImage(
                  imageUrl: resolvedBanner,
                  httpHeaders: ApiService.token != null
                      ? {'Authorization': 'Bearer ${ApiService.token}'}
                      : null,
                  fit: BoxFit.cover,
                  color: Colors.black.withValues(alpha: 0.45),
                  colorBlendMode: BlendMode.darken,
                  errorWidget: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 20),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (isEmpty)
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: nb.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: nb.border, width: 1.8),
                      ),
                      child: Icon(Icons.person_add_alt_1_rounded,
                          size: 30, color: nb.mutedInk),
                    )
                  else
                    CosmeticAvatar(
                      radius: 32,
                      avatarUrl: player.avatar,
                      username: displayName,
                      activeAvatarId: player.activeAvatarId,
                      activeFrameId: player.activeFrameId,
                      isVip: player.isVip,
                    ),
                  const SizedBox(height: 12),
                  if (isEmpty)
                    Text(
                      'Vaga Aberta',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: nb.mutedInk,
                      ),
                      textAlign: TextAlign.center,
                    )
                  else
                    VipUsernameText(
                      username: displayName,
                      isVip: player.isVip,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: resolvedBanner != null ? Colors.white : nb.ink,
                      ),
                    ),
                  const SizedBox(height: 8),
                  if (isHost && !isEmpty)
                    const NeoPill(
                      label: 'Anfitrião',
                      backgroundColor: Colors.white,
                      textColor: AppColors.onBrightInk,
                      fontSize: 10.5,
                    )
                  else if (!isEmpty)
                    const NeoPill(
                      label: 'Pronto',
                      backgroundColor: AppColors.accentMint,
                      textColor: AppColors.onBrightInk,
                      fontSize: 10.5,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
