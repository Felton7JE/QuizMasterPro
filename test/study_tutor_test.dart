import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:quizmaster_pro/screens/study/study_tutor_sheet.dart';
import 'package:quizmaster_pro/services/study_quiz_service.dart';
import 'package:quizmaster_pro/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    StudyQuizService.activeUserId = '55';
  });

  group('StudyQuizService askTutor API', () {
    test('askTutor envia Bearer token, histórico e modo, e parseia reply + sugestões', () async {
      String? sentAuth;
      Map<String, dynamic>? sentBody;

      final client = MockClient((req) async {
        sentAuth = req.headers['Authorization'];
        sentBody = jsonDecode(req.body) as Map<String, dynamic>;
        expect(req.url.path, '/api/study/tutor/chat');
        return http.Response(
          jsonEncode({
            'reply': 'A derivada mede a taxa de variação instantânea. Que tal pensarmos na inclinação de uma rampa?',
            'followUpPrompts': ['Mostra um exemplo com velocidade', 'Qual a fórmula básica?'],
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = StudyQuizService(
        client: client,
        tokenProvider: () => 'tok_tutor_123',
      );

      final result = await service.askTutor(
        topic: 'Cálculo',
        contextText: 'Limites e Derivadas',
        userMessage: 'Não entendi o significado físico.',
        mode: 'EXPLAIN_SIMPLE',
        history: const [TutorChatMessage(role: 'user', content: 'Oi Tutor')],
        userId: '55',
      );

      expect(sentAuth, 'Bearer tok_tutor_123');
      expect(sentBody?['mode'], 'EXPLAIN_SIMPLE');
      expect((sentBody?['history'] as List).length, 1);
      expect(result.reply, contains('taxa de variação'));
      expect(result.followUpPrompts.length, 2);
    });

    test('askTutor lança StudyAiException quando servidor falha', () async {
      final service = StudyQuizService(
        client: MockClient((_) async => http.Response(
          jsonEncode({'error': 'Tutor IA temporariamente indisponível.'}),
          400,
          headers: {'content-type': 'application/json; charset=utf-8'},
        )),
        tokenProvider: () => 'tok',
      );

      await expectLater(
        () => service.askTutor(
          topic: 'Biologia',
          contextText: 'ATP',
          userMessage: 'Explica melhor.',
        ),
        throwsA(isA<StudyAiException>().having(
          (e) => e.message,
          'message',
          contains('indisponível'),
        )),
      );
    });
  });

  group('StudyTutorScreen Interactive Widget', () {
    testWidgets('Alterna modo pedagógico, envia mensagem e exibe resposta + sugestões do Tutor',
        (WidgetTester tester) async {
      String? capturedMode;
      final client = MockClient((req) async {
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        capturedMode = body['mode'] as String?;
        return http.Response(
          jsonEncode({
            'reply': 'Pense na mitocôndria como uma usina que transforma combustível em energia elétrica (ATP). O que a célula faria sem essa energia?',
            'followUpPrompts': ['Como a glicose entra nisso?', 'Testa-me agora'],
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = StudyQuizService(client: client, tokenProvider: () => 'tok_widget');

      await tester.pumpWidget(
        Provider<StudyQuizService>.value(
          value: service,
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const StudyTutorScreen(
              topic: 'Mitocôndrias',
              contextText: 'Respiração celular e síntese de ATP.',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tutor Guiado IA'), findsOneWidget);
      expect(find.text('Socrático'), findsOneWidget);
      expect(find.text('Mais Simples'), findsOneWidget);
      expect(find.text('Exemplos'), findsOneWidget);
      expect(find.text('Desafio'), findsOneWidget);

      await tester.tap(find.text('Exemplos'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Qual uma analogia simples?');
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pumpAndSettle();

      expect(capturedMode, 'EXAMPLE');
      expect(find.text('Qual uma analogia simples?'), findsOneWidget);
      expect(find.textContaining('usina que transforma combustível'), findsOneWidget);
      expect(find.text('Como a glicose entra nisso?'), findsOneWidget);
      expect(find.text('Testa-me agora'), findsOneWidget);
    });
  });
}
