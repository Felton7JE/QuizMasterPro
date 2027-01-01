import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/study_quiz_model.dart';
import '../../providers/core/auth_provider.dart';
import '../../providers/study/study_quiz_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../../widgets/core/app_bottom_nav_bar.dart';
import '../../widgets/economy/energy_recharge_modal.dart';
import '../../widgets/neo/neo_widgets.dart';
import './study_flashcards_screen.dart';
import './study_quiz_game_screen.dart';
import './study_tutor_sheet.dart';

class StudyGuideScreen extends StatelessWidget {
  final CustomStudyQuiz quiz;

  const StudyGuideScreen({super.key, required this.quiz});

  Future<void> _startQuiz(BuildContext context) async {
    AuthProvider? auth;
    StudyQuizProvider? study;
    try {
      auth = context.read<AuthProvider>();
      study = context.read<StudyQuizProvider>();
    } on ProviderNotFoundException {
      // Permite abrir em contextos isolados/testes sem providers na árvore.
    }

    final user = auth?.currentUser;
    if (user != null && user.energy < 10) {
      EnergyRechargeModal.show(context);
      return;
    }

    if (auth != null && study != null) {
      await study.consumeEnergy(auth);
    }

    if (context.mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => StudyQuizGameScreen(quiz: quiz),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final hasBullets = quiz.summaryBullets.isNotEmpty;
    final previewCards = quiz.flashcards.take(3).toList();

    return NeoScaffold(
      bottomNavigationBar: const AppBottomNavBar(),
      appBar: const NeoAppBar(title: 'Guia de Estudo IA'),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  NeoCard(
                    padding: const EdgeInsets.all(18),
                    backgroundColor: nb.pillBlue,
                    borderColor: AppColors.accentSky,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            NeoPill(
                              label: quiz.sourceType == 'PDF'
                                  ? 'PDF Completo'
                                  : quiz.sourceType == 'PDF_SELECTION'
                                      ? 'Excerto do PDF'
                                      : 'Estudo IA',
                              icon: quiz.sourceType.contains('PDF')
                                  ? Icons.picture_as_pdf_rounded
                                  : Icons.auto_awesome_rounded,
                              backgroundColor: AppColors.accentSky,
                              textColor: AppColors.onBrightInk,
                              iconColor: AppColors.onBrightInk,
                            ),
                            if (quiz.sourceFileName != null) ...[
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  quiz.sourceFileName!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: nb.mutedInk,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          quiz.title,
                          style: TextStyle(
                            color: nb.ink,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        if (quiz.description.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            quiz.description,
                            style: TextStyle(
                              color: nb.mutedInk,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              height: 1.4,
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        NeoStatRow(
                          backgroundColor: nb.surface,
                          items: [
                            NeoStatItem(
                              label: 'Pontos-Chave',
                              value: '${quiz.summaryBullets.length}',
                              valueColor: AppColors.accentGold,
                            ),
                            NeoStatItem(
                              label: 'Flashcards',
                              value: '${quiz.flashcards.length}',
                              valueColor: AppColors.accentMint,
                            ),
                            NeoStatItem(
                              label: 'Questões',
                              value: '${quiz.questionCount}',
                              valueColor: AppColors.accentPink,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  NeoButton(
                    label: 'Conversar com Tutor Guiado IA',
                    icon: Icons.psychology_rounded,
                    variant: NeoButtonVariant.mint,
                    fullWidth: true,
                    height: 46,
                    onPressed: () {
                      final contextSummary = [
                        quiz.title,
                        if (quiz.summaryBullets.isNotEmpty) ...quiz.summaryBullets,
                      ].join('\n• ');
                      StudyTutorSheet.show(
                        context,
                        topic: quiz.title,
                        contextText: contextSummary,
                      );
                    },
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      const NeoIconTile(
                        icon: Icons.lightbulb_rounded,
                        backgroundColor: AppColors.accentGold,
                        iconColor: AppColors.onBrightInk,
                        size: 36,
                        iconSize: 18,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Resumo',
                          style: TextStyle(
                            color: nb.ink,
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (hasBullets)
                    ...List.generate(quiz.summaryBullets.length, (i) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: NeoCard(
                          padding: const EdgeInsets.all(14),
                          backgroundColor: nb.surface,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 26,
                                height: 26,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: AppColors.accentGold,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: nb.border, width: 1.5),
                                ),
                                child: Text(
                                  '${i + 1}',
                                  style: const TextStyle(
                                    color: AppColors.onBrightInk,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  quiz.summaryBullets[i],
                                  style: TextStyle(
                                    color: nb.ink,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    })
                  else
                    NeoCard(
                      padding: const EdgeInsets.all(16),
                      backgroundColor: nb.surface,
                      child: Text(
                        quiz.description.isNotEmpty
                            ? quiz.description
                            : 'Sem pontos de resumo adicionais para este material.',
                        style: TextStyle(
                          color: nb.ink,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  if (previewCards.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Conceitos-Chave (Prévia)',
                            style: TextStyle(
                              color: nb.ink,
                              fontSize: 16.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${quiz.flashcards.length} cartões',
                          style: TextStyle(
                            color: nb.mutedInk,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ...previewCards.map((card) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: NeoCard(
                          padding: const EdgeInsets.all(14),
                          backgroundColor: nb.surfaceAlt,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                card.front,
                                style: TextStyle(
                                  color: nb.ink,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                card.back,
                                style: TextStyle(
                                  color: nb.mutedInk,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      if (quiz.flashcards.isNotEmpty) ...[
                        Expanded(
                          child: NeoButton(
                            label: 'Flashcards',
                            icon: Icons.style_rounded,
                            variant: NeoButtonVariant.surface,
                            fullWidth: true,
                            height: 48,
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => StudyFlashcardsScreen(quiz: quiz),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: NeoButton(
                          label: 'Fazer Quiz (${quiz.questionCount})',
                          icon: Icons.play_arrow_rounded,
                          variant: NeoButtonVariant.primary,
                          fullWidth: true,
                          height: 48,
                          onPressed: quiz.questions.isNotEmpty
                              ? () => _startQuiz(context)
                              : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  NeoButton(
                    label: 'Conversar com Tutor Guiado IA',
                    icon: Icons.psychology_rounded,
                    variant: NeoButtonVariant.mint,
                    fullWidth: true,
                    height: 46,
                    onPressed: () {
                      final contextSummary = [
                        quiz.title,
                        if (quiz.summaryBullets.isNotEmpty) ...quiz.summaryBullets,
                      ].join('\n• ');
                      StudyTutorSheet.show(
                        context,
                        topic: quiz.title,
                        contextText: contextSummary,
                      );
                    },
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
