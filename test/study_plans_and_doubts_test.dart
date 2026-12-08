import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:quizmaster_pro/models/saved_doubt_model.dart';
import 'package:quizmaster_pro/screens/study/study_doubts_screen.dart';
import 'package:quizmaster_pro/services/study_quiz_service.dart';
import 'package:quizmaster_pro/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    StudyQuizService.activeUserId = '42';
  });

  group('StudyQuizService Doubts & StudyPlans API', () {
    test('getDoubts e deleteDoubt enviam Authorization Bearer e parseiam lista', () async {
      String? getAuth;
      String? deleteAuth;
      final client = MockClient((req) async {
        if (req.method == 'GET' && req.url.path == '/api/study/doubts/42') {
          getAuth = req.headers['Authorization'];
          return http.Response(
            jsonEncode([
              {
                'id': 7,
                'questionText': 'O que é mitose?',
                'options': ['Divisão equacional', 'Divisão reducional', 'Replicação viral', 'Transcrição'],
                'correctAnswer': 0,
                'explanation': 'Na mitose as células-filhas mantêm a ploidia.',
                'topic': 'Biologia',
                'difficulty': 'MEDIO',
                'createdAt': '2026-12-08T10:00:00Z',
              }
            ]),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (req.method == 'DELETE' && req.url.path == '/api/study/doubts/42/7') {
          deleteAuth = req.headers['Authorization'];
          return http.Response(
            jsonEncode({'success': true}),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        return http.Response('{}', 404);
      });

      final service = StudyQuizService(client: client, tokenProvider: () => 'tok_doubts');
      final list = await service.getDoubts(42);

      expect(getAuth, 'Bearer tok_doubts');
      expect(list.length, 1);
      expect(list.first.questionText, 'O que é mitose?');

      await service.deleteDoubt(42, 7);
      expect(deleteAuth, 'Bearer tok_doubts');
    });

    test('createStudyPlan envia objective no JSON e lança StudyAiException em 400', () async {
      Map<String, dynamic>? sentBody;
      final failClient = MockClient((req) async {
        sentBody = jsonDecode(req.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({'error': 'Não foi possível gerar o plano de estudo com IA no momento.'}),
          400,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = StudyQuizService(client: failClient, tokenProvider: () => 'tok_plan');

      await expectLater(
        () => service.createStudyPlan(
          userId: 42,
          topic: 'Direito Penal',
          durationDays: 7,
          objective: 'Revisão para exame nacional',
        ),
        throwsA(isA<StudyAiException>().having(
          (e) => e.message,
          'message',
          contains('plano de estudo com IA'),
        )),
      );

      expect(sentBody?['objective'], 'Revisão para exame nacional');
      expect(sentBody?['durationDays'], 7);
    });
  });

  group('StudyDoubtsScreen Widget', () {
    testWidgets('Exibe dúvidas guardadas, explicação e filtra por tópico', (WidgetTester tester) async {
      final doubts = [
        SavedDoubt(
          id: 1,
          questionText: 'Qual o papel da Rubisco?',
          options: const ['Fixar CO2', 'Gerar O2', 'Degradar glicose', 'Sintetizar lipídios'],
          correctAnswer: 0,
          explanation: 'Fixa CO2 no ciclo de Calvin.',
          topic: 'Biologia',
          difficulty: 'MEDIO',
          createdAt: DateTime.now(),
        ),
        SavedDoubt(
          id: 2,
          questionText: 'Em que ano caiu a Bastilha?',
          options: const ['1789', '1815', '1776', '1804'],
          correctAnswer: 0,
          explanation: 'Marco inicial da Revolução Francesa em 14 de julho de 1789.',
          topic: 'História',
          difficulty: 'FACIL',
          createdAt: DateTime.now(),
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: StudyDoubtsScreen(initialDoubts: doubts),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Caderno de Dúvidas'), findsOneWidget);
      expect(find.text('Treinar (2)'), findsOneWidget);
      expect(find.text('Qual o papel da Rubisco?'), findsOneWidget);
      expect(find.text('Em que ano caiu a Bastilha?'), findsOneWidget);
      expect(find.text('Resposta certa: Fixar CO2'), findsOneWidget);

      await tester.tap(find.text('Biologia').first);
      await tester.pumpAndSettle();

      expect(find.text('Treinar (1)'), findsOneWidget);
      expect(find.text('Qual o papel da Rubisco?'), findsOneWidget);
      expect(find.text('Em que ano caiu a Bastilha?'), findsNothing);
    });

    testWidgets('Exibe estado vazio quando não há dúvidas guardadas', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const StudyDoubtsScreen(initialDoubts: []),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Caderno de Dúvidas vazio'), findsOneWidget);
    });
  });
}
