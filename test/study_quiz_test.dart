import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:quizmaster_pro/models/study_quiz_model.dart';
import 'package:quizmaster_pro/services/study_quiz_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    StudyQuizService.activeUserId = '99';
  });

  group('CustomStudyQuiz Model Tests', () {
    test('Deve serializar e deserializar um CustomStudyQuiz e aceitar correctAnswer como string numérica', () {
      final jsonMap = {
        'id': 'quiz_test_1',
        'title': 'História de Portugal e Navegações',
        'description': 'Conteúdo de estudo sobre as rotas marítimas...',
        'sourceType': 'TEXT',
        'createdAt': '2026-08-04T12:00:00Z',
        'questionCount': 2,
        'crystalsCost': 5,
        'isShared': false,
        'questions': [
          {
            'id': 'q1',
            'questionText': 'Em que ano chegou Vasco da Gama à Índia?',
            'options': ['1498', '1500', '1492', '1512'],
            'correctAnswer': 0,
            'explanation': 'Vasco da Gama alcançou Calecute na Índia em maio de 1498.',
            'topic': 'Navegações Portuguesas',
          },
          {
            'id': 'q2',
            'questionText': 'Em que ano Cabral chegou ao Brasil?',
            'options': ['1498', '1499', '1500', '1502'],
            'correctAnswer': '2',
            'explanation': 'Chegou em abril de 1500.',
            'topic': 'Descobertas',
          },
        ],
      };

      final recovered = CustomStudyQuiz.fromJson(jsonMap);
      final roundTrip = CustomStudyQuiz.fromJson(recovered.toJson());

      expect(roundTrip.id, 'quiz_test_1');
      expect(roundTrip.questions.length, 2);
      expect(roundTrip.questions[0].correctAnswer, 0);
      expect(roundTrip.questions[1].correctAnswer, 2);
      expect(roundTrip.crystalsCost, 5);
    });
  });

  group('StudyQuizService HTTP Auth & Error Handling', () {
    test('generateQuiz envia Bearer token e guarda quiz real retornado pelo backend', () async {
      String? sentAuth;
      final mockClient = MockClient((request) async {
        sentAuth = request.headers['Authorization'];
        expect(request.url.path, '/api/study/generate-quiz');
        return http.Response(
          jsonEncode({
            'id': 'quiz_real_1',
            'title': 'Biologia Celular',
            'sourceType': 'TEXT',
            'questionCount': 1,
            'crystalsCost': 5,
            'summaryBullets': ['Mitocôndria produz ATP'],
            'flashcards': [
              {'id': 'fc_1', 'front': 'O que faz a mitocôndria?', 'back': 'Respiração celular e ATP.'}
            ],
            'questions': [
              {
                'id': 'sq_1',
                'questionText': 'Qual organela gera a maior parte do ATP?',
                'options': ['Lisossomo', 'Mitocôndria', 'Ribossomo', 'Golgi'],
                'correctAnswer': 1,
                'explanation': 'A fosforilação oxidativa ocorre na mitocôndria.',
                'hint': 'Usina energética.',
                'topic': 'Biologia',
                'difficulty': 'MEDIO',
              }
            ],
          }),
          201,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = StudyQuizService(
        client: mockClient,
        tokenProvider: () => 'jwt_token_123',
      );

      final quiz = await service.generateQuiz(
        title: 'Biologia Celular',
        content: 'Mitocôndrias produzem ATP na respiração celular.',
        questionCount: 1,
        difficulty: 'MEDIO',
        topic: 'Biologia',
        userId: '99',
      );

      expect(sentAuth, 'Bearer jwt_token_123');
      expect(quiz.id, 'quiz_real_1');
      expect(quiz.questions.length, 1);
      expect(quiz.questions.first.correctAnswer, 1);

      final saved = await service.getSavedQuizzes();
      expect(saved.any((q) => q.id == 'quiz_real_1'), isTrue);
    });

    test('generateQuiz lança StudyAiException em HTTP 503 HTML/vazio sem cair em gerador falso', () async {
      final mockClient = MockClient((request) async {
        return http.Response('<html>Service Unavailable</html>', 503);
      });

      final service = StudyQuizService(
        client: mockClient,
        tokenProvider: () => 'jwt_token_123',
      );

      await expectLater(
        () => service.generateQuiz(
          title: 'História',
          content: 'Revolução Francesa iniciou-se em 1789.',
          questionCount: 5,
          difficulty: 'MEDIO',
        ),
        throwsA(isA<StudyAiException>().having(
          (e) => e.message,
          'message',
          contains('indisponível'),
        )),
      );

      final saved = await service.getSavedQuizzes();
      expect(saved, isEmpty);
    });

    test('generateQuiz lança StudyAiException amigável em TimeoutException e HTTP 401', () async {
      final timeoutService = StudyQuizService(
        client: MockClient((_) async => throw TimeoutException('timeout')),
        tokenProvider: () => 'jwt_token_123',
      );

      await expectLater(
        () => timeoutService.generateQuiz(
          title: 'Física',
          content: 'Leis de Newton.',
          questionCount: 10,
          difficulty: 'MEDIO',
        ),
        throwsA(isA<StudyAiException>().having(
          (e) => e.message,
          'message',
          contains('demorou demasiado'),
        )),
      );

      final unauthService = StudyQuizService(
        client: MockClient((_) async => http.Response('', 401)),
        tokenProvider: () => null,
      );

      await expectLater(
        () => unauthService.generateQuiz(
          title: 'Física',
          content: 'Leis de Newton.',
          questionCount: 10,
          difficulty: 'MEDIO',
        ),
        throwsA(isA<StudyAiException>().having(
          (e) => e.message,
          'message',
          contains('sessão expirou'),
        )),
      );
    });

    test('recordScore envia Authorization Bearer token e atualiza bestScore local', () async {
      String? sentAuth;
      Map<String, dynamic>? sentBody;

      final mockClient = MockClient((request) async {
        if (request.url.path == '/api/study/record-score') {
          sentAuth = request.headers['Authorization'];
          sentBody = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(jsonEncode({'success': true, 'xpGained': 100}), 200);
        }
        return http.Response('{}', 404);
      });

      final service = StudyQuizService(
        client: mockClient,
        tokenProvider: () => 'meu_jwt_valido',
      );

      await service.saveQuiz(CustomStudyQuiz(
        id: 'quiz_score_1',
        title: 'Teste Score',
        description: '',
        sourceType: 'TEXT',
        createdAt: DateTime.now(),
        questionCount: 1,
        questions: const [],
      ));

      final synced = await service.recordScore(
        quizId: 'quiz_score_1',
        score: 480,
        correctCount: 4,
        userId: '99',
      );

      expect(synced, isTrue);
      expect(sentAuth, 'Bearer meu_jwt_valido');
      expect(sentBody?['userId'], 99);
      expect(sentBody?['score'], 480);

      final saved = await service.getSavedQuizzes();
      expect(saved.firstWhere((q) => q.id == 'quiz_score_1').bestScore, 480);
    });
  });
}
