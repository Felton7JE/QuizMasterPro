import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../theme/neo_brutal_theme.dart';
import '../../widgets/core/app_logo_text.dart';
import '../../widgets/game/category_card.dart';
import '../../widgets/game/feature_card.dart';
import '../../widgets/neo/neo_widgets.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final nb = context.nb;
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 600;

    return NeoScaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: isSmallScreen ? 18 : 36,
            vertical: 16,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: AppLogoText(fontSize: isSmallScreen ? 20 : 24),
                    ),
                  ),
                  const SizedBox(width: 8),
                  NeoPill(
                    label: 'Entrar',
                    icon: Icons.play_arrow_rounded,
                    backgroundColor: AppColors.accentGold,
                    textColor: AppColors.onBrightInk,
                    iconColor: AppColors.onBrightInk,
                    onTap: () => Navigator.pushNamed(context, '/login'),
                  ),
                ],
              ),
              SizedBox(height: isSmallScreen ? 28 : 44),
              NeoCard(
                backgroundColor: nb.heroBg,
                padding: EdgeInsets.all(isSmallScreen ? 22 : 30),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.accentGold,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: AppColors.onBrightInk,
                          width: 1.5,
                        ),
                      ),
                      child: const Text(
                        'QUIZ SOLO E ONLINE',
                        style: TextStyle(
                          color: AppColors.onBrightInk,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.7,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Desafie Seus Amigos no Meu Quiz +',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: isSmallScreen ? 26 : 38,
                        fontWeight: FontWeight.w900,
                        color: nb.ink,
                        height: 1.12,
                        letterSpacing: -0.6,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Crie salas com código, jogue em equipe ou estude com seus PDFs.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: isSmallScreen ? 14 : 16,
                        color: nb.mutedInk,
                        fontWeight: FontWeight.w600,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 22),
                    NeoButton(
                      fullWidth: isSmallScreen,
                      height: 52,
                      variant: NeoButtonVariant.primary,
                      icon: Icons.play_arrow_rounded,
                      label: 'COMEÇAR A JOGAR →',
                      onPressed: () => Navigator.pushNamed(context, '/login'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              Text(
                'Por que jogar no MeuQuiz+',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: nb.ink,
                ),
              ),
              const SizedBox(height: 12),
              if (isSmallScreen) ...[
                const FeatureCard(
                  icon: Icons.group_rounded,
                  accentColor: AppColors.accentPink,
                  title: 'Multiplayer ao Vivo',
                  description:
                      'Duelos 1v1, Equipes ou Salas estilo Kahoot com até 20 jogadores.',
                ),
                const SizedBox(height: 12),
                const FeatureCard(
                  icon: Icons.school_rounded,
                  accentColor: AppColors.accentMint,
                  title: 'Modo Estudo',
                  description:
                      'Use seus PDFs e resumos para montar quizzes e flashcards.',
                ),
                const SizedBox(height: 12),
                const FeatureCard(
                  icon: Icons.emoji_events_rounded,
                  accentColor: AppColors.accentSky,
                  title: 'Temporadas & Chefes',
                  description:
                      'Avance nos mapas temáticos e libere selos no Passe.',
                ),
              ] else
                const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: FeatureCard(
                        icon: Icons.group_rounded,
                        accentColor: AppColors.accentPink,
                        title: 'Multiplayer ao Vivo',
                        description:
                            'Duelos 1v1, Equipas ou Salas estilo Kahoot até 20 pessoas.',
                      ),
                    ),
                    SizedBox(width: 14),
                    Expanded(
                      child: FeatureCard(
                        icon: Icons.school_rounded,
                        accentColor: AppColors.accentMint,
                        title: 'Estudo Inteligente',
                        description:
                            'Transforme PDFs em quizzes e flashcards em segundos.',
                      ),
                    ),
                    SizedBox(width: 14),
                    Expanded(
                      child: FeatureCard(
                        icon: Icons.emoji_events_rounded,
                        accentColor: AppColors.accentSky,
                        title: 'Temporadas & Bosses',
                        description:
                            'Mapas temáticos com chefes e selos colecionáveis.',
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 28),
              Text(
                'Modos Principais',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: nb.ink,
                ),
              ),
              const SizedBox(height: 12),
              CategoryCard(
                title: 'Solo & Temporadas',
                subtitle: 'Aventura, Bosses, Sobrevivência e Modo Livre',
                icon: Icons.person_rounded,
                gradient: const [AppColors.accentGold, AppColors.accentGold],
                onTap: () => Navigator.pushNamed(context, '/login'),
              ),
              const SizedBox(height: 12),
              CategoryCard(
                title: 'Online & Salas',
                subtitle: 'Desafie amigos em 1v1, Equipe ou Arena',
                icon: Icons.public_rounded,
                gradient: const [AppColors.accentSky, AppColors.accentSky],
                onTap: () => Navigator.pushNamed(context, '/login'),
              ),
              const SizedBox(height: 12),
              CategoryCard(
                title: 'Estudo com IA',
                subtitle: 'Gere quizzes e flashcards usando PDFs',
                icon: Icons.school_rounded,
                gradient: const [AppColors.accentMint, AppColors.accentMint],
                onTap: () => Navigator.pushNamed(context, '/login'),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
