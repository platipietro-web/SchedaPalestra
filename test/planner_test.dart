import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:scheda_palestra/data/app_state.dart';
import 'package:scheda_palestra/data/planner.dart';
import 'package:scheda_palestra/data/storage.dart';
import 'package:scheda_palestra/models/models.dart';

void main() {
  late AppState state;
  late DateTime now;

  setUp(() {
    now = DateTime(2026, 11, 26, 18);
    state = AppState(MemoryStore(), clock: () => now);
  });

  /// Crea una scheda con un giorno fatto di [exercises] e avvia l'allenamento.
  WorkoutDay start(List<Exercise> exercises) {
    final plan = state.createPlan('Test');
    final day = WorkoutDay(id: 'd', name: 'A', exercises: exercises);
    state.savePlan(plan.copyWith(days: [day]));
    state.startSession(plan.id, day.id);
    return day;
  }

  String describe(List<PlannedStep> steps) => steps
      .map((s) => '${s.exercise.name}${s.kind.name[0]}${s.number}/${s.rest}')
      .join(' ');

  test('piramidale: ripetizioni diverse per ogni serie', () {
    start([
      const Exercise(
        id: 'p',
        name: 'Panca',
        sets: 4,
        reps: '10',
        repsPerSet: ['12', '10', '8', '6'],
        weightKg: 40,
        restSeconds: 90,
      ),
    ]);
    final steps = state.plannedSteps();
    expect(steps.map((s) => s.values.reps), [12, 10, 8, 6]);
    expect(steps.first.title, 'Serie 1 di 4');
    expect(steps.first.label, 'Panca · serie 1 di 4');
    expect(steps.map((s) => s.rest), [90, 90, 90, 0]);
  });

  test('superserie: A1 B1 senza pausa, recupero dopo il giro', () {
    start([
      const Exercise(
        id: 'a',
        name: 'A',
        sets: 3,
        restSeconds: 60,
        supersetNext: true,
      ),
      const Exercise(id: 'b', name: 'B', sets: 3, restSeconds: 90),
      const Exercise(id: 'c', name: 'C', sets: 2, restSeconds: 45),
    ]);
    expect(
      describe(state.plannedSteps()),
      'Aw1/0 Bw1/90 Aw2/0 Bw2/90 Aw3/0 Bw3/90 Cw1/45 Cw2/0',
    );

    // In app: dopo A1 si apre B senza recupero, dopo B1 il recupero.
    var r = state.logStep(
      state.plannedSteps().first,
      const SetValues(reps: 10),
    );
    expect((r.rest, r.next!.exercise.name, r.next!.number), (0, 'B', 1));
    r = state.logStep(state.plannedSteps().first, const SetValues(reps: 10));
    expect((r.rest, r.next!.exercise.name, r.next!.number), (90, 'A', 2));
  });

  test('superserie: se apro B per primo, il giro continua con A', () {
    final day = start([
      const Exercise(
        id: 'a',
        name: 'A',
        sets: 2,
        restSeconds: 60,
        supersetNext: true,
      ),
      const Exercise(id: 'b', name: 'B', sets: 2, restSeconds: 90),
    ]);
    state.setFocus(day.exercises[1]);
    expect(describe(state.plannedSteps()), 'Bw1/0 Aw1/60 Aw2/0 Bw2/0');
  });

  test('riscaldamento: metà peso, recupero breve, poi le serie', () {
    start([
      const Exercise(
        id: 's',
        name: 'Squat',
        sets: 3,
        warmupSets: 2,
        weightKg: 60,
        restSeconds: 120,
      ),
    ]);
    final steps = state.plannedSteps();
    expect(
      describe(steps),
      'Squatw1/60 Squatw2/60 Squatw1/120 Squatw2/120 Squatw3/0',
    );
    expect(steps.first.kind, SetKind.warmup);
    expect(steps.first.values.weightKg, 30);
    expect(steps.first.title, 'Riscaldamento 1 di 2');
    expect(steps[2].values.weightKg, 60);
  });

  test('saltare il riscaldamento', () {
    final day = start([
      const Exercise(id: 's', name: 'S', sets: 2, warmupSets: 2, weightKg: 60),
    ]);
    state.skipKind(day.exercises.first, SetKind.warmup);
    expect(state.plannedSteps().first.kind, SetKind.work);
  });

  test('drop set: subito dopo l\'ultima serie, peso ridotto', () {
    start([
      const Exercise(
        id: 'c',
        name: 'Curl',
        sets: 2,
        dropSets: 2,
        weightKg: 40,
        restSeconds: 60,
      ),
      const Exercise(id: 'x', name: 'X', sets: 1, restSeconds: 30),
    ]);
    final steps = state.plannedSteps();
    expect(describe(steps), 'Curlw1/60 Curlw2/0 Curld1/0 Curld2/60 Xw1/0');
    expect(steps[2].values.weightKg, 30);
    expect(steps[3].values.weightKg, 22);
    expect(steps[2].title, 'Drop 1 di 2');
  });

  test('esercizio finito solo dopo i drop; stato salvato e riletto', () async {
    final day = start([
      const Exercise(id: 'c', name: 'Curl', sets: 1, dropSets: 1, weightKg: 20),
    ]);
    final curl = day.exercises.first;
    state.completeSet(curl);
    expect(state.session!.doneFor(curl), 1);
    expect(state.session!.isExerciseDone(curl), isFalse);
    state.completeSet(curl);
    expect(state.session!.isExerciseDone(curl), isTrue);
    expect(state.session!.setsFor(curl).map((s) => s.kind), [
      SetKind.work,
      SetKind.drop,
    ]);

    final json = state.session!.toJson();
    final back = WorkoutSession.fromJson(
      jsonDecode(jsonEncode(json)) as Map<String, dynamic>,
    );
    expect(back.setsFor(curl).last.kind, SetKind.drop);
  });

  test('l\'esercizio aperto viene per primo', () {
    final day = start([
      const Exercise(id: 'a', name: 'A', sets: 2),
      const Exercise(id: 'b', name: 'B', sets: 2),
    ]);
    state.setFocus(day.exercises[1]);
    expect(state.plannedSteps().first.exercise.name, 'B');
    expect(state.nextExercise(day)!.name, 'B');
  });

  test('il peso cambiato vale per le serie dopo, il drop si ricalcola', () {
    final day = start([
      const Exercise(id: 'c', name: 'Curl', sets: 2, dropSets: 2, weightKg: 20),
    ]);
    final curl = day.exercises.first;
    state.setNextValues(curl, const SetValues(weightKg: 24, reps: 10));
    final steps = state.plannedSteps();
    expect(steps.take(2).map((s) => s.values.weightKg), [24, 24]);
    expect(steps[2].values.weightKg, 18); // 75% di 24
  });

  test('record e volume: solo serie di lavoro (il drop conta nel volume)', () {
    final at = DateTime(2026);
    final log = ExerciseLog(
      exerciseId: 'x',
      name: 'Panca',
      plannedSets: 2,
      plannedReps: '10',
      sets: [
        SetLog(weightKg: 30, reps: 10, at: at, kind: SetKind.warmup),
        SetLog(weightKg: 60, reps: 10, at: at),
        SetLog(weightKg: 62.5, reps: 8, at: at),
        SetLog(weightKg: 45, reps: 10, at: at, kind: SetKind.drop),
      ],
    );
    expect(log.maxWeight, 62.5);
    expect(log.workSets.length, 2);
    expect(log.volume, 600 + 500 + 450);
  });

  test('schede vecchie: campi nuovi con valori di default', () {
    final e = Exercise.fromJson({
      'nome': 'Panca',
      'serie': 3,
      'ripetizioni': '10',
    });
    expect(
      (e.warmupSets, e.dropSets, e.supersetNext, e.repsPerSet, e.tempo),
      (0, 0, false, null, ''),
    );
    final full = Exercise.fromJson(
      const Exercise(
        id: 'x',
        name: 'Panca',
        sets: 3,
        repsPerSet: ['12', '10', '8'],
        warmupSets: 1,
        dropSets: 1,
        tempo: '3-1-1',
        muscle: 'petto',
        supersetNext: true,
      ).toJson(),
    );
    expect(full.repsSummary, '12/10/8');
    expect(
      (
        full.warmupSets,
        full.dropSets,
        full.tempo,
        full.muscle,
        full.supersetNext,
      ),
      (1, 1, '3-1-1', 'petto', true),
    );
  });
}
