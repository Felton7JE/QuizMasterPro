import 'dart:convert';
import 'dart:typed_data';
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
    StudyQuizService.activeUserId = '77';
  });

  group('Study AI Mode Model & PDF Upload Tests', () {
    test('CustomStudyQuestion and StudyFlashcard serialization works', () {
      const question = CustomStudyQuestion(
        id: 'q_1',
        questionText: 'Qual a função da mitocôndria?',
        options: ['Produzir ATP', 'Sintetizar lipídios', 'Digestão celular', 'Armazenar DNA'],
        correctAnswer: 0,
        explanation: 'A mitocôndria é a usina de energia da célula, responsável pela respiração celular.',
        hint: 'Pense em energia celular e ATP.',
        topic: 'Biologia',
        difficulty: 'MÉDIO',
      );

      const flashcard = StudyFlashcard(
        id: 'fc_1',
        front: 'O que é Mitocôndria?',
        back: 'Organela celular responsável pela produção de energia (ATP).',
        topic: 'Biologia',
      );

      final quiz = CustomStudyQuiz(
        id: 'quiz_test_1',
        title: 'Quiz de Biologia Celular',
        description: 'Gerado a partir do PDF de Citologia',
        sourceType: 'PDF',
        sourceFileName: 'citologia.pdf',
        createdAt: DateTime.now(),
        questionCount: 1,
        questions: [question],
        flashcards: [flashcard],
        summaryBullets: ['Mitocôndrias produzem ATP', 'DNA mitocondrial é materno'],
        bestScore: 100,
        isShared: true,
        shareCode: 'STUDY-12345',
      );

      final reconstructed = CustomStudyQuiz.fromJson(quiz.toJson());

      expect(reconstructed.id, equals('quiz_test_1'));
      expect(reconstructed.title, equals('Quiz de Biologia Celular'));
      expect(reconstructed.sourceType, equals('PDF'));
      expect(reconstructed.sourceFileName, equals('citologia.pdf'));
      expect(reconstructed.questions.length, equals(1));
      expect(reconstructed.questions.first.correctAnswer, equals(0));
      expect(reconstructed.flashcards.length, equals(1));
      expect(reconstructed.summaryBullets.length, equals(2));
      expect(reconstructed.shareCode, equals('STUDY-12345'));
    });

    test('generateQuizFromPdf envia Authorization Bearer e propaga erro real em falha', () async {
      String? sentAuth;
      final successClient = MockClient((request) async {
        sentAuth = request.headers['Authorization'];
        expect(request.url.path, '/api/study/upload-pdf');
        return http.Response(
          jsonEncode({
            'id': 'quiz_pdf_real',
            'title': 'Citologia PDF',
            'sourceType': 'PDF',
            'sourceFileName': 'citologia.pdf',
            'questionCount': 1,
            'questions': [
              {
                'id': 'sq_1',
                'questionText': 'Qual estrutura delimita a célula?',
                'options': ['Membrana plasmática', 'Núcleo', 'Mitocôndria', 'Ribossomo'],
                'correctAnswer': 0,
                'explanation': 'A membrana plasmática separa o meio intra e extracelular.',
              }
            ],
            'flashcards': [
              {'id': 'fc_1', 'front': 'Membrana plasmática', 'back': 'Bicamada fosfolipídica seletiva.'}
            ],
            'summaryBullets': ['Permeabilidade seletiva'],
          }),
          201,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = StudyQuizService(
        client: successClient,
        tokenProvider: () => 'pdf_jwt_token',
      );

      final quiz = await service.generateQuizFromPdf(
        fileBytes: Uint8List.fromList([0x25, 0x50, 0x44, 0x46]),
        fileName: 'citologia.pdf',
        title: 'Citologia PDF',
        questionCount: 1,
        difficulty: 'MEDIO',
        topic: 'Biologia',
        userId: '77',
      );

      expect(sentAuth, 'Bearer pdf_jwt_token');
      expect(quiz.id, 'quiz_pdf_real');
      expect(quiz.flashcards.first.id, 'fc_1');

      final failingService = StudyQuizService(
        client: MockClient((_) async => http.Response(jsonEncode({'error': 'Nenhum cristal foi cobrado.'}), 400)),
        tokenProvider: () => 'pdf_jwt_token',
      );

      await expectLater(
        () => failingService.generateQuizFromPdf(
          fileBytes: Uint8List.fromList([0x25, 0x50, 0x44, 0x46]),
          fileName: 'citologia.pdf',
          title: 'Citologia PDF',
          questionCount: 5,
          difficulty: 'MEDIO',
          userId: '77',
        ),
        throwsA(isA<StudyAiException>().having(
          (e) => e.message,
          'message',
          'Nenhum cristal foi cobrado.',
        )),
      );
    });
  });
}
