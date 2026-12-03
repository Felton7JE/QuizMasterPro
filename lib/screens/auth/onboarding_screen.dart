import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../../widgets/core/app_logo_text.dart';
import '../../widgets/neo/neo_widgets.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<Map<String, dynamic>> _slides = [
    {
      'title': 'Bem-vindo ao',
      'subtitle': 'MeuQuiz+',
      'tag': 'ARENA DE CONHECIMENTO',
      'description':
          'Testa a tua mente, completa missões diárias, sobe no pódio e mostra quem domina cada tema.',
      'icon': Icons.emoji_events_rounded,
      'color': AppColors.accentGold,
    },
    {
      'title': 'Aventura Solo &',
      'subtitle': 'Estudo com IA',
      'tag': 'JORNADA + FLASHCARDS',
      'description':
          'Avança no mapa enfrentando bosses ou envia resumos e PDFs para gerar flashcards e quizzes.',
      'icon': Icons.map_rounded,
      'color': AppColors.accentMint,
    },
    {
      'title': 'Duelos ao Vivo &',
      'subtitle': 'Salas com Amigos',
      'tag': '1V1 · EQUIPA · ARENA',
      'description':
          'Cria salas com código PIN, desafia amigos em 1v1 ou participa de partidas simultâneas até 20 pessoas.',
      'icon': Icons.public_rounded,
      'color': AppColors.accentSky,
    },
    {
      'title': 'Coleciona Selos,',
      'subtitle': 'Moedas & VIP',
      'tag': 'PERSONALIZAÇÃO',
      'description':
          'Desbloqueia avatares, títulos e molduras na Loja e ativa o Passe da Temporada.',
      'icon': Icons.storefront_rounded,
      'color': AppColors.accentPink,
    },
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _finishOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('has_seen_tutorial', true);
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, '/menu');
  }

  void _nextPage() {
    if (_currentPage < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    } else {
      _finishOnboarding();
    }
  }

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final activeColor = _slides[_currentPage]['color'] as Color;

    return NeoScaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const AppLogoText(fontSize: 18),
                  NeoPill(
                    label: 'Pular',
                    onTap: _finishOnboarding,
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                onPageChanged: (index) => setState(() => _currentPage = index),
                itemCount: _slides.length,
                itemBuilder: (context, index) {
                  final slide = _slides[index];
                  final color = slide['color'] as Color;
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 16,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        NeoCard(
                          backgroundColor: color,
                          borderRadius: 26,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 28,
                            vertical: 34,
                          ),
                          child: Column(
                            children: [
                              Container(
                                width: 92,
                                height: 92,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(
                                    color: AppColors.onBrightInk,
                                    width: 2,
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: AppColors.onBrightInk,
                                      offset: Offset(3, 4),
                                      blurRadius: 0,
                                    ),
                                  ],
                                ),
                                child: Icon(
                                  slide['icon'] as IconData,
                                  size: 48,
                                  color: AppColors.onBrightInk,
                                ),
                              ),
                              const SizedBox(height: 18),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: AppColors.onBrightInk,
                                    width: 1.5,
                                  ),
                                ),
                                child: Text(
                                  slide['tag'] as String,
                                  style: const TextStyle(
                                    color: AppColors.onBrightInk,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 30),
                        Text(
                          slide['title'] as String,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: nb.mutedInk,
                          ),
                        ),
                        const SizedBox(height: 4),
                        if (index == 0)
                          const AppLogoText(
                            fontSize: 28,
                            textAlign: TextAlign.center,
                          )
                        else
                          Text(
                            slide['subtitle'] as String,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w900,
                              color: nb.ink,
                              letterSpacing: -0.5,
                            ),
                          ),
                        const SizedBox(height: 14),
                        Text(
                          slide['description'] as String,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14.5,
                            color: nb.mutedInk,
                            fontWeight: FontWeight.w600,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: List.generate(
                      _slides.length,
                      (index) => AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        margin: const EdgeInsets.only(right: 6),
                        height: 10,
                        width: _currentPage == index ? 26 : 10,
                        decoration: BoxDecoration(
                          color: _currentPage == index
                              ? activeColor
                              : nb.surfaceAlt,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: nb.border, width: 1.5),
                        ),
                      ),
                    ),
                  ),
                  NeoButton(
                    label: _currentPage == _slides.length - 1
                        ? 'COMEÇAR →'
                        : 'PRÓXIMO →',
                    variant: NeoButtonVariant.primary,
                    onPressed: _nextPage,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
