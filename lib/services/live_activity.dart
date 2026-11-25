import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../data/app_state.dart';
import 'rest_timer.dart';

/// Tiene aggiornata la Live Activity di iOS (schermata di blocco e Dynamic
/// Island) con l'allenamento in corso.
///
/// Si invia la coda delle serie che mancano (con peso e ripetizioni
/// proposti) e il recupero in corso: da lì iOS mostra la serie da fare con
/// −/+ peso e "Fatta", oppure il conto alla rovescia con +15s e Salta. I
/// pulsanti funzionano anche con l'app chiusa (Runner/RestActivityController);
/// quando li usa, l'app viene avvisata e rilegge allenamento e recupero.
///
/// Il conto alla rovescia lo disegna iOS da solo a partire da inizio e fine:
/// qui si invia un aggiornamento solo quando qualcosa cambia davvero.
class LiveActivityBridge {
  LiveActivityBridge({
    required this.state,
    required this.rest,
    required this.accent,
    MethodChannel? channel,
    bool? enabled,
  }) : _channel = channel ?? const MethodChannel('scheda_palestra/live_activity'),
       _enabled =
           enabled ?? (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS);

  final AppState state;
  final RestTimer rest;

  /// Colore principale attuale dell'app (ARGB).
  final int Function() accent;

  final MethodChannel _channel;
  final bool _enabled;
  Map<String, Object?>? _last;
  bool _endSent = false;

  void start() {
    if (!_enabled) return;
    _channel.setMethodCallHandler((call) async {
      // Dalla schermata di blocco: serie segnata, peso cambiato, recupero
      // saltato o allungato.
      if (call.method == 'restChanged' || call.method == 'sessionChanged') {
        await state.reloadSession();
        await rest.resync();
      }
    });
    state.addListener(push);
    rest.addListener(push);
    push();
  }

  /// Contenuto da mostrare, o null se non c'è un allenamento in corso.
  @visibleForTesting
  Map<String, Object?>? payload() {
    final session = state.session;
    final day = state.sessionDay;
    final queue = state.liveQueue();
    if (session == null || day == null || queue == null) return null;
    final resting = rest.isRunning;
    return {
      'dayName': day.name,
      'restStartMs': resting ? rest.startedAt!.millisecondsSinceEpoch : null,
      'restEndMs': resting ? rest.endsAt!.millisecondsSinceEpoch : null,
      'finished': session.isDayDone(day),
      'accent': accent(),
      'queue': queue,
    };
  }

  /// Invia lo stato attuale se è cambiato (chiamato a ogni modifica).
  void push() {
    final data = payload();
    if (data == null) {
      if (_endSent) return;
      _endSent = true;
      _last = null;
      _invoke('end');
      return;
    }
    if (_deepEquals(data, _last)) return;
    _last = data;
    _endSent = false;
    _invoke('update', data);
  }

  void _invoke(String method, [Object? args]) {
    _channel.invokeMethod<void>(method, args).catchError((Object e) {
      // iOS vecchio o Live Activity disattivate: l'app funziona lo stesso.
      debugPrint('Live Activity ($method): $e');
    });
  }

  static bool _deepEquals(Object? a, Object? b) {
    if (a is Map && b is Map) {
      if (a.length != b.length) return false;
      for (final k in a.keys) {
        if (!b.containsKey(k) || !_deepEquals(a[k], b[k])) return false;
      }
      return true;
    }
    if (a is List && b is List) {
      if (a.length != b.length) return false;
      for (var i = 0; i < a.length; i++) {
        if (!_deepEquals(a[i], b[i])) return false;
      }
      return true;
    }
    return a == b;
  }

  void dispose() {
    state.removeListener(push);
    rest.removeListener(push);
  }
}
