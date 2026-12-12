import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:toastification/toastification.dart';
import 'package:quizmaster_pro/providers/core/theme_provider.dart';
import 'package:quizmaster_pro/theme/app_colors.dart';
import 'package:quizmaster_pro/theme/app_theme.dart';
import 'package:quizmaster_pro/theme/neo_brutal_theme.dart';
import 'package:quizmaster_pro/utils/format_utils.dart';
import 'package:quizmaster_pro/utils/snackbar_utils.dart';
import 'package:quizmaster_pro/widgets/neo/neo_widgets.dart';

void main() {
  group('ThemeProvider', () {
    test('defaults to dark mode and persists light/dark toggles', () async {
      SharedPreferences.setMockInitialValues({});
      final provider = ThemeProvider();
      await Future<void>.delayed(Duration.zero);

      expect(provider.themeMode, ThemeMode.dark);
      expect(provider.isDarkMode, isTrue);

      await provider.toggleTheme();
      expect(provider.themeMode, ThemeMode.light);
      expect(provider.isDarkMode, isFalse);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('app_theme_mode'), 'light');

      final restored = ThemeProvider();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(restored.themeMode, ThemeMode.light);
      expect(restored.isDarkMode, isFalse);
    });
  });

  group('FormatUtils', () {
    test('formats known and unknown category enums cleanly', () {
      expect(FormatUtils.formatCategory('POP_CULTURE'), 'Cultura Pop');
      expect(FormatUtils.formatCategory('MATH'), 'Matemática');
      expect(FormatUtils.formatCategory('WORLD_CUP'), 'World Cup');
      expect(FormatUtils.formatCategory(''), 'Geral');
    });

    test('masks email addresses for public ranking/lobby usernames', () {
      expect(
        FormatUtils.formatPublicUsername('joao.silva@gmail.com'),
        '@joao',
      );
      expect(FormatUtils.formatPublicUsername('PlayerOne'), 'PlayerOne');
      expect(FormatUtils.formatPublicUsername(''), 'Jogador');
      expect(FormatUtils.formatPublicUsername(null), 'Jogador');
    });
  });

  group('AppTheme & NeoBrutalTheme tokens', () {
    test('registers dual-theme extensions with zero-blur shadows', () {
      final light = AppTheme.light();
      final dark = AppTheme.dark();

      final nbLight = light.extension<NeoBrutalTheme>()!;
      final nbDark = dark.extension<NeoBrutalTheme>()!;

      expect(nbLight.isDark, isFalse);
      expect(nbLight.background, const Color(0xFFFAF8F5));
      expect(nbDark.isDark, isTrue);
      expect(nbDark.background, const Color(0xFF121217));

      expect(nbLight.cardShadow().single.blurRadius, 0);
      expect(nbDark.cardShadow().single.blurRadius, 0);
    });
  });

  group('Neo-Brutal core widgets', () {
    testWidgets('NeoButton fires callback and respects disabled state',
        (WidgetTester tester) async {
      var tapped = 0;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: NeoScaffold(
            appBar: const NeoAppBar(title: 'Teste Neo'),
            body: Column(
              children: [
                NeoButton(
                  label: 'Jogar Agora',
                  onPressed: () => tapped++,
                ),
                const NeoButton(
                  label: 'Desativado',
                  onPressed: null,
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Teste Neo'), findsOneWidget);
      await tester.tap(find.text('Jogar Agora'));
      await tester.pump();
      expect(tapped, 1);

      await tester.tap(find.text('Desativado'));
      await tester.pump();
      expect(tapped, 1);
    });

    testWidgets('NeoAnswerOption renders answer states and icons accurately',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: const NeoScaffold(
            body: Column(
              children: [
                NeoAnswerOption(
                  letter: 'A',
                  text: 'Resposta Correta',
                  state: NeoAnswerState.correct,
                ),
                NeoAnswerOption(
                  letter: 'B',
                  text: 'Resposta Errada',
                  state: NeoAnswerState.wrong,
                ),
                NeoAnswerOption(
                  letter: 'C',
                  text: 'Selecionada',
                  state: NeoAnswerState.selected,
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Resposta Correta'), findsOneWidget);
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
      expect(find.byIcon(Icons.close_rounded), findsOneWidget);
    });

    testWidgets('NeoStatRow and NeoSegmentedControl render and switch tabs',
        (WidgetTester tester) async {
      String selected = 'global';

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: StatefulBuilder(
            builder: (context, setState) {
              return NeoScaffold(
                body: Column(
                  children: [
                    const NeoStatRow(
                      items: [
                        NeoStatItem(label: 'Pontos', value: '1250'),
                        NeoStatItem(
                          label: 'Sequência',
                          value: '7',
                          valueColor: AppColors.accentPink,
                        ),
                      ],
                    ),
                    NeoSegmentedControl<String>(
                      selectedValue: selected,
                      items: const [
                        NeoSegmentItem(value: 'global', label: 'Global'),
                        NeoSegmentItem(value: 'weekly', label: 'Semanal'),
                      ],
                      onChanged: (v) => setState(() => selected = v),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      );

      expect(find.text('1250'), findsOneWidget);
      expect(find.text('7'), findsOneWidget);
      await tester.tap(find.text('Semanal'));
      await tester.pump();
      expect(selected, 'weekly');
    });

    testWidgets('core Neo widgets expose Semantics for Android TalkBack',
        (WidgetTester tester) async {
      final handle = tester.ensureSemantics();
      try {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: NeoScaffold(
              appBar: const NeoAppBar(title: 'Quiz Acessível'),
              body: Column(
                children: [
                  NeoButton(
                    label: 'Responder',
                    onPressed: () {},
                  ),
                  const NeoAnswerOption(
                    letter: 'A',
                    text: 'Lisboa',
                    state: NeoAnswerState.correct,
                  ),
                  const NeoPill(
                    label: '5d',
                    semanticLabel: 'Ofensiva: 5 dias',
                  ),
                ],
              ),
            ),
          ),
        );

        expect(find.bySemanticsLabel('Responder'), findsOneWidget);
        expect(find.bySemanticsLabel('Opção A: Lisboa, correta'), findsOneWidget);
        expect(find.bySemanticsLabel('Ofensiva: 5 dias'), findsOneWidget);
      } finally {
        handle.dispose();
      }
    });
  });

  group('AppSnackBar tactical notifications', () {
    testWidgets('displays success and error Neo toast cards cleanly',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ToastificationWrapper(
          child: MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: Builder(
                builder: (context) => Column(
                  children: [
                    ElevatedButton(
                      onPressed: () => AppSnackBar.showSuccess(
                        context,
                        'Operação concluída!',
                      ),
                      child: const Text('Trigger Success'),
                    ),
                    ElevatedButton(
                      onPressed: () => AppSnackBar.showError(
                        context,
                        'Erro na operação!',
                      ),
                      child: const Text('Trigger Error'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Trigger Success'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Operação concluída!'), findsOneWidget);

      await tester.tap(find.text('Trigger Error'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Erro na operação!'), findsOneWidget);

      // Limpa temporizadores internos do toastification antes do teardown do teste.
      toastification.dismissAll(delayForAnimation: false);
      await tester.pump();
      await tester.pump(const Duration(seconds: 5));
    });
  });
}
