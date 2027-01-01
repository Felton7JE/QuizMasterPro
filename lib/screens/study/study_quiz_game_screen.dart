import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/study_quiz_model.dart';
import '../../providers/core/auth_provider.dart';
import '../../providers/study/study_quiz_provider.dart';
import '../../services/ad_service.dart';
import '../../services/study_quiz_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../../utils/accessibility_utils.dart';
import '../../utils/snackbar_utils.dart';
import '../../widgets/core/exit_confirm_scope.dart';
import '../../widgets/neo/neo_widgets.dart';
import './study_flashcards_screen.dart';
import './study_tutor_sheet.dart';

class StudyQuizGameScreen extends StatefulWidget {
  final CustomStudyQuiz quiz;

  const StudyQuizGameScreen({super.key, required this.quiz});

  @override
  State<StudyQuizGameScreen> createState() => _StudyQuizGameScreenState();
}

class _StudyQuizGameScreenState extends State<StudyQuizGameScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _progressAnimController;

  int _currentIndex = 0;
  int? _selectedOption;
  bool _isAnswered = false;
  bool _showHint = false;
  bool _isUntimedMode = false;
  int _score = 0;
  int _correctCount = 0;
  int _timeLeft = 20;
  Timer? _timer;
  bool _isCompleted = false;

  final List<Map<String, dynamic>> _userReviewList = [];
  final Set<int> _savedDoubts = {};

  @override
  void initState() {
    super.initState();
    _progressAnimController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    );
    _startQuestionTurn();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _progressAnimController.dispose();
    super.dispose();
  }

  void _startQuestionTurn() {
    _timer?.cancel();
    _progressAnimController.reset();

    setState(() {
      _selectedOption = null;
      _isAnswered = false;
      _showHint = false;
      _timeLeft = 20;
    });

    if (!_isUntimedMode) {
      _progressAnimController.forward();
      _timer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted) {
          t.cancel();
          return;
        }
        if (_timeLeft <= 1) {
          t.cancel();
          _handleTimeOut();
        } else {
          setState(() => _timeLeft--);
        }
      });
    }
  }

  void _handleTimeOut() {
    if (_isAnswered) return;
    final currentQ = widget.quiz.questions[_currentIndex];
    setState(() {
      _isAnswered = true;
      _selectedOption = -1;
    });
    AccessibilityUtils.announce(context, 'Tempo esgotado.');

    _userReviewList.add({
      'question': currentQ.questionText,
      'selected': 'Tempo Esgotado',
      'correct': currentQ.options[currentQ.correctAnswer],
      'isCorrect': false,
      'explanation': currentQ.explanation,
    });
  }

  void _handleAnswer(int optionIndex) {
    if (_isAnswered) return;
    _timer?.cancel();
    _progressAnimController.stop();

    final currentQ = widget.quiz.questions[_currentIndex];
    final isCorrect = optionIndex == currentQ.correctAnswer;

    setState(() {
      _selectedOption = optionIndex;
      _isAnswered = true;
      if (isCorrect) {
        _correctCount++;
        _score += 100 + (_isUntimedMode ? 0 : _timeLeft * 5);
      }
    });
    AccessibilityUtils.announce(
      context,
      isCorrect ? 'Resposta correta!' : 'Resposta incorreta.',
    );

    _userReviewList.add({
      'question': currentQ.questionText,
      'selected': currentQ.options[optionIndex],
      'correct': currentQ.options[currentQ.correctAnswer],
      'isCorrect': isCorrect,
      'explanation': currentQ.explanation,
    });
  }

  void _nextQuestion() {
    if (_currentIndex + 1 < widget.quiz.questions.length) {
      setState(() => _currentIndex++);
      _startQuestionTurn();
    } else {
      _finishQuiz();
    }
  }

  void _finishQuiz() {
    _timer?.cancel();
    setState(() => _isCompleted = true);

    final study = context.read<StudyQuizProvider>();
    final auth = context.read<AuthProvider>();

    study.recordScore(
      quizId: widget.quiz.id,
      score: _score,
      correctCount: _correctCount,
      totalQuestions: widget.quiz.questions.length,
      shareCode: widget.quiz.shareCode,
      userId: auth.currentUser?.id,
      authProvider: auth,
    );

    final isVip = auth.currentUser?.isVip ?? false;
    context.read<AdService>().showInterstitialAfterMatch(isVip: isVip);
  }

  @override
  Widget build(BuildContext context) {
    return ExitConfirmScope(
      title: 'Sair do quiz?',
      message: 'Se saíres agora, perdes o progresso deste quiz de estudo.',
      child: _buildScreen(context),
    );
  }

  Widget _buildScreen(BuildContext context) {
    if (_isCompleted) {
      return _buildResultsView(context);
    }

    final nb = context.nb;
    final currentQ = widget.quiz.questions[_currentIndex];
    final totalQ = widget.quiz.questions.length;

    return NeoScaffold(
      appBar: NeoAppBar(
        title: widget.quiz.title,
        onBack: () => Navigator.of(context).maybePop(),
        actions: [
          NeoIconTile(
            icon: _isUntimedMode
                ? Icons.hourglass_disabled_rounded
                : Icons.timer_rounded,
            semanticLabel: _isUntimedMode
                ? 'Ativar cronômetro'
                : 'Ativar modo sem tempo',
            backgroundColor:
                _isUntimedMode ? AppColors.accentMint : nb.surface,
            iconColor: _isUntimedMode ? AppColors.onBrightInk : nb.ink,
            size: 36,
            iconSize: 18,
            onTap: () {
              setState(() {
                _isUntimedMode = !_isUntimedMode;
                _startQuestionTurn();
              });
            },
          ),
          const SizedBox(width: 8),
          NeoPill(
            label: '$_score pts',
            backgroundColor: AppColors.accentGold,
            textColor: AppColors.onBrightInk,
            tabularNumbers: true,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Header com progresso e timer
            Container(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
              decoration: BoxDecoration(
                color: nb.surface,
                border: Border(
                  bottom: BorderSide(color: nb.border, width: 2),
                ),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Pergunta ${_currentIndex + 1} de $totalQ',
                        style: TextStyle(
                          color: nb.ink,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      if (!_isUntimedMode)
                        NeoPill(
                          label: '${_timeLeft}s',
                          semanticLabel: 'Tempo restante: $_timeLeft segundos',
                          icon: Icons.timer_outlined,
                          backgroundColor: _timeLeft <= 5
                              ? AppColors.error
                              : nb.surfaceAlt,
                          textColor: _timeLeft <= 5 ? Colors.white : nb.ink,
                          iconColor: _timeLeft <= 5
                              ? Colors.white
                              : AppColors.accentPink,
                          tabularNumbers: true,
                        )
                      else
                        const NeoPill(
                          label: 'Modo Focado',
                          icon: Icons.self_improvement_rounded,
                          backgroundColor: AppColors.accentMint,
                          textColor: AppColors.onBrightInk,
                          iconColor: AppColors.onBrightInk,
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    height: 10,
                    decoration: BoxDecoration(
                      color: nb.surfaceAlt,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: nb.border, width: 1.4),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: (_currentIndex + 1) / totalQ,
                        backgroundColor: Colors.transparent,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          AppColors.accentPink,
                        ),
                        minHeight: 10,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Área de Conteúdo da Questão
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          NeoPill(
                            label: currentQ.topic.toUpperCase(),
                            backgroundColor: nb.pillBlue,
                            textColor: nb.ink,
                          ),
                          if (!_isAnswered)
                            NeoPill(
                              label:
                                  _showHint ? 'Ocultar Dica' : 'Dica do Tutor',
                              icon: Icons.lightbulb_outline_rounded,
                              backgroundColor: nb.pillGold,
                              textColor: nb.ink,
                              iconColor: AppColors.accentGold,
                              onTap: () =>
                                  setState(() => _showHint = !_showHint),
                            ),
                        ],
                      ),
                    ),
                    if (_showHint && !_isAnswered) ...[
                      const SizedBox(height: 12),
                      NeoCard(
                        padding: const EdgeInsets.all(12),
                        backgroundColor: nb.pillGold,
                        child: Row(
                          children: [
                            const Icon(
                              Icons.lightbulb_rounded,
                              color: AppColors.accentGold,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                currentQ.hint,
                                style: TextStyle(
                                  color: nb.ink,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Semantics(
                      liveRegion: true,
                      header: true,
                      label:
                          'Pergunta ${_currentIndex + 1} de $totalQ: ${currentQ.questionText}',
                      child: ExcludeSemantics(
                        child: NeoCard(
                          padding: const EdgeInsets.all(20),
                          backgroundColor: nb.surface,
                          child: Text(
                            currentQ.questionText,
                            style: TextStyle(
                              color: nb.ink,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              height: 1.45,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    ...List.generate(currentQ.options.length, (index) {
                      return _buildOptionButton(index, currentQ);
                    }),
                    if (_isAnswered) ...[
                      const SizedBox(height: 16),
                      _buildTutorExplanationCard(context, currentQ),
                    ],
                  ],
                ),
              ),
            ),

            if (_isAnswered)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: nb.surface,
                  border: Border(
                    top: BorderSide(color: nb.border, width: 2),
                  ),
                ),
                child: NeoButton(
                  label: _currentIndex + 1 < totalQ
                      ? 'Próxima Questão'
                      : 'Ver Resultado Final',
                  variant: NeoButtonVariant.primary,
                  fullWidth: true,
                  height: 52,
                  onPressed: _nextQuestion,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildOptionButton(int index, CustomStudyQuestion question) {
    final optionText = question.options[index];
    final isCorrect = index == question.correctAnswer;
    final isSelected = _selectedOption == index;

    NeoAnswerState state = NeoAnswerState.idle;
    if (_isAnswered) {
      if (isCorrect) {
        state = NeoAnswerState.correct;
      } else if (isSelected) {
        state = NeoAnswerState.wrong;
      } else {
        state = NeoAnswerState.dimmed;
      }
    }

    const optionLabels = ['A', 'B', 'C', 'D'];
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: NeoAnswerOption(
        letter: optionLabels[index % 4],
        text: optionText,
        state: state,
        onTap: _isAnswered ? null : () => _handleAnswer(index),
      ),
    );
  }

  Widget _buildTutorExplanationCard(
    BuildContext context,
    CustomStudyQuestion question,
  ) {
    final nb = context.nb;
    final isCorrect = _selectedOption == question.correctAnswer;
    final isSaved = _savedDoubts.contains(_currentIndex);

    return Semantics(
      liveRegion: true,
      container: true,
      child: NeoCard(
        padding: const EdgeInsets.all(16),
        backgroundColor: isCorrect ? nb.pillGreen : nb.pillBlue,
        borderColor: isCorrect ? AppColors.accentMint : AppColors.accentSky,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                NeoIconTile(
                  icon: Icons.psychology_rounded,
                  backgroundColor:
                      isCorrect ? AppColors.accentMint : AppColors.accentSky,
                  iconColor: AppColors.onBrightInk,
                  size: 36,
                  iconSize: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Explicação do Tutor IA',
                    style: TextStyle(
                      color: nb.ink,
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                    ),
                  ),
                ),
                NeoIconTile(
                  icon: isSaved
                      ? Icons.bookmark_added_rounded
                      : Icons.bookmark_add_outlined,
                  semanticLabel:
                      isSaved ? 'Dúvida guardada' : 'Guardar dúvida',
                  backgroundColor:
                      isSaved ? AppColors.accentGold : nb.surface,
                  iconColor:
                      isSaved ? AppColors.onBrightInk : AppColors.accentCoral,
                  size: 36,
                  iconSize: 18,
                  onTap: isSaved
                      ? null
                      : () => _saveToDoubts(question, _currentIndex),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              question.explanation,
              style: TextStyle(
                color: nb.ink,
                fontSize: 14,
                fontWeight: FontWeight.w600,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: NeoPill(
                label: 'Explicar melhor com Tutor IA',
                icon: Icons.chat_bubble_outline_rounded,
                backgroundColor: nb.surface,
                textColor: nb.ink,
                iconColor: AppColors.accentPink,
                onTap: () {
                  final selectedText = (_selectedOption != null &&
                          _selectedOption! >= 0 &&
                          _selectedOption! < question.options.length)
                      ? question.options[_selectedOption!]
                      : 'Sem resposta';
                  final correctText = (question.correctAnswer >= 0 &&
                          question.correctAnswer < question.options.length)
                      ? question.options[question.correctAnswer]
                      : '';
                  final ctx = 'Questão: ${question.questionText}\n'
                      'Resposta do aluno: $selectedText\n'
                      'Resposta correta: $correctText\n'
                      'Explicação base: ${question.explanation}';
                  StudyTutorSheet.show(
                    context,
                    topic: question.topic,
                    contextText: ctx,
                    initialPrompt: isCorrect
                        ? 'Ajuda-me a aprofundar este conceito e testa o meu raciocínio.'
                        : 'Errei esta questão. Explica-me de forma simples por que "$correctText" é a correta.',
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultsView(BuildContext context) {
    final nb = context.nb;
    final total = widget.quiz.questions.length;
    final percentage = total > 0 ? ((_correctCount / total) * 100).round() : 0;
    final isGood = percentage >= 70;

    return NeoScaffold(
      appBar: const NeoAppBar(title: 'Resultado do Estudo'),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                children: [
                  NeoCard(
                    padding: const EdgeInsets.all(22),
                    backgroundColor: nb.surface,
                    borderColor:
                        isGood ? AppColors.accentMint : AppColors.accentGold,
                    borderWidth: 2.5,
                    shadowColor:
                        isGood ? AppColors.accentMint : AppColors.accentGold,
                    child: Column(
                      children: [
                        NeoPill(
                          label: isGood
                              ? 'Excelente Desempenho!'
                              : 'Bom Treino de Estudo!',
                          icon: isGood
                              ? Icons.emoji_events_rounded
                              : Icons.menu_book_rounded,
                          backgroundColor: isGood
                              ? AppColors.accentMint
                              : AppColors.accentGold,
                          textColor: AppColors.onBrightInk,
                          iconColor: AppColors.onBrightInk,
                        ),
                        const SizedBox(height: 14),
                        Text(
                          '$percentage%',
                          style: TextStyle(
                            fontSize: 48,
                            fontWeight: FontWeight.w900,
                            color: nb.ink,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Acertou $_correctCount de $total questões',
                          style: TextStyle(
                            color: nb.mutedInk,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 18),
                        NeoStatRow(
                          backgroundColor: nb.surfaceAlt,
                          items: [
                            NeoStatItem(
                              label: 'Pontuação',
                              value: '$_score pts',
                              valueColor: AppColors.accentGold,
                            ),
                            NeoStatItem(
                              label: 'XP Ganho',
                              value: '+${(_score / 5).round()}',
                              valueColor: AppColors.accentPink,
                            ),
                            NeoStatItem(
                              label: 'Moedas',
                              value: '+${_correctCount * 2}',
                              valueColor: AppColors.accentMint,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  Row(
                    children: [
                      if (widget.quiz.flashcards.isNotEmpty) ...[
                        Expanded(
                          child: NeoButton(
                            label: 'Flashcards',
                            icon: Icons.style_rounded,
                            variant: NeoButtonVariant.surface,
                            fullWidth: true,
                            onPressed: () {
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      StudyFlashcardsScreen(quiz: widget.quiz),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: NeoButton(
                          label: 'Concluir',
                          icon: Icons.check_rounded,
                          variant: NeoButtonVariant.primary,
                          fullWidth: true,
                          height: 48,
                          onPressed: () => Navigator.pop(context, true),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 26),

                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Revisão das Respostas',
                      style: TextStyle(
                        color: nb.ink,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  ..._userReviewList.map((review) {
                    final isCorr = review['isCorrect'] as bool;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: NeoCard(
                        padding: const EdgeInsets.all(16),
                        backgroundColor: nb.surface,
                        borderColor:
                            isCorr ? AppColors.accentMint : AppColors.error,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                NeoIconTile(
                                  icon: isCorr
                                      ? Icons.check_circle_rounded
                                      : Icons.cancel_rounded,
                                  backgroundColor: isCorr
                                      ? AppColors.accentMint
                                      : AppColors.error,
                                  iconColor: isCorr
                                      ? AppColors.onBrightInk
                                      : Colors.white,
                                  size: 30,
                                  iconSize: 17,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    review['question'] as String,
                                    style: TextStyle(
                                      color: nb.ink,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Sua resposta: ${review['selected']}',
                              style: TextStyle(
                                color:
                                    isCorr ? AppColors.success : AppColors.error,
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                            ),
                            if (!isCorr)
                              Padding(
                                padding: const EdgeInsets.only(top: 3),
                                child: Text(
                                  'Resposta certa: ${review['correct']}',
                                  style: const TextStyle(
                                    color: AppColors.success,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: nb.surfaceAlt,
                                borderRadius: BorderRadius.circular(10),
                                border:
                                    Border.all(color: nb.divider, width: 1.2),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(
                                    Icons.lightbulb_rounded,
                                    color: AppColors.accentGold,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      'Explicação: ${review['explanation']}',
                                      style: TextStyle(
                                        color: nb.mutedInk,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        height: 1.35,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _saveToDoubts(CustomStudyQuestion question, int index) async {
    final auth = context.read<AuthProvider>();
    if (auth.currentUser == null) return;

    try {
      final service = context.read<StudyQuizService>();
      await service.saveDoubt(
        userId: int.parse(auth.currentUser!.id),
        questionText: question.questionText,
        options: question.options,
        correctAnswer: question.correctAnswer,
        explanation: question.explanation,
        topic: question.topic,
        difficulty: question.difficulty,
      );
      if (mounted) {
        setState(() => _savedDoubts.add(index));
        AppSnackBar.showSuccess(
          context,
          'Guardado no Caderno de Dúvidas!',
        );
      }
    } catch (e) {
      if (mounted) {
        AppSnackBar.showError(context, 'Erro: $e');
      }
    }
  }
}
