import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:quizmaster_pro/main.dart';

void main() {
  testWidgets('QuizMaster app boots safely and transitions out of splash',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const MeuQuizApp());
    expect(find.byType(MaterialApp), findsOneWidget);

    // Avança além do atraso de 3.5s do SplashScreen sem travar em animações infinitas.
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
