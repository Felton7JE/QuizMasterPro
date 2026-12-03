import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../config/ad_config.dart';

class AdService extends ChangeNotifier {
  bool _initialized = false;
  InterstitialAd? _interstitialAd;
  RewardedAd? _rewardedAd;
  bool _isLoadingInterstitial = false;
  bool _isLoadingRewarded = false;
  bool _isShowingAd = false;
  DateTime? _lastInterstitialShownAt;

  bool get isRewardedReady => _rewardedAd != null;
  bool get isLoadingRewarded => _isLoadingRewarded;
  bool get isShowingAd => _isShowingAd;

  Future<void> initialize() async {
    if (_initialized || kIsWeb) return;
    _initialized = true;
    try {
      await MobileAds.instance.initialize();
      _loadInterstitial();
      _loadRewarded();
    } catch (e) {
      debugPrint('⚠️ AdService initialize error: $e');
    }
  }

  void _loadInterstitial() {
    if (kIsWeb || _isLoadingInterstitial || _interstitialAd != null) return;
    _isLoadingInterstitial = true;

    InterstitialAd.load(
      adUnitId: AdConfig.interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd = ad;
          _isLoadingInterstitial = false;
          debugPrint('🟢 AdService: Interstitial pronto.');
        },
        onAdFailedToLoad: (error) {
          _interstitialAd = null;
          _isLoadingInterstitial = false;
          debugPrint('⚠️ AdService: Falha ao carregar Interstitial: ${error.message}');
        },
      ),
    );
  }

  void _loadRewarded({VoidCallback? onLoaded, VoidCallback? onFailed}) {
    if (kIsWeb || _isLoadingRewarded) return;
    if (_rewardedAd != null) {
      onLoaded?.call();
      return;
    }
    _isLoadingRewarded = true;
    notifyListeners();

    RewardedAd.load(
      adUnitId: AdConfig.rewardedAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewardedAd = ad;
          _isLoadingRewarded = false;
          notifyListeners();
          debugPrint('🟢 AdService: Rewarded pronto.');
          onLoaded?.call();
        },
        onAdFailedToLoad: (error) {
          _rewardedAd = null;
          _isLoadingRewarded = false;
          notifyListeners();
          debugPrint('⚠️ AdService: Falha ao carregar Rewarded: ${error.message}');
          onFailed?.call();
        },
      ),
    );
  }

  /// Exibe um anúncio Intersticial ao terminar a partida.
  /// - Usuários VIP ficam 100% isentos.
  /// - Respeita cooldown mínimo de 90s para não punir partidas muito curtas.
  /// - Nunca bloqueia o fluxo se o anúncio não estiver disponível.
  Future<void> showInterstitialAfterMatch({
    required bool isVip,
    VoidCallback? onDone,
  }) async {
    if (kIsWeb || isVip || _isShowingAd) {
      onDone?.call();
      return;
    }

    if (!_initialized) {
      await initialize();
    }

    if (_lastInterstitialShownAt != null) {
      final elapsed = DateTime.now().difference(_lastInterstitialShownAt!);
      if (elapsed < AdConfig.interstitialCooldown) {
        debugPrint('ℹ️ AdService: Cooldown intersticial ativo (${elapsed.inSeconds}s).');
        onDone?.call();
        return;
      }
    }

    final ad = _interstitialAd;
    if (ad == null) {
      _loadInterstitial();
      onDone?.call();
      return;
    }

    _interstitialAd = null;
    _isShowingAd = true;
    final completer = Completer<void>();

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (_) {
        _lastInterstitialShownAt = DateTime.now();
      },
      onAdDismissedFullScreenContent: (dismissedAd) {
        dismissedAd.dispose();
        _isShowingAd = false;
        _loadInterstitial();
        if (!completer.isCompleted) completer.complete();
        onDone?.call();
      },
      onAdFailedToShowFullScreenContent: (failedAd, error) {
        debugPrint('⚠️ AdService: Falha ao exibir Interstitial: ${error.message}');
        failedAd.dispose();
        _isShowingAd = false;
        _loadInterstitial();
        if (!completer.isCompleted) completer.complete();
        onDone?.call();
      },
    );

    ad.show();
    await completer.future;
  }

  /// Exibe um anúncio premiado (Rewarded Ad) e executa [onUserEarnedReward]
  /// somente após a confirmação oficial do AdMob.
  Future<void> showRewardedAd({
    required Future<void> Function() onUserEarnedReward,
    void Function(String message)? onError,
  }) async {
    if (kIsWeb) {
      onError?.call('Anúncios premiados disponíveis apenas no app Android.');
      return;
    }

    if (_isShowingAd) return;

    if (!_initialized) {
      await initialize();
    }

    if (_rewardedAd == null) {
      final loadCompleter = Completer<bool>();
      _loadRewarded(
        onLoaded: () {
          if (!loadCompleter.isCompleted) loadCompleter.complete(true);
        },
        onFailed: () {
          if (!loadCompleter.isCompleted) loadCompleter.complete(false);
        },
      );
      final loaded = await loadCompleter.future.timeout(
        const Duration(seconds: 12),
        onTimeout: () => false,
      );
      if (!loaded || _rewardedAd == null) {
        onError?.call('Nenhum anúncio disponível no momento. Tente novamente em alguns segundos.');
        return;
      }
    }

    final ad = _rewardedAd!;
    _rewardedAd = null;
    _isShowingAd = true;
    notifyListeners();

    bool rewardGranted = false;
    final completer = Completer<void>();

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (dismissedAd) async {
        dismissedAd.dispose();
        _isShowingAd = false;
        notifyListeners();
        _loadRewarded();

        if (rewardGranted) {
          try {
            await onUserEarnedReward();
          } catch (e) {
            onError?.call(e.toString().replaceAll('Exception: ', ''));
          }
        } else {
          onError?.call('Assista ao anúncio até o final para receber a recompensa.');
        }

        if (!completer.isCompleted) completer.complete();
      },
      onAdFailedToShowFullScreenContent: (failedAd, error) {
        debugPrint('⚠️ AdService: Falha ao exibir Rewarded: ${error.message}');
        failedAd.dispose();
        _isShowingAd = false;
        notifyListeners();
        _loadRewarded();
        onError?.call('Não foi possível abrir o anúncio. Tente novamente.');
        if (!completer.isCompleted) completer.complete();
      },
    );

    ad.show(
      onUserEarnedReward: (AdWithoutView adWithoutView, RewardItem reward) {
        rewardGranted = true;
      },
    );

    await completer.future;
  }

  @override
  void dispose() {
    _interstitialAd?.dispose();
    _rewardedAd?.dispose();
    super.dispose();
  }
}
