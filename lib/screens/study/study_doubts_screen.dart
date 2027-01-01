import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/saved_doubt_model.dart';
import '../../models/study_quiz_model.dart';
import '../../providers/core/auth_provider.dart';
import '../../services/study_quiz_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../../utils/snackbar_utils.dart';
import '../../widgets/core/app_bottom_nav_bar.dart';
import '../../widgets/core/loading_logo.dart';
import '../../widgets/neo/neo_widgets.dart';
import './study_quiz_game_screen.dart';

class StudyDoubtsScreen extends StatefulWidget {
  final List<SavedDoubt>? initialDoubts;

  const StudyDoubtsScreen({super.key, this.initialDoubts});

  @override
  State<StudyDoubtsScreen> createState() => _StudyDoubtsScreenState();
}

class _StudyDoubtsScreenState extends State<StudyDoubtsScreen> {
  bool _isLoading = true;
  List<SavedDoubt> _doubts = [];
  String? _error;
  String _selectedTopic = 'Todos';

  @override
  void initState() {
    super.initState();
    if (widget.initialDoubts != null) {
      _doubts = List<SavedDoubt>.from(widget.initialDoubts!);
      _isLoading = false;
    } else {
      _loadDoubts();
    }
  }

  Future<void> _loadDoubts() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final auth = context.read<AuthProvider>();
      final user = auth.currentUser;
      if (user == null) {
        if (mounted) {
          setState(() {
            _error = 'Inicia sessão para veres o teu Caderno de Dúvidas.';
            _isLoading = false;
          });
        }
        return;
      }

