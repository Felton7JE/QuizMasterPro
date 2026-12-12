import 'dart:async';
import 'package:flutter/material.dart';
import '../../widgets/core/exit_confirm_scope.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import '../../providers/core/websocket_provider.dart';
import '../../providers/core/auth_provider.dart';
import '../../providers/game/game_provider.dart';
import '../../providers/game/room_provider.dart';
import '../../services/websocket_service.dart';
import '../../models/game_model.dart';
import '../../widgets/chat/in_game_chat_bubble.dart';
import '../../widgets/chat/in_game_chat_sheet.dart';
import '../../widgets/chat/in_game_chat_button.dart';
import '../../widgets/profile/cosmetic_avatar.dart';
import '../../widgets/economy/vip_badge_widget.dart';
import 'package:quizmaster_pro/widgets/core/loading_logo.dart';
import '../../services/app_audio_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../../utils/accessibility_utils.dart';
import '../../utils/format_utils.dart';
import '../../widgets/neo/neo_widgets.dart';

class KahootGameScreen extends StatefulWidget {
  const KahootGameScreen({super.key});

  @override
  State<KahootGameScreen> createState() => _KahootGameScreenState();
}

class _KahootGameScreenState extends State<KahootGameScreen>
    with TickerProviderStateMixin {
  // Game info
  String? _gameId;
  int _questionTime = 15;

  // Current question (driven by NEXT_QUESTION WebSocket events)
  Map<String, dynamic>? _currentQuestion;
  int _questionIndex = 0;
  int _totalQuestions = 0;

  // Per-question state
  int? _selectedAnswerIndex;
  bool _hasAnswered = false;
  bool _showCorrectAnswer = false; // true apenas quando o tempo acaba!
  int _totalPoints = 0;
  int _correctAnswers = 0;
  int _pointsEarned = 0;
  
  // Pending results (para revelar no fim do tempo)
  int _pendingPointsEarned = 0;
  bool _pendingIsCorrect = false;
  
  // Streak tracking
  int _currentStreak = 0;
  int _bestStreak = 0;

  // Live leaderboard
  List<LeaderboardEntry> _liveLeaderboard = [];
  List<LeaderboardEntry>? _pendingLeaderboard;

  // In-Game Chat
  InGameChatMessageEvent? _latestChatMessage;
  Timer? _chatCooldownTimer;
  int _chatCooldownSeconds = 0;

  // Timer
  int _timeLeft = 15;
  Timer? _timer;
  Timer? _lastQuestionFallbackTimer;

  // Game end
  bool _gameEnded = false;

  // Animations — mesmo padrão do quiz_game_screen
  late AnimationController _progressController;
  late AnimationController _questionController;
  late Animation<double> _progressAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();

    _progressController = AnimationController(
      duration: const Duration(seconds: 15),
      vsync: this,
    );
    _questionController = AnimationController(
      duration: const Duration(milliseconds: 450),
      vsync: this,
    );
    _progressAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _progressController, curve: Curves.linear),
    );
    _slideAnimation = Tween<Offset>(begin: const Offset(1, 0), end: Offset.zero)
        .animate(CurvedAnimation(parent: _questionController, curve: Curves.easeOut));

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initGame();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lastQuestionFallbackTimer?.cancel();
    _chatCooldownTimer?.cancel();
    _progressController.dispose();
    _questionController.dispose();
    // Remove listener ao sair
    final wsProv = Provider.of<WebSocketProvider>(context, listen: false);
    wsProv.removeListener(_onWebSocketEvent);
    super.dispose();
  }

  void _initGame() {
    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    final roomProv = Provider.of<RoomProvider>(context, listen: false);
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final wsProv = Provider.of<WebSocketProvider>(context, listen: false);

    _gameId = args?['gameId']?.toString() ?? roomProv.currentRoom?.gameId;
    _questionTime = (args?['questionTime'] as num?)?.toInt() ?? roomProv.currentRoom?.questionTime ?? 15;

    // Atualizar duração do progressController com o tempo real
    _progressController.duration = Duration(seconds: _questionTime);

    // Inicializar o ranking com os jogadores da sala imediatamente
    if (roomProv.currentRoom != null && roomProv.currentRoom!.players.isNotEmpty) {
      _liveLeaderboard = roomProv.currentRoom!.players.asMap().entries.map((entry) {
        final idx = entry.key;
        final p = entry.value;
        return LeaderboardEntry(
          userId: p.userId,
          username: p.username,
          fullName: p.fullName,
          avatar: p.avatar,
          score: 0,
          correctAnswers: 0,
          totalAnswers: 0,
          averageTime: 0.0,
          position: idx + 1,
          activeBannerId: p.activeBannerId,
          activePhraseId: p.activePhraseId,
          activeAvatarId: p.activeAvatarId,
          activeFrameId: p.activeFrameId,
          isVip: p.isVip,
        );
      }).toList();
    } else {
      final me = auth.currentUser;
      if (me != null) {
        _liveLeaderboard = [
          LeaderboardEntry(
            userId: me.id,
            username: me.username,
            fullName: me.fullName ?? me.username,
            avatar: me.avatar,
            score: 0,
            correctAnswers: 0,
            totalAnswers: 0,
            averageTime: 0.0,
            position: 1,
            activeBannerId: me.activeBannerId,
            activePhraseId: me.activePhraseId,
            activeAvatarId: me.activeAvatarId,
            activeFrameId: me.activeFrameId,
            isVip: me.isVip,
          ),
        ];
      }
    }

    // Carregar ranking do servidor se disponível
    if (_gameId != null && _gameId!.isNotEmpty) {
      final gp = Provider.of<GameProvider>(context, listen: false);
      gp.loadLiveLeaderboard(_gameId!).then((_) {
        if (mounted && gp.leaderboard.isNotEmpty) {
          setState(() {
            _liveLeaderboard = gp.leaderboard;
          });
        }
      });
    }

    wsProv.addListener(_onWebSocketEvent);

    // Consumir evento pendente (primeira pergunta já foi emitida ao iniciar)
    final pendingNext = wsProv.lastNextQuestionEvent;
    if (pendingNext != null) {
      wsProv.clearNextQuestionEvent();
      _onNextQuestion(pendingNext);
    }

    final pendingLb = wsProv.lastLeaderboardUpdateEvent;
    if (pendingLb != null) {
      try {
        final list = pendingLb.payload as List<dynamic>;
        _liveLeaderboard = list.map((e) => LeaderboardEntry.fromJson(e as Map<String, dynamic>)).toList();
        wsProv.clearLeaderboardUpdateEvent();
      } catch (e) {
        if (kDebugMode) debugPrint('Erro ao parsear pending leaderboard no Kahoot: $e');
      }
    }

    final pendingEnd = wsProv.lastGameEndedEvent;
    if (pendingEnd != null) {
      wsProv.clearGameEndedEvent();
      _onGameEnded();
    }
  }

  void _onWebSocketEvent() {
    if (!mounted) return;
    final wsProv = Provider.of<WebSocketProvider>(context, listen: false);

    final nextQ = wsProv.lastNextQuestionEvent;
    if (nextQ != null) {
      wsProv.clearNextQuestionEvent();
      _onNextQuestion(nextQ);
    }

    final ended = wsProv.lastGameEndedEvent;
    if (ended != null) {
      wsProv.clearGameEndedEvent();
      _onGameEnded();
    }

    final lbEvent = wsProv.lastLeaderboardUpdateEvent;
    if (lbEvent != null) {
      try {
        final list = lbEvent.payload as List<dynamic>;
        final parsed = list.map((e) => LeaderboardEntry.fromJson(e as Map<String, dynamic>)).toList();
        
        if (!_showCorrectAnswer) {
          _pendingLeaderboard = parsed;
        } else {
          setState(() {
            _liveLeaderboard = parsed;
          });
        }
      } catch (e) {
        if (kDebugMode) debugPrint('Erro ao parsear leaderboard via WS no Kahoot: $e');
      }
      wsProv.clearLeaderboardUpdateEvent();
    }

    final chatEvent = wsProv.lastChatMessageEvent;
    if (chatEvent != null) {
      setState(() {
        _latestChatMessage = chatEvent;
      });
      wsProv.clearChatMessageEvent();
    }
  }

  void _startChatCooldown() {
    _chatCooldownTimer?.cancel();
    setState(() {
      _chatCooldownSeconds = 8;
    });

    _chatCooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_chatCooldownSeconds <= 1) {
        timer.cancel();
        setState(() {
          _chatCooldownSeconds = 0;
        });
      } else {
        setState(() {
          _chatCooldownSeconds--;
        });
      }
    });
  }

  void _sendChatMessage(String phrase, int? phraseId) {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final roomProv = Provider.of<RoomProvider>(context, listen: false);
    final wsProv = Provider.of<WebSocketProvider>(context, listen: false);
    final user = auth.currentUser;
    final roomCode = roomProv.currentRoom?.roomCode ?? '';

    if (user == null) return;

    final chatMessage = InGameChatMessageEvent(
      roomCode: roomCode,
      userId: user.id,
      username: user.username,
      phraseText: phrase,
      avatar: user.avatar,
      isVip: user.isVip,
      activeFrameId: user.activeFrameId,
      activePhraseId: phraseId ?? user.activePhraseId,
      timestamp: DateTime.now(),
    );

    wsProv.sendChatMessage(roomCode, chatMessage);
    _startChatCooldown();
  }

  void _openChatSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => InGameChatSheet(
        cooldownSecondsRemaining: _chatCooldownSeconds,
        onSelectPhrase: (phrase, phraseId) {
          _sendChatMessage(phrase, phraseId);
        },
      ),
    );
  }

  void _onNextQuestion(NextQuestionEvent event) {
    _timer?.cancel();
    _lastQuestionFallbackTimer?.cancel();
    _progressController.stop();

    setState(() {
      _currentQuestion = event.questionData;
      _questionIndex = event.questionIndex;
      _totalQuestions = event.totalQuestions;
      _selectedAnswerIndex = null;
      _hasAnswered = false;
      _showCorrectAnswer = false;
      _timeLeft = _questionTime;
      _pointsEarned = 0;
      _pendingPointsEarned = 0;
      _pendingIsCorrect = false;
    });

    // Animação de entrada da pergunta
    _questionController.forward(from: 0);

    // Iniciar progresso e timer
    _progressController.duration = Duration(seconds: _questionTime);
    _progressController.forward(from: 0);
    _startTimer();

    // Recuperação após a última questão
    if (event.isLastQuestion) {
      _lastQuestionFallbackTimer = Timer(
        Duration(seconds: _questionTime + 6),
        () {
          if (!mounted || _gameEnded) return;
          if (kDebugMode) {
            debugPrint('Kahoot: GAME_ENDED não recebido; a abrir resultados após a última pergunta.');
          }
          _onGameEnded();
        },
      );
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) { t.cancel(); return; }
      
      if (_timeLeft > 0) {
        setState(() => _timeLeft--);
      } 
      
      // Quando chega a zero, aciona o fim de tempo (seja porque respondeu ou não)
      if (_timeLeft == 0 && !_showCorrectAnswer) {
        _handleTimeUp();
      }
    });
  }

  void _handleTimeUp() {
    _progressController.stop();
    setState(() {
      _showCorrectAnswer = true;
      
      // Aplicar os pontos que estavam pendentes
      if (_hasAnswered && _pendingIsCorrect) {
        _correctAnswers++;
        _pointsEarned = _pendingPointsEarned;
        _totalPoints += _pointsEarned;
        
        context.read<AppAudioService>().playSfxCorrect();
        context.read<AppAudioService>().triggerVibration();
        AccessibilityUtils.announce(
          context,
          'Resposta correta! Mais $_pointsEarned pontos.',
        );
      } else {
        context.read<AppAudioService>().playSfxWrong();
        context.read<AppAudioService>().triggerVibration(heavy: true);
        AccessibilityUtils.announce(
          context,
          _hasAnswered ? 'Resposta incorreta.' : 'Tempo esgotado.',
        );
      }

      if (_pendingLeaderboard != null) {
        _liveLeaderboard = _pendingLeaderboard!;
        _pendingLeaderboard = null;
      }
    });

    // Se o jogador não respondeu a tempo, submete timeout (-1) para o servidor
    // registar e revelar o gabarito oficial (anti-cheat Multiplayer)
    if (!_hasAnswered && _currentQuestion != null) {
      _hasAnswered = true;
      _submitAnswer(-1);
    }
    // O backend enviará o NEXT_QUESTION após os 4 segundos de revelação
  }

  Future<void> _selectAnswer(int index) async {
    if (_hasAnswered || _currentQuestion == null) return;

    setState(() {
      _selectedAnswerIndex = index;
      _hasAnswered = true;
      // NÃO mudamos _showCorrectAnswer para true aqui. Mantemos o suspense!
    });
    AccessibilityUtils.announce(context, 'Resposta selecionada.');

    // Submeter ao backend em background
    await _submitAnswer(index);
  }

  Future<void> _submitAnswer(int selectedIndex) async {
    if (_gameId == null || _currentQuestion == null) return;
    try {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      final userId = auth.currentUser?.id;
      if (userId == null) return;

      final gp = Provider.of<GameProvider>(context, listen: false);
      final questionId = (_currentQuestion!['id'] as num?)?.toInt() ?? 0;
      final timeSpent = ((_questionTime - _timeLeft) * 1000).clamp(0, _questionTime * 1000);

      final success = await gp.submitAnswer(
        gameId: _gameId!,
        userId: userId,
        questionId: questionId,
        selectedAnswer: selectedIndex,
        timeSpent: timeSpent,
      );

      if (success && mounted) {
        final lastAns = gp.playerAnswers.isNotEmpty ? gp.playerAnswers.last : null;
        final correctAnswer = lastAns?.correctAnswer ?? (_currentQuestion!['correctAnswer'] as num?)?.toInt() ?? -1;
        final isCorrect = lastAns?.isCorrect ?? (correctAnswer != -1 && selectedIndex == correctAnswer);
        final pointsGained = lastAns?.points ?? (isCorrect ? (100 + _timeLeft * 10) : 0);

        if (lastAns?.correctAnswer != null) {
          _currentQuestion!['correctAnswer'] = lastAns!.correctAnswer;
          if (_showCorrectAnswer && mounted) {
            setState(() {});
          }
        }

        if (isCorrect) {
          _currentStreak++;
          if (_currentStreak > _bestStreak) {
            _bestStreak = _currentStreak;
          }
          _pendingPointsEarned = pointsGained > 0 ? pointsGained : (100 + _timeLeft * 10);
          _pendingIsCorrect = true;
        } else {
          _currentStreak = 0;
          _pendingPointsEarned = 0;
          _pendingIsCorrect = false;
        }

        // Atualizar pontuação e ranking local (guardamos em pending para não estragar a surpresa)
        final curList = _pendingLeaderboard ?? _liveLeaderboard;
        final copyList = List<LeaderboardEntry>.from(curList);
        final myIdx = copyList.indexWhere((e) => e.userId == userId);
        if (myIdx != -1) {
          final cur = copyList[myIdx];
          final newScore = cur.score + _pendingPointsEarned;
          copyList[myIdx] = LeaderboardEntry(
            userId: cur.userId,
            username: cur.username,
            fullName: cur.fullName,
            avatar: cur.avatar,
            score: newScore,
            correctAnswers: cur.correctAnswers + (isCorrect ? 1 : 0),
            totalAnswers: cur.totalAnswers + 1,
            averageTime: cur.averageTime,
            position: cur.position,
            activeBannerId: cur.activeBannerId,
            activePhraseId: cur.activePhraseId,
            activeAvatarId: cur.activeAvatarId,
            activeFrameId: cur.activeFrameId,
            isVip: cur.isVip,
          );
          copyList.sort((a, b) => b.score.compareTo(a.score));
          for (int i = 0; i < copyList.length; i++) {
            final e = copyList[i];
            copyList[i] = LeaderboardEntry(
              userId: e.userId,
              username: e.username,
              fullName: e.fullName,
              avatar: e.avatar,
              score: e.score,
              correctAnswers: e.correctAnswers,
              totalAnswers: e.totalAnswers,
              averageTime: e.averageTime,
              position: i + 1,
              activeBannerId: e.activeBannerId,
              activePhraseId: e.activePhraseId,
              activeAvatarId: e.activeAvatarId,
              activeFrameId: e.activeFrameId,
              isVip: e.isVip,
            );
          }
          _pendingLeaderboard = copyList;
        }
        if (kDebugMode) debugPrint('Kahoot submit ok: correct=$isCorrect pts=$_pendingPointsEarned (pendente)');
      }
      setState(() {});
    } catch (e) {
      if (kDebugMode) debugPrint('Kahoot submit error: $e');
    }
  }

  void _onGameEnded() {
    if (_gameEnded) return;
    _timer?.cancel();
    _lastQuestionFallbackTimer?.cancel();
    _progressController.stop();
    if (!mounted) return;
    setState(() => _gameEnded = true);

    Future.delayed(const Duration(seconds: 2), () {
      if (!mounted) return;
      Navigator.pushReplacementNamed(
        context,
        '/quiz-results',
        arguments: {
          'gameId': _gameId,
          'correctAnswers': _correctAnswers,
          'totalQuestions': _totalQuestions,
          'totalPoints': _totalPoints,
          'bestStreak': _bestStreak,
          'questions': [],
          'isSolo': false,
        },
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return ExitConfirmScope(
          title: 'Abandonar a partida?',
          message: 'Se saíres agora, deixas a sala e perdes a tua pontuação nesta partida.',
          confirmLabel: 'Abandonar',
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
    if (_gameEnded) {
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
                    icon: Icons.emoji_events_rounded,
                    backgroundColor: AppColors.accentGold,
                    size: 64,
                    iconSize: 34,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Jogo Finalizado!',
                    style: TextStyle(
                      color: nb.ink,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'A carregar resultados...',
                    style: TextStyle(color: nb.mutedInk, fontSize: 15),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    if (_currentQuestion == null) {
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
                  const LoadingLogo(size: 56),
                  const SizedBox(height: 18),
                  Text(
                    'Aguardando a primeira pergunta...',
                    style: TextStyle(
                      color: nb.ink,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 600;
    final options = List<String>.from(_currentQuestion?['options'] ?? []);
    final questionText = _currentQuestion?['questionText']?.toString() ?? '';
    final correctAnswer = (_currentQuestion?['correctAnswer'] as num?)?.toInt() ?? -1;
    final category = _currentQuestion?['category']?.toString() ?? '';

    final roomProv = Provider.of<RoomProvider>(context, listen: false);
    final isChatEnabled = roomProv.currentRoom?.enableChat ?? true;

    return NeoScaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                _buildHeader(isSmallScreen, category),
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.all(isSmallScreen ? 16 : 24),
                    child: Column(
                      children: [
                        SlideTransition(
                          position: _slideAnimation,
                          child: _buildQuestionCard(questionText, isSmallScreen),
                        ),
                        SizedBox(height: isSmallScreen ? 20 : 26),
                        ...options.asMap().entries.map((entry) {
                          final index = entry.key;
                          final optionText = entry.value;
                          return Padding(
                            padding: EdgeInsets.only(bottom: isSmallScreen ? 12 : 14),
                            child: _buildAnswerOption(
                              index: index,
                              optionText: optionText,
                              letter: String.fromCharCode(65 + index),
                              correctAnswer: correctAnswer,
                              isSmallScreen: isSmallScreen,
                            ),
                          );
                        }),
                        if (_showCorrectAnswer && _pointsEarned > 0) ...[
                          SizedBox(height: isSmallScreen ? 14 : 20),
                          _buildPointsFeedback(isSmallScreen),
                        ],
                        if (_hasAnswered && !_showCorrectAnswer) ...[
                          SizedBox(height: isSmallScreen ? 12 : 16),
                          _buildWaitingMessage(isSmallScreen),
                        ],
                        SizedBox(height: isSmallScreen ? 18 : 24),
                        _buildLiveLeaderboard(isSmallScreen),
                        const SizedBox(height: 18),
                      ],
                    ),
                  ),
                ),
                _buildBottomDock(isSmallScreen, isChatEnabled: isChatEnabled),
              ],
            ),
            Positioned(
              bottom: 84,
              left: 16,
              right: 16,
              child: InGameChatOverlay(
                latestMessage: _latestChatMessage,
                onDismiss: () {
                  if (mounted) setState(() => _latestChatMessage = null);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(bool isSmallScreen, String category) {
    final nb = context.nb;
    final timerColor = _timeLeft <= 5
        ? AppColors.accentCoral
        : _timeLeft <= 8
            ? AppColors.accentGold
            : AppColors.accentMint;

    return Container(
      padding: EdgeInsets.fromLTRB(
        isSmallScreen ? 16 : 20,
        isSmallScreen ? 12 : 16,
        isSmallScreen ? 16 : 20,
        isSmallScreen ? 12 : 16,
      ),
      decoration: BoxDecoration(
        color: nb.surface,
        border: Border(bottom: BorderSide(color: nb.border, width: 2)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              NeoPill(
                label: 'Q${_questionIndex + 1}/$_totalQuestions',
                backgroundColor: nb.background,
                textColor: nb.ink,
                tabularNumbers: true,
              ),
              if (category.isNotEmpty) ...[
                const SizedBox(width: 8),
                Flexible(
                  child: NeoPill(
                    label: FormatUtils.formatCategory(category),
                    backgroundColor: AppColors.accentSky,
                    textColor: AppColors.onBrightInk,
                  ),
                ),
              ],
              const Spacer(),
              NeoPill(
                label: '${_timeLeft}s',
                semanticLabel: 'Tempo restante: $_timeLeft segundos',
                icon: Icons.timer_rounded,
                backgroundColor: timerColor,
                textColor: AppColors.onBrightInk,
                iconColor: AppColors.onBrightInk,
                tabularNumbers: true,
              ),
            ],
          ),
          SizedBox(height: isSmallScreen ? 10 : 12),
          AnimatedBuilder(
            animation: _progressAnimation,
            builder: (context, _) {
              final progress = _progressAnimation.value.clamp(0.0, 1.0);
              return Container(
                height: 10,
                decoration: BoxDecoration(
                  color: nb.background,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: nb.border, width: 1.5),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: progress,
                    child: Container(color: timerColor),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildBottomDock(bool isSmallScreen, {required bool isChatEnabled}) {
    final nb = context.nb;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isSmallScreen ? 14 : 20,
        vertical: isSmallScreen ? 10 : 12,
      ),
      decoration: BoxDecoration(
        color: nb.surface,
        border: Border(top: BorderSide(color: nb.border, width: 2)),
      ),
      child: Row(
        children: [
          Expanded(
            child: NeoStatRow(
              backgroundColor: nb.background,
              items: [
                NeoStatItem(
                  label: 'PERGUNTA',
                  value: '${_questionIndex + 1}/$_totalQuestions',
                  icon: Icons.quiz_rounded,
                  accentColor: AppColors.accentSky,
                ),
                NeoStatItem(
                  label: 'PONTOS',
                  value: '$_totalPoints',
                  icon: Icons.stars_rounded,
                  accentColor: AppColors.accentGold,
                ),
              ],
            ),
          ),
          if (isChatEnabled) ...[
            const SizedBox(width: 10),
            InGameChatButton(
              cooldownSecondsRemaining: _chatCooldownSeconds,
              onTap: _openChatSheet,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildQuestionCard(String questionText, bool isSmallScreen) {
    final nb = context.nb;
    return Semantics(
      liveRegion: true,
      header: true,
      label:
          'Pergunta ${_questionIndex + 1} de $_totalQuestions: $questionText',
      child: ExcludeSemantics(
        child: NeoCard(
          backgroundColor: nb.heroBg,
          padding: EdgeInsets.symmetric(
            horizontal: isSmallScreen ? 18 : 26,
            vertical: isSmallScreen ? 20 : 28,
          ),
          child: SizedBox(
            width: double.infinity,
            child: Text(
              questionText,
              style: TextStyle(
                fontSize: isSmallScreen ? 19 : 23,
                fontWeight: FontWeight.w800,
                color: nb.ink,
                height: 1.32,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAnswerOption({
    required int index,
    required String optionText,
    required String letter,
    required int correctAnswer,
    required bool isSmallScreen,
  }) {
    final isSelected = _selectedAnswerIndex == index;
    final isCorrect = index == correctAnswer;
    final showResult = _showCorrectAnswer;

    NeoAnswerState answerState;
    if (showResult) {
      if (isCorrect) {
        answerState = NeoAnswerState.correct;
      } else if (isSelected) {
        answerState = NeoAnswerState.wrong;
      } else {
        answerState = NeoAnswerState.dimmed;
      }
    } else {
      answerState = isSelected ? NeoAnswerState.selected : NeoAnswerState.idle;
    }

    return NeoAnswerOption(
      letter: letter,
      text: optionText,
      state: answerState,
      onTap: () => _selectAnswer(index),
    );
  }

  Widget _buildPointsFeedback(bool isSmallScreen) {
    return NeoCard(
      backgroundColor: AppColors.accentMint,
      padding: EdgeInsets.all(isSmallScreen ? 14 : 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.stars_rounded, color: AppColors.onBrightInk, size: 22),
          const SizedBox(width: 8),
          Text(
            '+$_pointsEarned pontos',
            style: TextStyle(
              fontSize: isSmallScreen ? 16 : 18,
              fontWeight: FontWeight.w800,
              color: AppColors.onBrightInk,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWaitingMessage(bool isSmallScreen) {
    final nb = context.nb;
    return NeoCard(
      backgroundColor: nb.surface,
      borderColor: AppColors.accentSky,
      padding: EdgeInsets.symmetric(
        horizontal: isSmallScreen ? 16 : 20,
        vertical: isSmallScreen ? 12 : 14,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const LoadingLogo(size: 26),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              'Resposta registada! A aguardar os outros...',
              style: TextStyle(
                color: nb.ink,
                fontWeight: FontWeight.w700,
                fontSize: isSmallScreen ? 13 : 15,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLiveLeaderboard(bool isSmallScreen) {
    final nb = context.nb;
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final myId = auth.currentUser?.id;
    final top = _liveLeaderboard.take(5).toList();
    LeaderboardEntry? me;
    if (myId != null && !_liveLeaderboard.any((e) => e.userId == myId && e.position <= 5)) {
      me = _liveLeaderboard.where((e) => e.userId == myId).isNotEmpty
          ? _liveLeaderboard.firstWhere((e) => e.userId == myId)
          : null;
    }

    return NeoCard(
      backgroundColor: nb.surface,
      padding: EdgeInsets.all(isSmallScreen ? 14 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const NeoIconTile(
                icon: Icons.leaderboard_rounded,
                backgroundColor: AppColors.accentGold,
                size: 32,
                iconSize: 18,
              ),
              const SizedBox(width: 10),
              Text(
                'Ranking ao Vivo',
                style: TextStyle(
                  fontSize: isSmallScreen ? 14 : 16,
                  fontWeight: FontWeight.w800,
                  color: nb.ink,
                ),
              ),
              const Spacer(),
              const NeoPill(
                label: 'AO VIVO',
                backgroundColor: AppColors.accentMint,
                textColor: AppColors.onBrightInk,
                fontSize: 10,
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...top.map(
            (e) => _buildLeaderboardRow(
              e,
              isSmallScreen,
              highlight: myId != null && e.userId == myId,
            ),
          ),
          if (me != null) ...[
            Divider(color: nb.divider, height: 14),
            _buildLeaderboardRow(
              me,
              isSmallScreen,
              highlight: true,
              isPlayerRow: true,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLeaderboardRow(
    LeaderboardEntry e,
    bool isSmall, {
    bool highlight = false,
    bool isPlayerRow = false,
  }) {
    final nb = context.nb;
    final displayName = FormatUtils.formatPublicUsername(e.username);
    final String rankLabel = switch (e.position) {
      1 => '1°',
      2 => '2°',
      3 => '3°',
      _ => '#${e.position}',
    };
    final Color rankColor = switch (e.position) {
      1 => AppColors.accentGold,
      2 => nb.surfaceAlt,
      3 => AppColors.accentCoral,
      _ => nb.surface,
    };

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 3),
      padding: EdgeInsets.symmetric(
        horizontal: isSmall ? 10 : 12,
        vertical: isSmall ? 7 : 9,
      ),
      decoration: BoxDecoration(
        color: highlight ? nb.pillPink : nb.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: highlight ? AppColors.accentPink : nb.border,
          width: highlight ? 2 : 1.5,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: rankColor,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: nb.border, width: 1.5),
            ),
            child: Text(
              rankLabel,
              style: TextStyle(
                color: (e.position == 1 || e.position == 3)
                    ? AppColors.onBrightInk
                    : nb.ink,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(width: 8),
          CosmeticAvatar(
            radius: isSmall ? 14 : 16,
            avatarUrl: e.avatar,
            username: displayName,
            activeAvatarId: e.activeAvatarId,
            activeFrameId: e.activeFrameId,
            isVip: e.isVip,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: VipUsernameText(
                    username: displayName,
                    isVip: e.isVip,
                    style: TextStyle(
                      color: nb.ink,
                      fontSize: isSmall ? 12 : 13,
                      fontWeight: highlight ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                ),
                if (isPlayerRow) ...[
                  const SizedBox(width: 6),
                  const NeoPill(
                    label: 'VOCÊ',
                    backgroundColor: AppColors.accentPink,
                    textColor: Colors.white,
                    fontSize: 9,
                    padding: EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${e.score} pts',
            style: TextStyle(
              color: nb.ink,
              fontSize: isSmall ? 12 : 13,
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
