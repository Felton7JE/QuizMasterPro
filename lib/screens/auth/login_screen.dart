import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../providers/core/auth_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../../utils/session_reset_helper.dart';
import '../../utils/snackbar_utils.dart';
import '../../widgets/core/meu_quiz_logo_text.dart';
import '../../widgets/neo/neo_widgets.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  Future<void> _handleGoogleLogin() async {
    final authProvider = context.read<AuthProvider>();
    final success = await authProvider.loginWithGoogle();

    if (!mounted) return;
    if (success) {
      final currentUser = authProvider.currentUser;
      await SessionResetHelper.clearAllUserCaches(context, resetTutorialFlag: false);
      if (!mounted) return;
      if (currentUser != null) {
        await SessionResetHelper.bindActiveUser(context, currentUser.id);
      }
      if (!mounted) return;
      final prefs = await SharedPreferences.getInstance();
      final hasSeenTutorial = prefs.getBool('has_seen_tutorial') ?? false;
      if (!mounted) return;

      if (currentUser != null && currentUser.username.contains('@')) {
        Navigator.pushReplacementNamed(context, '/nickname_setup');
      } else if (!hasSeenTutorial) {
        Navigator.pushReplacementNamed(context, '/onboarding');
      } else {
        Navigator.pushReplacementNamed(context, '/menu');
      }
    } else {
      AppSnackBar.showError(context, authProvider.error ?? 'Erro ao entrar.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;

    return NeoScaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: NeoCard(
                      backgroundColor: AppColors.accentGold,
                      borderRadius: 24,
                      padding: const EdgeInsets.all(16),
                      child: Image.asset(
                        'assets/logo.png',
                        height: 76,
                        width: 76,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Center(child: MeuQuizLogoText(fontSize: 30)),
                  const SizedBox(height: 8),
                  Text(
                    'Entre para salvar sua ofensiva, nível, coleção de selos e ranking.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: nb.mutedInk,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 28),
                  NeoCard(
                    backgroundColor: nb.heroBg,
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'ACESSO RÁPIDO',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.8,
                            color: nb.mutedInk,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Consumer<AuthProvider>(
                          builder: (context, authProvider, _) {
                            return NeoButton(
                              fullWidth: true,
                              height: 54,
                              variant: NeoButtonVariant.surface,
                              icon: Icons.g_mobiledata_rounded,
                              label: 'Continuar com Google',
                              isLoading: authProvider.isLoading,
                              onPressed: authProvider.isLoading
                                  ? null
                                  : _handleGoogleLogin,
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Consumer<AuthProvider>(
                    builder: (context, authProvider, _) {
                      if (authProvider.error == null) {
                        return const SizedBox.shrink();
                      }
                      return NeoCard(
                        backgroundColor: nb.pillPink,
                        borderColor: AppColors.accentCoral,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.error_outline_rounded,
                              color: AppColors.accentCoral,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                authProvider.error!,
                                style: TextStyle(
                                  color: nb.ink,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: authProvider.clearError,
                              icon: Icon(Icons.close_rounded, color: nb.ink),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
