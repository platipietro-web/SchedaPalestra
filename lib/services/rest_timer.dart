import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../data/storage.dart';

/// Avviso di fine recupero quando l'app non è in primo piano
/// (notifica locale sull'iPhone).
abstract class RestAlarm {
  Future<void> schedule(DateTime at, String label);
  Future<void> cancel();
}

class NoRestAlarm implements RestAlarm {
  const NoRestAlarm();
  @override
  Future<void> schedule(DateTime at, String label) async {}
  @override
  Future<void> cancel() async {}
}

/// Timer di recupero tra le serie.
///
/// Il conto alla rovescia si basa sull'orario di fine e non sui "tick", quindi
/// resta corretto anche se l'iPhone sospende l'app (schermo bloccato).
/// L'orario di fine è salvato: se l'app viene chiusa e riaperta il recupero
/// riprende da dove era.
class RestTimer extends ChangeNotifier {
  RestTimer({
    required this.store,
    this.alarm = const NoRestAlarm(),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  static const _key = 'recupero_v1';

  /// Per quanto resta visibile il messaggio "recupero finito".
  static const finishedBannerDuration = Duration(seconds: 5);

  final KeyValueStore store;
  final RestAlarm alarm;
  final DateTime Function() _clock;

  DateTime? _endsAt;
  int _totalSeconds = 0;
  String _label = '';
  DateTime? _finishedAt;
  Timer? _ticker;

  bool get isRunning => _endsAt != null;

  /// Vero per qualche secondo dopo la fine del recupero.
  bool get justFinished =>
      _finishedAt != null &&
      _clock().difference(_finishedAt!) < finishedBannerDuration;

  String get label => _label;
  int get totalSeconds => _totalSeconds;

  /// Fine del recupero in corso (null se non c'è).
  DateTime? get endsAt => _endsAt;

  /// Inizio del recupero in corso (per la barra di avanzamento).
  DateTime? get startedAt =>
      _endsAt?.subtract(Duration(seconds: _totalSeconds));

  Duration get remaining {
    final end = _endsAt;
    if (end == null) return Duration.zero;
    final r = end.difference(_clock());
    return r.isNegative ? Duration.zero : r;
  }

  /// Da 1 (appena partito) a 0 (finito).
  double get fraction {
    if (_totalSeconds <= 0) return 0;
    return (remaining.inMilliseconds / (_totalSeconds * 1000)).clamp(0.0, 1.0);
  }

  Future<void> restore() async {
    final raw = await store.read(_key);
    if (raw == null) return;
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final end = _endFrom(json);
      if (end.isAfter(_clock())) {
        _endsAt = end;
        _totalSeconds = json['totale'] as int;
        _label = json['prossimo'] as String? ?? '';
        _startTicker();
        notifyListeners();
        return;
      }
    } catch (_) {
      // dato vecchio o corrotto: lo ignoriamo
    }
    await store.write(_key, null);
  }

  static DateTime _endFrom(Map<String, dynamic> json) {
    final ms = json['fineMs'];
    if (ms is int) return DateTime.fromMillisecondsSinceEpoch(ms);
    return DateTime.parse(json['fine'] as String).toLocal();
  }

  /// Riallinea il timer con quello salvato: chiamato quando l'app torna in
  /// primo piano, perché dalla schermata di blocco si può saltare il
  /// recupero o aggiungere tempo (Live Activity).
  Future<void> resync() async {
    await store.reload();
    final raw = await store.read(_key);
    DateTime? end;
    var total = _totalSeconds;
    var label = _label;
    if (raw != null) {
      try {
        final json = jsonDecode(raw) as Map<String, dynamic>;
        end = _endFrom(json);
        total = json['totale'] as int? ?? total;
        label = json['prossimo'] as String? ?? label;
      } catch (_) {
        end = null;
      }
    }
    if (end == null || !end.isAfter(_clock())) {
      // Saltato dalla schermata di blocco, oppure finito mentre l'app era
      // in background (la notifica è già arrivata): niente avvisi.
      final changed = _endsAt != null || _finishedAt != null;
      _endsAt = null;
      _finishedAt = null;
      _stopTicker();
      if (raw != null) await store.write(_key, null);
      if (changed) notifyListeners();
      return;
    }
    final changed = end != _endsAt || total != _totalSeconds || label != _label;
    _endsAt = end;
    _totalSeconds = total;
    _label = label;
    _startTicker();
    if (changed) notifyListeners();
  }

  /// App in background: il conto alla rovescia sullo schermo non serve (ci
  /// pensano notifica e Live Activity) e non deve sovrascrivere modifiche
  /// fatte dalla schermata di blocco.
  void pauseTicking() => _stopTicker();

  void start(int seconds, String label) {
    if (seconds <= 0) {
      skip();
      return;
    }
    _endsAt = _clock().add(Duration(seconds: seconds));
    _totalSeconds = seconds;
    _label = label;
    _finishedAt = null;
    _startTicker();
    _persistAndAlarm();
    notifyListeners();
  }

  /// Aggiunge (o toglie, se negativo) secondi al recupero in corso.
  void add(int seconds) {
    final end = _endsAt;
    if (end == null) return;
    final newEnd = end.add(Duration(seconds: seconds));
    if (!newEnd.isAfter(_clock())) {
      skip();
      return;
    }
    _endsAt = newEnd;
    _totalSeconds = (_totalSeconds + seconds).clamp(1, 24 * 3600);
    _persistAndAlarm();
    notifyListeners();
  }

  /// Interrompe il recupero senza avvisi.
  void skip() {
    final hadSomething = _endsAt != null || _finishedAt != null;
    _endsAt = null;
    _finishedAt = null;
    _stopTicker();
    store.write(_key, null);
    alarm.cancel();
    if (hadSomething) notifyListeners();
  }

  /// Avanza il timer; chiamato periodicamente (pubblico per i test).
  @visibleForTesting
  void tick() {
    final end = _endsAt;
    if (end != null && !end.isAfter(_clock())) {
      final overdue = _clock().difference(end);
      _endsAt = null;
      store.write(_key, null);
      // Se l'app torna in primo piano molto dopo la fine (la notifica è già
      // arrivata) non mostriamo né vibriamo di nuovo.
      if (overdue < const Duration(seconds: 3)) {
        _finishedAt = _clock();
        HapticFeedback.heavyImpact();
        Future.delayed(const Duration(milliseconds: 250), HapticFeedback.heavyImpact);
      }
      notifyListeners();
    } else if (end != null) {
      notifyListeners();
    } else if (_finishedAt != null && !justFinished) {
      _finishedAt = null;
      _stopTicker();
      notifyListeners();
    } else if (_finishedAt == null) {
      _stopTicker();
    }
  }

  void _startTicker() {
    _ticker ??= Timer.periodic(const Duration(milliseconds: 200), (_) => tick());
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
  }

  void _persistAndAlarm() {
    final end = _endsAt!;
    store.write(
      _key,
      jsonEncode({
        'fine': end.toUtc().toIso8601String(),
        'fineMs': end.millisecondsSinceEpoch,
        'totale': _totalSeconds,
        'prossimo': _label,
      }),
    );
    alarm.schedule(end, _label);
  }

  @override
  void dispose() {
    _stopTicker();
    super.dispose();
  }
}

/// "1:05".
String formatClock(Duration d) {
  final total = (d.inMilliseconds / 1000).ceil();
  final m = total ~/ 60;
  final s = total % 60;
  return '$m:${s.toString().padLeft(2, '0')}';
}
