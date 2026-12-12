import 'dart:async';
import 'package:flutter/material.dart';
import '../../widgets/core/exit_confirm_scope.dart';
import 'package:provider/provider.dart';
import '../../providers/core/auth_provider.dart';
import '../../providers/game/game_provider.dart';
import '../../providers/core/websocket_provider.dart';
import '../../providers/game/room_provider.dart';
import '../../models/question_model.dart';
import '../../models/room_model.dart';
import '../../models/game_model.dart';
import '../../services/websocket_service.dart';
import '../../services/app_audio_service.dart';
import '../../widgets/chat/in_game_chat_bubble.dart';
import '../../widgets/chat/in_game_chat_sheet.dart';
import '../../widgets/chat/in_game_chat_button.dart';
import '../../widgets/profile/cosmetic_avatar.dart';
import '../../widgets/economy/vip_badge_widget.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../../utils/accessibility_utils.dart';
import '../../utils/format_utils.dart';
import '../../widgets/neo/neo_widgets.dart';
import '../../widgets/core/loading_logo.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class QuizGameScreen extends StatefulWidget {
  const QuizGameScreen({super.key});

  @override
  State<QuizGameScreen> createState() => _QuizGameScreenState();
}

class _QuizGameScreenState extends State<QuizGameScreen>
    with TickerProviderStateMixin {
  // Core state
  List<QuestionData> _questions = [];
  int _currentQuestion = 0;
  int _timeLeft = 15; // Will be replaced by room.questionTime
  Timer? _timer;
  String? _selectedAnswer;
  bool _isAnswered = false;
  bool _showCorrectAnswer = false;
  bool _loading = true;
  String? _error;
  String? _category;
  String? _gameId;

  // Animations
  late AnimationController _progressController;
  late AnimationController _questionController;
  late Animation<double> _progressAnimation;
  late Animation<Offset> _slideAnimation;

  // Player stats
  int _correctAnswers = 0;
  int _streak = 0;
  int? _serverCorrectAnswer;
  int _bestStreak = 0;
  int _totalPoints = 0;
  // Live leaderboard
  List<LeaderboardEntry> _liveLeaderboard = [];
  List<LeaderboardEntry>? _pendingLeaderboard;
  final bool _loadingLeaderboard = false;

  // In-Game Chat
  InGameChatMessageEvent? _latestChatMessage;
  Timer? _chatCooldownTimer;
  int _chatCooldownSeconds = 0;
  bool _vibrationEnabled = true;

  @override
  void initState() {
    super.initState();
    _loadVibrationSetting();
    _initControllers();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<WebSocketProvider>(context, listen: false).addListener(_onWebSocketEvent);
      // Inicia música do jogo
      Provider.of<AppAudioService>(context, listen: false).playGameMusic();
      _loadQuestions();
    });
  }

  Future<void> _loadVibrationSetting() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _vibrationEnabled = prefs.getBool('vibrationEnabled') ?? true;
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _chatCooldownTimer?.cancel();
    _progressController.dispose();
    _questionController.dispose();
    try {
      Provider.of<WebSocketProvider>(context, listen: false).removeListener(_onWebSocketEvent);
      Provider.of<AppAudioService>(context, listen: false).playMenuMusic();
    } catch (_) {}
    super.dispose();
  }

  void _onWebSocketEvent() {
    if (!mounted) return;
    final wsProv = Provider.of<WebSocketProvider>(context, listen: false);
    final event = wsProv.lastLeaderboardUpdateEvent;
    if (event != null) {
      try {
        final list = event.payload as List<dynamic>;
        final parsed = list.map((e) => LeaderboardEntry.fromJson(e)).toList();
        
        if (!_showCorrectAnswer) {
          _pendingLeaderboard = parsed;
        } else {
          setState(() {
            _liveLeaderboard = parsed;
          });
        }
      } catch (e) {
        if (kDebugMode) debugPrint('Erro ao parsear leaderboard via WS: $e');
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

  void _initControllers() {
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
  }

  Future<void> _loadQuestions() async {
    if (kDebugMode) debugPrint('=== DEBUG QUIZ GAME - CARREGANDO TODAS AS PERGUNTAS ===');
    
    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final roomProv = Provider.of<RoomProvider>(context, listen: false);
    
    // Obter gameId e categoria dos argumentos (vindos do WebSocket)
    _gameId = args?['gameId']?.toString();
    _category = args?['playerCategory'];
    
    if (_gameId == null || _gameId!.isEmpty) {
      _gameId = roomProv.currentRoom?.gameId;
    }
    
    if (kDebugMode) {
      debugPrint('DEBUG: gameId=$_gameId, category=$_category, userId=${auth.currentUser?.id}');
    }
    
    // Validar gameId
    if (_gameId == null || _gameId!.isEmpty || _gameId!.startsWith('room_') || _gameId!.startsWith('fallback')) {
      setState(() {
        _error = 'Erro: ID do jogo não encontrado.';
        _loading = false;
      });
      return;
    }
    
    final userId = auth.currentUser?.id;
    if (userId == null || userId.isEmpty) {
      setState(() {
        _error = 'Erro: Utilizador não autenticado.';
        _loading = false;
      });
      return;
    }

    try {
      // Buscar TODAS as perguntas de uma vez via GET /api/games/{id}/questions?userId=X
      final gp = Provider.of<GameProvider>(context, listen: false);
      final success = await gp.loadGameQuestions(_gameId!, userId);
      
      if (!mounted) return;
      
      if (!success || gp.questions.isEmpty) {
        setState(() {
          _error = gp.error ?? 'Nenhuma pergunta encontrada para a sua categoria.';
          _loading = false;
        });
        return;
      }
      
      // Converter QuestionModel → QuestionData para compatibilidade com a UI existente
      final allQuestions = gp.questions.map((qm) => QuestionData(
        id: qm.id,
        question: qm.question,
        options: qm.options,
        correctAnswer: qm.correctAnswer,
        category: qm.category,
        difficulty: Difficulty.fromString(qm.difficulty.value),
        order: 0,
        explanation: qm.explanation,
      )).toList();
      
      if (kDebugMode) {
        debugPrint('✅ SUCESSO: ${allQuestions.length} perguntas carregadas de uma vez!');
        for (var i = 0; i < allQuestions.length; i++) {
          debugPrint('   Pergunta ${i + 1}: ${allQuestions[i].question.substring(0, allQuestions[i].question.length.clamp(0, 50))}...');
        }
      }
      
      setState(() {
        _questions = allQuestions;
        _currentQuestion = 0;
        _loading = false;
        if (roomProv.currentRoom != null) {
          _timeLeft = roomProv.currentRoom!.questionTime;
        }
      });
      
      _startQuestion();
    } catch (e) {
      if (kDebugMode) debugPrint('❌ ERRO ao carregar perguntas: $e');
      setState(() {
        _error = 'Erro ao carregar perguntas: $e';
        _loading = false;
      });
    }
  }

  void _startQuestion() {
    // ignore: avoid_print
    debugPrint('=== DEBUG _startQuestion ===');
    
    if (_questions.isEmpty) {
      debugPrint('❌ AVISO: _startQuestion chamado mas _questions está vazio!');
      return;
    }
    
    _timer?.cancel();
    setState(() {
      _selectedAnswer = null;
      _isAnswered = false;
      _showCorrectAnswer = false;
      _timeLeft = Provider.of<RoomProvider>(context, listen: false).currentRoom?.questionTime ?? _timeLeft;
    });
    
    // Ajusta duração do progresso dinamicamente
    final newDuration = Duration(seconds: _timeLeft);
    if (_progressController.duration != newDuration) {
      _progressController.duration = newDuration;
    }
    _progressController.reset();
    _progressController.forward();
    _questionController.forward(from: 0);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_timeLeft > 0 && !_isAnswered) {
        setState(() => _timeLeft--);
        if (_timeLeft <= 5 && _timeLeft > 0) {
          context.read<AppAudioService>().playSfxTimer();
        }
      } else {
        timer.cancel();
        if (!_isAnswered) _handleTimeUp();
      }
    });
    
    debugPrint('DEBUG: _startQuestion finalizado com sucesso');
  }

  Future<void> _handleTimeUp() async {
    setState(() {
      _isAnswered = true;
      _showCorrectAnswer = false;
      _streak = 0;
    });
    _timer?.cancel();
    final currentQ = _questions[_currentQuestion];
    await _submitAnswerToServer(currentQ, "");
  }

  Future<void> _selectAnswer(String answer) async {
    if (_isAnswered) return;
    setState(() {
      _selectedAnswer = answer;
      _isAnswered = true;
      _showCorrectAnswer = false;
    });
    _progressController.stop();

    final currentQ = _questions[_currentQuestion];
    await _submitAnswerToServer(currentQ, answer);
  }

  Future<void> _submitAnswerToServer(QuestionData currentQ, String selectedText) async {
    bool isCorrect = false;
    try {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      final userId = auth.currentUser?.id;
      if (userId == null) return; // Sem usuário logado
      final gameId = _gameId;
      if (gameId == null) return;
      final gp = Provider.of<GameProvider>(context, listen: false);

      final selectedIndex = selectedText.isEmpty ? -1 : currentQ.options.indexOf(selectedText);
      final timeSpent = ((Provider.of<RoomProvider>(context, listen: false).currentRoom?.questionTime ?? _timeLeft) - _timeLeft) * 1000;

      final success = await gp.submitAnswer(
        gameId: gameId,
        userId: userId,
        questionId: currentQ.id,
        selectedAnswer: selectedIndex,
        timeSpent: timeSpent,
      );

      if (success) {
        // Busca último AnswerResponse para atualizar pontuação e streak locais conforme servidor
        final answers = gp.playerAnswers.where((a) => a.questionId == currentQ.id).toList();
        if (answers.isNotEmpty) {
          final resp = answers.last;
          isCorrect = resp.isCorrect;
          if (resp.correctAnswer != null) {
            _serverCorrectAnswer = resp.correctAnswer;
          }
          // Atualiza estatísticas locais com dados do servidor
          if (resp.isCorrect) {
            _correctAnswers++;
            _streak++;
            if (_streak > _bestStreak) _bestStreak = _streak;
          } else {
            _streak = 0;
          }
          _totalPoints += resp.points; // Usa pontuação oficial agregada
        } else {
          _streak = 0;
        }
      } else {
        // Falha no servidor. Não dá pontos locais para evitar cheating.
        if (kDebugMode) debugPrint('Falha no servidor ao submeter resposta.');
      }
    } catch (e) {
      if (kDebugMode) debugPrint('Falha ao enviar resposta: $e');
    }
    
    if (mounted) {
      setState(() {
        _showCorrectAnswer = true;
        if (_pendingLeaderboard != null) {
          _liveLeaderboard = _pendingLeaderboard!;
          _pendingLeaderboard = null;
        }
      });

      if (selectedText.isNotEmpty) {
        if (isCorrect) {
          context.read<AppAudioService>().playSfxCorrect();
          context.read<AppAudioService>().triggerVibration();
          AccessibilityUtils.announce(context, 'Resposta correta!');
        } else {
          context.read<AppAudioService>().playSfxWrong();
          context.read<AppAudioService>().triggerVibration(heavy: true);
          AccessibilityUtils.announce(context, 'Resposta incorreta.');
        }
      } else {
        AccessibilityUtils.announce(context, 'Tempo esgotado.');
      }

      Future.delayed(const Duration(seconds: 2), _nextQuestion);
    }
  }

  void _nextQuestion() {
    _serverCorrectAnswer = null;
    if (_currentQuestion + 1 < _questions.length) {
      setState(() => _currentQuestion++);
      _startQuestion();
    } else {
      _finishQuiz();
    }
  }

  Future<void> _finishQuiz() async {
    final routeArgs = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    final isSolo = routeArgs?['isSolo'] == true;
    final isSeason = routeArgs?['isSeason'] == true;
    final isPractice = routeArgs?['isPractice'] == true;

    setState(() => _loading = true);

    // Finalizar o jogo no backend se for host ou solo para contar missões de fim de jogo
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final roomProv = Provider.of<RoomProvider>(context, listen: false);
    final gameProv = Provider.of<GameProvider>(context, listen: false);

    final isHost = roomProv.isPlayerHost(auth.currentUser?.id ?? '');

    if ((isSolo || isHost) && _gameId != null) {
      try {
        await gameProv.finishGame(_gameId!, auth.currentUser?.id ?? '');
      } catch (e) {
        if (kDebugMode) debugPrint('Erro ao finalizar o jogo: $e');
      }
    }

    if (!mounted) return;

    Navigator.pushReplacementNamed(
      context,
      '/quiz-results',
      arguments: {
        'gameId': _gameId,
        'correctAnswers': _correctAnswers,
        'totalQuestions': _questions.length,
        'totalPoints': _totalPoints,
        'bestStreak': _bestStreak,
        'questions': _questions.map((q) => q.toJson()).toList(),
        'category': _category,
        'isSolo': isSolo,
        'isSeason': isSeason,
        'isPractice': isPractice,
      },
    );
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
    if (_loading) {
      return NeoScaffold(
        body: Center(
          child: NeoCard(
            backgroundColor: nb.surface,
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const LoadingLogo(size: 56),
                const SizedBox(height: 16),
                Text(
                  'Carregando partida...',
                  style: TextStyle(
                    color: nb.ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_error != null) {
      return NeoScaffold(
        body: Center(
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
                    size: 54,
                    iconSize: 28,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    _error!,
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

    if (_questions.isEmpty) {
      return NeoScaffold(
        body: Center(
          child: NeoCard(
            backgroundColor: nb.surface,
            padding: const EdgeInsets.all(24),
            child: Text(
              'Sem perguntas disponíveis',
              style: TextStyle(
                color: nb.ink,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      );
    }

    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 600;
    final currentQ = _questions[_currentQuestion];
    final roomProv = Provider.of<RoomProvider>(context, listen: false);
    final isChatEnabled = roomProv.currentRoom?.enableChat ?? true;

    return NeoScaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                _buildHeader(isSmallScreen, currentQ.category),
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      isSmallScreen ? 16 : 24,
                      isSmallScreen ? 16 : 20,
                      isSmallScreen ? 16 : 24,
                      24,
                    ),
                    child: Column(
                      children: [
                        SlideTransition(
                          position: _slideAnimation,
                          child: _buildQuestionCard(currentQ, isSmallScreen),
                        ),
                        SizedBox(height: isSmallScreen ? 20 : 26),
                        ...currentQ.options.asMap().entries.map((entry) {
                          final index = entry.key;
                          final option = entry.value;
                          return Padding(
                            padding: EdgeInsets.only(bottom: isSmallScreen ? 12 : 14),
                            child: _buildAnswerOption(
                              option,
                              String.fromCharCode(65 + index),
                              _serverCorrectAnswer ?? currentQ.correctAnswer,
                              isSmallScreen,
                            ),
                          );
                        }),
                        if (_showCorrectAnswer && (currentQ.explanation ?? '').isNotEmpty) ...[
                          SizedBox(height: isSmallScreen ? 14 : 20),
                          _buildExplanation(currentQ.explanation ?? '', isSmallScreen),
                        ],
                        const SizedBox(height: 24),
                        _buildMiniLeaderboard(isSmallScreen),
                      ],
                    ),
                  ),
                ),
                _buildFooter(isSmallScreen, isChatEnabled: isChatEnabled),
              ],
            ),
            Positioned(
              bottom: 92,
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
        border: Border(
          bottom: BorderSide(color: nb.border, width: 2),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              NeoPill(
                label: 'Q${_currentQuestion + 1}/${_questions.length}',
                backgroundColor: nb.background,
                textColor: nb.ink,
                tabularNumbers: true,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: NeoPill(
                  label: FormatUtils.formatCategory(category),
                  backgroundColor: AppColors.accentGold,
                  textColor: AppColors.onBrightInk,
                ),
              ),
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

  Widget _buildQuestionCard(QuestionData question, bool isSmallScreen) {
    final nb = context.nb;
    return Semantics(
      liveRegion: true,
      header: true,
      label:
          'Pergunta ${_currentQuestion + 1} de ${_questions.length}: ${question.question}',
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
              question.question,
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

  Widget _buildAnswerOption(
    String option,
    String letter,
    int correctIndex,
    bool isSmallScreen,
  ) {
    final isSelected = _selectedAnswer == option;
    final isCorrect = _questions[_currentQuestion].options.indexOf(option) == correctIndex;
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
      text: option,
      state: answerState,
      onTap: () => _selectAnswer(option),
    );
  }

  Widget _buildExplanation(String explanation, bool isSmallScreen) {
    final nb = context.nb;
    return NeoCard(
      backgroundColor: nb.surface,
      borderColor: AppColors.accentSky,
      padding: EdgeInsets.all(isSmallScreen ? 14 : 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const NeoIconTile(
            icon: Icons.lightbulb_rounded,
            backgroundColor: AppColors.accentSky,
            size: 38,
            iconSize: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Explicação',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: nb.ink,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  explanation,
                  style: TextStyle(
                    fontSize: isSmallScreen ? 13 : 14,
                    color: nb.mutedInk,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter(bool isSmallScreen, {required bool isChatEnabled}) {
    final nb = context.nb;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isSmallScreen ? 14 : 20,
        vertical: isSmallScreen ? 10 : 12,
      ),
      decoration: BoxDecoration(
        color: nb.surface,
        border: Border(
          top: BorderSide(color: nb.border, width: 2),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: NeoStatRow(
              backgroundColor: nb.background,
              items: [
                NeoStatItem(
                  label: 'ACERTOS',
                  value: '$_correctAnswers/${_currentQuestion + (_isAnswered ? 1 : 0)}',
                  icon: Icons.check_circle_rounded,
                  accentColor: AppColors.accentMint,
                ),
                NeoStatItem(
                  label: 'SEQUÊNCIA',
                  value: '$_streak',
                  icon: Icons.local_fire_department_rounded,
                  accentColor: AppColors.accentCoral,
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

  Widget _buildMiniLeaderboard(bool isSmallScreen) {
    final nb = context.nb;
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final myId = auth.currentUser?.id;
    final top = _liveLeaderboard.take(3).toList();
    LeaderboardEntry? me;
    if (myId != null && !_liveLeaderboard.any((e) => e.userId == myId && e.position <= 3)) {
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
                'Ranking ao vivo',
                style: TextStyle(
                  fontSize: isSmallScreen ? 14 : 15,
                  fontWeight: FontWeight.w800,
                  color: nb.ink,
                ),
              ),
              const Spacer(),
              if (_loadingLeaderboard)
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: nb.ink,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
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
          const SizedBox(width: 8),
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
