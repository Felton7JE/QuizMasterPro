import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/study_quiz_model.dart';
import '../../providers/study/study_quiz_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../../widgets/core/app_bottom_nav_bar.dart';
import '../../widgets/neo/neo_widgets.dart';
import './study_quiz_game_screen.dart';
import './study_tutor_sheet.dart';

enum _FlashcardDeckFilter { all, toReview, mastered }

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
  _FlashcardDeckFilter _filter = _FlashcardDeckFilter.all;
  bool _showSessionComplete = false;
  int _sessionReviewedCount = 0;
  int _sessionMissedCount = 0;
  int _sessionMasteredCount = 0;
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

  void _resetFlipState() {
    _isFlipped = false;
    _flipController.reset();
  }

  void _setFilter(_FlashcardDeckFilter filter) {
    setState(() {
      _filter = filter;
      _currentIndex = 0;
      _showSessionComplete = false;
      _resetFlipState();
    });
    if (_pageController.hasClients) {
      _pageController.jumpToPage(0);
    }
  }

  Future<void> _rateCurrentCard(
    StudyFlashcard card,
    FlashcardRating rating,
    StudyQuizProvider provider,
    CustomStudyQuiz currentQuiz,
    int visibleTotal,
  ) async {
    await provider.rateFlashcard(currentQuiz.id, card.id, rating);

    if (!mounted) return;
    setState(() {
      _sessionReviewedCount++;
      if (rating == FlashcardRating.missed) {
        _sessionMissedCount++;
      } else if (rating == FlashcardRating.mastered) {
        _sessionMasteredCount++;
      }
      _resetFlipState();
    });

    final updatedQuiz = provider.quizzes.firstWhere(
      (q) => q.id == currentQuiz.id,
      orElse: () => currentQuiz,
    );
    final remainingList = _applyFilter(updatedQuiz.flashcards);

    if (remainingList.isEmpty) {
      setState(() {
        _currentIndex = 0;
        _showSessionComplete = true;
      });
      return;
    }

    if (_filter == _FlashcardDeckFilter.all) {
      if (_currentIndex < visibleTotal - 1) {
        _pageController.nextPage(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeInOut,
        );
      } else {
        setState(() => _showSessionComplete = true);
      }
    } else {
      final safeIndex = _currentIndex.clamp(0, remainingList.length - 1);
      setState(() => _currentIndex = safeIndex);
      if (_pageController.hasClients) {
        _pageController.jumpToPage(safeIndex);
      }
    }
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

  List<StudyFlashcard> _applyFilter(List<StudyFlashcard> cards) {
    final now = DateTime.now();
    switch (_filter) {
      case _FlashcardDeckFilter.all:
        return cards;
      case _FlashcardDeckFilter.toReview:
        return cards.where((c) => c.isDue(now: now)).toList();
      case _FlashcardDeckFilter.mastered:
        return cards.where((c) => c.isMastered && !c.needsReview).toList();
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

    final allCards = currentQuiz.flashcards.isNotEmpty
        ? currentQuiz.flashcards
        : [
            StudyFlashcard(
              id: 'fc_sample',
              front: 'Conceito Central: ${currentQuiz.title}',
              back: currentQuiz.description,
              topic: 'Estudo',
            )
          ];

    final now = DateTime.now();
    final reviewCount = allCards.where((f) => f.isDue(now: now)).length;
    final masteredCount =
        allCards.where((f) => f.isMastered && !f.needsReview).length;
    final visibleCards = _applyFilter(allCards);

    final safeIndex = visibleCards.isEmpty
        ? 0
        : _currentIndex.clamp(0, visibleCards.length - 1);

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
              'Flashcards Ativos • ${allCards.length} cartões',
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
            semanticLabel: 'Ver resumo',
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
            // Filtros NotebookLM: Todos / Para Rever / Dominados
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    NeoPill(
                      label: 'Todos (${allCards.length})',
                      backgroundColor: _filter == _FlashcardDeckFilter.all
                          ? AppColors.accentPink
                          : nb.surface,
                      textColor: _filter == _FlashcardDeckFilter.all
                          ? Colors.white
                          : nb.ink,
                      onTap: () => _setFilter(_FlashcardDeckFilter.all),
                    ),
                    const SizedBox(width: 8),
                    NeoPill(
                      label: 'Para Rever ($reviewCount)',
                      icon: Icons.refresh_rounded,
                      backgroundColor: _filter == _FlashcardDeckFilter.toReview
                          ? AppColors.accentCoral
                          : nb.surface,
                      textColor: _filter == _FlashcardDeckFilter.toReview
                          ? AppColors.onBrightInk
                          : nb.ink,
                      iconColor: _filter == _FlashcardDeckFilter.toReview
                          ? AppColors.onBrightInk
                          : AppColors.accentCoral,
                      onTap: () => _setFilter(_FlashcardDeckFilter.toReview),
                    ),
                    const SizedBox(width: 8),
                    NeoPill(
                      label: 'Dominados ($masteredCount)',
                      icon: Icons.check_circle_rounded,
                      backgroundColor: _filter == _FlashcardDeckFilter.mastered
                          ? AppColors.accentMint
                          : nb.surface,
                      textColor: _filter == _FlashcardDeckFilter.mastered
                          ? AppColors.onBrightInk
                          : nb.ink,
                      iconColor: _filter == _FlashcardDeckFilter.mastered
                          ? AppColors.onBrightInk
                          : AppColors.accentMint,
                      onTap: () => _setFilter(_FlashcardDeckFilter.mastered),
                    ),
                  ],
                ),
              ),
            ),

            if (_showSessionComplete || visibleCards.isEmpty)
              Expanded(
                child: _buildSessionCompleteView(
                  context,
                  currentQuiz,
                  reviewCount,
                  masteredCount,
                ),
              )
            else ...[
              // Barra de progresso e métricas
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    NeoPill(
                      label: '${safeIndex + 1} de ${visibleCards.length}',
                      icon: Icons.style_rounded,
                      backgroundColor: nb.surface,
                      textColor: nb.ink,
                      iconColor: AppColors.accentPink,
                      tabularNumbers: true,
                    ),
                    NeoPill(
                      label: '$masteredCount Dominados',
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
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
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
                      value: (safeIndex + 1) / visibleCards.length,
                      backgroundColor: Colors.transparent,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppColors.accentPink,
                      ),
                      minHeight: 10,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 6),

              // Carrossel de Cartões Flip 3D
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: visibleCards.length,
                  onPageChanged: (idx) {
                    setState(() {
                      _currentIndex = idx;
                      _isFlipped = false;
                      _flipController.reset();
                    });
                  },
                  itemBuilder: (context, index) {
                    final card = visibleCards[index];
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 22, vertical: 8),
                      child: Semantics(
                        container: true,
                        onTap: _flipCard,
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
                      ),
                    );
                  },
                ),
              ),

              // Autoavaliação SM-2 (Errei / Difícil / Dominei) ou Navegação
              if (_isFlipped)
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 6, 18, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: NeoButton(
                          label: 'Errei',
                          icon: Icons.close_rounded,
                          variant: NeoButtonVariant.danger,
                          height: 46,
                          fontSize: 12.5,
                          onPressed: () => _rateCurrentCard(
                            visibleCards[safeIndex],
                            FlashcardRating.missed,
                            studyProvider,
                            currentQuiz,
                            visibleCards.length,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: NeoButton(
                          label: 'Difícil',
                          icon: Icons.refresh_rounded,
                          variant: NeoButtonVariant.gold,
                          height: 46,
                          fontSize: 12.5,
                          onPressed: () => _rateCurrentCard(
                            visibleCards[safeIndex],
                            FlashcardRating.hard,
                            studyProvider,
                            currentQuiz,
                            visibleCards.length,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: NeoButton(
                          label: 'Dominei!',
                          icon: Icons.check_rounded,
                          variant: NeoButtonVariant.mint,
                          height: 46,
                          fontSize: 12.5,
                          onPressed: () => _rateCurrentCard(
                            visibleCards[safeIndex],
                            FlashcardRating.mastered,
                            studyProvider,
                            currentQuiz,
                            visibleCards.length,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 6, 22, 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      NeoIconTile(
                        icon: Icons.arrow_back_ios_new_rounded,
                        semanticLabel: safeIndex > 0
                            ? 'Cartão anterior'
                            : 'Cartão anterior indisponível',
                        backgroundColor:
                            safeIndex > 0 ? nb.surface : nb.surfaceAlt,
                        iconColor: safeIndex > 0 ? nb.ink : nb.mutedInk,
                        size: 48,
                        iconSize: 20,
                        onTap: safeIndex > 0 ? _prevCard : null,
                      ),
                      NeoButton(
                        label: 'Virar Resposta',
                        icon: Icons.flip_rounded,
                        variant: NeoButtonVariant.primary,
                        onPressed: _flipCard,
                      ),
                      NeoIconTile(
                        icon: Icons.arrow_forward_ios_rounded,
                        semanticLabel: safeIndex < visibleCards.length - 1
                            ? 'Próximo cartão'
                            : 'Próximo cartão indisponível',
                        backgroundColor: safeIndex < visibleCards.length - 1
                            ? nb.surface
                            : nb.surfaceAlt,
                        iconColor: safeIndex < visibleCards.length - 1
                            ? nb.ink
                            : nb.mutedInk,
                        size: 48,
                        iconSize: 20,
                        onTap: safeIndex < visibleCards.length - 1
                            ? () => _nextCard(visibleCards.length)
                            : null,
                      ),
                    ],
                  ),
                ),

              // Botão Inferior para iniciar o Quiz
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 0, 22, 14),
                child: NeoButton(
                  label: 'Testar Conhecimento no Quiz com IA',
                  icon: Icons.play_arrow_rounded,
                  variant: NeoButtonVariant.gold,
                  fullWidth: true,
                  height: 48,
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
          ],
        ),
      ),
    );
  }

  Widget _buildSessionCompleteView(
    BuildContext context,
    CustomStudyQuiz currentQuiz,
    int reviewCount,
    int masteredCount,
  ) {
    final nb = context.nb;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: NeoCard(
          padding: const EdgeInsets.all(24),
          backgroundColor: nb.surface,
          borderColor: AppColors.accentMint,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const NeoIconTile(
                icon: Icons.emoji_events_rounded,
                backgroundColor: AppColors.accentMint,
                iconColor: AppColors.onBrightInk,
                size: 62,
                iconSize: 32,
              ),
              const SizedBox(height: 14),
              Text(
                _filter == _FlashcardDeckFilter.toReview && reviewCount == 0
                    ? 'Todos os cartões revistos!'
                    : _filter == _FlashcardDeckFilter.mastered && masteredCount == 0
                        ? 'Ainda sem cartões dominados'
                        : 'Sessão de Flashcards concluída!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: nb.ink,
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _sessionReviewedCount > 0
                    ? 'Você avaliou $_sessionReviewedCount cartões ($_sessionMasteredCount dominados, $_sessionMissedCount para rever).'
                    : 'Escolha outro filtro acima ou teste no Quiz.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: nb.mutedInk,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 18),
              if (reviewCount > 0) ...[
                NeoButton(
                  label: 'Rever apenas os que Faltam ($reviewCount)',
                  icon: Icons.refresh_rounded,
                  variant: NeoButtonVariant.primary,
                  fullWidth: true,
                  height: 46,
                  onPressed: () => _setFilter(_FlashcardDeckFilter.toReview),
                ),
                const SizedBox(height: 10),
              ],
              NeoButton(
                label: 'Ver Todos os Cartões',
                icon: Icons.style_rounded,
                variant: NeoButtonVariant.surface,
                fullWidth: true,
                height: 46,
                onPressed: () => _setFilter(_FlashcardDeckFilter.all),
              ),
              const SizedBox(height: 10),
              NeoButton(
                label: 'Fazer Quiz deste Conteúdo',
                icon: Icons.play_arrow_rounded,
                variant: NeoButtonVariant.gold,
                fullWidth: true,
                height: 48,
                onPressed: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (_) => StudyQuizGameScreen(quiz: currentQuiz),
                    ),
                  );
                },
              ),
            ],
          ),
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
      padding: const EdgeInsets.all(22),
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
              NeoPill(
                label: card.reviewStatusLabel(),
                backgroundColor: card.needsReview
                    ? AppColors.accentCoral
                    : card.isMastered
                        ? AppColors.accentMint
                        : nb.surfaceAlt,
                textColor: (card.needsReview || card.isMastered)
                    ? AppColors.onBrightInk
                    : nb.mutedInk,
                fontSize: 10.5,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const NeoIconTile(
                      icon: Icons.help_outline_rounded,
                      backgroundColor: AppColors.accentPink,
                      iconColor: Colors.white,
                      size: 52,
                      iconSize: 26,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      card.front,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: nb.ink,
                        fontSize: 18.5,
                        fontWeight: FontWeight.w800,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.touch_app_rounded, size: 16, color: nb.mutedInk),
              const SizedBox(width: 6),
              Text(
                'Toque para virar e avaliar memória',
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
      padding: const EdgeInsets.all(22),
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
                semanticLabel: card.isMastered
                    ? 'Desmarcar como dominado'
                    : 'Marcar como dominado',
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
          const SizedBox(height: 14),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const NeoIconTile(
                      icon: Icons.check_circle_outline_rounded,
                      backgroundColor: AppColors.accentMint,
                      iconColor: AppColors.onBrightInk,
                      size: 52,
                      iconSize: 26,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      card.back,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: nb.ink,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Center(
            child: NeoPill(
              label: 'Explicar melhor com Tutor IA',
              icon: Icons.psychology_rounded,
              backgroundColor: nb.surface,
              textColor: nb.ink,
              iconColor: AppColors.accentPink,
              onTap: () {
                StudyTutorSheet.show(
                  context,
                  topic: card.topic,
                  contextText: 'Flashcard - Pergunta: ${card.front}\nResposta: ${card.back}',
                  initialPrompt: 'Explica-me este flashcard passo a passo com um exemplo prático.',
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.psychology_rounded, size: 16, color: nb.ink),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  'Como foi? Marque abaixo: Errei, Difícil ou Dominei',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: nb.ink,
                    fontWeight: FontWeight.w800,
                  ),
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
          child: SingleChildScrollView(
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
          ),
        );
      },
    );
  }
}
