import 'package:quizmaster_pro/widgets/core/loading_logo.dart';
import 'package:flutter/material.dart';
import '../../widgets/core/exit_confirm_scope.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import '../../providers/game/room_provider.dart';
import '../../services/api_service.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../providers/core/auth_provider.dart';
import '../../providers/game/category_provider.dart';
import '../../providers/core/websocket_provider.dart';
import '../../models/room_model.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../../utils/format_utils.dart';
import '../../widgets/neo/neo_widgets.dart';
import '../../widgets/profile/cosmetic_avatar.dart';
import '../../widgets/economy/vip_badge_widget.dart';
import '../../config/api_config.dart';
import '../../providers/economy/store_provider.dart';
import '../../utils/snackbar_utils.dart';

class TeamLobbyScreen extends StatefulWidget {
  const TeamLobbyScreen({super.key});

  @override
  State<TeamLobbyScreen> createState() => _TeamLobbyScreenState();
}

class _TeamLobbyScreenState extends State<TeamLobbyScreen>
    with TickerProviderStateMixin {
  RoomModel? _currentRoom;
  bool _isLoading = true;
  String? _error;
  Timer? _refreshTimer;
  bool _isAutoAssigning = false;
  bool _isStartingGame = false;
  bool _isDistributingTeams = false;
  bool _isDistributingCategories =
      false; // Nova variável para distribuição de disciplinas
  bool _isAssigningCategory = false; // Evita corrida na seleção manual
  bool _isSelectingTeam =
      false; // Impede múltiplos pedidos ao entrar numa equipa
  bool _showGameSettings =
      false; // Controle de visibilidade das configurações do jogo

  late AnimationController _pulseController;
  late AnimationController _slideController;
  late Animation<Offset>
      _slideAnimation; // removido _pulseAnimation não utilizado

  @override
  void initState() {
    super.initState();

    // Animações
    _pulseController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);

    _slideController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    // (Removido _pulseAnimation não utilizado)

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.elasticOut,
    ));

    _loadRoomData();
    // Garante que categorias estejam carregadas antes de seleção manual
    WidgetsBinding.instance.addPostFrameCallback((_) {
      try {
        Provider.of<CategoryProvider>(context, listen: false).loadCategories();
      } catch (_) {}

      // Ligar ao WebSocket para receber GAME_STARTED em tempo real
      _connectWebSocket();
    });
    _checkAutoAssignment();
    // Manter polling lento (5s) apenas para atualizar lista de jogadores no lobby
    // (jogadores a entrar/sair, estado ready). O início do jogo é feito via WebSocket.
    _refreshTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted) {
        _refreshTimer?.cancel();
        return;
      }
      _refreshRoomData();
    });

    // Iniciar animação
    _slideController.forward();
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _pulseController.dispose();
    _slideController.dispose();
    // NÃO desligar o WebSocket aqui — vai ser usado no countdown/game screen
    // O WebSocketProvider gere o seu próprio ciclo de vida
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

  /// Liga ao WebSocket e subscreve os eventos da sala.
  /// Quando o evento GAME_STARTED chegar, navega para o countdown com dados completos.
  void _connectWebSocket() {
    final roomCode = _currentRoom?.roomCode;
    if (roomCode == null || roomCode.isEmpty) return;

    final wsProv = Provider.of<WebSocketProvider>(context, listen: false);
    final auth = Provider.of<AuthProvider>(context, listen: false);

    wsProv.connectToRoom(roomCode);

    // Monitorizar o provider para detetar o evento GAME_STARTED
    wsProv.addListener(() {
      if (!mounted) return;
      final event = wsProv.lastGameStartedEvent;
      if (event == null) return;

      final userId = auth.currentUser?.id ?? '';
      final playerCategory = event.playerCategories[userId];
      final gameId = event.gameId;

      // Limpar o evento para não navegar duas vezes
      wsProv.clearGameStartedEvent();

      // Cancelar o polling do lobby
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
          // ✅ Dados completos recebidos via WebSocket — sem race condition
          'gameId': gameId,
          'startsAt': event.startsAt.toIso8601String(),
          'playerCategory': playerCategory,
        },
      );
    });
  }

  Future<void> _refreshRoomData() async {
    // Não atualizar enquanto estiver atribuindo disciplina manualmente para não sobrescrever estado
    if (_isAssigningCategory) return;
    if (_currentRoom != null) {
      try {
        final roomProvider = Provider.of<RoomProvider>(context, listen: false);
        await roomProvider.refreshRoomDetails();
        if (mounted) {
          final newRoom = roomProvider.currentRoom;
          setState(() {
            _currentRoom = newRoom;
          });
          // Nota: Não há mais deteção de estado aqui — o WebSocket trata disso
        }
      } catch (e) {
        // Erro tratado silenciosamente
      }
    }
  }

  void _checkAutoAssignment() {
    if (_currentRoom?.assignmentType == 'RANDOM') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _performAutoAssignment();
      });
    }
  }

  Future<void> _performAutoAssignment() async {
    if (_isAutoAssigning || _currentRoom == null) return;

    setState(() {
      _isAutoAssigning = true;
    });

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final currentUser = authProvider.currentUser;

      if (currentUser == null) return;

      final unassignedPlayers =
          _currentRoom!.players.where((player) => player.team == null).toList();

      if (unassignedPlayers.isEmpty) return;

      // Conta quantos jogadores tem em cada equipa ativa (2..6)
      final activeTeams = TeamColor.activeTeams(_currentRoom!.teamCount);

      // Verifica se o usuário atual está na lista de não atribuídos
      final currentPlayerInRoom = _currentRoom!.players
          .where((player) => player.userId == currentUser.id)
          .firstOrNull;

      if (currentPlayerInRoom != null && currentPlayerInRoom.team == null) {
        // Atribui o jogador atual para a equipa com menos membros
        TeamColor assignedTeam = activeTeams.first;
        int minCount = 1 << 30;
        for (final t in activeTeams) {
          final count = _currentRoom!.players.where((p) => p.team == t).length;
          if (count < minCount) {
            minCount = count;
            assignedTeam = t;
          }
        }

        if (!mounted) return;
        await Provider.of<RoomProvider>(context, listen: false)
            .setPlayerTeam(currentUser.id, assignedTeam);

        if (!mounted) return;
        // Marca o jogador como pronto após atribuição automática
        await Provider.of<RoomProvider>(context, listen: false)
            .setPlayerReady(currentUser.id);
      }
    } catch (e) {
      if (mounted) {
        AppSnackBar.showError(context, e.toString());
      }
    } finally {
      if (mounted) {
        setState(() {
          _isAutoAssigning = false;
        });
      }
    }
  }

  Future<void> _selectTeam(TeamColor team) async {
    if (_isSelectingTeam) return;

    final currentUser =
        Provider.of<AuthProvider>(context, listen: false).currentUser;
    final currentPlayer = _currentRoom?.players
        .where((player) => player.userId == currentUser?.id)
        .firstOrNull;

    if (currentUser == null || currentPlayer?.team != null) return;

    // Bloqueia imediatamente o botão, antes do primeiro pedido à API.
    setState(() => _isSelectingTeam = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final roomProvider = Provider.of<RoomProvider>(context, listen: false);
      final currentUser = authProvider.currentUser;

      if (currentUser == null) {
        AppSnackBar.showError(context, 'Usuário não identificado');
        return;
      }

      // Primeiro define a equipe
      await roomProvider.setPlayerTeam(currentUser.id, team);

      // Depois marca o jogador como pronto
      await roomProvider.setPlayerReady(currentUser.id);

      if (mounted) {
        AppSnackBar.showSuccess(
          context,
          'Equipe selecionada! Você está pronto para jogar.',
        );
      }
    } catch (e) {
      // Permite nova tentativa apenas quando o pedido falha.
      if (mounted) setState(() => _isSelectingTeam = false);
      // Erro ao selecionar equipe - mostra na UI
      if (mounted) {
        AppSnackBar.showError(context, e.toString());
      }
    }
  }

  bool _isHost() {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final currentUser = authProvider.currentUser;

    if (currentUser == null) return false;

    final currentPlayerInRoom = _currentRoom?.players
        .where((player) => player.userId == currentUser.id)
        .firstOrNull;

    return currentPlayerInRoom?.isHost == true;
  }

  Future<void> _distributeTeamsRandomly() async {
    if (_isDistributingTeams || _currentRoom == null) return;

    try {
      setState(() {
        _isDistributingTeams = true;
      });

      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final roomProvider = Provider.of<RoomProvider>(context, listen: false);
      final currentUser = authProvider.currentUser;

      if (currentUser == null) {
        AppSnackBar.showError(context, 'Usuário não identificado');
        return;
      }

      // Verifica se o usuário é o host
      final currentPlayerInRoom = _currentRoom?.players
          .where((player) => player.userId == currentUser.id)
          .firstOrNull;

      if (currentPlayerInRoom?.isHost != true) {
        AppSnackBar.showError(
            context, 'Apenas o criador da sala pode distribuir as equipes');
        return;
      }

      // Chama o backend para distribuir as equipes
      bool success = await roomProvider.distributeTeamsRandomly(currentUser.id);

      if (success) {
        if (mounted) {
          AppSnackBar.showSuccess(
            context,
            'Equipes distribuídas com sucesso!',
          );
        }
      } else {
        if (mounted) {
          AppSnackBar.showError(
              context, 'Erro ao distribuir equipes: ${roomProvider.error}');
        }
      }
    } catch (e) {
      // Erro ao distribuir equipes (exibido via snackbar abaixo)
      if (mounted) {
        AppSnackBar.showError(context, e.toString());
      }
    } finally {
      if (mounted) {
        setState(() {
          _isDistributingTeams = false;
        });
      }
    }
  }

  void _copyRoomCode() {
    if (_currentRoom?.roomCode != null) {
      Clipboard.setData(ClipboardData(text: _currentRoom!.roomCode));
      AppSnackBar.showSuccess(
        context,
        'Código copiado para área de transferência!',
      );
    }
  }

  Future<void> _startGame() async {
    if (_isStartingGame) return; // Evita múltiplas chamadas

    try {
      setState(() {
        _isStartingGame = true;
      });

      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final roomProvider = Provider.of<RoomProvider>(context, listen: false);
      final currentUser = authProvider.currentUser;

      if (currentUser == null) {
        AppSnackBar.showError(context, 'Usuário não identificado');
        return;
      }

      // Verifica se o usuário é o host
      final currentPlayerInRoom = _currentRoom?.players
          .where((player) => player.userId == currentUser.id)
          .firstOrNull;

      if (currentPlayerInRoom?.isHost != true) {
        AppSnackBar.showError(
            context, 'Apenas o criador da sala pode iniciar o jogo');
        return;
      }

      // Chama o backend para iniciar o jogo - O gameId deve vir da resposta
      final startGameResult = await roomProvider.startGame(currentUser.id);

      if (startGameResult != true) {
        if (mounted) {
          AppSnackBar.showError(
              context, 'Erro ao iniciar o jogo. Tente novamente.');
          setState(() {
            _isStartingGame = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        AppSnackBar.showError(context, e.toString());
        setState(() {
          _isStartingGame = false;
        });
      }
    }
  }

  Future<void> _selectCategory(String category) async {
    if (_isAssigningCategory) return; // debounce
    try {
      setState(() => _isAssigningCategory = true);

      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final roomProvider = Provider.of<RoomProvider>(context, listen: false);
      final categoryProvider =
          Provider.of<CategoryProvider>(context, listen: false);
      final currentUser = authProvider.currentUser;

      if (currentUser == null) {
        _showSnack('Usuário não identificado');
        return;
      }
      if (_currentRoom == null) {
        _showSnack('Sala não carregada');
        return;
      }

      final player = _currentRoom!.players.firstWhere(
        (p) => p.userId == currentUser.id,
        orElse: () => PlayerInRoom(
            userId: '',
            username: '',
            fullName: '',
            isHost: false,
            isReady: false),
      );
      if (player.userId.isEmpty) {
        _showSnack('Jogador não encontrado na sala');
        return;
      }
      if (player.team == null) {
        _showSnack('Selecione uma equipe antes da disciplina');
        return;
      }
      if (player.assignedCategory != null &&
          player.assignedCategory!.isNotEmpty) {
        _showSnack('Você já escolheu uma disciplina');
        return;
      }

      // Regra: uma categoria por equipe – verifica conflitos
      final sameTeamPlayers =
          _currentRoom!.players.where((p) => p.team == player.team);
      final alreadyTaken =
          sameTeamPlayers.any((p) => p.assignedCategory == category);
      if (alreadyTaken) {
        _showSnack('Sua equipe já escolheu esta disciplina');
        return;
      }

      final categoryObj = categoryProvider.getCategoryByName(category);
      if (categoryObj == null) {
        _showSnack('Disciplinas ainda carregando. Tente novamente.');
        return;
      }

      final playerId = int.tryParse(currentUser.id);
      if (playerId == null) {
        _showSnack('ID do jogador inválido');
        return;
      }

      final ok =
          await roomProvider.assignCategoryToPlayer(playerId, categoryObj.id);
      if (ok) {
        _showSnack(
            'Disciplina selecionada: ${_getCategoryDisplayName(category)}',
            success: true);
      } else {
        _showSnack(roomProvider.error ?? 'Falha ao selecionar disciplina');
      }
    } catch (e) {
      // Erro na seleção de disciplina - notificar usuário
      _showSnack('Erro ao selecionar disciplina: $e');
    } finally {
      if (mounted) setState(() => _isAssigningCategory = false);
    }
  }

  void _showSnack(String msg, {bool success = false}) {
    if (!mounted) return;
    if (success) {
      AppSnackBar.showSuccess(context, msg);
    } else {
      AppSnackBar.showError(context, msg);
    }
  }

  Future<void> _distributeCategoriesAutomatically() async {
    if (_isDistributingCategories || _currentRoom == null) return;

    setState(() {
      _isDistributingCategories = true;
    });

    try {
      final roomProvider = Provider.of<RoomProvider>(context, listen: false);
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final currentUser = authProvider.currentUser;

      if (currentUser == null || _currentRoom == null) {
        throw Exception('Usuário ou sala não encontrados.');
      }

      final currentPlayerInRoom = _currentRoom!.players.firstWhere(
          (p) => p.userId == currentUser.id,
          orElse: () =>
              throw Exception('Jogador atual não encontrado na sala.'));

      if (!currentPlayerInRoom.isHost) {
        throw Exception('Apenas o host pode distribuir as disciplinas.');
      }

      final players = _currentRoom!.players;
      final roomCategories = List<String>.from(_currentRoom!.categories);
      final activeTeams = TeamColor.activeTeams(_currentRoom!.teamCount);

      List<Future> assignmentFutures = [];

      // Distribui disciplinas de forma independente para cada equipa ativa
      for (final team in activeTeams) {
        final teamPlayers = players.where((p) => p.team == team).toList();
        final availableCategories = List<String>.from(roomCategories)
          ..shuffle();
        for (final player in teamPlayers) {
          if (availableCategories.isEmpty && roomCategories.isNotEmpty) {
            availableCategories.addAll(roomCategories);
            availableCategories.shuffle();
          }
          if (availableCategories.isNotEmpty) {
            final categoryToAssign = availableCategories.removeAt(0);
            final categoryId = _getCategoryIdFromName(categoryToAssign);
            assignmentFutures.add(roomProvider.assignCategoryToPlayer(
                int.parse(player.userId), categoryId));
          }
        }
      }

      // Aguarda todas as atribuições serem concluídas
      await Future.wait(assignmentFutures);

      if (mounted) {
        AppSnackBar.showSuccess(
          context,
          'Disciplinas distribuídas automaticamente!',
        );
      }
    } catch (e) {
      // Erro ao distribuir disciplinas (exibido via snackbar abaixo)
      if (mounted) {
        AppSnackBar.showError(context, e.toString());
      }
    } finally {
      if (mounted) {
        setState(() {
          _isDistributingCategories = false;
        });
      }
    }
  }

  String _getCategoryDisplayName(String category) {
    final provider = Provider.of<CategoryProvider>(context, listen: false);
    final cat = provider.getCategoryByName(category);
    return cat?.displayName ?? category;
  }

  int _getCategoryIdFromName(String category) {
    // MUDANÇA: Usar o CategoryProvider para obter o ID real
    final categoryProvider =
        Provider.of<CategoryProvider>(context, listen: false);
    final categoryObj = categoryProvider.getCategoryByName(category);
    return categoryObj?.id ?? 1; // Fallback para ID 1 se não encontrar
  }

  @override
  Widget build(BuildContext context) {
    return ExitConfirmScope(
      title: 'Sair da sala?',
      message:
          'Se saíres agora, deixas a sala e os outros jogadores seguem sem ti.',
      confirmLabel: 'Sair da sala',
      icon: Icons.meeting_room_rounded,
      onConfirm: () {
        final auth = Provider.of<AuthProvider>(context, listen: false);
        Provider.of<WebSocketProvider>(context, listen: false).disconnect();
        Provider.of<RoomProvider>(context, listen: false)
            .leaveRoom(auth.currentUser?.id ?? '');
        Navigator.of(context)
            .pushNamedAndRemoveUntil('/menu', (route) => false);
      },
      child: _buildScreen(context),
    );
  }

  Widget _buildScreen(BuildContext context) {
    final nb = context.nb;
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 600;

    if (_isLoading) {
      return NeoScaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: NeoCard(
              backgroundColor: nb.surface,
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const NeoIconTile(
                    icon: Icons.groups_rounded,
                    backgroundColor: AppColors.accentGold,
                    size: 64,
                    iconSize: 32,
                  ),
                  const SizedBox(height: 18),
                  const LoadingLogo(size: 56),
                  const SizedBox(height: 16),
                  Text(
                    'Entrando na sala...',
                    style: TextStyle(
                      fontSize: isSmallScreen ? 16 : 18,
                      color: nb.ink,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Aguarde um momento',
                    style: TextStyle(
                      fontSize: isSmallScreen ? 13 : 15,
                      color: nb.mutedInk,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    if (_error != null) {
      return NeoScaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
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
                    size: 60,
                    iconSize: 30,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Ops! Algo deu errado',
                    style: TextStyle(
                      fontSize: isSmallScreen ? 18 : 20,
                      fontWeight: FontWeight.w800,
                      color: nb.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _error!,
                    style: TextStyle(
                      fontSize: isSmallScreen ? 14 : 15,
                      color: nb.mutedInk,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  NeoButton(
                    label: 'Voltar ao Menu',
                    icon: Icons.home_rounded,
                    fullWidth: true,
                    onPressed: () => Navigator.pushNamedAndRemoveUntil(
                      context,
                      '/menu',
                      (route) => false,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return NeoScaffold(
      appBar: _buildAppBar(isSmallScreen),
      body: SlideTransition(
        position: _slideAnimation,
        child: SingleChildScrollView(
          padding: EdgeInsets.all(isSmallScreen ? 16 : 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildEnhancedRoomHeader(isSmallScreen),
              SizedBox(height: isSmallScreen ? 16 : 22),
              _buildEnhancedRoomCodeSection(isSmallScreen),
              SizedBox(height: isSmallScreen ? 16 : 22),
              _buildGameStatusBanner(isSmallScreen),
              SizedBox(height: isSmallScreen ? 16 : 22),
              _buildEnhancedGameSummary(isSmallScreen),
              SizedBox(height: isSmallScreen ? 16 : 22),
              _buildConnectedPlayersSection(),
              SizedBox(height: isSmallScreen ? 16 : 22),
              _buildTeamSelectionSection(),
              SizedBox(height: isSmallScreen ? 16 : 22),
              _buildCategorySelectionSection(),
              SizedBox(height: isSmallScreen ? 20 : 28),
              _buildActionButtons(),
              SizedBox(height: isSmallScreen ? 20 : 36),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildConnectedPlayersSection() {
    return Builder(
      builder: (context) {
        final nb = context.nb;
        final screenWidth = MediaQuery.of(context).size.width;
        final isSmallScreen = screenWidth < 600;
        final players = _currentRoom?.players ?? [];

        return NeoCard(
          backgroundColor: nb.surface,
          padding: EdgeInsets.all(isSmallScreen ? 16 : 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const NeoIconTile(
                    icon: Icons.people_rounded,
                    backgroundColor: AppColors.accentMint,
                    size: 38,
                    iconSize: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Jogadores Conectados',
                      style: TextStyle(
                        fontSize: isSmallScreen ? 16 : 18,
                        fontWeight: FontWeight.w800,
                        color: nb.ink,
                      ),
                    ),
                  ),
                  NeoPill(
                    label: '${players.length}/${_currentRoom?.maxPlayers ?? 4}',
                    backgroundColor: AppColors.accentMint,
                    textColor: AppColors.onBrightInk,
                    tabularNumbers: true,
                  ),
                ],
              ),
              if (_currentRoom?.assignmentType == 'RANDOM' && _isHost()) ...[
                const SizedBox(height: 12),
                NeoButton(
                  label: _isDistributingTeams
                      ? 'Distribuindo...'
                      : 'Distribuir Equipes Aleatoriamente',
                  icon: Icons.shuffle_rounded,
                  variant: NeoButtonVariant.gold,
                  fullWidth: true,
                  height: 44,
                  isLoading: _isDistributingTeams,
                  onPressed:
                      _isDistributingTeams ? null : _distributeTeamsRandomly,
                ),
              ],
              SizedBox(height: isSmallScreen ? 12 : 16),
              if (players.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Column(
                      children: [
                        Icon(
                          Icons.person_add_rounded,
                          color: nb.mutedInk,
                          size: isSmallScreen ? 32 : 40,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Aguardando jogadores...',
                          style: TextStyle(
                            fontSize: isSmallScreen ? 14 : 15,
                            color: nb.mutedInk,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else if (isSmallScreen)
                ...players.map(_buildConnectedPlayerTile)
              else
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 2.8,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 8,
                  ),
                  itemCount: players.length,
                  itemBuilder: (context, index) =>
                      _buildConnectedPlayerTile(players[index]),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildConnectedPlayerTile(PlayerInRoom player) {
    return Builder(
      builder: (context) {
        final nb = context.nb;
        final screenWidth = MediaQuery.of(context).size.width;
        final isSmallScreen = screenWidth < 600;
        final authProvider = Provider.of<AuthProvider>(context, listen: false);
        final currentUser = authProvider.currentUser;
        final isCurrentUser = player.userId == currentUser?.id;

        Color teamIndicatorColor = nb.mutedInk;
        String teamText = 'Sem equipe';
        if (player.team != null) {
          teamText = player.team!.displayName;
          switch (player.team!) {
            case TeamColor.RED:
              teamIndicatorColor = AppColors.accentCoral;
              break;
            case TeamColor.BLUE:
              teamIndicatorColor = AppColors.accentSky;
              break;
            case TeamColor.GREEN:
              teamIndicatorColor = AppColors.accentMint;
              break;
            case TeamColor.YELLOW:
              teamIndicatorColor = AppColors.accentGold;
              break;
            case TeamColor.PURPLE:
              teamIndicatorColor = const Color(0xFF9B5DE5);
              break;
            case TeamColor.ORANGE:
              teamIndicatorColor = const Color(0xFFFF8C42);
              break;
          }
        }

        final storeProvider = context.read<StoreProvider>();
        final bannerUrl = storeProvider.getBannerUrl(player.activeBannerId);
        final resolvedBanner = ApiConfig.resolveAssetUrl(bannerUrl);
        final hasBanner = resolvedBanner != null;
        final primaryInk = hasBanner ? Colors.white : nb.ink;
        final displayUsername =
            FormatUtils.formatPublicUsername(player.username);

        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: EdgeInsets.all(isSmallScreen ? 12 : 14),
          decoration: BoxDecoration(
            color: nb.background,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isCurrentUser ? AppColors.accentPink : nb.border,
              width: isCurrentUser ? 2.5 : 2,
            ),
            boxShadow: nb.cardShadow(),
            image: hasBanner
                ? DecorationImage(
                    image: CachedNetworkImageProvider(
                      resolvedBanner,
                      headers: ApiService.token != null
                          ? {'Authorization': 'Bearer ${ApiService.token}'}
                          : null,
                    ),
                    fit: BoxFit.cover,
                    colorFilter: ColorFilter.mode(
                      Colors.black.withValues(alpha: 0.62),
                      BlendMode.darken,
                    ),
                  )
                : null,
          ),
          child: Row(
            children: [
              CosmeticAvatar(
                radius: isSmallScreen ? 18 : 20,
                avatarUrl: player.avatar,
                username: displayUsername,
                activeAvatarId: player.activeAvatarId,
                activeFrameId: player.activeFrameId,
                isVip: player.isVip,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: VipUsernameText(
                            username: displayUsername,
                            isVip: player.isVip,
                            style: TextStyle(
                              fontSize: isSmallScreen ? 14 : 15,
                              color: primaryInk,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (isCurrentUser) ...[
                          const SizedBox(width: 6),
                          const NeoPill(
                            label: 'VOCÊ',
                            backgroundColor: AppColors.accentPink,
                            textColor: Colors.white,
                            fontSize: 10,
                            padding: EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Container(
                          width: 9,
                          height: 9,
                          decoration: BoxDecoration(
                            color: teamIndicatorColor,
                            shape: BoxShape.circle,
                            border: Border.all(color: nb.border, width: 1.5),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            teamText,
                            style: TextStyle(
                              fontSize: isSmallScreen ? 12 : 13,
                              color: hasBanner ? Colors.white70 : nb.mutedInk,
                              fontWeight: FontWeight.w600,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (player.isHost) ...[
                    const NeoPill(
                      label: 'HOST',
                      backgroundColor: AppColors.accentGold,
                      textColor: AppColors.onBrightInk,
                      fontSize: 10,
                      padding: EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    ),
                    const SizedBox(height: 4),
                  ],
                  NeoPill(
                    label: player.isReady ? 'PRONTO' : 'AGUARDANDO',
                    backgroundColor:
                        player.isReady ? AppColors.accentMint : nb.surfaceAlt,
                    textColor:
                        player.isReady ? AppColors.onBrightInk : nb.mutedInk,
                    fontSize: 10,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTeamSelectionSection() {
    return Builder(
      builder: (context) {
        final nb = context.nb;
        final screenWidth = MediaQuery.of(context).size.width;
        final isSmallScreen = screenWidth < 600;
        final players = _currentRoom?.players ?? [];
        final isChooseMode = _currentRoom?.assignmentType == 'CHOOSE';
        final activeTeams = TeamColor.activeTeams(_currentRoom?.teamCount ?? 2);
        final unassignedPlayers = players.where((p) => p.team == null).toList();

        Color colorForTeam(TeamColor t) {
          switch (t) {
            case TeamColor.RED:
              return AppColors.accentCoral;
            case TeamColor.BLUE:
              return AppColors.accentSky;
            case TeamColor.GREEN:
              return AppColors.accentMint;
            case TeamColor.YELLOW:
              return AppColors.accentGold;
            case TeamColor.PURPLE:
              return const Color(0xFF9B5DE5);
            case TeamColor.ORANGE:
              return const Color(0xFFFF8C42);
          }
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const NeoIconTile(
                  icon: Icons.groups_rounded,
                  backgroundColor: AppColors.accentGold,
                  size: 38,
                  iconSize: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Formação de Equipes (${activeTeams.length} equipas)',
                        style: TextStyle(
                          fontSize: isSmallScreen ? 16 : 18,
                          fontWeight: FontWeight.w800,
                          color: nb.ink,
                        ),
                      ),
                      Text(
                        isChooseMode
                            ? 'Selecione sua equipe tocando abaixo:'
                            : 'As equipes serão formadas automaticamente:',
                        style: TextStyle(
                          fontSize: isSmallScreen ? 13 : 14,
                          color: nb.mutedInk,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: isSmallScreen ? 12 : 16),
            if (isChooseMode && unassignedPlayers.isNotEmpty) ...[
              _buildUnassignedSection(unassignedPlayers),
              const SizedBox(height: 16),
            ],
            if (isSmallScreen)
              ...activeTeams.map((team) {
                final teamPlayers =
                    players.where((p) => p.team == team).toList();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: _buildTeamSection(
                    team.displayName,
                    teamPlayers,
                    colorForTeam(team),
                    team,
                    isChooseMode,
                  ),
                );
              })
            else
              Wrap(
                spacing: 16,
                runSpacing: 16,
                children: activeTeams.map((team) {
                  final teamPlayers =
                      players.where((p) => p.team == team).toList();
                  return SizedBox(
                    width: (screenWidth - 64) / 2,
                    child: _buildTeamSection(
                      team.displayName,
                      teamPlayers,
                      colorForTeam(team),
                      team,
                      isChooseMode,
                    ),
                  );
                }).toList(),
              ),
            if (_isAutoAssigning) ...[
              const SizedBox(height: 14),
              NeoCard(
                backgroundColor: nb.surface,
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    const LoadingLogo(size: 32),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Sorteando equipes...',
                        style: TextStyle(
                          fontSize: isSmallScreen ? 13 : 15,
                          color: nb.mutedInk,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildUnassignedSection(List<PlayerInRoom> unassignedPlayers) {
    return Builder(
      builder: (context) {
        final nb = context.nb;
        final screenWidth = MediaQuery.of(context).size.width;
        final isSmallScreen = screenWidth < 600;

        return NeoCard(
          backgroundColor: nb.surface,
          padding: EdgeInsets.all(isSmallScreen ? 14 : 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const NeoIconTile(
                    icon: Icons.person_add_rounded,
                    backgroundColor: AppColors.accentGold,
                    size: 34,
                    iconSize: 18,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Aguardando Seleção (${unassignedPlayers.length})',
                    style: TextStyle(
                      fontSize: isSmallScreen ? 14 : 15,
                      fontWeight: FontWeight.w800,
                      color: nb.ink,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ...unassignedPlayers.map(
                (player) => _buildPlayerTile(player, nb.mutedInk,
                    showTeamButtons: true),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTeamSection(
    String teamName,
    List<PlayerInRoom> players,
    Color teamColor,
    TeamColor team,
    bool isChooseMode,
  ) {
    return Builder(
      builder: (context) {
        final nb = context.nb;
        final screenWidth = MediaQuery.of(context).size.width;
        final isSmallScreen = screenWidth < 600;
        final authProvider = Provider.of<AuthProvider>(context, listen: false);
        final currentUser = authProvider.currentUser;

        final currentPlayerInRoom = _currentRoom?.players
            .where((p) => p.userId == currentUser?.id)
            .firstOrNull;

        final isAutomaticMode = _currentRoom?.assignmentType == 'RANDOM';
        final canJoinTeam = !isAutomaticMode &&
            !_isSelectingTeam &&
            isChooseMode &&
            currentPlayerInRoom != null &&
            currentPlayerInRoom.team == null &&
            players.length < ((_currentRoom?.maxPlayers ?? 4) ~/ 2);
        final isUserInThisTeam = currentPlayerInRoom?.team == team;

        return NeoCard(
          backgroundColor: nb.surface,
          borderColor:
              (isUserInThisTeam || canJoinTeam) ? teamColor : nb.border,
          borderWidth: (isUserInThisTeam || canJoinTeam) ? 2.5 : 2,
          onTap: canJoinTeam ? () => _selectTeam(team) : null,
          padding: EdgeInsets.all(isSmallScreen ? 14 : 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  NeoPill(
                    label: teamName,
                    backgroundColor: teamColor,
                    textColor: AppColors.onBrightInk,
                  ),
                  const Spacer(),
                  NeoPill(
                    label:
                        '${players.length}/${(_currentRoom?.maxPlayers ?? 4) ~/ 2}',
                    backgroundColor: nb.background,
                    textColor: nb.ink,
                    tabularNumbers: true,
                  ),
                ],
              ),
              if (canJoinTeam) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                  decoration: BoxDecoration(
                    color: teamColor.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: teamColor, width: 1.5),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.touch_app_rounded,
                        color: nb.ink,
                        size: isSmallScreen ? 16 : 18,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Toque para se juntar',
                        style: TextStyle(
                          fontSize: isSmallScreen ? 12 : 13,
                          color: nb.ink,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (isUserInThisTeam) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                  decoration: BoxDecoration(
                    color: AppColors.accentMint,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: nb.border, width: 1.5),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.onBrightInk,
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Você está nesta equipe',
                        style: TextStyle(
                          fontSize: isSmallScreen ? 12 : 13,
                          color: AppColors.onBrightInk,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              if (players.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'Aguardando jogadores...',
                      style: TextStyle(
                        fontSize: isSmallScreen ? 12 : 13,
                        color: nb.mutedInk,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                )
              else
                ...players.map((player) => _buildPlayerTile(player, teamColor)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPlayerTile(
    PlayerInRoom player,
    Color teamColor, {
    bool showTeamButtons = false,
  }) {
    return Builder(
      builder: (context) {
        final nb = context.nb;
        final screenWidth = MediaQuery.of(context).size.width;
        final isSmallScreen = screenWidth < 600;
        final authProvider = Provider.of<AuthProvider>(context, listen: false);
        final currentUser = authProvider.currentUser;
        final isCurrentUser = player.userId == currentUser?.id;

        final storeProvider = context.read<StoreProvider>();
        final bannerUrl = storeProvider.getBannerUrl(player.activeBannerId);
        final resolvedBanner = ApiConfig.resolveAssetUrl(bannerUrl);
        final hasBanner = resolvedBanner != null;
        final primaryInk = hasBanner ? Colors.white : nb.ink;
        final displayUsername =
            FormatUtils.formatPublicUsername(player.username);

        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: EdgeInsets.all(isSmallScreen ? 10 : 12),
          decoration: BoxDecoration(
            color: nb.background,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isCurrentUser ? AppColors.accentPink : nb.border,
              width: isCurrentUser ? 2 : 1.5,
            ),
            image: hasBanner
                ? DecorationImage(
                    image: CachedNetworkImageProvider(
                      resolvedBanner,
                      headers: ApiService.token != null
                          ? {'Authorization': 'Bearer ${ApiService.token}'}
                          : null,
                    ),
                    fit: BoxFit.cover,
                    colorFilter: ColorFilter.mode(
                      Colors.black.withValues(alpha: 0.62),
                      BlendMode.darken,
                    ),
                  )
                : null,
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: teamColor.withValues(alpha: 0.25),
                      shape: BoxShape.circle,
                    ),
                    child: CosmeticAvatar(
                      radius: isSmallScreen ? 16 : 18,
                      avatarUrl: player.avatar,
                      username: displayUsername,
                      activeAvatarId: player.activeAvatarId,
                      activeFrameId: player.activeFrameId,
                      isVip: player.isVip,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: VipUsernameText(
                            username: displayUsername,
                            isVip: player.isVip,
                            style: TextStyle(
                              fontSize: isSmallScreen ? 14 : 15,
                              color: primaryInk,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (isCurrentUser)
                          Text(
                            'Você',
                            style: TextStyle(
                              fontSize: isSmallScreen ? 11 : 12,
                              color: hasBanner
                                  ? AppColors.accentGold
                                  : AppColors.accentPink,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (player.isHost)
                    const NeoPill(
                      label: 'HOST',
                      backgroundColor: AppColors.accentGold,
                      textColor: AppColors.onBrightInk,
                      fontSize: 10,
                      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    ),
                ],
              ),
              if (showTeamButtons && isCurrentUser) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: TeamColor.activeTeams(_currentRoom?.teamCount ?? 2)
                      .map((team) {
                    final variant = switch (team) {
                      TeamColor.RED => NeoButtonVariant.danger,
                      TeamColor.BLUE => NeoButtonVariant.sky,
                      TeamColor.GREEN => NeoButtonVariant.mint,
                      TeamColor.YELLOW => NeoButtonVariant.gold,
                      _ => NeoButtonVariant.primary,
                    };
                    return NeoButton(
                      label: team.displayName.replaceFirst('Equipa ', ''),
                      height: 36,
                      fontSize: 12,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      variant: variant,
                      onPressed: () => _selectTeam(team),
                    );
                  }).toList(),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildActionButtons() {
    return Builder(
      builder: (context) {
        final screenWidth = MediaQuery.of(context).size.width;
        final isSmallScreen = screenWidth < 600;
        final canStart = (_currentRoom?.players.length ?? 0) >= 4;
        final isHost = _isHost();

        String buttonText;
        bool buttonEnabled;
        if (_isStartingGame) {
          buttonText = 'Iniciando Quiz...';
          buttonEnabled = false;
        } else if (canStart) {
          buttonText = 'Iniciar Quiz';
          buttonEnabled = true;
        } else {
          buttonText = 'Aguardando Jogadores...';
          buttonEnabled = false;
        }

        Future<void> addBotsAction() async {
          final authProvider =
              Provider.of<AuthProvider>(context, listen: false);
          final currentUser = authProvider.currentUser;
          if (currentUser != null) {
            await Provider.of<RoomProvider>(context, listen: false)
                .addBots(currentUser.id, count: 3);
            if (!context.mounted) return;
            AppSnackBar.showSuccess(context, 'Bots adicionados!');
          }
        }

        if (isSmallScreen) {
          return Column(
            children: [
              NeoButton(
                label: buttonText,
                icon: buttonEnabled
                    ? Icons.play_arrow_rounded
                    : Icons.hourglass_top_rounded,
                variant: buttonEnabled
                    ? NeoButtonVariant.primary
                    : NeoButtonVariant.surface,
                fullWidth: true,
                height: 52,
                isLoading: _isStartingGame,
                onPressed: buttonEnabled ? _startGame : null,
              ),
              if (isHost) ...[
                const SizedBox(height: 12),
                NeoButton(
                  label: 'Adicionar 3 Bots (Dev)',
                  icon: Icons.smart_toy_rounded,
                  variant: NeoButtonVariant.surface,
                  fullWidth: true,
                  height: 46,
                  onPressed: addBotsAction,
                ),
              ],
            ],
          );
        }

        return Row(
          children: [
            if (isHost) ...[
              Expanded(
                child: NeoButton(
                  label: '+ 3 Bots',
                  icon: Icons.smart_toy_rounded,
                  variant: NeoButtonVariant.surface,
                  fullWidth: true,
                  height: 52,
                  onPressed: addBotsAction,
                ),
              ),
              const SizedBox(width: 14),
            ],
            Expanded(
              flex: 2,
              child: NeoButton(
                label: buttonText,
                icon: buttonEnabled
                    ? Icons.play_arrow_rounded
                    : Icons.hourglass_top_rounded,
                variant: buttonEnabled
                    ? NeoButtonVariant.primary
                    : NeoButtonVariant.surface,
                fullWidth: true,
                height: 52,
                isLoading: _isStartingGame,
                onPressed: buttonEnabled ? _startGame : null,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildCategorySelectionSection() {
    return Builder(
      builder: (context) {
        final nb = context.nb;
        final screenWidth = MediaQuery.of(context).size.width;
        final isSmallScreen = screenWidth < 600;
        final isManualMode =
            _currentRoom?.categoryAssignmentMode?.toString().split('.').last ==
                'MANUAL';

        return NeoCard(
          backgroundColor: nb.surface,
          padding: EdgeInsets.all(isSmallScreen ? 16 : 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const NeoIconTile(
                    icon: Icons.school_rounded,
                    backgroundColor: AppColors.accentSky,
                    size: 38,
                    iconSize: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Atribuição de Disciplinas',
                          style: TextStyle(
                            fontSize: isSmallScreen ? 16 : 18,
                            fontWeight: FontWeight.w800,
                            color: nb.ink,
                          ),
                        ),
                        Text(
                          isManualMode
                              ? 'Selecione sua disciplina (uma por equipe):'
                              : 'As disciplinas serão distribuídas automaticamente:',
                          style: TextStyle(
                            fontSize: isSmallScreen ? 12 : 13,
                            color: nb.mutedInk,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (!isManualMode && _isHost()) ...[
                const SizedBox(height: 12),
                NeoButton(
                  label: _isDistributingCategories
                      ? 'Distribuindo...'
                      : 'Sortear Disciplinas Automaticamente',
                  icon: Icons.casino_rounded,
                  variant: NeoButtonVariant.gold,
                  fullWidth: true,
                  height: 44,
                  isLoading: _isDistributingCategories,
                  onPressed: _isDistributingCategories
                      ? null
                      : _distributeCategoriesAutomatically,
                ),
              ],
              const SizedBox(height: 14),
              _buildCategoryDistributionStats(),
              if (isManualMode) ...[
                const SizedBox(height: 14),
                _buildCategorySelector(),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildCategoryDistributionStats() {
    return Builder(
      builder: (context) {
        final nb = context.nb;
        final screenWidth = MediaQuery.of(context).size.width;
        final isSmallScreen = screenWidth < 600;
        final roomProvider = Provider.of<RoomProvider>(context, listen: false);
        final stats = roomProvider.getCategoryDistributionStats();

        if (stats.isEmpty) return const SizedBox.shrink();

        return Container(
          padding: EdgeInsets.all(isSmallScreen ? 12 : 14),
          decoration: BoxDecoration(
            color: nb.background,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: nb.border, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Distribuição por Disciplina',
                style: TextStyle(
                  fontSize: isSmallScreen ? 13 : 14,
                  fontWeight: FontWeight.w800,
                  color: nb.ink,
                ),
              ),
              const SizedBox(height: 10),
              if (isSmallScreen)
                ...stats.entries.map(
                  (entry) => _buildCategoryStatRow(
                      entry.key, entry.value, isSmallScreen),
                )
              else
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 2.8,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 8,
                  ),
                  itemCount: stats.length,
                  itemBuilder: (context, index) {
                    final entry = stats.entries.elementAt(index);
                    return _buildCategoryStatRow(
                        entry.key, entry.value, isSmallScreen);
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCategoryStatRow(
    String category,
    Map<String, dynamic> stat,
    bool isSmallScreen,
  ) {
    return Builder(
      builder: (context) {
        final nb = context.nb;
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: EdgeInsets.symmetric(
            horizontal: isSmallScreen ? 10 : 12,
            vertical: isSmallScreen ? 8 : 10,
          ),
          decoration: BoxDecoration(
            color: nb.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: nb.border, width: 1.5),
          ),
          child: Row(
            children: [
              Expanded(
                flex: 2,
                child: Text(
                  _getCategoryDisplayName(category),
                  style: TextStyle(
                    fontSize: isSmallScreen ? 12 : 13,
                    color: nb.ink,
                    fontWeight: FontWeight.w700,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              NeoPill(
                label: 'V: ${stat['red']}',
                backgroundColor: AppColors.accentCoral,
                textColor: AppColors.onBrightInk,
                fontSize: 11,
                tabularNumbers: true,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              ),
              const SizedBox(width: 6),
              NeoPill(
                label: 'A: ${stat['blue']}',
                backgroundColor: AppColors.accentSky,
                textColor: AppColors.onBrightInk,
                fontSize: 11,
                tabularNumbers: true,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCategorySelector() {
    return Builder(
      builder: (context) {
        final nb = context.nb;
        final screenWidth = MediaQuery.of(context).size.width;
        final isSmallScreen = screenWidth < 600;
        final authProvider = Provider.of<AuthProvider>(context, listen: false);
        final roomProvider = Provider.of<RoomProvider>(context, listen: false);
        final currentUser = authProvider.currentUser;

        if (currentUser == null) return const SizedBox.shrink();

        final availableCategories =
            roomProvider.getAvailableCategoriesForPlayer(currentUser.id);
        final currentPlayer = _currentRoom?.players.firstWhere(
          (p) => p.userId == currentUser.id,
          orElse: () => PlayerInRoom(
            userId: '',
            username: '',
            fullName: '',
            isHost: false,
            isReady: false,
          ),
        );

        if (currentPlayer?.team == null) {
          return Container(
            padding: EdgeInsets.all(isSmallScreen ? 12 : 14),
            decoration: BoxDecoration(
              color: nb.background,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: nb.border, width: 1.5),
            ),
            child: Text(
              'Selecione uma equipe primeiro para escolher sua disciplina.',
              style: TextStyle(
                fontSize: isSmallScreen ? 12 : 13,
                color: nb.mutedInk,
                fontWeight: FontWeight.w600,
              ),
            ),
          );
        }

        if (currentPlayer?.assignedCategory != null) {
          return Container(
            padding: EdgeInsets.all(isSmallScreen ? 12 : 14),
            decoration: BoxDecoration(
              color: AppColors.accentMint,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: nb.border, width: 2),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.onBrightInk,
                  size: 22,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Disciplina Selecionada',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.onBrightInk,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        _getCategoryDisplayName(
                            currentPlayer!.assignedCategory!),
                        style: TextStyle(
                          fontSize: isSmallScreen ? 14 : 16,
                          color: AppColors.onBrightInk,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        if (availableCategories.isEmpty) {
          return Container(
            padding: EdgeInsets.all(isSmallScreen ? 12 : 14),
            decoration: BoxDecoration(
              color: AppColors.accentGold,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: nb.border, width: 2),
            ),
            child: Text(
              'Todas as disciplinas já foram ocupadas por sua equipe. Aguarde outros jogadores.',
              style: TextStyle(
                fontSize: isSmallScreen ? 12 : 13,
                color: AppColors.onBrightInk,
                fontWeight: FontWeight.w700,
              ),
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Disciplinas Disponíveis:',
              style: TextStyle(
                fontSize: isSmallScreen ? 13 : 14,
                fontWeight: FontWeight.w800,
                color: nb.ink,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: availableCategories.map(_buildCategoryChip).toList(),
            ),
          ],
        );
      },
    );
  }

  Widget _buildCategoryChip(String category) {
    return Builder(
      builder: (context) {
        final disabled = _isAssigningCategory;
        final categoryIcons = {
          'MATH': Icons.calculate_rounded,
          'PORTUGUESE': Icons.language_rounded,
          'HISTORY': Icons.history_edu_rounded,
          'GEOGRAPHY': Icons.public_rounded,
          'SCIENCE': Icons.science_rounded,
          'ENGLISH': Icons.chat_rounded,
          'MIXED': Icons.category_rounded,
        };

        return Opacity(
          opacity: disabled ? 0.6 : 1,
          child: NeoPill(
            label: _getCategoryDisplayName(category),
            icon: categoryIcons[category] ?? Icons.category_rounded,
            backgroundColor: AppColors.accentPink,
            textColor: Colors.white,
            iconColor: Colors.white,
            fontSize: 13,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            onTap: disabled ? null : () => _selectCategory(category),
          ),
        );
      },
    );
  }

  PreferredSizeWidget _buildAppBar(bool isSmallScreen) {
    final nb = context.nb;
    return NeoAppBar(
      title: 'Lobby de Equipes',
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: Builder(
            builder: (context) {
              void goToMenu() => Navigator.pushNamedAndRemoveUntil(
                    context,
                    '/menu',
                    (route) => false,
                  );
              return Semantics(
                button: true,
                label: 'Voltar ao menu',
                onTap: goToMenu,
                child: Tooltip(
                  message: 'Voltar ao menu',
                  child: ExcludeSemantics(
                    child: InkWell(
                      onTap: goToMenu,
                      borderRadius: BorderRadius.circular(11),
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: nb.surface,
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(color: nb.border, width: 2),
                          boxShadow: nb.pillShadow(),
                        ),
                        child: Icon(
                          Icons.home_rounded,
                          color: nb.ink,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildEnhancedRoomHeader(bool isSmallScreen) {
    final nb = context.nb;
    final playersCount = _currentRoom?.players.length ?? 0;
    final maxPlayers = (_currentRoom?.maxPlayers ?? 4).clamp(1, 32);
    final progressValue = (playersCount / maxPlayers).clamp(0.0, 1.0);

    return NeoCard(
      backgroundColor: nb.heroBg,
      padding: EdgeInsets.all(isSmallScreen ? 16 : 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const NeoIconTile(
                icon: Icons.groups_rounded,
                backgroundColor: AppColors.accentGold,
                size: 48,
                iconSize: 26,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _currentRoom?.roomName ?? 'Carregando...',
                      style: TextStyle(
                        fontSize: isSmallScreen ? 20 : 24,
                        fontWeight: FontWeight.w800,
                        color: nb.ink,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        NeoPill(
                          label: 'EQUIPES',
                          backgroundColor: AppColors.accentPink,
                          textColor: Colors.white,
                          fontSize: 11,
                        ),
                        NeoPill(
                          label: 'VERMELHO vs AZUL',
                          backgroundColor: AppColors.accentSky,
                          textColor: AppColors.onBrightInk,
                          fontSize: 11,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Ocupação da Sala',
                style: TextStyle(
                  fontSize: 12,
                  color: nb.mutedInk,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '$playersCount/$maxPlayers',
                style: TextStyle(
                  fontSize: isSmallScreen ? 14 : 16,
                  color: nb.ink,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            height: 12,
            decoration: BoxDecoration(
              color: nb.background,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: nb.border, width: 2),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: progressValue,
                child: Container(color: AppColors.accentMint),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEnhancedRoomCodeSection(bool isSmallScreen) {
    final nb = context.nb;
    return NeoCard(
      backgroundColor: nb.surface,
      padding: EdgeInsets.all(isSmallScreen ? 16 : 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const NeoIconTile(
                icon: Icons.qr_code_2_rounded,
                backgroundColor: AppColors.accentSky,
                size: 40,
                iconSize: 22,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Código da Sala',
                      style: TextStyle(
                        fontSize: isSmallScreen ? 16 : 18,
                        fontWeight: FontWeight.w800,
                        color: nb.ink,
                      ),
                    ),
                    Text(
                      'Compartilhe com seus amigos',
                      style: TextStyle(
                        fontSize: isSmallScreen ? 12 : 13,
                        color: nb.mutedInk,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: isSmallScreen ? 14 : 20,
              vertical: isSmallScreen ? 14 : 18,
            ),
            decoration: BoxDecoration(
              color: nb.background,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: nb.border, width: 2),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _currentRoom?.roomCode ?? 'XXXX',
                    style: TextStyle(
                      fontSize: isSmallScreen ? 32 : 42,
                      fontWeight: FontWeight.w800,
                      color: nb.ink,
                      letterSpacing: 6,
                      fontFamily: 'monospace',
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(width: 12),
                Semantics(
                  button: true,
                  label: 'Copiar código da sala',
                  onTap: _copyRoomCode,
                  child: Tooltip(
                    message: 'Copiar código',
                    child: ExcludeSemantics(
                      child: InkWell(
                        onTap: _copyRoomCode,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.accentGold,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: nb.border, width: 2),
                            boxShadow: nb.pillShadow(),
                          ),
                          child: Icon(
                            Icons.copy_rounded,
                            color: AppColors.onBrightInk,
                            size: isSmallScreen ? 20 : 22,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGameStatusBanner(bool isSmallScreen) {
    final nb = context.nb;
    final playersCount = _currentRoom?.players.length ?? 0;
    final readyCount =
        _currentRoom?.players.where((p) => p.isReady).length ?? 0;
    const minPlayers = 4;

    String statusText;
    Color accentColor;
    IconData statusIcon;

    if (playersCount < minPlayers) {
      statusText = 'Aguardando mais ${minPlayers - playersCount} jogador(es)';
      accentColor = AppColors.accentGold;
      statusIcon = Icons.hourglass_empty_rounded;
    } else if (readyCount < playersCount) {
      statusText = '$readyCount/$playersCount jogadores prontos';
      accentColor = AppColors.accentSky;
      statusIcon = Icons.people_rounded;
    } else {
      statusText = 'Todos prontos! Pode iniciar';
      accentColor = AppColors.accentMint;
      statusIcon = Icons.check_circle_rounded;
    }

    return NeoCard(
      backgroundColor: accentColor,
      padding: EdgeInsets.all(isSmallScreen ? 14 : 16),
      child: Row(
        children: [
          NeoIconTile(
            icon: statusIcon,
            backgroundColor: nb.surface,
            iconColor: nb.ink,
            size: 38,
            iconSize: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              statusText,
              style: TextStyle(
                fontSize: isSmallScreen ? 15 : 17,
                fontWeight: FontWeight.w800,
                color: AppColors.onBrightInk,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEnhancedGameSummary(bool isSmallScreen) {
    final nb = context.nb;
    final difficultyText = {
          'EASY': 'Fácil',
          'MEDIUM': 'Médio',
          'HARD': 'Difícil',
        }[_currentRoom?.difficulty.value] ??
        'Médio';

    final catProvider = Provider.of<CategoryProvider>(context, listen: false);
    var categoriesText = (_currentRoom?.categories ?? []).map((cat) {
      final categoryObj = catProvider.getCategoryByName(cat);
      return categoryObj?.displayName ?? FormatUtils.formatCategory(cat);
    }).join(', ');

    if (categoriesText.isEmpty) {
      categoriesText = 'Carregando...';
    }

    final assignmentText =
        (_currentRoom?.assignmentType?.toUpperCase() ?? '') == 'CHOOSE'
            ? 'Jogador escolhe disciplina'
            : 'Atribuição aleatória';

    return NeoCard(
      backgroundColor: nb.surface,
      padding: EdgeInsets.all(isSmallScreen ? 16 : 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            button: true,
            toggled: _showGameSettings,
            label: 'Configurações do Jogo',
            onTap: () {
              setState(() {
                _showGameSettings = !_showGameSettings;
              });
            },
            child: ExcludeSemantics(
              child: InkWell(
                onTap: () {
                  setState(() {
                    _showGameSettings = !_showGameSettings;
                  });
                },
                borderRadius: BorderRadius.circular(12),
                child: Row(
                  children: [
                    const NeoIconTile(
                      icon: Icons.settings_rounded,
                      backgroundColor: AppColors.accentMint,
                      size: 40,
                      iconSize: 22,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Configurações do Jogo',
                        style: TextStyle(
                          fontSize: isSmallScreen ? 16 : 18,
                          fontWeight: FontWeight.w800,
                          color: nb.ink,
                        ),
                      ),
                    ),
                    Icon(
                      _showGameSettings
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      color: nb.ink,
                      size: isSmallScreen ? 24 : 28,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_showGameSettings) ...[
            const SizedBox(height: 16),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: isSmallScreen ? 1 : 2,
              mainAxisExtent: (70 *
                      MediaQuery.textScalerOf(context)
                          .scale(1.0)
                          .clamp(1.0, 1.4))
                  .ceilToDouble(),
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              children: [
                _buildSummaryCard(
                  Icons.category_rounded,
                  'Disciplinas',
                  categoriesText,
                  isSmallScreen,
                ),
                _buildSummaryCard(
                  Icons.tune_rounded,
                  'Atribuição',
                  assignmentText,
                  isSmallScreen,
                ),
                _buildSummaryCard(
                  Icons.speed_rounded,
                  'Dificuldade',
                  difficultyText,
                  isSmallScreen,
                ),
                _buildSummaryCard(
                  Icons.timer_rounded,
                  'Tempo',
                  '${_currentRoom?.questionTime ?? 30}s',
                  isSmallScreen,
                ),
                _buildSummaryCard(
                  Icons.quiz_rounded,
                  'Perguntas',
                  '${_currentRoom?.questionCount ?? 10}',
                  isSmallScreen,
                ),
                _buildSummaryCard(
                  Icons.group_rounded,
                  'Jogadores',
                  '${(_currentRoom?.maxPlayers ?? 4) ~/ 2} por equipe',
                  isSmallScreen,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSummaryCard(
    IconData icon,
    String label,
    String value,
    bool isSmallScreen,
  ) {
    final nb = context.nb;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isSmallScreen ? 12 : 14,
        vertical: isSmallScreen ? 10 : 12,
      ),
      decoration: BoxDecoration(
        color: nb.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: nb.border, width: 1.5),
      ),
      child: Row(
        children: [
          Icon(icon, color: nb.ink, size: isSmallScreen ? 20 : 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: isSmallScreen ? 11 : 12,
                    color: nb.mutedInk,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: isSmallScreen ? 13 : 15,
                    color: nb.ink,
                    fontWeight: FontWeight.w800,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
