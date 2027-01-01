import 'package:flutter/material.dart';
import '../../widgets/core/app_bottom_nav_bar.dart';
import 'package:provider/provider.dart';
import '../../providers/core/auth_provider.dart';
import '../../services/study_quiz_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../../utils/snackbar_utils.dart';
import '../../widgets/core/loading_logo.dart';
import '../../widgets/neo/neo_widgets.dart';

class CreateStudyPlanScreen extends StatefulWidget {
  const CreateStudyPlanScreen({super.key});

  @override
  State<CreateStudyPlanScreen> createState() => _CreateStudyPlanScreenState();
}

class _CreateStudyPlanScreenState extends State<CreateStudyPlanScreen> {
  final _topicController = TextEditingController();
  final _objectiveController = TextEditingController();
  int _days = 5;
  bool _isGenerating = false;

  Future<void> _generatePlan() async {
    if (_topicController.text.trim().isEmpty) {
      AppSnackBar.showWarning(context, 'Por favor, insere o tema do plano.');
      return;
    }

    setState(() => _isGenerating = true);

    try {
      final auth = context.read<AuthProvider>();
      final service = context.read<StudyQuizService>();

      await service.createStudyPlan(
        userId: int.parse(auth.currentUser!.id),
        topic: _topicController.text.trim(),
        durationDays: _days,
        objective: _objectiveController.text.trim(),
      );

      if (mounted) {
        AppSnackBar.showSuccess(context, 'Plano gerado com sucesso!');
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        AppSnackBar.showError(context, 'Erro: $e');
        setState(() => _isGenerating = false);
      }
    }
  }

  @override
  void dispose() {
    _topicController.dispose();
    _objectiveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    return NeoScaffold(
      bottomNavigationBar: const AppBottomNavBar(),
      appBar: const NeoAppBar(title: 'Novo Plano de Estudo'),
      body: _isGenerating
          ? _buildLoading(context)
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20.0),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      NeoCard(
                        padding: const EdgeInsets.all(14),
                        backgroundColor: nb.pillBlue,
                        child: Row(
                          children: [
                            const NeoIconTile(
                              icon: Icons.auto_awesome_rounded,
                              backgroundColor: AppColors.accentSky,
                              iconColor: AppColors.onBrightInk,
                              size: 44,
                              iconSize: 22,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Text(
                                'Monte um roteiro diário por tema para organizar seus estudos.',
                                style: TextStyle(
                                  color: nb.ink,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      Text(
                        'Qual tema você quer estudar?',
                        style: TextStyle(
                          color: nb.ink,
                          fontWeight: FontWeight.w900,
                          fontSize: 14.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      NeoInputField(
                        controller: _topicController,
                        hintText:
                            'Ex: Biologia Celular, História de Portugal...',
                        prefixIcon: Icons.menu_book_rounded,
                      ),
                      const SizedBox(height: 22),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              'Quantos dias de estudo?',
                              style: TextStyle(
                                color: nb.ink,
                                fontWeight: FontWeight.w900,
                                fontSize: 14.5,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          NeoPill(
                            label: '$_days dias',
                            backgroundColor: AppColors.accentGold,
                            textColor: AppColors.onBrightInk,
                            tabularNumbers: true,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      NeoCard(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        backgroundColor: nb.surface,
                        child: Slider(
                          value: _days.toDouble(),
                          min: 1,
                          max: 14,
                          divisions: 13,
                          activeColor: AppColors.accentPink,
                          inactiveColor: nb.divider,
                          label: '$_days dias',
                          onChanged: (val) =>
                              setState(() => _days = val.toInt()),
                        ),
                      ),
                      const SizedBox(height: 22),
                      Text(
                        'Objetivo (Opcional)',
                        style: TextStyle(
                          color: nb.ink,
                          fontWeight: FontWeight.w900,
                          fontSize: 14.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      NeoInputField(
                        controller: _objectiveController,
                        maxLines: 3,
                        hintText:
                            'Ex: Preparar para o exame final, focar na parte teórica...',
                      ),
                      const SizedBox(height: 28),
                      NeoButton(
                        label: 'Gerar Plano com IA',
                        icon: Icons.auto_awesome_rounded,
                        variant: NeoButtonVariant.primary,
                        fullWidth: true,
                        height: 54,
                        onPressed: _generatePlan,
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildLoading(BuildContext context) {
    final nb = context.nb;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: NeoCard(
          padding: const EdgeInsets.all(28),
          backgroundColor: nb.surface,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const LoadingLogo(size: 64),
              const SizedBox(height: 20),
              Text(
                'Montando seu plano de estudo...',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: nb.ink,
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Aguarde alguns segundos.',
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
}
