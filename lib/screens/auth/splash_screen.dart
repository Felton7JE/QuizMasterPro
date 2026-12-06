import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../providers/core/auth_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../../utils/session_reset_helper.dart';
import '../../widgets/core/animated_splash.dart';
import '../../widgets/neo/neo_scaffold.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    await Future.delayed(const Duration(milliseconds: 3500));
    if (!mounted) return;

    final authProvider = context.read<AuthProvider>();
    final isLoggedIn = await authProvider.checkAndSilentLogin();
    if (!mounted) return;

    if (isLoggedIn) {
      final currentUser = authProvider.currentUser;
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
      Navigator.pushReplacementNamed(context, '/intro');
    }
  }

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    return NeoScaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const AnimatedSplash(size: 240),
            const SizedBox(height: 18),
            Container(
              width: 160,
              height: 10,
              decoration: BoxDecoration(
                color: nb.surface,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: nb.border, width: 1.6),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: const LinearProgressIndicator(
                  backgroundColor: Colors.transparent,
                  valueColor:
                      AlwaysStoppedAnimation<Color>(AppColors.accentMint),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
