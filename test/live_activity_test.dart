import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scheda_palestra/data/app_state.dart';
import 'package:scheda_palestra/data/storage.dart';
import 'package:scheda_palestra/l10n/strings.dart';
import 'package:scheda_palestra/models/models.dart';
import 'package:scheda_palestra/services/live_activity.dart';
import 'package:scheda_palestra/services/rest_timer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('scheda_palestra/live_activity');

  late List<MethodCall> calls;
  late MemoryStore store;
  late DateTime now;
  late AppState state;
  late RestTimer rest;
  late LiveActivityBridge bridge;

  setUp(() async {
    S.current = const S(AppLanguage.it);
    calls = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return null;
        });
    store = MemoryStore();
    now = DateTime(2026, 11, 20, 18);
    state = AppState(store, clock: () => now);
    rest = RestTimer(store: store, clock: () => now);
    bridge = LiveActivityBridge(
      state: state,
      rest: rest,
      accent: () => 0xFFE8590C,
      channel: channel,
      enabled: true,
    )..start();
  });

  tearDown(() {
    bridge.dispose();
    rest.dispose();
  });

  test('senza allenamento: chiude la Live Activity una volta sola', () async {
    await pumpEventQueue();
    expect(calls.map((c) => c.method), ['end']);
    bridge.push();
    await pumpEventQueue();
    expect(calls.length, 1);
  });

  test(
    'allenamento e recupero: aggiorna solo quando cambia qualcosa',
    () async {
      final plan = state.addSamplePlan();
      final day = plan.days.first;
      final panca = day.exercises.first;
      state.startSession(plan.id, day.id);
      await pumpEventQueue();
      var update = calls.last;
      expect(update.method, 'update');
      expect(update.arguments['dayName'], day.name);
      expect(update.arguments['restEndMs'], isNull);
      var queue = update.arguments['queue'] as Map;
      // Serie di lavoro: riscaldamento e drop non contano.
      expect(queue['total'], 16);
      expect(queue['done'], 0);
      var steps = queue['steps'] as List;
      // 16 serie + 1 drop (pushdown).
      expect(steps.length, 17);
      expect(steps.first['name'], 'Panca piana');
      expect(steps.first['kind'], 'work');
      expect(steps.first['title'], 'Serie 1 di 4');
      expect(steps.first['label'], 'Panca piana · serie 1 di 4');
      expect(steps.first['set'], 1);
      expect(steps.first['kg'], 60);
      expect(steps.first['reps'], 10);
      expect(steps.first['repsLabel'], '');
      expect(steps.first['rest'], 90);
      expect(steps.first['nextKey'], panca.id);
      final drop = steps.firstWhere((s) => s['kind'] == 'drop');
      expect(drop['name'], 'Pushdown al cavo');
      expect(drop['nextKey'], endsWith('#d'));
      expect((queue['strings'] as Map)['done'], 'Fatta');
      expect((queue['strings'] as Map)['progress'], '%d/%d serie');
      // Testi per l'app di Apple Watch.
      expect((queue['strings'] as Map)['rest'], 'Recupero');
      expect((queue['strings'] as Map)['skip'], 'Salta');
      expect((queue['strings'] as Map)['then'], 'Poi: %@');
      expect(
        (queue['strings'] as Map)['idleTitle'],
        'Nessun allenamento in corso',
      );

      state.completeSet(panca);
      rest.start(90, 'Panca piana · serie 2 di 4');
      await pumpEventQueue();
      update = calls.last;
      queue = update.arguments['queue'] as Map;
      expect(queue['done'], 1);
      expect((queue['steps'] as List).first['set'], 2);
      expect(
        update.arguments['restEndMs'],
        now.add(const Duration(seconds: 90)).millisecondsSinceEpoch,
      );
      expect(update.arguments['restStartMs'], now.millisecondsSinceEpoch);

      // I "tick" del timer non generano aggiornamenti.
      final count = calls.length;
      rest.tick();
      rest.tick();
      await pumpEventQueue();
      expect(calls.length, count);

      state.endSession();
      await pumpEventQueue();
      expect(calls.last.method, 'end');
    },
  );

  test('la coda segue l\'esercizio aperto nell\'app', () async {
    final plan = state.addSamplePlan();
    final day = plan.days.first;
    state.startSession(plan.id, day.id);
    final croci = day.exercises[2];
    state.setFocus(croci);
    await pumpEventQueue();
    final steps = (calls.last.arguments['queue'] as Map)['steps'] as List;
    expect(steps.take(3).map((s) => s['name']), everyElement('Croci ai cavi'));
    expect(steps[3]['name'], 'Panca piana');
  });

  test('serie e peso dalla schermata di blocco: l\'app li rilegge', () async {
    final plan = state.addSamplePlan();
    final day = plan.days.first;
    final panca = day.exercises.first;
    state.startSession(plan.id, day.id);
    await pumpEventQueue();

    // Come RestActivityController.completeSetFromLockScreen e
    // adjustWeightFromLockScreen: modificano il JSON salvato.
    final json = jsonDecode(
      (await store.read('allenamento_v1'))!,
    ) as Map<String, dynamic>;
    final sets = (json['sets'] as Map<String, dynamic>?) ?? {};
    sets[panca.id] = [
      {
        'at': '2026-11-20T17:00:02.345Z',
        'kg': 30,
        'rip': 12,
        'tipo': 'riscaldamento',
      },
      {'at': '2026-11-20T17:01:02.345Z', 'kg': 60, 'rip': 10},
    ];
    json['sets'] = sets;
    json['next'] = {
      panca.id: {'kg': 62.5, 'rip': 10},
    };
    json['updatedAt'] = '2026-11-20T17:01:02.345Z';
    await store.write('allenamento_v1', jsonEncode(json));

    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
          channel.name,
          channel.codec.encodeMethodCall(const MethodCall('sessionChanged')),
          (_) {},
        );
    await pumpEventQueue();
    expect(state.session!.doneFor(panca), 1);
    expect(state.session!.warmupsDone(panca), 1);
    expect(state.session!.setsFor(panca).last.weightKg, 60);
    expect(
      state.suggestionFor(panca),
      const SetValues(weightKg: 62.5, reps: 10),
    );
    final steps = (calls.last.arguments['queue'] as Map)['steps'] as List;
    expect(steps.first['kg'], 62.5);
    expect(steps.first['set'], 2);
  });

  test('salta dalla schermata di blocco: l\'app si riallinea', () async {
    rest.start(90, 'Panca');
    expect(rest.isRunning, isTrue);
    // L'estensione toglie il recupero salvato e avvisa l'app.
    await store.write('recupero_v1', null);
    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
          channel.name,
          channel.codec.encodeMethodCall(const MethodCall('restChanged')),
          (_) {},
        );
    await pumpEventQueue();
    expect(rest.isRunning, isFalse);
  });

  test('+15s dalla schermata di blocco: nuova fine letta da fineMs', () async {
    rest.start(60, 'Panca');
    final newEnd = now.add(const Duration(seconds: 75));
    await store.write(
      'recupero_v1',
      '{"fine":"x","fineMs":${newEnd.millisecondsSinceEpoch},"totale":75,"prossimo":"Panca"}',
    );
    await rest.resync();
    expect(rest.endsAt, newEnd);
    expect(rest.totalSeconds, 75);
  });
}
