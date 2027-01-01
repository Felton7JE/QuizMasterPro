import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_config.dart';
import '../models/study_quiz_model.dart';
import '../models/saved_doubt_model.dart';
import '../models/study_plan_model.dart';
import './api_service.dart';

class StudyAiException implements Exception {
  final String message;

  const StudyAiException(this.message);

  @override
  String toString() => message;
}

class StudyQuizService {
  static const String _storageKey = 'saved_study_quizzes_v2';
  static const String _manualsStorageKey = 'saved_study_manuals_v1';
  static String? activeUserId;

  String get _currentStorageKey =>
      (activeUserId != null && activeUserId!.isNotEmpty)
          ? '${_storageKey}_user_$activeUserId'
          : _storageKey;

  String get _currentManualsStorageKey =>
      (activeUserId != null && activeUserId!.isNotEmpty)
          ? '${_manualsStorageKey}_user_$activeUserId'
          : _manualsStorageKey;

  final http.Client _client;
  final String? Function() _tokenProvider;

  StudyQuizService({
    http.Client? client,
    String? Function()? tokenProvider,
  })  : _client = client ?? http.Client(),
        _tokenProvider = tokenProvider ?? (() => ApiService.token);

  Map<String, String> _authHeaders({bool jsonBody = false}) {
    final token = _tokenProvider();
    return {
      if (jsonBody) 'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  String _extractErrorMessage(http.Response response, String fallback) {
    try {
      if (response.bodyBytes.isNotEmpty) {
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        if (decoded is Map<String, dynamic>) {
          final error = decoded['error']?.toString().trim();
          if (error != null && error.isNotEmpty) return error;
          final msg = decoded['message']?.toString().trim();
          if (msg != null && msg.isNotEmpty) return msg;
        }
      }
    } catch (_) {
      // Corpo não-JSON (ex: HTML 502/503 do proxy) cai para fallback amigável.
    }
    return fallback;
  }

  Future<CustomStudyQuiz> _executeQuizRequest(
    Future<http.Response> Function() requestFn, {
    required Duration timeout,
  }) async {
    try {
      final response = await requestFn().timeout(timeout);
      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
        final quiz = CustomStudyQuiz.fromJson(data);
        if (quiz.questions.isEmpty) {
          throw const StudyAiException(
            'A IA não conseguiu gerar questões válidas para este conteúdo. Tenta reformular ou colar mais detalhes.',
          );
        }
        await saveQuiz(quiz);
        return quiz;
      }

      if (response.statusCode == 401 || response.statusCode == 403) {
        throw const StudyAiException(
          'A tua sessão expirou. Inicia sessão novamente para gerar quizzes com IA.',
        );
      }

      if (response.statusCode == 429) {
        throw const StudyAiException(
          'O serviço de IA atingiu o limite temporário de pedidos. Aguarda alguns segundos e tenta novamente.',
        );
      }

      final serverMsg = _extractErrorMessage(
        response,
        response.statusCode >= 500
            ? 'O servidor de IA está temporariamente indisponível (${response.statusCode}). Tenta novamente em instantes.'
            : 'Não foi possível gerar o quiz (${response.statusCode}).',
      );
      throw StudyAiException(serverMsg);
    } on StudyAiException {
      rethrow;
    } on TimeoutException {
      throw const StudyAiException(
        'A geração demorou demasiado a responder. Tenta novamente ou reduz a quantidade de questões.',
      );
    } on SocketException {
      throw const StudyAiException(
        'Sem ligação ao servidor. Verifica a tua internet e tenta novamente.',
      );
    } on http.ClientException {
      throw const StudyAiException(
        'Falha na ligação com o servidor de estudo. Tenta novamente.',
      );
    } catch (e) {
      throw StudyAiException(
        'Não foi possível concluir a geração com IA: ${e.toString().replaceAll('Exception: ', '')}',
      );
    }
  }

  /// Gera um Quiz a partir do upload de arquivo PDF
  Future<CustomStudyQuiz> generateQuizFromPdf({
    required Uint8List fileBytes,
    required String fileName,
    required String title,
    required int questionCount,
    required String difficulty,
    String? topic,
    String? userId,
  }) async {
    return _executeQuizRequest(
      () async {
        final uri = Uri.parse('${AppConfig.baseUrl}/api/study/upload-pdf');
        final request = http.MultipartRequest('POST', uri);

        final token = _tokenProvider();
        if (token != null && token.isNotEmpty) {
          request.headers['Authorization'] = 'Bearer $token';
        }
        request.headers['Accept'] = 'application/json';

        request.files.add(
          http.MultipartFile.fromBytes(
            'file',
            fileBytes,
            filename: fileName,
          ),
        );

        request.fields['title'] = title;
        request.fields['topic'] = topic ?? 'Geral';
        request.fields['difficulty'] = difficulty;
        request.fields['questionCount'] = questionCount.toString();
        if (userId != null) {
          request.fields['userId'] = userId;
        }

        final streamedResponse = await _client.send(request);
        return http.Response.fromStream(streamedResponse);
      },
      timeout: const Duration(seconds: 45),
    );
  }

