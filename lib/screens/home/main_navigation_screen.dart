import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../widgets/core/app_bottom_nav_bar.dart';
import '../../widgets/core/exit_confirm_scope.dart';
import '../economy/quests_screen.dart';
import '../economy/store_screen.dart';
import '../profile/ranking_screen.dart';
import 'menu_screen.dart';

/// Navegação principal horizontal entre menu, ranking, loja e missões.
class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  late final PageController _pageController;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _selectPage(int index) {
    if (_currentIndex == index) return;
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  void _returnToMenu() {
    _pageController.animateToPage(
      0,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ExitConfirmScope(
      title: 'Sair do MeuQuiz+?',
      message: 'Tens a certeza que queres fechar a aplicação?',
      confirmLabel: 'Fechar app',
      cancelLabel: 'Ficar',
      icon: Icons.power_settings_new_rounded,
      onConfirm: () => SystemNavigator.pop(),
      onBack: _currentIndex == 0 ? null : _returnToMenu,
      child: Scaffold(
        body: PageView(
          controller: _pageController,
          physics: const PageScrollPhysics(),
          onPageChanged: (index) => setState(() => _currentIndex = index),
          children: const [
            MenuScreen(embedded: true),
            RankingScreen(embedded: true),
            StoreScreen(embedded: true),
            QuestsScreen(embedded: true),
          ],
        ),
        bottomNavigationBar: AppBottomNavBar(
          activeIndex: _currentIndex,
          onIndexChanged: _selectPage,
        ),
      ),
    );
  }
}
