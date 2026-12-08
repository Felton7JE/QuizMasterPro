import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:quizmaster_pro/models/study_quiz_model.dart';
import 'package:quizmaster_pro/providers/study/study_quiz_provider.dart';
import 'package:quizmaster_pro/screens/study/study_guide_screen.dart';
import 'package:quizmaster_pro/screens/study/study_pdf_screen.dart';
import 'package:quizmaster_pro/services/study_quiz_service.dart';
import 'package:quizmaster_pro/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    StudyQuizService.activeUserId = '55';
  });

  group('Study Manuals Persistence', () {
    test('saveManual, getSavedManuals e deleteManual persistem por utilizador', () async {
      final service = StudyQuizService(client: MockClient((_) async => http.Response('{}', 200)));

      final manual = StudyManualItem(
        id: 'm_1',
        name: 'anatomia_cap1.pdf',
        path: '/storage/emulated/0/Download/anatomia_cap1.pdf',
        sizeBytes: 204800,
        addedAt: DateTime.parse('2026-12-08T10:00:00Z'),
      );

      await service.saveManual(manual);
      final loaded = await service.getSavedManuals();
      expect(loaded.length, 1);
      expect(loaded.first.name, 'anatomia_cap1.pdf');
      expect(loaded.first.sizeBytes, 204800);

      StudyQuizService.activeUserId = '88';
      expect(await service.getSavedManuals(), isEmpty);

      StudyQuizService.activeUserId = '55';
      await service.deleteManual('m_1');
      expect(await service.getSavedManuals(), isEmpty);
    });

    test('generateQuiz preserva sourceType PDF_SELECTION no payload', () async {
      Map<String, dynamic>? sentBody;
      final service = StudyQuizService(
        client: MockClient((req) async {
          sentBody = jsonDecode(req.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode({
              'id': 'q_sel_1',
              'title': 'Resumo: anatomia',
              'sourceType': 'PDF_SELECTION',
              'sourceFileName': 'anatomia.pdf',
              'questionCount': 1,
              'summaryBullets': ['Ponto chave 1', 'Ponto chave 2'],
              'flashcards': [
                {'id': 'fc_1', 'front': 'Frente', 'back': 'Verso'}
              ],
              'questions': [
                {
                  'id': 'sq_1',
                  'questionText': 'Pergunta?',
                  'options': ['A', 'B', 'C', 'D'],
                  'correctAnswer': 0,
                  'explanation': 'Exp.',
                }
              ],
            }),
            201,
          );
        }),
        tokenProvider: () => 'tok',
      );

      final quiz = await service.generateQuiz(
        title: 'Resumo: anatomia',
        content: 'Conteúdo selecionado do PDF.',
        questionCount: 5,
        difficulty: 'FÁCIL',
        sourceFileName: 'anatomia.pdf',
        sourceType: 'PDF_SELECTION',
        userId: '55',
      );

      expect(sentBody?['sourceType'], 'PDF_SELECTION');
      expect(sentBody?['userId'], 55);
      expect(quiz.sourceType, 'PDF_SELECTION');
      expect(quiz.summaryBullets.length, 2);
    });
  });

  group('StudyGuideScreen & StudyPdfScreen Widgets', () {
    testWidgets('StudyGuideScreen exibe resumo estruturado e prévia de flashcards',
        (WidgetTester tester) async {
      final quiz = CustomStudyQuiz(
        id: 'guide_1',
        title: 'Resumo: Citologia',
        description: 'Material extraído do manual de biologia.',
        sourceType: 'PDF',
        sourceFileName: 'apostila_biologia.pdf',
        createdAt: DateTime.now(),
        questionCount: 2,
        summaryBullets: const [
          'A membrana plasmática controla trocas celulares.',
          'Mitocôndrias geram ATP por fosforilação oxidativa.',
        ],
        flashcards: const [
          StudyFlashcard(
            id: 'fc_1',
            front: 'O que é osmose?',
            back: 'Passagem de água através de membrana semipermeável.',
          ),
        ],
        questions: const [
          CustomStudyQuestion(
            id: 'sq_1',
            questionText: 'Qual organela produz ATP?',
            options: ['Mitocôndria', 'Lisossomo', 'Golgi', 'Centríolo'],
            correctAnswer: 0,
            explanation: 'Mitocôndria é responsável pela respiração celular.',
          ),
        ],
      );

      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => StudyQuizProvider(
            service: StudyQuizService(
              client: MockClient((_) async => http.Response('{}', 200)),
            ),
          ),
          child: MaterialApp(
            theme: AppTheme.light(),
            home: StudyGuideScreen(quiz: quiz),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Guia de Estudo IA'), findsOneWidget);
      expect(find.text('PDF Completo'), findsOneWidget);
      expect(find.text('apostila_biologia.pdf'), findsOneWidget);
      expect(find.text('Resumo Estruturado'), findsOneWidget);
      expect(find.text('A membrana plasmática controla trocas celulares.'), findsOneWidget);
      expect(find.text('O que é osmose?'), findsOneWidget);
      expect(find.text('Flashcards'), findsNWidgets(2));
      expect(find.text('Fazer Quiz (1)'), findsNothing);
      expect(find.text('Fazer Quiz (2)'), findsOneWidget);
    });

    testWidgets('StudyPdfScreen exibe fallback seguro quando sem PDF',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const StudyPdfScreen(fileName: 'manual.pdf'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('manual.pdf'), findsOneWidget);
      expect(find.text('Nenhum PDF selecionado.'), findsOneWidget);
      expect(find.text('Quiz IA'), findsNothing);
    });
  });
}