  /// Gera um Quiz a partir de conteúdo textual ou Tema Livre
  Future<CustomStudyQuiz> generateQuiz({
    required String title,
    required String content,
    required int questionCount,
    required String difficulty,
    String? topic,
    String? sourceFileName,
    String? sourceType,
    String? userId,
  }) async {
    return _executeQuizRequest(
      () => _client.post(
        Uri.parse('${AppConfig.baseUrl}/api/study/generate-quiz'),
        headers: _authHeaders(jsonBody: true),
        body: jsonEncode({
          'title': title,
          'content': content,
          'questionCount': questionCount,
          'difficulty': difficulty,
          'topic': topic ?? 'Geral',
          'sourceFileName': sourceFileName,
          'sourceType': sourceType ?? (sourceFileName != null ? 'PDF' : 'TEXT'),
          'userId': userId != null ? int.tryParse(userId) : null,
        }),
      ),
      timeout: const Duration(seconds: 40),
    );
  }

  /// Consome 10 de energia para iniciar um quiz de estudo no backend
  Future<bool> consumeStudyEnergy(String userId) async {
    try {
      final uri = Uri.parse('${AppConfig.baseUrl}/api/study/consume-energy');
      final response = await _client.post(
        uri,
        headers: _authHeaders(jsonBody: true),
        body: jsonEncode({'userId': int.tryParse(userId)}),
      ).timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        return true;
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Erro ao consumir energia de estudo: $e');
      }
    }
    return false;
  }

  /// Busca quiz compartilhado pelo código (ex: STUDY-48201)
  Future<CustomStudyQuiz?> fetchSharedQuiz(String code) async {
    try {
      final cleanCode = code.trim().toUpperCase();
      final uri = Uri.parse('${AppConfig.baseUrl}/api/study/shared/$cleanCode');
      final response = await _client.get(
        uri,
        headers: _authHeaders(),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
        final quiz = CustomStudyQuiz.fromJson(data);
        await saveQuiz(quiz);
        return quiz;
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Erro ao buscar quiz compartilhado: $e');
      }
    }

    // Procura localmente se existir
    final localList = await getSavedQuizzes();
    try {
      return localList.firstWhere((q) => q.shareCode?.toUpperCase() == code.trim().toUpperCase());
    } catch (_) {
      return null;
    }
  }

  /// Registra a pontuação e ganho de recompensas no cache local e no backend autenticado
  Future<bool> recordScore({
    required String quizId,
    required int score,
    required int correctCount,
    int? totalQuestions,
    String? shareCode,
    String? userId,
  }) async {
    // 1. Atualiza no cache local
    final list = await getSavedQuizzes();
    final idx = list.indexWhere((q) => q.id == quizId);
    if (idx != -1) {
      final existing = list[idx];
      final currentBest = existing.bestScore ?? 0;
      if (score > currentBest) {
        list[idx] = existing.copyWith(bestScore: score);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_currentStorageKey, CustomStudyQuiz.encodeList(list));
      }
    }

    // 2. Notifica o backend com Bearer token
    if (userId != null) {
      try {
        final uri = Uri.parse('${AppConfig.baseUrl}/api/study/record-score');
        final response = await _client.post(
          uri,
          headers: _authHeaders(jsonBody: true),
          body: jsonEncode({
            'userId': int.tryParse(userId),
            'quizId': quizId,
            'score': score,
            'correctCount': correctCount,
            if (totalQuestions != null) 'totalQuestions': totalQuestions,
            if (shareCode != null && shareCode.isNotEmpty)
              'shareCode': shareCode,
          }),
        ).timeout(const Duration(seconds: 8));
        if (response.statusCode == 200) {
          return true;
        }
        if (kDebugMode) {
          debugPrint('Falha ao registar score de estudo: HTTP ${response.statusCode}');
        }
      } catch (e) {
        if (kDebugMode) {
          debugPrint('Erro ao registar score de estudo: $e');
        }
      }
    }
    return false;
  }

  /// Busca o ranking dos jogadores de um quiz partilhado
  Future<List<Map<String, dynamic>>> getSharedQuizRanking(
      String shareCode) async {
    final cleanCode = shareCode.trim().toUpperCase();
    if (cleanCode.isEmpty) return [];

    try {
      final uri = Uri.parse(
          '${AppConfig.baseUrl}/api/study/shared/$cleanCode/ranking');
      final response = await _client
          .get(uri, headers: _authHeaders())
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is List) {
          return decoded
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Erro ao carregar ranking do quiz partilhado: $e');
      }
    }
    return [];
  }

  // ─────────────────────────────────────────────────────────────────────────
  // PERSISTÊNCIA LOCAL (SharedPreferences)
  // ─────────────────────────────────────────────────────────────────────────

  Future<List<CustomStudyQuiz>> getSavedQuizzes() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = prefs.getString(_currentStorageKey);
      if (data == null || data.isEmpty) return [];
      return CustomStudyQuiz.decodeList(data);
    } catch (_) {
      return [];
    }
  }

  Future<void> saveQuiz(CustomStudyQuiz quiz) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = await getSavedQuizzes();
      final index = list.indexWhere((q) => q.id == quiz.id);

      if (index >= 0) {
        list[index] = quiz;
      } else {
        list.insert(0, quiz);
      }

      await prefs.setString(_currentStorageKey, CustomStudyQuiz.encodeList(list));
    } catch (_) {}
  }

  Future<void> deleteQuiz(String id) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = await getSavedQuizzes();
      list.removeWhere((q) => q.id == id);
      await prefs.setString(_currentStorageKey, CustomStudyQuiz.encodeList(list));
    } catch (_) {}
  }

  static Future<void> clearLegacyStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_storageKey);
    } catch (_) {}
  }

  // ─────────────────────────────────────────────────────────────────────────
  // PERSISTÊNCIA LOCAL DE MANUAIS PDF
  // ─────────────────────────────────────────────────────────────────────────

  Future<List<StudyManualItem>> getSavedManuals() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_currentManualsStorageKey);
      if (raw == null || raw.isEmpty) return [];
      return StudyManualItem.decodeList(raw);
    } catch (_) {
      return [];
    }
  }

  Future<void> saveManual(StudyManualItem manual) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = await getSavedManuals();
      final idx = list.indexWhere((m) => m.id == manual.id);
      if (idx >= 0) {
        list[idx] = manual;
      } else {
        list.insert(0, manual);
      }
      await prefs.setString(_currentManualsStorageKey, StudyManualItem.encodeList(list));
    } catch (_) {}
  }

  Future<void> deleteManual(String id) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = await getSavedManuals();
      list.removeWhere((m) => m.id == id);
      await prefs.setString(_currentManualsStorageKey, StudyManualItem.encodeList(list));
    } catch (_) {}
  }

  // ─────────────────────────────────────────────────────────────────────────
  // GESTÃO DE DÚVIDAS / CADERNO DE ERROS
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> saveDoubt({
    required int userId,
    required String questionText,
    required List<String> options,
    required int correctAnswer,
    required String explanation,
    required String topic,
    required String difficulty,
  }) async {
    final uri = Uri.parse('${AppConfig.baseUrl}/api/study/doubts');
    final response = await _client.post(
      uri,
      headers: _authHeaders(jsonBody: true),
      body: jsonEncode({
        'userId': userId,
        'questionText': questionText,
        'options': options,
        'correctAnswer': correctAnswer,
        'explanation': explanation,
        'topic': topic,
        'difficulty': difficulty,
      }),
    ).timeout(const Duration(seconds: 15));

    if (response.statusCode != 201) {
      throw StudyAiException(_extractErrorMessage(response, 'Erro ao guardar dúvida.'));
    }
  }

  Future<List<SavedDoubt>> getDoubts(int userId) async {
    final uri = Uri.parse('${AppConfig.baseUrl}/api/study/doubts/$userId');
    final response = await _client.get(
      uri,
      headers: _authHeaders(),
    ).timeout(const Duration(seconds: 15));

    if (response.statusCode == 200) {
      final data = jsonDecode(utf8.decode(response.bodyBytes)) as List<dynamic>;
      return data.map((json) => SavedDoubt.fromJson(json)).toList();
    } else {
      throw StudyAiException(_extractErrorMessage(response, 'Erro ao carregar dúvidas.'));
    }
  }

  Future<void> deleteDoubt(int userId, int doubtId) async {
    final uri = Uri.parse('${AppConfig.baseUrl}/api/study/doubts/$userId/$doubtId');
    final response = await _client.delete(
      uri,
      headers: _authHeaders(),
    ).timeout(const Duration(seconds: 15));

    if (response.statusCode != 200) {
      throw StudyAiException(_extractErrorMessage(response, 'Erro ao apagar dúvida.'));
    }
  }

  // ==========================================
  // Study Plans API Methods
  // ==========================================

  Future<StudyPlan> createStudyPlan({
    required int userId,
    required String topic,
    required int durationDays,
    String objective = '',
  }) async {
    final uri = Uri.parse('${AppConfig.baseUrl}/api/study/plans');
    final response = await _client.post(
      uri,
      headers: _authHeaders(jsonBody: true),
      body: jsonEncode({
        'userId': userId,
        'topic': topic,
        'durationDays': durationDays,
        'objective': objective,
      }),
    ).timeout(const Duration(seconds: 45));

    if (response.statusCode == 201) {
      final data = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      return StudyPlan.fromJson(data);
    } else {
      throw StudyAiException(_extractErrorMessage(response, 'Erro ao gerar o plano de estudo.'));
    }
  }

  Future<List<StudyPlan>> getUserStudyPlans(int userId) async {
    final uri = Uri.parse('${AppConfig.baseUrl}/api/study/plans/user/$userId');
    final response = await _client.get(
      uri,
      headers: _authHeaders(),
    ).timeout(const Duration(seconds: 15));

    if (response.statusCode == 200) {
      final data = jsonDecode(utf8.decode(response.bodyBytes)) as List<dynamic>;
      return data.map((json) => StudyPlan.fromJson(json)).toList();
    } else {
      throw StudyAiException(_extractErrorMessage(response, 'Erro ao carregar planos de estudo.'));
    }
  }

  Future<StudyPlan> getStudyPlanDetails(int planId) async {
    final uri = Uri.parse('${AppConfig.baseUrl}/api/study/plans/$planId');
    final response = await _client.get(
      uri,
      headers: _authHeaders(),
    ).timeout(const Duration(seconds: 15));

    if (response.statusCode == 200) {
      final data = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      return StudyPlan.fromJson(data);
    } else {
      throw StudyAiException(_extractErrorMessage(response, 'Erro ao carregar detalhes do plano.'));
    }
  }

  Future<StudyPlanDay> markDayAsCompleted(int dayId) async {
    final uri = Uri.parse('${AppConfig.baseUrl}/api/study/plans/days/$dayId/complete');
    final response = await _client.post(
      uri,
      headers: _authHeaders(),
    ).timeout(const Duration(seconds: 15));

    if (response.statusCode == 200) {
      final data = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      return StudyPlanDay.fromJson(data);
    } else {
      throw StudyAiException(_extractErrorMessage(response, 'Erro ao marcar o dia como concluído.'));
    }
  }

  // ==========================================
  // Socratic Tutor IA (Aprendizado Guiado)
  // ==========================================

  Future<StudyTutorReply> askTutor({
    required String topic,
    required String contextText,
    required String userMessage,
    String mode = 'SOCRATIC',
    List<TutorChatMessage> history = const [],
    String? userId,
  }) async {
    try {
      final uri = Uri.parse('${AppConfig.baseUrl}/api/study/tutor/chat');
      final response = await _client.post(
        uri,
        headers: _authHeaders(jsonBody: true),
        body: jsonEncode({
          'userId': userId != null ? int.tryParse(userId) : null,
          'topic': topic,
          'contextText': contextText,
          'userMessage': userMessage,
          'mode': mode,
          'history': history.map((m) => {'role': m.role, 'content': m.content}).toList(),
        }),
      ).timeout(const Duration(seconds: 25));

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
        return StudyTutorReply.fromJson(data);
      }
      if (response.statusCode == 401 || response.statusCode == 403) {
        throw const StudyAiException('A tua sessão expirou. Inicia sessão novamente.');
      }
      throw StudyAiException(
        _extractErrorMessage(response, 'O Tutor IA está indisponível no momento.'),
      );
    } on StudyAiException {
      rethrow;
    } on TimeoutException {
      throw const StudyAiException('O Tutor IA demorou demasiado a responder. Tenta novamente.');
    } on SocketException {
      throw const StudyAiException('Sem ligação ao servidor. Verifica a tua internet.');
    } on http.ClientException {
      throw const StudyAiException('Falha de ligação ao Tutor IA. Tenta novamente.');
    } catch (e) {
      throw StudyAiException(e.toString().replaceAll('Exception: ', ''));
    }
  }
}

class TutorChatMessage {
  final String role; // 'user' | 'assistant'
  final String content;

  const TutorChatMessage({required this.role, required this.content});
}

class StudyTutorReply {
  final String reply;
  final List<String> followUpPrompts;

  const StudyTutorReply({
    required this.reply,
    this.followUpPrompts = const [],
  });

  factory StudyTutorReply.fromJson(Map<String, dynamic> json) {
    final rawPrompts = json['followUpPrompts'] as List<dynamic>? ?? const [];
    return StudyTutorReply(
      reply: json['reply']?.toString() ?? '',
      followUpPrompts: rawPrompts
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList(),
    );
  }
}
