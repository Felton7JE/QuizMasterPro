import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import '../models/user_model.dart';
import '../providers/core/auth_provider.dart';
import 'api_service.dart';

class BillingProductSpec {
  final String id;
  final String title;
  final String icon;
  final int crystals;
  final int bonus;
  final bool isPopular;
  final bool isConsumable;
  final String fallbackPrice;

  const BillingProductSpec({
    required this.id,
    required this.title,
    required this.icon,
    required this.crystals,
    required this.bonus,
    required this.isPopular,
    required this.isConsumable,
    required this.fallbackPrice,
  });

  int get totalCrystals => crystals + bonus;
}

enum BillingEventType { success, error, info }

class BillingEvent {
  final BillingEventType type;
  final String message;
  final String? productId;

  const BillingEvent({
    required this.type,
    required this.message,
    this.productId,
  });
}

class BillingService extends ChangeNotifier {
  static const String packageName = 'com.minequizz.app';
  static const String vipPassId = 'vip_pass';

  static const List<BillingProductSpec> crystalPacks = [
    BillingProductSpec(
      id: 'crystals_20',
      title: 'Bolsa de Cristais',
      icon: '🔮',
      crystals: 20,
      bonus: 0,
      isPopular: false,
      isConsumable: true,
      fallbackPrice: '50 MT',
    ),
    BillingProductSpec(
      id: 'crystals_70',
      title: 'Baú de Estudante',
      icon: '💎',
      crystals: 60,
      bonus: 10,
      isPopular: true,
      isConsumable: true,
      fallbackPrice: '150 MT',
    ),
    BillingProductSpec(
      id: 'crystals_185',
      title: 'Tesouro Mágico',
      icon: '👑',
      crystals: 150,
      bonus: 35,
      isPopular: false,
      isConsumable: true,
      fallbackPrice: '300 MT',
    ),
    BillingProductSpec(
      id: 'crystals_520',
      title: 'Cofre do Grão-Mestre',
      icon: '⚡',
      crystals: 400,
      bonus: 120,
      isPopular: false,
      isConsumable: true,
      fallbackPrice: '600 MT',
    ),
  ];

  static const BillingProductSpec vipPassSpec = BillingProductSpec(
    id: vipPassId,
    title: 'Passe VIP Meu Quiz +',
    icon: '👑',
    crystals: 0,
    bonus: 0,
    isPopular: true,
    isConsumable: false,
    fallbackPrice: '250 MT',
  );

  static final List<BillingProductSpec> allProducts = [
    ...crystalPacks,
    vipPassSpec,
  ];

  static final Set<String> allProductIds =
      allProducts.map((p) => p.id).toSet();

  static BillingProductSpec? specById(String id) {
    for (final spec in allProducts) {
      if (spec.id == id) return spec;
    }
    return null;
  }

  final ApiService _apiService;
  AuthProvider? _authProvider;

  final InAppPurchase _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _subscription;
  final StreamController<BillingEvent> _eventController =
      StreamController<BillingEvent>.broadcast();

  final Map<String, ProductDetails> _storeProducts = {};
  final Set<String> _processingTokens = {};
  final List<PurchaseDetails> _deferredPurchases = [];

  bool _initialized = false;
  bool _isStoreAvailable = false;
  bool _isLoadingProducts = false;
  String? _purchasingProductId;
  bool _isRestoring = false;

  BillingService(this._apiService, [this._authProvider]);

  Stream<BillingEvent> get events => _eventController.stream;
  bool get isStoreAvailable => _isStoreAvailable;
  bool get isLoadingProducts => _isLoadingProducts;
  String? get purchasingProductId => _purchasingProductId;
  bool get isPurchasing => _purchasingProductId != null;
  bool get isRestoring => _isRestoring;

  void attachAuthProvider(AuthProvider authProvider) {
    _authProvider = authProvider;
    if (_authProvider?.currentUser != null && _deferredPurchases.isNotEmpty) {
      final pending = List<PurchaseDetails>.from(_deferredPurchases);
      _deferredPurchases.clear();
      for (final purchase in pending) {
        _verifyAndCompletePurchase(purchase);
      }
    }
  }

