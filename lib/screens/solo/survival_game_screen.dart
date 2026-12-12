import 'dart:async';
import 'package:flutter/material.dart';
import '../../widgets/core/exit_confirm_scope.dart';
import 'package:provider/provider.dart';
import '../../providers/solo/free_mode_provider.dart';
import '../../providers/core/auth_provider.dart';
import '../../services/solo_service.dart';
import 'package:quizmaster_pro/widgets/core/loading_logo.dart';
import '../../services/app_audio_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../../utils/accessibility_utils.dart';
import '../../utils/format_utils.dart';
import '../../widgets/neo/neo_widgets.dart';

class SurvivalGameScreen extends StatefulWidget {
  const SurvivalGameScreen({super.key});

  @override
  State<SurvivalGameScreen> createState() => _SurvivalGameScreenState();
}

class _SurvivalGameScreenState extends State<SurvivalGameScreen> with SingleTickerProviderStateMixin {
  int _lives = 3;
  int _score = 0;
  int _streak = 0;
  int _correctAnswers = 0;
  int _totalAnswers = 0;
  bool _isAnswered = false;
  String? _selectedOption;
  bool _gameOver = false;
  
  Timer? _questionTimer;
  Timer? _livesFeedbackTimer;
  String _livesFeedbackText = '';
  Color _livesFeedbackColor = Colors.transparent;
  int _questionTimeLeft = 15;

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
      _startQuestionTimer();
    });
  }

  void _startQuestionTimer() {
    _questionTimer?.cancel();
    setState(() {
      _questionTimeLeft = 15;
    });
    
    _questionTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_gameOver) {
        timer.cancel();
        return;
      }
      setState(() {
        if (_questionTimeLeft > 0) {
          _questionTimeLeft--;
          if (_questionTimeLeft <= 5 && _questionTimeLeft > 0) {
            context.read<AppAudioService>().playSfxTimer();
          }
        } else {
          timer.cancel();
          _showGameOver(reason: 'Tempo Esgotado!');
        }
      });
    });
  }
  void _showLivesFeedback(String text, Color color) {
    setState(() {
      _livesFeedbackText = text;
      _livesFeedbackColor = color;
    });
    _livesFeedbackTimer?.cancel();
    _livesFeedbackTimer = Timer(const Duration(milliseconds: 800), () {
      if (mounted) {
        setState(() {
          _livesFeedbackColor = Colors.transparent;
        });
      }
    });
  }

  @override
  void dispose() {
    _questionTimer?.cancel();
    _livesFeedbackTimer?.cancel();
    _slideController.dispose();
    try {
      Provider.of<AppAudioService>(context, listen: false).playMenuMusic();
    } catch (_) {}
    super.dispose();
  }

  Future<void> _answerQuestion(String option, Map<String, dynamic> question) async {
    if (_selectedOption != null || _gameOver) return;
    
    _questionTimer?.cancel();
    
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
      _score += 100 + (_streak * 10);
      _streak++;
      context.read<AppAudioService>().playSfxCorrect();
      context.read<AppAudioService>().triggerVibration();
      AccessibilityUtils.announce(context, 'Resposta correta!');
    } else {
      _streak = 0;
      _lives--;
      _showLivesFeedback('-1', Colors.redAccent);
      context.read<AppAudioService>().playSfxWrong();
      context.read<AppAudioService>().triggerVibration(heavy: true);
      AccessibilityUtils.announce(
        context,
        'Resposta incorreta. Restam $_lives vidas.',
      );
    }

    Future.delayed(const Duration(seconds: 2), () {
      if (!mounted) return;
      if (_lives <= 0) {
        _showGameOver(reason: 'Ficaste sem vidas!');
      } else {
        setState(() {
          _isAnswered = false;
          _selectedOption = null;
          _slideController.reset();
        });
        Provider.of<FreeModeProvider>(context, listen: false).popQuestion();
        _slideController.forward();
        _startQuestionTimer();
      }
    });
  }

  Future<void> _showGameOver({String reason = 'Ficaste sem vidas!'}) async {
    setState(() => _gameOver = true);
    _questionTimer?.cancel();
    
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
          final response = await soloService.submitFreeModeScore(userId, 'SURVIVAL', _score, _streak);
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
          // Atualiza os dados do usuário para refletir as novas moedas/xp
          authProvider.refreshUser();
        }
      }
    } catch (e) {
      debugPrint('Erro ao submeter score: $e');
    }

    if (!mounted) return;
    
    Navigator.pushReplacementNamed(context, '/free-mode-results', arguments: {
      'gameMode': 'SURVIVAL',
      'score': _score,
      'streak': _streak,
      'correctAnswers': _correctAnswers,
      'totalAnswers': _totalAnswers,
      'reason': reason,
      'nextPlayerName': nextPlayerName,
      'nextPlayerScore': nextPlayerScore,
      'coinsEarned': coinsEarned,
      'xpGained': xpGained,
    });
  }

  Widget _buildHeader(bool isSmallScreen, String category) {
    final nb = context.nb;
    final timerColor = _questionTimeLeft <= 5
        ? AppColors.accentCoral
        : _questionTimeLeft <= 8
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
              const NeoPill(
                label: 'SOBREVIVÊNCIA',
                icon: Icons.favorite_rounded,
                backgroundColor: AppColors.accentCoral,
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
              const Spacer(),
              NeoPill(
                label: '${_questionTimeLeft}s',
                semanticLabel: 'Tempo restante: $_questionTimeLeft segundos',
                icon: Icons.timer_rounded,
                backgroundColor: timerColor,
                textColor: AppColors.onBrightInk,
                iconColor: AppColors.onBrightInk,
                tabularNumbers: true,
              ),
            ],
          ),
          SizedBox(height: isSmallScreen ? 10 : 12),
          Container(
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
                widthFactor: (_questionTimeLeft / 15).clamp(0.0, 1.0),
                child: Container(color: timerColor),
              ),
            ),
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
        vertical: isSmallScreen ? 12 : 14,
      ),
      decoration: BoxDecoration(
        color: nb.surface,
        border: Border(top: BorderSide(color: nb.border, width: 2)),
      ),
      child: Row(
        children: [
          NeoPill(
            label: '$_score pts',
            icon: Icons.stars_rounded,
            backgroundColor: AppColors.accentGold,
            textColor: AppColors.onBrightInk,
            iconColor: AppColors.onBrightInk,
            tabularNumbers: true,
          ),
          const SizedBox(width: 8),
          NeoPill(
            label: '$_streak',
            icon: Icons.local_fire_department_rounded,
            backgroundColor: AppColors.accentSky,
            textColor: AppColors.onBrightInk,
            iconColor: AppColors.onBrightInk,
            tabularNumbers: true,
          ),
          const Spacer(),
          Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Row(
                children: List.generate(3, (index) {
                  return Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: Icon(
                      index < _lives ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                      color: index < _lives ? AppColors.accentCoral : nb.mutedInk,
                      size: 24,
                    ),
                  );
                }),
              ),
              Positioned(
                top: -28,
                child: AnimatedOpacity(
                  opacity: _livesFeedbackColor == Colors.transparent ? 0.0 : 1.0,
                  duration: const Duration(milliseconds: 200),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: nb.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: nb.border, width: 1.5),
                    ),
                    child: Text(
                      _livesFeedbackText,
                      style: TextStyle(
                        color: _livesFeedbackColor,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ),
            ],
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
