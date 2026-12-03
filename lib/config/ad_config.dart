import 'package:flutter/foundation.dart';

/// Configuração centralizada dos IDs do Google AdMob.
///
/// Em modo debug (kDebugMode) ou enquanto [_prodInterstitialAndroidId] /
/// [_prodRewardedAndroidId] estiverem vazios, o app usa automaticamente
/// os IDs de teste oficiais do Google (regra obrigatória do AdMob para
/// evitar suspensão por tráfego inválido durante testes).
///
/// Para produção:
/// 1. Substitua o APPLICATION_ID em android/app/src/main/AndroidManifest.xml
/// 2. Preencha [_prodInterstitialAndroidId] e [_prodRewardedAndroidId] abaixo.
class AdConfig {
  // IDs de teste oficiais do Google AdMob (Android)
  static const String _testInterstitialAndroidId =
      'ca-app-pub-3940256099942544/1033173712';
  static const String _testRewardedAndroidId =
      'ca-app-pub-3940256099942544/5224354917';

  // IDs de produção (Meu Quiz + - Google AdMob)
  static const String _prodInterstitialAndroidId =
      'ca-app-pub-1222064801117380/5445723081';
  static const String _prodRewardedAndroidId =
      'ca-app-pub-1222064801117380/3702677831';

  static String get interstitialAdUnitId {
    if (kDebugMode || _prodInterstitialAndroidId.isEmpty) {
      return _testInterstitialAndroidId;
    }
    return _prodInterstitialAndroidId;
  }

  static String get rewardedAdUnitId {
    if (kDebugMode || _prodRewardedAndroidId.isEmpty) {
      return _testRewardedAndroidId;
    }
    return _prodRewardedAndroidId;
  }

  /// Intervalo mínimo entre anúncios intersticiais obrigatórios (evita spam em partidas curtas)
  static const Duration interstitialCooldown = Duration(seconds: 90);
}