  Future<void> initialize() async {
    if (_initialized || kIsWeb) return;
    _initialized = true;

    try {
      _isStoreAvailable = await _iap.isAvailable();
      if (!_isStoreAvailable) {
        debugPrint('⚠️ BillingService: Loja Google Play indisponível.');
        notifyListeners();
        return;
      }

      _subscription = _iap.purchaseStream.listen(
        _onPurchaseUpdated,
        onDone: () => _subscription?.cancel(),
        onError: (Object error) {
          debugPrint('❌ BillingService purchaseStream error: $error');
          _purchasingProductId = null;
          _isRestoring = false;
          notifyListeners();
          _emit(BillingEventType.error, 'Erro na comunicação com a Google Play.');
        },
      );

      await loadProducts();
    } catch (e) {
      debugPrint('❌ BillingService initialize error: $e');
      _isStoreAvailable = false;
      notifyListeners();
    }
  }

  Future<void> loadProducts() async {
    if (kIsWeb || !_isStoreAvailable) return;
    _isLoadingProducts = true;
    notifyListeners();

    try {
      final response = await _iap.queryProductDetails(allProductIds);
      if (response.error != null) {
        debugPrint('⚠️ BillingService query error: ${response.error!.message}');
      }
      if (response.notFoundIDs.isNotEmpty) {
        debugPrint(
          '⚠️ BillingService produtos não encontrados na Play Console: ${response.notFoundIDs}',
        );
      }
      _storeProducts.clear();
      for (final product in response.productDetails) {
        _storeProducts[product.id] = product;
      }
    } catch (e) {
      debugPrint('❌ BillingService loadProducts error: $e');
    } finally {
      _isLoadingProducts = false;
      notifyListeners();
    }
  }

  ProductDetails? getStoreProduct(String productId) => _storeProducts[productId];

  bool isProductLoaded(String productId) => _storeProducts.containsKey(productId);

  String getDisplayPrice(String productId) {
    final storeProduct = _storeProducts[productId];
    if (storeProduct != null && storeProduct.price.isNotEmpty) {
      return storeProduct.price;
    }
    return specById(productId)?.fallbackPrice ?? '--';
  }

  Future<void> buyProduct(String productId, AuthProvider authProvider) async {
    attachAuthProvider(authProvider);

    if (kIsWeb) {
      _emit(
        BillingEventType.info,
        'Compras disponíveis apenas no aplicativo Android (Google Play).',
        productId: productId,
      );
      return;
    }

    if (authProvider.currentUser == null) {
      _emit(
        BillingEventType.error,
        'Faça login antes de realizar uma compra.',
        productId: productId,
      );
      return;
    }

    if (!_initialized) {
      await initialize();
    }

    if (!_isStoreAvailable) {
      _emit(
        BillingEventType.error,
        'Google Play indisponível neste dispositivo no momento.',
        productId: productId,
      );
      return;
    }

    ProductDetails? productDetails = _storeProducts[productId];
    if (productDetails == null) {
      await loadProducts();
      productDetails = _storeProducts[productId];
    }

    if (productDetails == null) {
      _emit(
        BillingEventType.error,
        'Produto ($productId) ainda não ativado na Google Play. Tente novamente em instantes.',
        productId: productId,
      );
      return;
    }

    final spec = specById(productId);
    if (spec == null) {
      _emit(BillingEventType.error, 'Produto inválido.');
      return;
    }

    _purchasingProductId = productId;
    notifyListeners();

    try {
      final purchaseParam = PurchaseParam(
        productDetails: productDetails,
        applicationUserName: authProvider.currentUser!.id,
      );

      final bool started;
      if (spec.isConsumable) {
        started = await _iap.buyConsumable(
          purchaseParam: purchaseParam,
          autoConsume: true,
        );
      } else {
        started = await _iap.buyNonConsumable(
          purchaseParam: purchaseParam,
        );
      }

      if (!started) {
        _purchasingProductId = null;
        notifyListeners();
        _emit(
          BillingEventType.error,
          'Não foi possível iniciar a compra na Google Play.',
          productId: productId,
        );
      }
    } catch (e) {
      debugPrint('❌ BillingService buyProduct error: $e');
      _purchasingProductId = null;
      notifyListeners();
      _emit(
        BillingEventType.error,
        'Erro ao iniciar compra: $e',
        productId: productId,
      );
    }
  }