      final service = context.read<StudyQuizService>();
      final list = await service.getDoubts(int.parse(user.id));
      if (mounted) {
        setState(() {
          _doubts = list;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString().replaceAll('Exception: ', '');
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _deleteDoubt(SavedDoubt doubt) async {
    try {
      final auth = context.read<AuthProvider>();
      final service = context.read<StudyQuizService>();
      final userId = int.parse(auth.currentUser!.id);
      await service.deleteDoubt(userId, doubt.id);
      if (mounted) {
        setState(() {
          _doubts.removeWhere((d) => d.id == doubt.id);
          if (_selectedTopic != 'Todos' &&
              !_doubts.any((d) => d.topic == _selectedTopic)) {
            _selectedTopic = 'Todos';
          }
        });
        AppSnackBar.showSuccess(context, 'Dúvida removida do caderno.');
      }
    } catch (e) {
      if (mounted) {
        AppSnackBar.showError(
          context,
          e.toString().replaceAll('Exception: ', ''),
        );
      }
    }
  }

  List<SavedDoubt> get _filteredDoubts {
    if (_selectedTopic == 'Todos') return _doubts;
    return _doubts.where((d) => d.topic == _selectedTopic).toList();
  }

  List<String> get _topics {
    final set = _doubts.map((d) => d.topic).where((t) => t.isNotEmpty).toSet();
    return ['Todos', ...set];
  }

  void _practiceFilteredDoubts() {
    final list = _filteredDoubts;
    if (list.isEmpty) return;

    final questions = list
        .map((d) => CustomStudyQuestion(
              id: 'doubt_${d.id}',
              questionText: d.questionText,
              options: d.options,
              correctAnswer: d.correctAnswer,
              explanation: d.explanation,
              topic: d.topic,
              difficulty: d.difficulty,
            ))
        .toList();

    final reviewQuiz = CustomStudyQuiz(
      id: 'review_doubts_${DateTime.now().millisecondsSinceEpoch}',
      title: _selectedTopic == 'Todos'
          ? 'Revisão: Caderno de Dúvidas'
          : 'Revisão: $_selectedTopic',
      description: 'Treino focado nas questões que guardaste para rever.',
      sourceType: 'DOUBTS',
      createdAt: DateTime.now(),
      questionCount: questions.length,
      crystalsCost: 0,
      questions: questions,
    );

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => StudyQuizGameScreen(quiz: reviewQuiz)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return NeoScaffold(
      bottomNavigationBar: const AppBottomNavBar(),
      appBar: NeoAppBar(
        title: 'Caderno de Dúvidas',
        actions: [
          if (_filteredDoubts.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: NeoPill(
                label: 'Treinar (${_filteredDoubts.length})',
                icon: Icons.play_arrow_rounded,
                backgroundColor: AppColors.accentMint,
                textColor: AppColors.onBrightInk,
                iconColor: AppColors.onBrightInk,
                onTap: _practiceFilteredDoubts,
              ),
            ),
        ],
      ),
      body: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    final nb = context.nb;
    if (_isLoading) {
      return const Center(child: LoadingLogo(size: 56));
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: NeoCard(
            padding: const EdgeInsets.all(24),
            backgroundColor: nb.surface,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const NeoIconTile(
                  icon: Icons.error_outline_rounded,
                  backgroundColor: AppColors.error,
                  iconColor: Colors.white,
                  size: 52,
                  iconSize: 26,
                ),
                const SizedBox(height: 12),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: nb.ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 14),
                NeoButton(
                  label: 'Tentar Novamente',
                  variant: NeoButtonVariant.primary,
                  onPressed: _loadDoubts,
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_doubts.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: NeoCard(
            padding: const EdgeInsets.all(28),
            backgroundColor: nb.surface,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const NeoIconTile(
                  icon: Icons.bookmark_border_rounded,
                  backgroundColor: AppColors.accentGold,
                  iconColor: AppColors.onBrightInk,
                  size: 60,
                  iconSize: 30,
                ),
                const SizedBox(height: 14),
                Text(
                  'Caderno de Dúvidas vazio',
                  style: TextStyle(
                    color: nb.ink,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Quando tiver dúvida em uma questão no Estudo, toque no marcador para salvar aqui e revisar depois.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: nb.mutedInk,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final filtered = _filteredDoubts;
    return Column(
      children: [
        if (_topics.length > 2)
          SizedBox(
            height: 52,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              scrollDirection: Axis.horizontal,
              itemCount: _topics.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final topic = _topics[index];
                final selected = topic == _selectedTopic;
                return NeoPill(
                  label: topic,
                  backgroundColor:
                      selected ? AppColors.accentPink : nb.surface,
                  textColor: selected ? Colors.white : nb.ink,
                  onTap: () => setState(() => _selectedTopic = topic),
                );
              },
            ),
          ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: filtered.length,
            separatorBuilder: (_, __) => const SizedBox(height: 14),
            itemBuilder: (context, index) {
              final doubt = filtered[index];
              final correctText = (doubt.correctAnswer >= 0 &&
                      doubt.correctAnswer < doubt.options.length)
                  ? doubt.options[doubt.correctAnswer]
                  : '';

              return NeoCard(
                padding: const EdgeInsets.all(16),
                backgroundColor: nb.surface,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              NeoPill(
                                label: doubt.topic,
                                backgroundColor: nb.pillBlue,
                                textColor: nb.ink,
                                fontSize: 11,
                              ),
                              NeoPill(
                                label: doubt.difficulty,
                                backgroundColor: nb.pillGold,
                                textColor: nb.ink,
                                fontSize: 11,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        NeoIconTile(
                          icon: Icons.delete_outline_rounded,
                          semanticLabel: 'Remover dúvida',
                          backgroundColor: nb.surfaceAlt,
                          iconColor: AppColors.error,
                          size: 34,
                          iconSize: 18,
                          onTap: () => _deleteDoubt(doubt),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      doubt.questionText,
                      style: TextStyle(
                        color: nb.ink,
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                        height: 1.35,
                      ),
                    ),
                    if (correctText.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: nb.pillGreen,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: AppColors.accentMint,
                            width: 1.5,
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.check_circle_rounded,
                              color: AppColors.accentMint,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Resposta certa: $correctText',
                                style: TextStyle(
                                  color: nb.ink,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (doubt.explanation.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        doubt.explanation,
                        style: TextStyle(
                          color: nb.mutedInk,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
