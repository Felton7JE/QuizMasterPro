import 'package:quizmaster_pro/widgets/core/loading_logo.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import '../../widgets/core/exit_confirm_scope.dart';
import 'package:provider/provider.dart';
import '../../providers/solo/free_mode_provider.dart';
import '../../providers/core/auth_provider.dart';
import '../../services/solo_service.dart';
import '../../services/app_audio_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../../utils/accessibility_utils.dart';
import '../../utils/format_utils.dart';
import '../../widgets/neo/neo_widgets.dart';

class TimeAttackGameScreen extends StatefulWidget {
  const TimeAttackGameScreen({super.key});

  @override
  State<TimeAttackGameScreen> createState() => _TimeAttackGameScreenState();
}

class _TimeAttackGameScreenState extends State<TimeAttackGameScreen> with SingleTickerProviderStateMixin {
  Timer? _timer;
  int _timeLeft = 45;
  int _score = 0;
  int _correctAnswers = 0;
  int _totalAnswers = 0;
  bool _isAnswered = false;
  String? _selectedOption;
  bool _gameOver = false;
  
  // Feedback visual para tempo
  String _timeFeedbackText = '';
  Color _timeFeedbackColor = Colors.transparent;
  Timer? _feedbackTimer;

  late AnimationController _slideController;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0.0, 1.0),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeOutBack,
    ));

    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<AppAudioService>(context, listen: false).playGameMusic();
      Provider.of<FreeModeProvider>(context, listen: false).fetchMoreQuestions(limit: 10).then((_) {
        _slideController.forward();
      });
      _startMainTimer();
    });
  }

  void _startMainTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_gameOver) {
        timer.cancel();
        return;
      }
      setState(() {
        if (_timeLeft > 0) {
          _timeLeft--;
          if (_timeLeft <= 5 && _timeLeft > 0) {
            context.read<AppAudioService>().playSfxTimer();
          }
        } else {
          timer.cancel();
          _showGameOver();
        }
      });
    });
  }

  void _showTimeFeedback(String text, Color color) {
    setState(() {
      _timeFeedbackText = text;
      _timeFeedbackColor = color;
    });
    _feedbackTimer?.cancel();
    _feedbackTimer = Timer(const Duration(milliseconds: 800), () {
      if (mounted) {
        setState(() {
          _timeFeedbackColor = Colors.transparent;
        });
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _feedbackTimer?.cancel();
    _slideController.dispose();
    try {
      Provider.of<AppAudioService>(context, listen: false).playMenuMusic();
    } catch (_) {}
    super.dispose();
  }

  Future<void> _answerQuestion(String option, Map<String, dynamic> question) async {
    if (_selectedOption != null || _gameOver) return;
    
    setState(() {
      _selectedOption = option;
    });

    String correctText = "";
    final List<dynamic> options = question['options'] ?? [];
    final dynamic rawCorrect = question['correctAnswer'];

    if (rawCorrect is int && rawCorrect >= 0 && rawCorrect < options.length) {
      correctText = options[rawCorrect].toString();
    } else if (rawCorrect is String && rawCorrect.isNotEmpty) {
      correctText = rawCorrect;
    } else {
      final rawId = question['id'];
      int? parsedId;
      if (rawId is int) {
        parsedId = rawId;
      } else if (rawId != null) {
        parsedId = int.tryParse(rawId.toString());
      }

      if (parsedId != null) {
        try {
          final soloService = Provider.of<SoloService>(context, listen: false);
          correctText = await soloService.getCorrectAnswerText(parsedId);
          question['correctAnswer'] = correctText;
        } catch (e) {
          // handle error
        }
      }
    }

    if (!mounted) return;

    setState(() {
      _isAnswered = true;
      _totalAnswers++;
    });

    bool isCorrect = (option == correctText);
    if (isCorrect) {
      _correctAnswers++;
      _score += 150; // Mais pontos para modo mais difícil
      _timeLeft += 3; // Bónus
      _showTimeFeedback('+3s', Colors.greenAccent);
      context.read<AppAudioService>().playSfxCorrect();
      context.read<AppAudioService>().triggerVibration();
      AccessibilityUtils.announce(
          context, 'Resposta correta! Mais 3 segundos.');
    } else {
      _timeLeft -= 5; // Punição rigorosa
      if (_timeLeft < 0) _timeLeft = 0;
      _showTimeFeedback('-5s', Colors.redAccent);
      context.read<AppAudioService>().playSfxWrong();
      context.read<AppAudioService>().triggerVibration(heavy: true);
      AccessibilityUtils.announce(
          context, 'Resposta incorreta. Menos 5 segundos.');
    }

    Future.delayed(const Duration(seconds: 1), () {
      if (!mounted) return;
      if (_timeLeft <= 0) {
        _showGameOver();
      } else {
        setState(() {
          _isAnswered = false;
          _selectedOption = null;
          _slideController.reset();
        });
        Provider.of<FreeModeProvider>(context, listen: false).popQuestion();
        _slideController.forward();
      }
    });
  }

  Future<void> _showGameOver() async {
    setState(() => _gameOver = true);
    _timer?.cancel();
    
    String? nextPlayerName;
    int? nextPlayerScore;
    int coinsEarned = 0;
    int xpGained = 0;

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userIdStr = authProvider.currentUser?.id;
      if (userIdStr != null) {
        final userId = int.tryParse(userIdStr);
        if (userId != null) {
          final soloService = Provider.of<SoloService>(context, listen: false);
          // Time attack doesn't really have streak the same way, we can pass 0 or track it if needed. Let's pass 0.
          final response = await soloService.submitFreeModeScore(userId, 'TIME_ATTACK', _score, 0);
          if (response['nextPlayerName'] != null) {
            nextPlayerName = response['nextPlayerName'];
            nextPlayerScore = response['nextPlayerScore'];
          }
          if (response['coinsEarned'] != null) {
            coinsEarned = response['coinsEarned'] as int;
          }
          if (response['xpGained'] != null) {
            xpGained = response['xpGained'] as int;
          }
          // Atualiza os dados do usuário
          authProvider.refreshUser();
        }
      }
    } catch (e) {
      debugPrint('Erro ao submeter score: $e');
    }

    if (!mounted) return;
    
    Navigator.pushReplacementNamed(context, '/free-mode-results', arguments: {
      'gameMode': 'TIME_ATTACK',
      'score': _score,
      'streak': 0, // Not applicable for Time Attack in the same way
      'correctAnswers': _correctAnswers,
      'totalAnswers': _totalAnswers,
      'reason': 'O tempo acabou!',
      'nextPlayerName': nextPlayerName,
      'nextPlayerScore': nextPlayerScore,
      'coinsEarned': coinsEarned,
      'xpGained': xpGained,
    });
  }

  Widget _buildHeader(bool isSmallScreen, String category) {
    final nb = context.nb;
    final timerColor = _timeLeft <= 10
        ? AppColors.accentCoral
        : AppColors.accentGold;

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
              const NeoPill(
                label: 'CONTRA O TEMPO',
                icon: Icons.bolt_rounded,
                backgroundColor: AppColors.accentGold,
                textColor: AppColors.onBrightInk,
                iconColor: AppColors.onBrightInk,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: NeoPill(
                  label: FormatUtils.formatCategory(category),
                  backgroundColor: nb.background,
                  textColor: nb.ink,
                ),
              ),
            ],
          ),
          SizedBox(height: isSmallScreen ? 10 : 12),
          Row(
            children: [
              NeoPill(
                label: '${_timeLeft}s',
                semanticLabel: 'Tempo restante: $_timeLeft segundos',
                icon: Icons.timer_rounded,
                backgroundColor: timerColor,
                textColor: AppColors.onBrightInk,
                iconColor: AppColors.onBrightInk,
                tabularNumbers: true,
              ),
              const SizedBox(width: 8),
              AnimatedOpacity(
                opacity: _timeFeedbackColor == Colors.transparent ? 0.0 : 1.0,
                duration: const Duration(milliseconds: 200),
                child: NeoPill(
                  label: _timeFeedbackText,
                  backgroundColor: _timeFeedbackColor == Colors.transparent
                      ? nb.surface
                      : _timeFeedbackColor,
                  textColor: AppColors.onBrightInk,
                  tabularNumbers: true,
                ),
              ),
              const Spacer(),
              NeoPill(
                label: '$_correctAnswers acertos',
                icon: Icons.check_circle_rounded,
                backgroundColor: AppColors.accentMint,
                textColor: AppColors.onBrightInk,
                iconColor: AppColors.onBrightInk,
                tabularNumbers: true,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionCard(String questionText, bool isSmallScreen) {
    final nb = context.nb;
    return Semantics(
      liveRegion: true,
      header: true,
      label: 'Pergunta: $questionText',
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

  Widget _buildAnswerOption(
    String option,
    String letter,
    Map<String, dynamic> question,
    String resolvedCorrect,
    bool isSmallScreen,
  ) {
    final isSelected = _selectedOption == option;
    final isCorrect = option == resolvedCorrect;
    final showResult = _isAnswered;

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
      onTap: () {
        if (!_isAnswered) _answerQuestion(option, question);
      },
    );
  }

  Widget _buildFooter(bool isSmallScreen) {
    final nb = context.nb;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isSmallScreen ? 16 : 24,
        vertical: isSmallScreen ? 10 : 12,
      ),
      decoration: BoxDecoration(
        color: nb.surface,
        border: Border(top: BorderSide(color: nb.border, width: 2)),
      ),
      child: NeoStatRow(
        backgroundColor: nb.background,
        items: [
          NeoStatItem(
            label: 'PONTOS',
            value: '$_score Pts',
            icon: Icons.stars_rounded,
            accentColor: AppColors.accentGold,
          ),
          NeoStatItem(
            label: 'ACERTOS',
            value: '$_correctAnswers/$_totalAnswers',
            icon: Icons.check_circle_rounded,
            accentColor: AppColors.accentMint,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ExitConfirmScope(
      title: 'Terminar o jogo?',
      message: 'Se saíres agora, a tua pontuação desta ronda não será guardada.',
      child: _buildScreen(context),
    );
  }

  Widget _buildScreen(BuildContext context) {
    final nb = context.nb;
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 600;

    return NeoScaffold(
      body: Consumer<FreeModeProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading && provider.currentQuestions.isEmpty) {
            return const Center(child: LoadingLogo(size: 56));
          }
          if (provider.error != null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: NeoCard(
                  backgroundColor: nb.surface,
                  borderColor: AppColors.accentCoral,
                  child: Text(
                    'Erro: ${provider.error}',
                    style: TextStyle(color: nb.ink, fontWeight: FontWeight.w700),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            );
          }
          if (provider.currentQuestions.isEmpty) {
            return Center(
              child: NeoCard(
                backgroundColor: nb.surface,
                child: Text(
                  'Sem perguntas disponíveis.',
                  style: TextStyle(color: nb.ink, fontWeight: FontWeight.w700),
                ),
              ),
            );
          }

          final question = provider.currentQuestions.first;
          final String questionText = question['questionText'] ?? '';
          final List<dynamic> options = question['options'] ?? [];
          final dynamic correctVal = question['correctAnswer'];
          final dynamic categoryObj = question['category'];
          final String category = categoryObj is Map
              ? (categoryObj['displayName'] ?? categoryObj['name'] ?? 'Geral')
              : (categoryObj?.toString() ?? 'Geral');

          final String resolvedCorrect;
          if (correctVal is int && correctVal >= 0 && correctVal < options.length) {
            resolvedCorrect = options[correctVal].toString();
          } else {
            resolvedCorrect = correctVal?.toString() ?? '';
          }

          return SafeArea(
            child: Column(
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
                          final optionText = entry.value.toString();
                          return Padding(
                            padding: EdgeInsets.only(bottom: isSmallScreen ? 12 : 14),
                            child: _buildAnswerOption(
                              optionText,
                              String.fromCharCode(65 + index),
                              question,
                              resolvedCorrect,
                              isSmallScreen,
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ),
                _buildFooter(isSmallScreen),
              ],
            ),
          );
        },
      ),
    );
  }
}
