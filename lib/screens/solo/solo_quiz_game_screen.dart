import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../widgets/core/exit_confirm_scope.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import '../../providers/core/auth_provider.dart';
import '../../providers/solo/solo_provider.dart';
import '../../services/app_audio_service.dart';
import '../../services/solo_service.dart';
import '../../services/ad_service.dart';
import '../../services/websocket_service.dart';
import '../../widgets/profile/cosmetic_avatar.dart';
import '../../widgets/economy/vip_badge_widget.dart';
import '../../widgets/chat/in_game_chat_bubble.dart';
import '../../widgets/chat/in_game_chat_sheet.dart';
import '../../widgets/chat/in_game_chat_button.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../../utils/format_utils.dart';
import '../../widgets/neo/neo_widgets.dart';
import 'package:quizmaster_pro/widgets/core/loading_logo.dart';
import '../../utils/accessibility_utils.dart';
import '../../utils/snackbar_utils.dart';

class SoloQuizGameScreen extends StatefulWidget {
  const SoloQuizGameScreen({super.key});

  @override
  State<SoloQuizGameScreen> createState() => _SoloQuizGameScreenState();
}

class _SoloQuizGameScreenState extends State<SoloQuizGameScreen>
    with TickerProviderStateMixin {
  late AnimationController _timerAnimController;
  late AnimationController _bossAuraController;
  late Animation<double> _bossAuraAnim;
  late AnimationController _shakeController;
  late Animation<double> _shakeAnim;
  late AnimationController _tauntAnimController;
  late Animation<double> _tauntFadeAnim;
  late Animation<Offset> _tauntSlideAnim;

  Timer? _questionTimer;
  Timer? _botThinkingTimer;
  Timer? _chatCooldownTimer;

  bool _isLoading = true;
  String? _errorMessage;

  SoloStartLevelResponse? _gameData;
  int _currentQuestionIndex = 0;
  final int _questionTimeSeconds = 15;
  int _timeRemaining = 15;

  int _playerScore = 0;
  int _botScore = 0;
  int _playerCorrectCount = 0;

  int? _selectedOptionIndex;
  bool _hasAnswered = false;
  bool _isSubmittingAnswer = false;
  bool _botAnsweredThisTurn = false;
  int _turnId = 0; // identifica a ronda atual (evita callbacks de rondas antigas)
  int _botPlannedDelayMs = 0; // tempo de "reação" planeado para o bot nesta ronda
  DateTime _turnStartedAt = DateTime.now();
  final math.Random _botRandom = math.Random();
  bool? _botWasCorrectThisTurn;
  bool _playerDamagedThisTurn = false;

  // In-game Chat & Phrases
  InGameChatMessageEvent? _latestChatMessage;
  int _chatCooldownSeconds = 0;

  final List<Map<String, dynamic>> _answeredQuestions = [];
  bool _vibrationEnabled = true;
  // bool _timerSfxPlayed = false; // Evita repetir o som de timer

  @override
  void initState() {
    super.initState();
    _loadVibrationSetting();
    _timerAnimController = AnimationController(
      vsync: this,
      duration: Duration(seconds: _questionTimeSeconds),
    );

    // Aura pulsante de fogo para o chefe
    _bossAuraController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    _bossAuraAnim = Tween<double>(begin: 0.95, end: 1.15).animate(
      CurvedAnimation(parent: _bossAuraController, curve: Curves.easeInOut),
    );

    // Efeito de tremor (screen shake / boss hit)
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _shakeAnim = Tween<double>(begin: 0.0, end: 8.0)
        .chain(CurveTween(curve: Curves.elasticIn))
        .animate(_shakeController);

    // Animação de fala/provocação do Boss
    _tauntAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _tauntFadeAnim = CurvedAnimation(parent: _tauntAnimController, curve: Curves.easeIn);
    _tauntSlideAnim = Tween<Offset>(begin: const Offset(0, -0.3), end: Offset.zero)
        .animate(CurvedAnimation(parent: _tauntAnimController, curve: Curves.easeOutBack));

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
      final levelNumber = args?['levelNumber'] as int? ?? 1;
      _initSoloGame(levelNumber);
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
    _questionTimer?.cancel();
    _botThinkingTimer?.cancel();
    _chatCooldownTimer?.cancel();
    _timerAnimController.dispose();
    _bossAuraController.dispose();
    _shakeController.dispose();
    _tauntAnimController.dispose();
    super.dispose();
  }

  void _startChatCooldown() {
    _chatCooldownTimer?.cancel();
    setState(() {
      _chatCooldownSeconds = 6;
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

  void _sendSoloChatMessage(String phrase, int? phraseId) {
    final auth = context.read<AuthProvider>();
    final user = auth.currentUser;
    if (user == null) return;

    setState(() {
      _latestChatMessage = InGameChatMessageEvent(
        roomCode: 'SOLO',
        userId: user.id,
        username: user.username,
        phraseText: phrase,
        avatar: user.avatar,
        isVip: user.isVip,
        activeFrameId: user.activeFrameId,
        activePhraseId: phraseId ?? user.activePhraseId,
        timestamp: DateTime.now(),
      );
    });

    _startChatCooldown();

    // Se for Boss Level, o Boss responde com 60% de chance após 1.5s
    if (_gameData?.isBossLevel == true) {
      Future.delayed(const Duration(milliseconds: 1400), () {
        if (!mounted) return;
        final bossResponses = [
          'Achaste isso impressionante? 😈',
          'Vais precisar de muito mais do que isso! 🔥',
          'Não me faças rir! 😂',
          'Sinto pena da tua pontuação... 💀',
          'Eu sou invencível! ⚡',
        ];
        bossResponses.shuffle();
        setState(() {
          _latestChatMessage = InGameChatMessageEvent(
            roomCode: 'SOLO',
            userId: 'BOSS_ID',
            username: _gameData?.botName ?? 'Boss Guardião',
            phraseText: bossResponses.first,
            avatar: _gameData?.botAvatar ?? 'boss_avatar',
            isVip: true,
            activeFrameId: null,
            activePhraseId: null,
            timestamp: DateTime.now(),
          );
        });
      });
    }
  }

  void _openChatSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => InGameChatSheet(
        cooldownSecondsRemaining: _chatCooldownSeconds,
        onSelectPhrase: (phrase, phraseId) {
          _sendSoloChatMessage(phrase, phraseId);
        },
      ),
    );
  }

  Future<void> _initSoloGame(int levelNumber) async {
    final soloProv = context.read<SoloProvider>();
    final data = await soloProv.startLevel(levelNumber);

    if (data == null || data.questions.isEmpty) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Não foi possível carregar as perguntas do nível $levelNumber.';
      });
      return;
    }

    setState(() {
      _gameData = data;
      _isLoading = false;
    });

    if (!mounted) return;
    // Inicia a música certa para o nível
    final audio = context.read<AppAudioService>();
    if (data.isBossLevel) {
      audio.playBossMusic();
    } else {
      audio.playGameMusic();
    }

    _startQuestionTurn();
  }

  void _startQuestionTurn() {
    _questionTimer?.cancel();
    _botThinkingTimer?.cancel();

    setState(() {
      _timeRemaining = _questionTimeSeconds;
      _selectedOptionIndex = null;
      _hasAnswered = false;
      _botAnsweredThisTurn = false;
      _botWasCorrectThisTurn = null;
      _playerDamagedThisTurn = false;
    });

    _timerAnimController.reset();
    _timerAnimController.forward();
    _tauntAnimController.forward(from: 0.0);

    // Cronómetro do Jogador (15s)
    _questionTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_timeRemaining > 0) {
        setState(() => _timeRemaining--);
        // Toca o som do timer nos últimos 5 segundos
        if (_timeRemaining <= 5 && _timeRemaining > 0 && mounted) {
          context.read<AppAudioService>().playSfxTimer();
        }
      } else {
        timer.cancel();
        if (!_hasAnswered) {
          _submitPlayerAnswer(-1); // Tempo esgotado
        }
      }
    });

    // Simulação do BOT / CHEFE (Delay aleatório)
    _turnId++;
    _turnStartedAt = DateTime.now();
    if (_gameData != null) {
      final minMs = _gameData!.botMinDelayMs;
      final maxMs = _gameData!.botMaxDelayMs;
      _botPlannedDelayMs = minMs + _botRandom.nextInt(math.max(1, maxMs - minMs));

      final turnId = _turnId;
      final plannedDelay = _botPlannedDelayMs;
      _botThinkingTimer = Timer(
        Duration(milliseconds: plannedDelay),
        () => _resolveBotAnswer(turnId, plannedDelay),
      );
    }
  }

  /// Resolve a resposta do bot. O bónus de velocidade é calculado a partir do
  /// tempo de reação planeado (e não do cronómetro do jogador), por isso o
  /// resultado é o mesmo quer o jogador responda antes ou depois do bot.
  void _resolveBotAnswer(int turnId, int plannedDelayMs) {
    if (!mounted || turnId != _turnId || _botAnsweredThisTurn || _gameData == null) return;

    final isCorrect = _botRandom.nextDouble() <= _gameData!.botAccuracyRate;
    final isGoldenLast = (_currentQuestionIndex == _gameData!.questions.length - 1);
    final multiplier = isGoldenLast ? 2 : 1;

    final simulatedRemainingSec =
        (_questionTimeSeconds - plannedDelayMs / 1000).clamp(0, _questionTimeSeconds).floor();
    final botSpeedBonus = (simulatedRemainingSec * 20) * multiplier;
    final basePoints = 100 * multiplier;
    final pointsEarned = isCorrect ? (basePoints + botSpeedBonus) : 0;

    if (isCorrect && _gameData!.isBossLevel) {
      _shakeController.forward(from: 0.0);
    }

    setState(() {
      _botAnsweredThisTurn = true;
      _botWasCorrectThisTurn = isCorrect;
      if (isCorrect) {
        _botScore += pointsEarned;
      }
    });
  }

  /// Chamado quando o jogador responde: em vez de cancelar o bot, garante que
  /// ele responde ainda dentro da janela de feedback (antes da próxima pergunta).
  void _ensureBotAnswersThisTurn() {
    if (_botAnsweredThisTurn || _gameData == null) return;
    _botThinkingTimer?.cancel();

    final isLastQuestion = _currentQuestionIndex >= _gameData!.questions.length - 1;
    final maxDelayMs = isLastQuestion ? 1000 : 1500;
    final elapsedMs = DateTime.now().difference(_turnStartedAt).inMilliseconds;
    final remainingMs = (_botPlannedDelayMs - elapsedMs).clamp(300, maxDelayMs).toInt();

    final turnId = _turnId;
    final plannedDelay = _botPlannedDelayMs;
    _botThinkingTimer = Timer(
      Duration(milliseconds: remainingMs),
      () => _resolveBotAnswer(turnId, plannedDelay),
    );
  }

  Future<void> _submitPlayerAnswer(int optionIndex) async {
    if (_hasAnswered || _isSubmittingAnswer) return;

    setState(() {
      _isSubmittingAnswer = true;
    });

    _questionTimer?.cancel();
    _timerAnimController.stop();
    _ensureBotAnswersThisTurn(); // antes: _botThinkingTimer?.cancel() (causa do bug)

    final currentQuestion = _gameData!.questions[_currentQuestionIndex];
    
    final rawId = currentQuestion['id'];
    int? parsedId;
    if (rawId is int) {
      parsedId = rawId;
    } else if (rawId != null) {
      parsedId = int.tryParse(rawId.toString());
    }

    int correctAnswerIndex = currentQuestion['correctAnswer'] ?? 0;
    if (currentQuestion['correctAnswer'] == null && parsedId != null) {
      try {
        final soloService = Provider.of<SoloService>(context, listen: false);
        final correctText = await soloService.getCorrectAnswerText(parsedId);
        final options = List<String>.from(currentQuestion['options'] ?? []);
        correctAnswerIndex = options.indexOf(correctText);
        if (correctAnswerIndex == -1) correctAnswerIndex = 0;
        currentQuestion['correctAnswer'] = correctAnswerIndex;
      } catch (e) {
        debugPrint('Error fetching correct answer: $e');
      }
    }
    
    if (!mounted) return;

    final bool isCorrect = (optionIndex == correctAnswerIndex);

    final isGoldenLast = (_currentQuestionIndex == _gameData!.questions.length - 1);
    final multiplier = isGoldenLast ? 2 : 1;
    final speedBonus = (_timeRemaining * 25) * multiplier;
    final basePoints = 100 * multiplier;
    final pointsEarned = isCorrect ? (basePoints + speedBonus) : 0;

    // Feedback háptico e áudio
    if (isCorrect) {
      if (_vibrationEnabled) HapticFeedback.vibrate();
      context.read<AppAudioService>().playSfxCorrect();
      _shakeController.forward(from: 0.0);
    } else {
      if (_vibrationEnabled) HapticFeedback.vibrate();
      context.read<AppAudioService>().playSfxWrong();
      if (_gameData?.isBossLevel == true) {
        _playerDamagedThisTurn = true;
        _shakeController.forward(from: 0.0);
      }
    }

    if (optionIndex < 0) {
      AccessibilityUtils.announce(context, 'Tempo esgotado.');
    } else {
      AccessibilityUtils.announce(
        context,
        isCorrect
            ? 'Resposta correta! Mais $pointsEarned pontos.'
            : 'Resposta incorreta.',
      );
    }

    setState(() {
      _hasAnswered = true;
      _isSubmittingAnswer = false;
      _selectedOptionIndex = optionIndex;
      if (isCorrect) {
        _playerScore += pointsEarned;
        _playerCorrectCount++;
      }
    });

    _answeredQuestions.add({
      'questionId': parsedId,
      'wasCorrect': isCorrect,
    });

    // Avançar para a próxima pergunta (2.5s; só 1.5s na última, antes do fim do jogo)
    final isLastQuestion = _currentQuestionIndex >= _gameData!.questions.length - 1;
    Future.delayed(Duration(milliseconds: isLastQuestion ? 1500 : 2500), () {
      if (!mounted) return;
      if (_currentQuestionIndex < _gameData!.questions.length - 1) {
        setState(() => _currentQuestionIndex++);
        _startQuestionTurn();
      } else {
        _finishGame();
      }
    });
  }

  Future<void> _finishGame() async {
    // Garantia final: se o bot ainda não resolveu a última rodada, resolve antes de enviar o placar
    if (!_botAnsweredThisTurn && _gameData != null) {
      _botThinkingTimer?.cancel();
      _resolveBotAnswer(_turnId, _botPlannedDelayMs);
    }

    setState(() => _isLoading = true);
    final soloProv = context.read<SoloProvider>();
    final response = await soloProv.finishLevel(
      levelNumber: _gameData!.levelNumber,
      playerScore: _playerScore,
      botScore: _botScore,
      correctCount: _playerCorrectCount,
      totalQuestions: _gameData!.questions.length,
      answeredQuestions: _answeredQuestions,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);
    if (response == null) {
      AppSnackBar.showError(context, 'Ocorreu um erro ao salvar o progresso. Tente novamente.');
      Navigator.of(context).pop();
      return;
    }

    // O anúncio é mostrado ao fechar o diálogo (botão "VOLTAR AO MAPA"),
    // para não atrasar a apresentação dos resultados.
    _showResultsDialog(response);
  }

  static const Map<String, String> _bossImages = {
    'ciencias': 'assets/images/solo/boss_ciencias_v2.png',
    'ciência': 'assets/images/solo/boss_ciencias_v2.png',
    'ciências': 'assets/images/solo/boss_ciencias_v2.png',
    'science': 'assets/images/solo/boss_ciencias_v2.png',
    'geografia': 'assets/images/solo/boss_geografia_v2.png',
    'geography': 'assets/images/solo/boss_geografia_v2.png',
    'historia': 'assets/images/solo/boss_historia_v2.png',
    'história': 'assets/images/solo/boss_historia_v2.png',
    'history': 'assets/images/solo/boss_historia_v2.png',
    'ingles': 'assets/images/solo/boss_ingles_v2.png',
    'inglês': 'assets/images/solo/boss_ingles_v2.png',
    'english': 'assets/images/solo/boss_ingles_v2.png',
    'matematica': 'assets/images/solo/boss_matematica_v2.png',
    'matemática': 'assets/images/solo/boss_matematica_v2.png',
    'math': 'assets/images/solo/boss_matematica_v2.png',
    'portugues': 'assets/images/solo/boss_portugues_v2.png',
    'português': 'assets/images/solo/boss_portugues_v2.png',
    'portuguese': 'assets/images/solo/boss_portugues_v2.png',
  };

  static String? _getBossImage(String categoryName) {
    final lower = categoryName.toLowerCase().trim();
    for (final entry in _bossImages.entries) {
      if (lower.contains(entry.key)) {
        return entry.value;
      }
    }
    return null;
  }

  void _showResultsDialog(SoloFinishLevelResponse res) {
    final isBoss = _gameData?.isBossLevel == true;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        final nb = ctx.nb;
        final statusColor = res.victory ? AppColors.accentMint : AppColors.accentCoral;
        return AlertDialog(
          backgroundColor: nb.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: isBoss ? statusColor : nb.border, width: 2.5),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              NeoIconTile(
                icon: res.victory
                    ? (isBoss ? Icons.military_tech_rounded : Icons.emoji_events_rounded)
                    : (isBoss ? Icons.dangerous_rounded : Icons.sentiment_very_dissatisfied_rounded),
                backgroundColor: res.victory ? AppColors.accentGold : AppColors.accentCoral,
                size: 64,
                iconSize: 34,
              ),
              const SizedBox(height: 14),
              Text(
                res.victory
                    ? (isBoss ? 'CHEFE DERROTADO!' : 'VITÓRIA!')
                    : (isBoss ? 'O CHEFE VENCEU!' : 'DERROTA!'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: res.victory ? AppColors.accentMint : AppColors.accentCoral,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                res.message,
                textAlign: TextAlign.center,
                style: TextStyle(color: nb.mutedInk, fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 16),
              NeoStatRow(
                backgroundColor: nb.background,
                items: [
                  NeoStatItem(
                    label: 'TU',
                    value: '$_playerScore pts',
                    icon: Icons.person_rounded,
                    accentColor: AppColors.accentMint,
                  ),
                  NeoStatItem(
                    label: _gameData?.botName ?? 'BOT',
                    value: '$_botScore pts',
                    icon: Icons.smart_toy_rounded,
                    accentColor: AppColors.accentCoral,
                  ),
                ],
              ),
              if (res.victory) ...[
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(3, (starIdx) {
                    return Icon(
                      Icons.star_rounded,
                      size: 32,
                      color: starIdx < res.starsEarned
                          ? AppColors.accentGold
                          : nb.divider,
                    );
                  }),
                ),
              ],
              const SizedBox(height: 20),
              NeoButton(
                label: 'VOLTAR AO MAPA',
                icon: Icons.map_rounded,
                fullWidth: true,
                onPressed: () async {
                  Navigator.pop(ctx);
                  final isVip = context.read<AuthProvider>().currentUser?.isVip ?? false;
                  await context.read<AdService>().showInterstitialAfterMatch(isVip: isVip);
                  if (!mounted) return;
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ExitConfirmScope(
      title: 'Sair do nível?',
      message: 'Se saíres agora, perdes o progresso deste nível.',
      child: _buildScreen(context),
    );
  }

  Widget _buildScreen(BuildContext context) {
    final nb = context.nb;
    if (_isLoading) {
      return const NeoScaffold(
        body: Center(child: LoadingLogo(size: 56)),
      );
    }

    if (_errorMessage != null || _gameData == null) {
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
                    size: 52,
                    iconSize: 28,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _errorMessage ?? 'Erro desconhecido',
                    style: TextStyle(color: nb.ink, fontWeight: FontWeight.w700),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  NeoButton(
                    label: 'Voltar ao Mapa',
                    icon: Icons.arrow_back_rounded,
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final currentQuestion = _gameData!.questions[_currentQuestionIndex];
    final List<dynamic> options = currentQuestion['options'] ?? [];
    final bool isGoldenLast = (_currentQuestionIndex == _gameData!.questions.length - 1);
    final timerColor = _timeRemaining <= 4
        ? AppColors.accentCoral
        : _gameData!.isBossLevel
            ? AppColors.accentGold
            : AppColors.accentMint;

    return NeoScaffold(
      appBar: NeoAppBar(
        title: 'Nível ${_gameData!.levelNumber} · Q${_currentQuestionIndex + 1}/${_gameData!.questions.length}',
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: NeoPill(
              label: '${_timeRemaining}s',
              semanticLabel: 'Tempo restante: $_timeRemaining segundos',
              icon: Icons.timer_rounded,
              backgroundColor: timerColor,
              textColor: AppColors.onBrightInk,
              iconColor: AppColors.onBrightInk,
              tabularNumbers: true,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: AnimatedBuilder(
          animation: _shakeAnim,
          builder: (context, child) {
            final offset = _shakeAnim.value > 0
                ? Offset(math.sin(_shakeAnim.value * math.pi) * 6, 0)
                : Offset.zero;
            return Transform.translate(offset: offset, child: child);
          },
          child: Stack(
            children: [
              Positioned.fill(
                child: Column(
                  children: [
                    _buildScoreBoard(context),
                    if (_gameData!.isBossLevel &&
                        (_gameData!.bossTaunt != null && _gameData!.bossTaunt!.isNotEmpty))
                      SlideTransition(
                        position: _tauntSlideAnim,
                        child: FadeTransition(
                          opacity: _tauntFadeAnim,
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color: AppColors.accentCoral,
                              border: Border(bottom: BorderSide(color: nb.border, width: 2)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.psychology_alt_rounded,
                                    color: AppColors.onBrightInk, size: 18),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    '${_gameData!.botName}: "${_gameData!.bossTaunt}"',
                                    style: const TextStyle(
                                      color: AppColors.onBrightInk,
                                      fontSize: 12,
                                      fontStyle: FontStyle.italic,
                                      fontWeight: FontWeight.w800,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    if (isGoldenLast)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
                        decoration: BoxDecoration(
                          color: AppColors.accentGold,
                          border: Border(bottom: BorderSide(color: nb.border, width: 2)),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.stars_rounded, color: AppColors.onBrightInk, size: 18),
                            SizedBox(width: 6),
                            Text(
                              'PERGUNTA DE OURO · VALOR DUPLO (2X)',
                              style: TextStyle(
                                color: AppColors.onBrightInk,
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    AnimatedBuilder(
                      animation: _timerAnimController,
                      builder: (context, child) {
                        final val = (1.0 - _timerAnimController.value).clamp(0.0, 1.0);
                        return Container(
                          height: 8,
                          color: nb.surfaceAlt,
                          child: FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: val,
                            child: Container(color: timerColor),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 14),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Column(
                          children: [
                            Semantics(
                              liveRegion: true,
                              header: true,
                              label:
                                  'Pergunta ${_currentQuestionIndex + 1} de ${_gameData!.questions.length}: ${currentQuestion['questionText'] ?? ''}',
                              child: ExcludeSemantics(
                                child: NeoCard(
                                  backgroundColor: nb.heroBg,
                                  borderColor: _gameData!.isBossLevel
                                      ? AppColors.accentCoral
                                      : (isGoldenLast
                                          ? AppColors.accentGold
                                          : nb.border),
                                  borderWidth:
                                      (isGoldenLast || _gameData!.isBossLevel)
                                          ? 2.5
                                          : 2,
                                  padding: const EdgeInsets.all(18),
                                  child: SizedBox(
                                    width: double.infinity,
                                    child: Text(
                                      currentQuestion['questionText'] ?? '',
                                      style: TextStyle(
                                        color: nb.ink,
                                        fontSize: 18,
                                        fontWeight: FontWeight.w800,
                                        height: 1.32,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Expanded(
                              child: ListView.builder(
                                padding: const EdgeInsets.only(bottom: 76),
                                itemCount: options.length,
                                itemBuilder: (ctx, idx) {
                                  return _buildOptionButton(
                                    idx,
                                    options[idx].toString(),
                                    currentQuestion['correctAnswer'],
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (_playerDamagedThisTurn)
                IgnorePointer(
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: AppColors.accentCoral.withValues(alpha: 0.75),
                        width: 4,
                      ),
                    ),
                  ),
                ),
              Positioned(
                bottom: 80,
                left: 16,
                right: 16,
                child: InGameChatOverlay(
                  latestMessage: _latestChatMessage,
                  onDismiss: () {
                    if (mounted) setState(() => _latestChatMessage = null);
                  },
                ),
              ),
              Positioned(
                bottom: 16,
                right: 16,
                child: InGameChatButton(
                  cooldownSecondsRemaining: _chatCooldownSeconds,
                  onTap: _openChatSheet,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildScoreBoard(BuildContext context) {
    final nb = context.nb;
    final auth = context.watch<AuthProvider>();
    final user = auth.currentUser;
    final isBoss = _gameData?.isBossLevel == true;
    final bossImg = isBoss ? _getBossImage(_gameData?.categoryName ?? '') : null;
    final displayUserName = FormatUtils.formatPublicUsername(user?.username ?? 'Jogador');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: nb.surface,
        border: Border(
          bottom: BorderSide(
            color: isBoss ? AppColors.accentCoral : nb.border,
            width: 2,
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                CosmeticAvatar(
                  radius: 18,
                  avatarUrl: user?.avatar,
                  username: displayUserName,
                  activeAvatarId: user?.activeAvatarId,
                  activeFrameId: user?.activeFrameId,
                  isVip: user?.isVip ?? false,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      VipUsernameText(
                        username: displayUserName,
                        isVip: user?.isVip ?? false,
                        style: TextStyle(color: nb.ink, fontWeight: FontWeight.w800, fontSize: 13),
                      ),
                      Text(
                        '$_playerScore pts',
                        style: const TextStyle(
                          color: AppColors.accentMint,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          NeoPill(
            label: isBoss ? 'CHEFE' : 'VS',
            backgroundColor: isBoss ? AppColors.accentCoral : AppColors.accentGold,
            textColor: AppColors.onBrightInk,
            fontSize: 11,
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
          ),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (isBoss)
                            const Icon(
                              Icons.local_fire_department_rounded,
                              color: AppColors.accentCoral,
                              size: 14,
                            ),
                          Flexible(
                            child: Text(
                              _gameData?.botName ?? 'BOT',
                              style: TextStyle(
                                color: isBoss ? AppColors.accentCoral : nb.ink,
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            '$_botScore pts',
                            style: const TextStyle(
                              color: AppColors.accentCoral,
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          if (_botAnsweredThisTurn) ...[
                            const SizedBox(width: 4),
                            Icon(
                              _botWasCorrectThisTurn == true
                                  ? Icons.check_circle_rounded
                                  : Icons.cancel_rounded,
                              color: _botWasCorrectThisTurn == true
                                  ? AppColors.accentMint
                                  : AppColors.accentCoral,
                              size: 14,
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (isBoss)
                  AnimatedBuilder(
                    animation: _bossAuraAnim,
                    builder: (context, child) {
                      return Transform.scale(
                        scale: _bossAuraAnim.value,
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.accentCoral,
                            border: Border.all(color: nb.border, width: 2),
                            image: bossImg != null
                                ? DecorationImage(image: AssetImage(bossImg), fit: BoxFit.cover)
                                : null,
                          ),
                          alignment: Alignment.center,
                          child: bossImg == null
                              ? Text(
                                  (_gameData?.botName ?? 'B')[0],
                                  style: const TextStyle(
                                    color: AppColors.onBrightInk,
                                    fontWeight: FontWeight.w800,
                                  ),
                                )
                              : null,
                        ),
                      );
                    },
                  )
                else
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppColors.accentCoral,
                      shape: BoxShape.circle,
                      border: Border.all(color: nb.border, width: 2),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      (_gameData?.botName ?? 'B')[0],
                      style: const TextStyle(
                        color: AppColors.onBrightInk,
                        fontWeight: FontWeight.w800,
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

  Widget _buildOptionButton(int index, String optionText, int? correctAnswerIndex) {
    final isCorrect = index == correctAnswerIndex;
    final isSelected = index == _selectedOptionIndex;

    NeoAnswerState answerState;
    if (_hasAnswered) {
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

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: NeoAnswerOption(
        letter: String.fromCharCode(65 + index),
        text: optionText,
        state: answerState,
        onTap: _hasAnswered ? () {} : () => _submitPlayerAnswer(index),
      ),
    );
  }
}