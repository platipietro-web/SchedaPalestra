import 'package:flutter/foundation.dart';

import '../data/storage.dart';
import 'pro_store_stub.dart'
    if (dart.library.io) 'pro_store_appstore.dart'
    as backend;

/// Limiti della versione gratuita. Tutto il resto è gratis per sempre:
/// allenamento, timer, peso proposto, condivisione delle schede.
class FreeLimits {
  /// Schede che si possono avere (oltre si possono comunque importare
  /// aggiornamenti di schede già presenti).
  static const int maxPlans = 2;

  /// Storico e grafici visibili. Gli allenamenti più vecchi non vengono mai
  /// cancellati: con Pro tornano visibili.
  static const int historyDays = 30;
}

/// Identificativo del prodotto da creare su App Store Connect
/// (acquisto in-app di tipo "Non consumabile").
const String kProProductId = 'com.pietroplati.schedaPalestra.pro';

enum PurchaseResult { purchased, cancelled, pending, failed, unavailable }

/// Stato della versione Pro e acquisto.
abstract class ProStore extends ChangeNotifier {
  bool get isPro;

  /// Il negozio risponde e il prodotto è configurato.
  bool get canPurchase;

  /// Prezzo localizzato, es. "9,99 €" (null se non disponibile).
  String? get price;

  /// Acquisto o ripristino in corso.
  bool get busy;

  /// Su questa piattaforma non si può acquistare (es. versione web).
  bool get platformUnsupported => false;

  Future<void> init();
  Future<PurchaseResult> buy();

  /// Ritorna true se ha trovato un acquisto da ripristinare.
  Future<bool> restore();

  /// Solo per sviluppo: attiva/disattiva Pro senza acquisto.
  void debugSetPro(bool value);

  /// Data da cui mostrare storico e grafici (null = tutto).
  /// Giorni di calendario (non 30×24 ore: col cambio dell'ora legale si
  /// sbaglierebbe di un'ora).
  DateTime? historySince(DateTime now) => isPro
      ? null
      : DateTime(now.year, now.month, now.day - FreeLimits.historyDays);

  static ProStore create(KeyValueStore store) => backend.createProStore(store);
}

/// Pro sbloccato per le installazioni dello sviluppatore sul proprio
/// telefono: `--dart-define=PRO_SVILUPPATORE=true` (vedi
/// tool/installa_iphone.sh). Le build per l'App Store non lo usano.
const bool kDeveloperPro = bool.fromEnvironment('PRO_SVILUPPATORE');

/// Base comune: ricorda localmente che Pro è attivo, così funziona anche
/// senza rete.
abstract class CachedProStore extends ProStore {
  CachedProStore(this.store);

  static const _key = 'pro_v1';
  static const _debugKey = 'pro_debug_v1';

  final KeyValueStore store;
  bool _purchased = false;
  bool _debugPro = false;

  @override
  bool get isPro => _purchased || _debugPro || kDeveloperPro;

  /// Pro attivo senza acquisto (sviluppo).
  bool get isDeveloperUnlock => kDeveloperPro && !_purchased;

  @protected
  Future<void> loadCached() async {
    _purchased = await store.read(_key) == 'true';
    _debugPro = kDebugMode && await store.read(_debugKey) == 'true';
  }

  @protected
  void markPurchased() {
    if (_purchased) return;
    _purchased = true;
    store.write(_key, 'true');
    notifyListeners();
  }

  @override
  void debugSetPro(bool value) {
    if (!kDebugMode) return;
    _debugPro = value;
    store.write(_debugKey, value ? 'true' : null);
    notifyListeners();
  }
}

/// Negozio finto per i test e per le piattaforme senza acquisti.
class FakeProStore extends CachedProStore {
  FakeProStore(super.store, {this.purchasable = true, this.result = PurchaseResult.purchased});

  final bool purchasable;
  PurchaseResult result;
  bool _busy = false;

  @override
  bool get canPurchase => purchasable;

  @override
  String? get price => purchasable ? '9,99 €' : null;

  @override
  bool get busy => _busy;

  @override
  Future<void> init() => loadCached();

  @override
  Future<PurchaseResult> buy() async {
    if (!purchasable) return PurchaseResult.unavailable;
    _busy = true;
    notifyListeners();
    await Future<void>.delayed(Duration.zero);
    _busy = false;
    if (result == PurchaseResult.purchased) markPurchased();
    notifyListeners();
    return result;
  }

  @override
  Future<bool> restore() async => isPro;
}
