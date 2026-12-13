import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/models.dart';

/// Apple Salute: salva gli allenamenti conclusi (solo scrittura, l'app non
/// legge nulla). Disponibile solo su iPhone.
class HealthService {
  HealthService._();

  static final HealthService instance = HealthService._();

  static const _channel = MethodChannel('scheda_palestra/health');

  bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  /// Chiede il permesso di scrivere allenamenti. True se concesso.
  Future<bool> requestAuthorization() async {
    if (!isSupported) return false;
    try {
      return await _channel.invokeMethod<bool>('authorize') ?? false;
    } on PlatformException catch (e) {
      debugPrint('Salute non disponibile: $e');
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Scrive l'allenamento in Salute (tipo "allenamento di forza").
  Future<bool> saveWorkout(WorkoutLog log) async {
    if (!isSupported) return false;
    // Salute vuole una fine successiva all'inizio: almeno un minuto.
    final minEnd = log.startedAt.add(const Duration(minutes: 1));
    final end = log.endedAt.isAfter(minEnd) ? log.endedAt : minEnd;
    try {
      return await _channel.invokeMethod<bool>('saveWorkout', {
            'start': log.startedAt.millisecondsSinceEpoch,
            'end': end.millisecondsSinceEpoch,
          }) ??
          false;
    } on PlatformException catch (e) {
      debugPrint('Impossibile salvare in Salute: $e');
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
