import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/core/websocket_provider.dart';
import '../providers/economy/mission_provider.dart';
import '../providers/economy/season_provider.dart';
import '../providers/economy/store_provider.dart';
import '../providers/social/friendship_provider.dart';
import '../providers/solo/solo_provider.dart';
import '../providers/study/study_quiz_provider.dart';
import '../services/study_quiz_service.dart';

/// Limpa caches de todos os Providers e chaves locais associadas à conta anterior
/// para garantir isolamento total ao sair, apagar conta ou trocar de utilizador.
class SessionResetHelper {
  static Future<void> clearAllUserCaches(
    BuildContext context, {
    bool resetTutorialFlag = true,
  }) async {
    try {
      context.read<StoreProvider>().clear();
    } catch (_) {}
    try {
      context.read<SoloProvider>().clear();
    } catch (_) {}
    try {
      context.read<SeasonProvider>().clear();
    } catch (_) {}
    try {
      context.read<MissionProvider>().clear();
    } catch (_) {}
    try {
      context.read<FriendshipProvider>().clear();
    } catch (_) {}
    try {
      context.read<StudyQuizProvider>().clear();
    } catch (_) {}
    try {
      context.read<WebSocketProvider>().disconnect();
    } catch (_) {}

    await StudyQuizService.clearLegacyStorage();

    if (resetTutorialFlag) {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove('has_seen_tutorial');
      } catch (_) {}
    }
  }

  static Future<void> bindActiveUser(BuildContext context, String userId) async {
    StudyQuizService.activeUserId = userId;
    try {
      await context.read<StudyQuizProvider>().loadQuizzes();
    } catch (_) {}
  }
}
