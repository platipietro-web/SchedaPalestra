import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../data/storage.dart';
import 'pro.dart';

ProStore createProStore(KeyValueStore store) =>
    defaultTargetPlatform == TargetPlatform.iOS
    ? AppStoreProStore(store)
    : FakeProStore(store, purchasable: false);

/// Acquisto "Pro" tramite App Store (acquisto in-app non consumabile).
/// Il pagamento lo gestisce Apple; l'app non invia dati a nessuno.
class AppStoreProStore extends CachedProStore {
  AppStoreProStore(super.store);

  final InAppPurchase _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _sub;
  ProductDetails? _product;
  bool _busy = false;
  Completer<PurchaseResult>? _pendingBuy;
  bool _restoredSomething = false;

  @override
  bool get canPurchase => _product != null;

  @override
  String? get price => _product?.price;

  @override
  bool get busy => _busy;

  @override
  Future<void> init() async {
    await loadCached();
    try {
      _sub = _iap.purchaseStream.listen(
        _onPurchases,
        onError: (Object e) => debugPrint('Acquisti: $e'),
      );
      if (!await _iap.isAvailable()) return;
      final response = await _iap.queryProductDetails({kProProductId});
      _product = response.productDetails
          .where((p) => p.id == kProProductId)
          .firstOrNull;
      notifyListeners();
    } catch (e) {
      // Senza rete o senza prodotto configurato: l'app funziona lo stesso.
      debugPrint('Negozio non disponibile: $e');
    }
  }

  Future<void> _onPurchases(List<PurchaseDetails> purchases) async {
    for (final p in purchases) {
      if (p.productID != kProProductId) continue;
      switch (p.status) {
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          _restoredSomething = true;
          markPurchased();
          _finish(PurchaseResult.purchased);
        case PurchaseStatus.pending:
          // Es. "Chiedi di acquistare" in In famiglia: arriverà dopo.
          _finish(PurchaseResult.pending);
        case PurchaseStatus.canceled:
          _finish(PurchaseResult.cancelled);
        case PurchaseStatus.error:
          debugPrint('Acquisto non riuscito: ${p.error}');
          _finish(PurchaseResult.failed);
      }
      if (p.pendingCompletePurchase) {
        try {
          await _iap.completePurchase(p);
        } catch (e) {
          debugPrint('completePurchase: $e');
        }
      }
    }
  }

  void _finish(PurchaseResult result) {
    _busy = false;
    final c = _pendingBuy;
    _pendingBuy = null;
    if (c != null && !c.isCompleted) c.complete(result);
    notifyListeners();
  }

  @override
  Future<PurchaseResult> buy() async {
    final product = _product;
    if (product == null) return PurchaseResult.unavailable;
    if (_busy) return PurchaseResult.pending;
    _busy = true;
    notifyListeners();
    final completer = _pendingBuy = Completer<PurchaseResult>();
    try {
      final started = await _iap.buyNonConsumable(
        purchaseParam: PurchaseParam(productDetails: product),
      );
      if (!started) _finish(PurchaseResult.failed);
    } catch (e) {
      debugPrint('Acquisto: $e');
      _finish(PurchaseResult.failed);
    }
    return completer.future;
  }

  @override
  Future<bool> restore() async {
    if (_busy) return isPro;
    _busy = true;
    _restoredSomething = false;
    notifyListeners();
    try {
      await _iap.restorePurchases();
      // I risultati arrivano sullo stream: diamo un attimo di tempo.
      await Future<void>.delayed(const Duration(seconds: 3));
    } catch (e) {
      debugPrint('Ripristino: $e');
    }
    _busy = false;
    notifyListeners();
    return _restoredSomething || isPro;
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
