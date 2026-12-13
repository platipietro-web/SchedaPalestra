import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../l10n/strings.dart';
import 'rest_timer.dart';

/// Notifica locale di fine recupero sull'iPhone.
///
/// Serve quando lo schermo è bloccato o l'app è in background: in quel caso
/// iOS sospende l'app e solo una notifica programmata può suonare.
/// Con l'app aperta la notifica fa solo il suono (niente banner), perché il
/// timer è già visibile sullo schermo.
class RestNotifications implements RestAlarm {
  static const _restNotificationId = 1;

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  Future<void> init() async {
    if (!supported) return;
    try {
      tzdata.initializeTimeZones();
      await _plugin.initialize(
        settings: const InitializationSettings(
          // Il permesso viene chiesto al primo allenamento, non all'avvio.
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestSoundPermission: false,
            requestBadgePermission: false,
          ),
        ),
      );
      _ready = true;
    } catch (e) {
      debugPrint('Notifiche non disponibili: $e');
    }
  }

  /// Chiede il permesso (iOS lo mostra solo la prima volta).
  Future<void> requestPermission() async {
    if (!_ready) return;
    await _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, sound: true);
  }

  @override
  Future<void> schedule(DateTime at, String label) async {
    if (!_ready) return;
    try {
      await _plugin.cancel(id: _restNotificationId);
      await _plugin.zonedSchedule(
        id: _restNotificationId,
        title: S.current.restNotificationTitle,
        body: label.isEmpty
            ? S.current.restNotificationGeneric
            : S.current.restNotificationBody(label),
        scheduledDate: tz.TZDateTime.from(at.toUtc(), tz.UTC),
        notificationDetails: const NotificationDetails(
          iOS: DarwinNotificationDetails(
            presentSound: true,
            presentBanner: false,
            presentList: false,
            presentAlert: false,
            presentBadge: false,
            interruptionLevel: InterruptionLevel.active,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (e) {
      debugPrint('Impossibile programmare la notifica: $e');
    }
  }

  @override
  Future<void> cancel() async {
    if (!_ready) return;
    try {
      await _plugin.cancel(id: _restNotificationId);
    } catch (_) {}
  }
}
