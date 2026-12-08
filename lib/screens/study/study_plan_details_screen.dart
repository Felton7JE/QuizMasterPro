import 'package:flutter/material.dart';
import '../../widgets/core/app_bottom_nav_bar.dart';
import 'package:provider/provider.dart';
import '../../models/study_plan_model.dart';
import '../../providers/core/auth_provider.dart';
import '../../providers/study/study_quiz_provider.dart';
import '../../services/study_quiz_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../../utils/snackbar_utils.dart';
import '../../widgets/core/loading_logo.dart';
import '../../widgets/neo/neo_widgets.dart';
import './study_quiz_game_screen.dart';

class StudyPlanDetailsScreen extends StatefulWidget {
  final int planId;

  const StudyPlanDetailsScreen({super.key, required this.planId});

  @override
  State<StudyPlanDetailsScreen> createState() => _StudyPlanDetailsScreenState();
}

class _StudyPlanDetailsScreenState extends State<StudyPlanDetailsScreen> {
  bool _isLoading = true;
  StudyPlan? _plan;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadPlan();
  }

  Future<void> _loadPlan() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final service = context.read<StudyQuizService>();
      final plan = await service.getStudyPlanDetails(widget.planId);
      if (mounted) {
        setState(() {
          _plan = plan;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _startQuizForDay(StudyPlanDay day) async {
    if (day.isCompleted) {
      AppSnackBar.showInfo(context, 'Já completaste este dia! Praticando novamente.');
    }

    final nb = context.nb;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        child: NeoCard(
          padding: const EdgeInsets.all(24),
          backgroundColor: nb.surface,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const LoadingLogo(size: 52),
              const SizedBox(height: 14),
              Text(
                'A preparar quiz do dia...',
                style: TextStyle(
                  color: nb.ink,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    try {
      final auth = context.read<AuthProvider>();
      final study = context.read<StudyQuizProvider>();
      final quiz = await study.generateQuiz(
        title: 'Prática: ${day.title}',
        content: '${_plan!.topic} - ${day.title}: ${day.description}',
        questionCount: 5,
        difficulty: 'MÉDIO',
        topic: _plan!.topic,
        authProvider: auth,
      );

      if (mounted) {
        Navigator.pop(context);

        if (quiz == null) {
          AppSnackBar.showError(
            context,
            study.error ?? 'Não foi possível gerar o quiz deste dia.',
          );
          return;
        }

        final result = await Navigator.push<bool>(
          context,
          MaterialPageRoute(
              builder: (context) => StudyQuizGameScreen(quiz: quiz)),
        );

        if (result == true && !day.isCompleted) {
          _markDayCompleted(day);
        }
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        AppSnackBar.showError(context, 'Erro ao gerar quiz: $e');
      }
    }
  }

  Future<void> _markDayCompleted(StudyPlanDay day) async {
    try {
      final service = context.read<StudyQuizService>();
      await service.markDayAsCompleted(int.parse(day.id));
      _loadPlan();
    } catch (e) {
      debugPrint('Erro ao marcar concluído: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return NeoScaffold(
      bottomNavigationBar: const AppBottomNavBar(),
      appBar: const NeoAppBar(title: 'Roteiro do Plano'),
      body: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    final nb = context.nb;
    if (_isLoading) {
      return const Center(child: LoadingLogo(size: 56));
    }

    if (_error != null || _plan == null) {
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
                  size: 54,
                  iconSize: 28,
                ),
                const SizedBox(height: 14),
                Text(
                  _error ?? 'Erro ao carregar',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: nb.ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 14),
                NeoButton(
                  label: 'Tentar Novamente',
                  variant: NeoButtonVariant.primary,
                  onPressed: _loadPlan,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: _buildHeader(context),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
            itemCount: _plan!.days.length,
            itemBuilder: (context, index) {
              final day = _plan!.days[index];
              return _buildTimelineItem(
                context,
                day,
                isLast: index == _plan!.days.length - 1,
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildHeader(BuildContext context) {
    final nb = context.nb;
    return NeoCard(
      padding: const EdgeInsets.all(20),
      backgroundColor: nb.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _plan!.topic,
                  style: TextStyle(
                    color: nb.ink,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              NeoPill(
                label: '${_plan!.durationDays} dias',
                backgroundColor: AppColors.accentGold,
                textColor: AppColors.onBrightInk,
                tabularNumbers: true,
              ),
            ],
          ),
          if (_plan!.objective.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Objetivo: ${_plan!.objective}',
              style: TextStyle(
                color: nb.mutedInk,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 14,
                  decoration: BoxDecoration(
                    color: nb.surfaceAlt,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: nb.border, width: 1.6),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: _plan!.progressPercentage / 100,
                      backgroundColor: Colors.transparent,
                      color: _plan!.progressPercentage == 100
                          ? AppColors.accentMint
                          : AppColors.accentPink,
                      minHeight: 14,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Text(
                '${_plan!.progressPercentage}%',
                style: TextStyle(
                  color: nb.ink,
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineItem(
    BuildContext context,
    StudyPlanDay day, {
    required bool isLast,
  }) {
    final nb = context.nb;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 46,
            child: Column(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: day.isCompleted
                        ? AppColors.accentMint
                        : AppColors.accentPink,
                    shape: BoxShape.circle,
                    border: Border.all(color: nb.border, width: 2),
                    boxShadow: nb.pillShadow(),
                  ),
                  child: Center(
                    child: day.isCompleted
                        ? const Icon(Icons.check_rounded,
                            color: AppColors.onBrightInk, size: 20)
                        : Text(
                            '${day.dayNumber}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2.5,
                      color: day.isCompleted ? AppColors.accentMint : nb.border,
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 20.0, left: 8.0),
              child: NeoCard(
                padding: const EdgeInsets.all(16.0),
                backgroundColor:
                    day.isCompleted ? nb.pillGreen : nb.surface,
                borderColor:
                    day.isCompleted ? AppColors.accentMint : nb.border,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      day.title,
                      style: TextStyle(
                        color: nb.ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        decoration:
                            day.isCompleted ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      day.description,
                      style: TextStyle(
                        color: nb.mutedInk,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Align(
                      alignment: Alignment.centerRight,
                      child: NeoButton(
                        label: day.isCompleted
                            ? 'Praticar Novamente'
                            : 'Iniciar Estudo',
                        icon: day.isCompleted
                            ? Icons.refresh_rounded
                            : Icons.play_arrow_rounded,
                        variant: day.isCompleted
                            ? NeoButtonVariant.mint
                            : NeoButtonVariant.primary,
                        height: 40,
                        fontSize: 12.5,
                        onPressed: () => _startQuizForDay(day),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
