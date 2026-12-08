import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:quizmaster_pro/models/study_quiz_model.dart';
import 'package:quizmaster_pro/providers/study/study_quiz_provider.dart';
import 'package:quizmaster_pro/screens/study/study_flashcards_screen.dart';
import 'package:quizmaster_pro/services/study_quiz_service.dart';
import 'package:quizmaster_pro/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    StudyQuizService.activeUserId = '55';
  });

  group('SM-2 Spaced Repetition Model Logic', () {
    test('applyReview progride intervalos ao dominar e reseta ao errar', () {
      final t0 = DateTime.utc(2026, 12, 8, 10, 0);
      const card = StudyFlashcard(
        id: 'fc_sm2',
        front: 'O que é Rubisco?',
        back: 'Enzima que fixa CO2 no ciclo de Calvin.',
      );

      final r1 = card.applyReview(FlashcardRating.mastered, now: t0);
      expect(r1.isMastered, isTrue);
      expect(r1.needsReview, isFalse);
      expect(r1.repetitions, 1);
      expect(r1.intervalDays, 1);
      expect(r1.nextReviewAt, t0.add(const Duration(days: 1)));
      expect(r1.isDue(now: t0.add(const Duration(hours: 12))), isFalse);
      expect(r1.isDue(now: t0.add(const Duration(days: 1))), isTrue);

      final r2 = r1.applyReview(FlashcardRating.mastered, now: t0.add(const Duration(days: 1)));
      expect(r2.repetitions, 2);
      expect(r2.intervalDays, 6);

      final r3 = r2.applyReview(FlashcardRating.mastered, now: t0.add(const Duration(days: 7)));
      expect(r3.repetitions, 3);
      expect(r3.intervalDays, greaterThan(6));

      final missed = r3.applyReview(FlashcardRating.missed, now: t0.add(const Duration(days: 10)));
      expect(missed.isMastered, isFalse);
      expect(missed.needsReview, isTrue);
      expect(missed.repetitions, 0);
      expect(missed.intervalDays, 0);
      expect(missed.isDue(now: t0.add(const Duration(days: 10))), isTrue);

      final roundTrip = StudyFlashcard.fromJson(missed.toJson());
      expect(roundTrip.needsReview, isTrue);
      expect(roundTrip.easeFactor, closeTo(missed.easeFactor, 0.001));
    });

    test('StudyQuizProvider.rateFlashcard persiste alteração em SharedPreferences', () async {
      final service = StudyQuizService(client: MockClient((_) async => http.Response('{}', 200)));
      await service.saveQuiz(CustomStudyQuiz(
        id: 'q_fc_persist',
        title: 'Bio',
        description: '',
        sourceType: 'TEXT',
        createdAt: DateTime.now(),
        questionCount: 0,
        flashcards: const [
          StudyFlashcard(id: 'c1', front: 'F1', back: 'B1'),
        ],
        questions: const [],
      ));

      final provider = StudyQuizProvider(service: service);
      await provider.loadQuizzes();
      await provider.rateFlashcard('q_fc_persist', 'c1', FlashcardRating.missed);

      final saved = await service.getSavedQuizzes();
      expect(saved.first.flashcards.first.needsReview, isTrue);
      expect(saved.first.flashcards.first.isMastered, isFalse);
    });
  });

  group('StudyFlashcardsScreen Active Study Widget', () {
    testWidgets('Vira cartão, mostra Errei/Difícil/Dominei e filtra Para Rever',
        (WidgetTester tester) async {
      final service = StudyQuizService(client: MockClient((_) async => http.Response('{}', 200)));
      final quiz = CustomStudyQuiz(
        id: 'deck_1',
        title: 'Biologia Celular',
        description: 'Revisão ativa.',
        sourceType: 'TEXT',
        createdAt: DateTime.now(),
        questionCount: 1,
        flashcards: const [
          StudyFlashcard(id: 'c1', front: 'Pergunta 1: ATP?', back: 'Energia celular.'),
          StudyFlashcard(id: 'c2', front: 'Pergunta 2: DNA?', back: 'Material genético.'),
        ],
        questions: const [
          CustomStudyQuestion(
            id: 'sq1',
            questionText: 'Q?',
            options: ['A', 'B', 'C', 'D'],
            correctAnswer: 0,
            explanation: 'Exp',
          ),
        ],
      );
      await service.saveQuiz(quiz);
      final provider = StudyQuizProvider(service: service);
      await provider.loadQuizzes();

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: provider,
          child: MaterialApp(
            theme: AppTheme.light(),
            home: StudyFlashcardsScreen(quiz: quiz),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Todos (2)'), findsOneWidget);
      expect(find.text('Para Rever (2)'), findsOneWidget);
      expect(find.text('Dominados (0)'), findsOneWidget);
      expect(find.text('Pergunta 1: ATP?'), findsOneWidget);

      await tester.tap(find.text('Virar Resposta'));
      await tester.pumpAndSettle();

      expect(find.text('Errei'), findsOneWidget);
      expect(find.text('Difícil'), findsOneWidget);
      expect(find.text('Dominei!'), findsOneWidget);

      // Marca cartão 1 como Dominei! -> Para Rever cai para 1 e Dominados vai para 1
      await tester.tap(find.text('Dominei!'));
      await tester.pumpAndSettle();

      expect(find.text('Para Rever (1)'), findsOneWidget);
      expect(find.text('Dominados (1)'), findsOneWidget);

      // Filtra apenas Dominados -> mostra Pergunta 1
      await tester.tap(find.text('Dominados (1)'));
      await tester.pumpAndSettle();
      expect(find.text('Pergunta 1: ATP?'), findsOneWidget);
    });
  });
}