  Future<void> restorePurchases(AuthProvider authProvider) async {
    attachAuthProvider(authProvider);

    if (kIsWeb || !_isStoreAvailable) {
      _emit(BillingEventType.info, 'Restauração disponível apenas via Google Play.');
      return;
    }

    _isRestoring = true;
    notifyListeners();
    try {
      await _iap.restorePurchases();
      _emit(BillingEventType.info, 'Verificando compras anteriores na Google Play...');
    } catch (e) {
      debugPrint('❌ BillingService restorePurchases error: $e');
      _emit(BillingEventType.error, 'Erro ao restaurar compras: $e');
    } finally {
      _isRestoring = false;
      notifyListeners();
    }
  }

  Future<void> _onPurchaseUpdated(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      switch (purchase.status) {
        case PurchaseStatus.pending:
          _purchasingProductId = purchase.productID;
          notifyListeners();
          _emit(
            BillingEventType.info,
            'Pagamento pendente na Google Play...',
            productId: purchase.productID,
          );
          break;

        case PurchaseStatus.canceled:
          _purchasingProductId = null;
          notifyListeners();
          if (purchase.pendingCompletePurchase) {
            await _iap.completePurchase(purchase);
          }
          _emit(
            BillingEventType.info,
            'Compra cancelada.',
            productId: purchase.productID,
          );
          break;

        case PurchaseStatus.error:
          _purchasingProductId = null;
          notifyListeners();
          if (purchase.pendingCompletePurchase) {
            await _iap.completePurchase(purchase);
          }
          _emit(
            BillingEventType.error,
            'Falha na compra: ${purchase.error?.message ?? 'Erro na Google Play'}',
            productId: purchase.productID,
          );
          break;

        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          await _verifyAndCompletePurchase(purchase);
          break;
      }
    }
  }

  Future<void> _verifyAndCompletePurchase(PurchaseDetails purchase) async {
    final token = purchase.verificationData.serverVerificationData;
    final user = _authProvider?.currentUser;

    if (user == null) {
      _deferredPurchases.add(purchase);
      return;
    }

    if (_processingTokens.contains(token)) return;
    _processingTokens.add(token);

    try {
      final response = await _apiService.post('/api/purchases/google/verify', {
        'userId': int.parse(user.id),
        'productId': purchase.productID,
        'purchaseToken': token,
        'orderId': purchase.purchaseID ?? '',
        'packageName': packageName,
      });

      if (response['success'] == true) {
        if (response['user'] is Map<String, dynamic>) {
          _authProvider?.updateUser(UserModel.fromJson(response['user']));
        } else {
          await _authProvider?.refreshUser();
        }

        if (purchase.pendingCompletePurchase) {
          await _iap.completePurchase(purchase);
        }

        final msg = response['message']?.toString() ??
            'Compra confirmada com sucesso!';
        _emit(
          BillingEventType.success,
          msg,
          productId: purchase.productID,
        );
      } else {
        _emit(
          BillingEventType.error,
          response['message']?.toString() ?? 'Não foi possível validar a compra.',
          productId: purchase.productID,
        );
      }
    } catch (e) {
      debugPrint('❌ BillingService verify error: $e');
      _emit(
        BillingEventType.error,
        'Erro ao confirmar compra no servidor: $e',
        productId: purchase.productID,
      );
    } finally {
      _processingTokens.remove(token);
      if (_purchasingProductId == purchase.productID) {
        _purchasingProductId = null;
      }
      notifyListeners();
    }
  }

  void _emit(BillingEventType type, String message, {String? productId}) {
    if (!_eventController.isClosed) {
      _eventController.add(BillingEvent(
        type: type,
        message: message,
        productId: productId,
      ));
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _eventController.close();
    super.dispose();
  }
}
