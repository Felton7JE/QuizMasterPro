import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/study_plan_model.dart';
import '../../providers/core/auth_provider.dart';
import '../../services/study_quiz_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../../widgets/core/loading_logo.dart';
import '../../widgets/neo/neo_widgets.dart';
import './create_study_plan_screen.dart';
import './study_plan_details_screen.dart';

class StudyPlansListScreen extends StatefulWidget {
  const StudyPlansListScreen({super.key});

  @override
  State<StudyPlansListScreen> createState() => _StudyPlansListScreenState();
}

class _StudyPlansListScreenState extends State<StudyPlansListScreen> {
  bool _isLoading = true;
  List<StudyPlan> _plans = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadPlans();
  }

  Future<void> _loadPlans() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final auth = context.read<AuthProvider>();
      if (auth.currentUser == null) return;

      final service = context.read<StudyQuizService>();
      final plans =
          await service.getUserStudyPlans(int.parse(auth.currentUser!.id));

      if (mounted) {
        setState(() {
          _plans = plans;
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

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: _buildBody(context),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
                builder: (context) => const CreateStudyPlanScreen()),
          );
          if (result == true) {
            _loadPlans();
          }
        },
        backgroundColor: AppColors.accentPink,
        foregroundColor: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: nb.border, width: 2),
        ),
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text(
          'Criar Plano',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
        ),
      ),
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
                  size: 54,
                  iconSize: 28,
                ),
                const SizedBox(height: 14),
                Text(
                  'Erro ao carregar planos',
                  style: TextStyle(
                    color: nb.ink,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 14),
                NeoButton(
                  label: 'Tentar Novamente',
                  variant: NeoButtonVariant.primary,
                  onPressed: _loadPlans,
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_plans.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: NeoCard(
            padding: const EdgeInsets.all(28),
            backgroundColor: nb.surface,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                NeoIconTile(
                  icon: Icons.calendar_today_rounded,
                  backgroundColor: nb.surfaceAlt,
                  iconColor: nb.mutedInk,
                  size: 58,
                  iconSize: 28,
                ),
                const SizedBox(height: 14),
                Text(
                  'Você ainda não tem planos de estudo.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: nb.ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Crie seu primeiro plano de estudo.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: nb.mutedInk,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadPlans,
      color: AppColors.accentPink,
      backgroundColor: nb.surface,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _plans.length,
        itemBuilder: (context, index) {
          final plan = _plans[index];
          return _buildPlanCard(context, plan);
        },
      ),
    );
  }

  Widget _buildPlanCard(BuildContext context, StudyPlan plan) {
    final nb = context.nb;
    final isComplete = plan.progressPercentage == 100;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: NeoCard(
        padding: const EdgeInsets.all(16),
        backgroundColor: nb.surface,
        borderColor: isComplete ? AppColors.accentMint : nb.border,
        onTap: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  StudyPlanDetailsScreen(planId: int.parse(plan.id)),
            ),
          );
          _loadPlans();
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    plan.topic,
                    style: TextStyle(
                      color: nb.ink,
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                NeoPill(
                  label: '${plan.durationDays} Dias',
                  backgroundColor: AppColors.accentSky,
                  textColor: AppColors.onBrightInk,
                  tabularNumbers: true,
                ),
              ],
            ),
            if (plan.objective.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                plan.objective,
                style: TextStyle(
                  color: nb.mutedInk,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Container(
                    height: 12,
                    decoration: BoxDecoration(
                      color: nb.surfaceAlt,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: nb.border, width: 1.4),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: plan.progressPercentage / 100,
                        backgroundColor: Colors.transparent,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          isComplete
                              ? AppColors.accentMint
                              : AppColors.accentPink,
                        ),
                        minHeight: 12,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  '${plan.progressPercentage}%',
                  style: TextStyle(
                    color: nb.ink,
                    fontWeight: FontWeight.w900,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
