import 'package:flutter_test/flutter_test.dart';
import 'package:scheda_palestra/data/app_state.dart';
import 'package:scheda_palestra/data/storage.dart';
import 'package:scheda_palestra/data/settings.dart';
import 'package:scheda_palestra/models/models.dart';
import 'package:scheda_palestra/services/pro.dart';

void main() {
  late MemoryStore store;
  late DateTime now;
  late AppState state;

  setUp(() {
    store = MemoryStore();
    now = DateTime(2026, 11, 19, 18);
    state = AppState(store, clock: () => now);
  });

  test('scheda di esempio: aggiunta, attiva e salvata', () async {
    final plan = state.addSamplePlan();
    expect(state.activePlan?.id, plan.id);

    final reloaded = AppState(store, clock: () => now);
    await reloaded.load();
    expect(reloaded.plans.single.name, plan.name);
    expect(reloaded.activePlan?.id, plan.id);
  });

  test('segnare le serie: 4×10 → 3 mancanti, poi annulla', () async {
    final plan = state.addSamplePlan();
    final day = plan.days.first;
    final panca = day.exercises.first; // 4 × 10
    state.startSession(plan.id, day.id);

    expect(state.completeSet(panca), isTrue);
    expect(state.session!.doneFor(panca), 1);
    expect(panca.sets - state.session!.doneFor(panca), 3);

    state.undoSet(panca);
    expect(state.session!.doneFor(panca), 0);

    for (var i = 0; i < panca.sets; i++) {
      state.completeSet(panca);
    }
    expect(state.completeSet(panca), isFalse, reason: 'già completato');
    expect(state.session!.isExerciseDone(panca), isTrue);

    // L'allenamento in corso sopravvive alla chiusura dell'app.
    final reloaded = AppState(store, clock: () => now);
    await reloaded.load();
    expect(reloaded.session!.doneFor(panca), panca.sets);
    expect(reloaded.session!.setsFor(panca).first.weightKg, 60);
  });

  test('un allenamento abbandonato da ore non viene ripreso ma salvato', () async {
    final plan = state.addSamplePlan();
    final day = plan.days.first;
    state.startSession(plan.id, day.id);
    state.completeSet(day.exercises.first);
    now = now.add(AppState.staleAfter + const Duration(minutes: 1));
    expect(state.session, isNull);
    expect(state.completeSet(day.exercises.first), isFalse);

    final reloaded = AppState(store, clock: () => now);
    await reloaded.load();
    expect(reloaded.session, isNull);
    expect(reloaded.history.single.totalSets, 1);
  });

  group('peso proposto', () {
    test('prima volta: peso e ripetizioni della scheda', () {
      final plan = state.addSamplePlan();
      final panca = plan.days.first.exercises.first; // 4 × 10, 60 kg
      state.startSession(plan.id, plan.days.first.id);
      expect(state.suggestionFor(panca), const SetValues(weightKg: 60, reps: 10));
    });

    test('dopo un allenamento: la stessa serie dell\'ultima volta', () {
      final plan = state.addSamplePlan();
      final day = plan.days.first;
      final panca = day.exercises.first;
      state.startSession(plan.id, day.id);
      state.setNextValues(panca, const SetValues(weightKg: 60, reps: 10));
      state.completeSet(panca);
      state.setNextValues(panca, const SetValues(weightKg: 62.5, reps: 8));
      state.completeSet(panca); // le serie dopo restano a 62,5 × 8
      state.completeSet(panca);
      expect(
        state.session!.setsFor(panca).map((s) => s.values),
        const [
          SetValues(weightKg: 60, reps: 10),
          SetValues(weightKg: 62.5, reps: 8),
          SetValues(weightKg: 62.5, reps: 8),
        ],
      );
      final log = state.endSession()!;
      expect(log.exercises.single.sets.length, 3);

      now = now.add(const Duration(days: 3));
      state.startSession(plan.id, day.id);
      expect(state.suggestionFor(panca), const SetValues(weightKg: 60, reps: 10));
      state.completeSet(panca);
      expect(state.suggestionFor(panca), const SetValues(weightKg: 62.5, reps: 8));
      state.completeSet(panca);
      state.completeSet(panca);
      // 4ª serie: l'ultima volta erano 3, si usa l'ultima.
      expect(state.suggestionFor(panca), const SetValues(weightKg: 62.5, reps: 8));
    });

    test('stesso esercizio in un\'altra scheda (riconosciuto per nome)', () {
      final a = state.addSamplePlan();
      final panca = a.days.first.exercises.first;
      state.startSession(a.id, a.days.first.id);
      state.setNextValues(panca, const SetValues(weightKg: 70, reps: 6));
      state.completeSet(panca);
      state.endSession();

      final b = state.createPlan('Nuova');
      final altra = Exercise(id: 'z', name: '  panca PIANA', weightKg: 40);
      state.savePlan(b.copyWith(days: [
        WorkoutDay(id: 'd', name: 'A', exercises: [altra]),
      ]));
      state.startSession(b.id, 'd');
      expect(state.suggestionFor(altra).weightKg, 70);
      expect(state.exerciseHistory('panca piana').length, 1);
    });
  });

  test('ricomincia scarta, cambio giorno salva quello in corso', () {
    final plan = state.addSamplePlan();
    final a = plan.days[0], b = plan.days[1];
    state.startSession(plan.id, a.id);
    state.completeSet(a.exercises.first);
    state.restartSession();
    expect(state.session!.totalLogged, 0);
    expect(state.history, isEmpty);

    state.completeSet(a.exercises.first);
    state.startSession(plan.id, b.id);
    expect(state.history.single.dayName, a.name);
    expect(state.isSessionFor(plan.id, b.id), isTrue);
  });

  test('backup: unione senza perdere dati, ripetibile', () {
    final plan = state.addSamplePlan();
    final day = plan.days.first;
    state.startSession(plan.id, day.id);
    state.completeSet(day.exercises.first);
    state.endSession();
    final backup = state.backup();

    final other = AppState(MemoryStore(), clock: () => now);
    other.createPlan('Già presente');
    var r = other.mergeBackup(backup);
    expect((r.newPlans, r.updatedPlans, r.newWorkouts), (1, 0, 1));
    expect(other.plans.length, 2);
    expect(other.history.length, 1);

    r = other.mergeBackup(backup);
    expect((r.newPlans, r.updatedPlans, r.newWorkouts), (0, 0, 0));
    expect(other.history.length, 1);
  });

  test('elimina e ripristina un allenamento dello storico', () {
    final plan = state.addSamplePlan();
    state.startSession(plan.id, plan.days.first.id);
    state.completeSet(plan.days.first.exercises.first);
    final log = state.endSession()!;
    state.deleteWorkoutLog(log.id);
    expect(state.history, isEmpty);
    state.restoreWorkoutLog(log);
    expect(state.history.single.id, log.id);
  });

  test('eliminare il giorno in corso chiude l\'allenamento', () {
    final plan = state.addSamplePlan();
    final day = plan.days.first;
    state.startSession(plan.id, day.id);
    state.savePlan(plan.copyWith(days: plan.days.skip(1).toList()));
    expect(state.session, isNull);
  });

  test('eliminare la scheda attiva passa alla successiva', () {
    final a = state.createPlan('A');
    final b = state.createPlan('B');
    expect(state.activePlan?.id, b.id);
    state.deletePlan(b.id);
    expect(state.activePlan?.id, a.id);
    state.deletePlan(a.id);
    expect(state.activePlan, isNull);
  });

  test('import: sostituisci o tieni entrambe', () {
    final original = state.addSamplePlan();
    final updated = original.copyWith(name: 'Aggiornata dal PC');

    state.importPlan(updated, replaceExisting: true);
    expect(state.plans.length, 1);
    expect(state.plans.single.name, 'Aggiornata dal PC');

    final copy = state.importPlan(updated, replaceExisting: false);
    expect(state.plans.length, 2);
    expect(copy.id, isNot(original.id));
    expect(copy.name, contains('importata'));
    expect(state.activePlan?.id, copy.id);
  });

  test('duplica scheda', () {
    final plan = state.createPlan('Base');
    state.savePlan(plan.copyWith(days: [
      const WorkoutDay(id: 'd1', name: 'A'),
    ]));
    final copy = state.duplicatePlan(plan.id);
    expect(copy.id, isNot(plan.id));
    expect(copy.days.single.name, 'A');
    expect(state.plans.length, 2);
  });

  group('Pro e impostazioni', () {
    test('finestra dello storico: 30 giorni senza Pro, tutto con Pro', () async {
      final pro = FakeProStore(store);
      await pro.init();
      final since = pro.historySince(DateTime(2026, 11, 19, 18))!;
      expect(since, DateTime(2026, 10, 20));
      await pro.buy();
      expect(pro.isPro, isTrue);
      expect(pro.historySince(DateTime(2026, 11, 19)), isNull);

      // L'acquisto resta valido anche al riavvio (senza rete).
      final again = FakeProStore(store, purchasable: false);
      await again.init();
      expect(again.isPro, isTrue);
    });

    test('acquisto annullato: niente Pro', () async {
      final pro = FakeProStore(store, result: PurchaseResult.cancelled);
      await pro.init();
      expect(await pro.buy(), PurchaseResult.cancelled);
      expect(pro.isPro, isFalse);
    });

    test('storico filtrato: i vecchi sono nascosti, non cancellati', () {
      final plan = state.addSamplePlan();
      final day = plan.days.first;
      for (final d in [40, 5]) {
        now = DateTime(2026, 11, 19).subtract(Duration(days: d));
        state.startSession(plan.id, day.id);
        state.completeSet(day.exercises.first);
        state.endSession();
      }
      final since = DateTime(2026, 10, 20);
      expect(state.historySince(since).length, 1);
      expect(state.hiddenBefore(since), 1);
      expect(state.exerciseHistory('panca piana', since: since).length, 1);
      expect(state.exerciseHistory('panca piana').length, 2);
      expect(state.history.length, 2);
    });

    test('colore Pro torna all\'arancio senza Pro', () async {
      final settings = AppSettings(store);
      settings.setAccent(AccentColor.blu);
      expect(settings.effectiveAccent(isPro: false), AccentColor.arancio);
      expect(settings.effectiveAccent(isPro: true), AccentColor.blu);
      final reloaded = AppSettings(store);
      await reloaded.load();
      expect(reloaded.accent, AccentColor.blu);
    });
  });
}
