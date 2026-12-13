import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'app_scope.dart';
import 'data/app_state.dart';
import 'data/settings.dart';
import 'data/storage.dart';
import 'services/health.dart';
import 'services/live_activity.dart';
import 'services/notifications.dart';
import 'services/pro.dart';
import 'services/rest_timer.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Licenza del carattere Inter (le librerie si registrano da sole).
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(const [
      'Inter (carattere tipografico)',
    ], await rootBundle.loadString('assets/fonts/Inter-LICENSE.txt'));
  });

  final store = await SharedPrefsStore.open();
  final notifications = RestNotifications();
  await notifications.init();

  // Prima le impostazioni: la lingua serve già per la scheda di esempio.
  final settings = AppSettings(store);
  await settings.load();
  final state = AppState(store)
    ..onWorkoutArchived = (log) {
      if (settings.healthEnabled) {
        unawaited(HealthService.instance.saveWorkout(log));
      }
    };
  await state.load();
  final rest = RestTimer(store: store, alarm: notifications);
  await rest.restore();
  final pro = ProStore.create(store);
  // Il negozio può essere lento o irraggiungibile: non blocca l'avvio.
  unawaited(pro.init());

  // Schermata di blocco e Dynamic Island (iOS).
  final live = LiveActivityBridge(
    state: state,
    rest: rest,
    accent: () => settings.effectiveAccent(isPro: pro.isPro).seed.toARGB32(),
  )..start();
  settings.addListener(live.push);
  pro.addListener(live.push);

  runApp(
    AppScope(
      state: state,
      rest: rest,
      notifications: notifications,
      pro: pro,
      settings: settings,
      child: const SchedaPalestraApp(),
    ),
  );
}
