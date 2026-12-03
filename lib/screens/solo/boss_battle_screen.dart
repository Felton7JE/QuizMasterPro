import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../../widgets/core/exit_confirm_scope.dart';
import '../../widgets/neo/neo_widgets.dart';

class BossBattleScreen extends StatefulWidget {
  const BossBattleScreen({super.key});

  @override
  State<BossBattleScreen> createState() => _BossBattleScreenState();
}

class _BossBattleScreenState extends State<BossBattleScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _scaleAnimation;
  late Animation<Offset> _slideAnimation;
  
  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.elasticOut),
    );

    _slideAnimation = Tween<Offset>(begin: const Offset(0.0, 1.0), end: Offset.zero).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutBack),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _animController.forward();
    });
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ExitConfirmScope(
      title: 'Sair do nível?',
      message: 'Se saíres agora, perdes o progresso deste nível.',
      child: _buildScreen(context),
    );
  }

  Widget _buildScreen(BuildContext context) {
    final nb = context.nb;
    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    final level = args?['level'];

    final String bossName = level?.bossName ?? 'Boss Supremo';
    final int levelNumber = level?.levelNumber ?? 5;
    final int livesRemaining = level?.bossLivesRemaining ?? 3;

    return NeoScaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: NeoCard(
                backgroundColor: nb.surface,
                borderColor: AppColors.accentCoral,
                borderWidth: 2.5,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ScaleTransition(
                      scale: _scaleAnimation,
                      child: const NeoPill(
                        label: 'ALERTA DE BOSS',
                        icon: Icons.warning_amber_rounded,
                        backgroundColor: AppColors.accentCoral,
                        textColor: AppColors.onBrightInk,
                        iconColor: AppColors.onBrightInk,
                        fontSize: 15,
                        padding: EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                      ),
                    ),
                    const SizedBox(height: 28),
                    SlideTransition(
                      position: _slideAnimation,
                      child: Container(
                        width: 132,
                        height: 132,
                        decoration: BoxDecoration(
                          color: AppColors.accentCoral,
                          shape: BoxShape.circle,
                          border: Border.all(color: nb.border, width: 3),
                          boxShadow: nb.cardShadow(),
                        ),
                        child: const Icon(
                          Icons.shield_rounded,
                          color: AppColors.onBrightInk,
                          size: 68,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    SlideTransition(
                      position: _slideAnimation,
                      child: Column(
                        children: [
                          Text(
                            bossName,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: nb.ink,
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          NeoPill(
                            label: 'Nível $levelNumber',
                            backgroundColor: nb.background,
                            textColor: nb.mutedInk,
                            tabularNumbers: true,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    SlideTransition(
                      position: _slideAnimation,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(3, (index) {
                          final active = index < livesRemaining;
                          return Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Icon(
                              active ? Icons.favorite_rounded : Icons.heart_broken_rounded,
                              color: active ? AppColors.accentCoral : nb.mutedInk.withValues(alpha: 0.4),
                              size: 36,
                            ),
                          );
                        }),
                      ),
                    ),
                    const SizedBox(height: 32),
                    SlideTransition(
                      position: _slideAnimation,
                      child: NeoButton(
                        label: 'INICIAR DUELO',
                        icon: Icons.flash_on_rounded,
                        variant: NeoButtonVariant.danger,
                        fullWidth: true,
                        height: 54,
                        fontSize: 16,
                        onPressed: () {
                          Navigator.pushReplacementNamed(
                            context,
                            '/solo-game',
                            arguments: {'levelNumber': levelNumber},
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
