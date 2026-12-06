import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../widgets/core/app_bottom_nav_bar.dart';
import 'package:provider/provider.dart';
import '../../models/study_quiz_model.dart';
import '../../providers/study/study_quiz_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../../widgets/neo/neo_widgets.dart';
import './study_quiz_game_screen.dart';

class StudyFlashcardsScreen extends StatefulWidget {
  final CustomStudyQuiz quiz;

  const StudyFlashcardsScreen({
    super.key,
    required this.quiz,
  });

  @override
  State<StudyFlashcardsScreen> createState() => _StudyFlashcardsScreenState();
}

class _StudyFlashcardsScreenState extends State<StudyFlashcardsScreen>
    with SingleTickerProviderStateMixin {
  late PageController _pageController;
  int _currentIndex = 0;
  bool _isFlipped = false;
  late AnimationController _flipController;
  late Animation<double> _flipAnimation;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _flipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    _flipAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _flipController, curve: Curves.easeInOutBack),
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    _flipController.dispose();
    super.dispose();
  }

  void _flipCard() {
    if (_isFlipped) {
      _flipController.reverse();
    } else {
      _flipController.forward();
    }
    setState(() => _isFlipped = !_isFlipped);
  }

  void _nextCard(int total) {
    if (_currentIndex < total - 1) {
      if (_isFlipped) {
        _flipController.reverse();
        _isFlipped = false;
      }
      _pageController.nextPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeInOut,
      );
    }
  }

  void _prevCard() {
    if (_currentIndex > 0) {
      if (_isFlipped) {
        _flipController.reverse();
        _isFlipped = false;
      }
      _pageController.previousPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final studyProvider = context.watch<StudyQuizProvider>();
    final currentQuiz = studyProvider.quizzes.firstWhere(
      (q) => q.id == widget.quiz.id,
      orElse: () => widget.quiz,
    );

    final flashcards = currentQuiz.flashcards.isNotEmpty
        ? currentQuiz.flashcards
        : [
            StudyFlashcard(
              id: 'fc_sample',
              front: 'Conceito Central: ${currentQuiz.title}',
              back: currentQuiz.description,
              topic: 'Estudo',
            )
          ];

    final masteredCount = flashcards.where((f) => f.isMastered).length;

    return NeoScaffold(
      bottomNavigationBar: const AppBottomNavBar(),
      appBar: NeoAppBar(
        titleWidget: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              currentQuiz.title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: nb.ink,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              'Deck de Flashcards • ${flashcards.length} cartões',
              style: TextStyle(
                fontSize: 11.5,
                color: nb.mutedInk,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        actions: [
          NeoIconTile(
            icon: Icons.menu_book_rounded,
            backgroundColor: AppColors.accentGold,
            iconColor: AppColors.onBrightInk,
            size: 38,
            iconSize: 19,
            onTap: () => _showSummarySheet(context, currentQuiz),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Barra de progresso e métricas
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  NeoPill(
                    label: '${_currentIndex + 1} de ${flashcards.length}',
                    icon: Icons.style_rounded,
                    backgroundColor: nb.surface,
                    textColor: nb.ink,
                    iconColor: AppColors.accentPink,
                    tabularNumbers: true,
                  ),
                  NeoPill(
                    label: '$masteredCount Fixados',
                    icon: Icons.check_circle_rounded,
                    backgroundColor: AppColors.accentMint,
                    textColor: AppColors.onBrightInk,
                    iconColor: AppColors.onBrightInk,
                    tabularNumbers: true,
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
              child: Container(
                height: 10,
                decoration: BoxDecoration(
                  color: nb.surfaceAlt,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: nb.border, width: 1.4),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: (_currentIndex + 1) / flashcards.length,
                    backgroundColor: Colors.transparent,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.accentPink,
                    ),
                    minHeight: 10,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 8),

            // Carrossel de Cartões Flip 3D
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: flashcards.length,
                onPageChanged: (idx) {
                  setState(() {
                    _currentIndex = idx;
                    _isFlipped = false;
                    _flipController.reset();
                  });
                },
                itemBuilder: (context, index) {
                  final card = flashcards[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 22, vertical: 10),
                    child: GestureDetector(
                      onTap: _flipCard,
                      child: AnimatedBuilder(
                        animation: _flipAnimation,
                        builder: (context, child) {
                          final angle = _flipAnimation.value * math.pi;
                          final isUnder = angle > (math.pi / 2);

                          return Transform(
                            transform: Matrix4.identity()
                              ..setEntry(3, 2, 0.001)
                              ..rotateY(angle),
                            alignment: Alignment.center,
                            child: isUnder
                                ? Transform(
                                    transform: Matrix4.identity()
                                      ..rotateY(math.pi),
                                    alignment: Alignment.center,
                                    child: _buildBackCard(
                                      context,
                                      card,
                                      studyProvider,
                                      currentQuiz,
                                    ),
                                  )
                                : _buildFrontCard(
                                    context,
                                    card,
                                    studyProvider,
                                    currentQuiz,
                                  ),
                          );
                        },
                      ),
                    ),
                  );
                },
              ),
            ),

            // Controles de Navegação
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 10, 22, 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  NeoIconTile(
                    icon: Icons.arrow_back_ios_new_rounded,
                    backgroundColor:
                        _currentIndex > 0 ? nb.surface : nb.surfaceAlt,
                    iconColor: _currentIndex > 0 ? nb.ink : nb.mutedInk,
                    size: 48,
                    iconSize: 20,
                    onTap: _currentIndex > 0 ? _prevCard : null,
                  ),
                  NeoButton(
                    label: _isFlipped ? 'Ver Pergunta' : 'Virar Resposta',
                    icon: Icons.flip_rounded,
                    variant: NeoButtonVariant.primary,
                    onPressed: _flipCard,
                  ),
                  NeoIconTile(
                    icon: Icons.arrow_forward_ios_rounded,
                    backgroundColor: _currentIndex < flashcards.length - 1
                        ? nb.surface
                        : nb.surfaceAlt,
                    iconColor: _currentIndex < flashcards.length - 1
                        ? nb.ink
                        : nb.mutedInk,
                    size: 48,
                    iconSize: 20,
                    onTap: _currentIndex < flashcards.length - 1
                        ? () => _nextCard(flashcards.length)
                        : null,
                  ),
                ],
              ),
            ),

            // Botão Inferior para iniciar o Quiz
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 0, 22, 16),
              child: NeoButton(
                label: 'Testar Conhecimento no Quiz com IA',
                icon: Icons.play_arrow_rounded,
                variant: NeoButtonVariant.gold,
                fullWidth: true,
                height: 50,
                onPressed: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (_) => StudyQuizGameScreen(quiz: currentQuiz),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFrontCard(
    BuildContext context,
    StudyFlashcard card,
    StudyQuizProvider provider,
    CustomStudyQuiz quiz,
  ) {
    final nb = context.nb;
    return Container(
      decoration: BoxDecoration(
        color: nb.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: nb.border, width: 2.2),
        boxShadow: nb.cardShadow(color: AppColors.accentPink),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              NeoPill(
                label: 'FRENTE • CONCEITO',
                backgroundColor: nb.pillPink,
                textColor: nb.ink,
                fontSize: 11,
              ),
              NeoIconTile(
                icon: card.isMastered
                    ? Icons.star_rounded
                    : Icons.star_border_rounded,
                backgroundColor:
                    card.isMastered ? AppColors.accentGold : nb.surfaceAlt,
                iconColor:
                    card.isMastered ? AppColors.onBrightInk : nb.mutedInk,
                size: 38,
                iconSize: 20,
                onTap: () => provider.toggleFlashcardMastered(quiz.id, card.id),
              ),
            ],
          ),
          const Spacer(),
          const NeoIconTile(
            icon: Icons.help_outline_rounded,
            backgroundColor: AppColors.accentPink,
            iconColor: Colors.white,
            size: 56,
            iconSize: 28,
          ),
          const SizedBox(height: 18),
          Text(
            card.front,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: nb.ink,
              fontSize: 19,
              fontWeight: FontWeight.w800,
              height: 1.4,
            ),
          ),
          const Spacer(),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.touch_app_rounded, size: 16, color: nb.mutedInk),
              const SizedBox(width: 6),
              Text(
                'Toque para virar e ver a resposta',
                style: TextStyle(
                  fontSize: 12.5,
                  color: nb.mutedInk,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBackCard(
    BuildContext context,
    StudyFlashcard card,
    StudyQuizProvider provider,
    CustomStudyQuiz quiz,
  ) {
    final nb = context.nb;
    return Container(
      decoration: BoxDecoration(
        color: nb.pillGreen,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: nb.border, width: 2.2),
        boxShadow: nb.cardShadow(color: AppColors.accentMint),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const NeoPill(
                label: 'VERSO • EXPLICAÇÃO',
                backgroundColor: AppColors.accentMint,
                textColor: AppColors.onBrightInk,
                fontSize: 11,
              ),
              NeoIconTile(
                icon: card.isMastered
                    ? Icons.star_rounded
                    : Icons.star_border_rounded,
                backgroundColor:
                    card.isMastered ? AppColors.accentGold : nb.surface,
                iconColor:
                    card.isMastered ? AppColors.onBrightInk : nb.mutedInk,
                size: 38,
                iconSize: 20,
                onTap: () => provider.toggleFlashcardMastered(quiz.id, card.id),
              ),
            ],
          ),
          const Spacer(),
          const NeoIconTile(
            icon: Icons.check_circle_outline_rounded,
            backgroundColor: AppColors.accentMint,
            iconColor: AppColors.onBrightInk,
            size: 56,
            iconSize: 28,
          ),
          const SizedBox(height: 18),
          Text(
            card.back,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: nb.ink,
              fontSize: 17.5,
              fontWeight: FontWeight.w700,
              height: 1.45,
            ),
          ),
          const Spacer(),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.auto_awesome_rounded, size: 16, color: nb.ink),
              const SizedBox(width: 6),
              Text(
                'Memorizado pelo Tutor IA',
                style: TextStyle(
                  fontSize: 12.5,
                  color: nb.ink,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showSummarySheet(BuildContext context, CustomStudyQuiz quiz) {
    final nb = context.nb;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.fromLTRB(24, 14, 24, 28),
          decoration: BoxDecoration(
            color: nb.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border.all(color: nb.border, width: 2.2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 5,
                  decoration: BoxDecoration(
                    color: nb.divider,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const NeoIconTile(
                    icon: Icons.menu_book_rounded,
                    backgroundColor: AppColors.accentGold,
                    iconColor: AppColors.onBrightInk,
                    size: 36,
                    iconSize: 18,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Pontos-Chave do Resumo',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: nb.ink,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (quiz.summaryBullets.isNotEmpty)
                ...quiz.summaryBullets.map(
                  (bullet) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.lightbulb_rounded,
                          color: AppColors.accentGold,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            bullet,
                            style: TextStyle(
                              color: nb.ink,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                Text(
                  quiz.description,
                  style: TextStyle(
                    color: nb.ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
