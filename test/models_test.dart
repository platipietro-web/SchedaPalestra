import 'package:flutter_test/flutter_test.dart';
import 'package:scheda_palestra/data/backup_file.dart';
import 'package:scheda_palestra/data/plan_file.dart';
import 'package:scheda_palestra/data/sample_plan.dart';
import 'package:scheda_palestra/models/models.dart';

void main() {
  group('Modelli', () {
    test('la scheda sopravvive a toJson/fromJson', () {
      final plan = buildSamplePlan();
      final back = WorkoutPlan.fromJson(plan.toJson());
      expect(back.id, plan.id);
      expect(back.name, plan.name);
      expect(back.days.length, 3);
      final e = plan.days.first.exercises.first;
      final e2 = back.days.first.exercises.first;
      expect(
        [e2.id, e2.name, e2.sets, e2.reps, e2.restSeconds, e2.weightKg],
        [e.id, e.name, e.sets, e.reps, e.restSeconds, e.weightKg],
      );
    });

    test('valori fuori scala vengono corretti, campi mancanti hanno default', () {
      final e = Exercise.fromJson({
        'nome': ' Squat ',
        'serie': 99,
        'recuperoSecondi': -5,
      });
      expect(e.name, 'Squat');
      expect(e.sets, Exercise.maxSets);
      expect(e.restSeconds, 0);
      expect(e.reps, '');
      expect(e.id, isNotEmpty);
    });

    test('esercizio senza nome non è valido', () {
      expect(() => Exercise.fromJson({'serie': 3}), throwsFormatException);
    });

    test('formattazione', () {
      expect(formatRest(90), '1:30');
      expect(formatRest(120), '2 min');
      expect(formatRest(45), '45 s');
      expect(formatSetsReps(4, '10'), '4 × 10');
      expect(formatSetsReps(3, ''), '3 serie');
    });

    test('sessione: conteggio serie limitato al numero previsto', () {
      const e = Exercise(id: 'x', name: 'Panca', sets: 2);
      final day = const WorkoutDay(id: 'd', name: 'A', exercises: [e]);
      final s = WorkoutSession(
        planId: 'p',
        dayId: 'd',
        startedAt: DateTime(2026),
        sets: {'x': List.generate(5, (_) => SetLog(at: DateTime(2026)))},
      );
      expect(s.doneFor(e), 2);
      expect(s.isDayDone(day), isTrue);
    });
  });

  group('Peso e ripetizioni', () {
    test('formato v1 con peso testuale viene convertito', () {
      final a = Exercise.fromJson({'nome': 'Panca', 'peso': '62,5 kg'});
      expect(a.weightKg, 62.5);
      final b = Exercise.fromJson({
        'nome': 'Dip',
        'peso': 'corpo libero',
        'note': 'lenti',
      });
      expect(b.weightKg, isNull);
      expect(b.notes, 'corpo libero · lenti');
    });

    test('formattazione e lettura dei kg', () {
      expect(formatKg(60), '60');
      expect(formatKg(62.5), '62,5');
      expect(formatKg(1.25), '1,25');
      expect(parseKg('62,5 kg'), 62.5);
      expect(parseKg('20'), 20);
      expect(parseKg('nessuno'), isNull);
      expect(formatSet(const SetValues(weightKg: 62.5, reps: 10)), '62,5 kg × 10');
      expect(formatSet(const SetValues(reps: 12)), '12 rip.');
      expect(formatThousands(4320), '4.320');
      expect(formatThousands(980), '980');
    });

    test('ripetizioni previste ed esercizi a tempo', () {
      Exercise ex(String reps) => Exercise(id: 'x', name: 'x', reps: reps);
      expect(ex('10').plannedReps, 10);
      expect(ex('8-12').plannedReps, 8);
      expect(ex('max').plannedReps, isNull);
      expect(ex('45 s').isTimed, isTrue);
      expect(ex('45 s').plannedReps, isNull);
      expect(ex('1 min').isTimed, isTrue);
      expect(ex('12').isTimed, isFalse);
    });

    test('massimale stimato (Epley) e statistiche', () {
      final at = DateTime(2026);
      expect(SetLog(weightKg: 100, reps: 1, at: at).estimatedOneRepMax, 100);
      expect(
        SetLog(weightKg: 60, reps: 10, at: at).estimatedOneRepMax,
        closeTo(80, 0.001),
      );
      final log = ExerciseLog(
        exerciseId: 'x',
        name: 'Panca Piana ',
        plannedSets: 2,
        plannedReps: '10',
        sets: [
          SetLog(weightKg: 60, reps: 10, at: at),
          SetLog(weightKg: 62.5, reps: 8, at: at),
        ],
      );
      expect(log.key, 'panca piana');
      expect(log.maxWeight, 62.5);
      expect(log.volume, 600 + 500);
      expect(log.maxReps, 10);
    });
  });

  group('Incremento peso', () {
    test('automatico: fine coi pesi leggeri, ampio coi carichi alti', () {
      expect(stepWeight(8, 1), 8.5);
      expect(stepWeight(9.5, 1), 10);
      expect(stepWeight(10, 1), 11);
      expect(stepWeight(24, 1), 25);
      expect(stepWeight(25, 1), 27.5);
      expect(stepWeight(60, 1), 62.5);
      expect(stepWeight(10, -1), 9.5);
      expect(stepWeight(25, -1), 24);
      expect(stepWeight(27.5, -1), 25);
      expect(stepWeight(0.5, -1), isNull);
      expect(stepWeight(null, 1), 1);
      expect(stepWeight(null, -1), isNull);
    });

    test('fisso: arrotonda al multiplo e si muove di quel passo', () {
      expect(stepWeight(20, 1, step: 1.25), 21.25);
      expect(stepWeight(21, 1, step: 1.25), 21.25);
      expect(stepWeight(21, -1, step: 1.25), 20);
      expect(stepWeight(12, 1, step: 2), 14);
      expect(stepWeight(null, 1, step: 5), 5);
      expect(stepWeight(2, -1, step: 2.5), isNull);
    });

    test('salvato nella scheda', () {
      final e = Exercise(id: 'x', name: 'Curl', weightKg: 8, weightStep: 1.25);
      final back = Exercise.fromJson(e.toJson());
      expect(back.weightStep, 1.25);
      expect(Exercise.fromJson({'nome': 'X'}).weightStep, isNull);
    });
  });

  group('File di scambio', () {
    test('encode → decode restituisce la stessa scheda', () {
      final plan = buildSamplePlan();
      final back = PlanFile.decode(PlanFile.encode(plan));
      expect(back.id, plan.id);
      expect(back.days.map((d) => d.name), plan.days.map((d) => d.name));
    });

    test('file non validi danno un messaggio comprensibile', () {
      for (final bad in [
        'non json',
        '[]',
        '{"formato":"altro"}',
        '{"formato":"scheda-palestra","versione":1}',
        '{"formato":"scheda-palestra","versione":1,"scheda":{"giorni":[{"esercizi":[{}]}]}}',
      ]) {
        expect(
          () => PlanFile.decode(bad),
          throwsA(isA<FormatException>()),
          reason: bad,
        );
      }
    });

    test('versione futura viene rifiutata', () {
      expect(
        () => PlanFile.decode(
          '{"formato":"scheda-palestra","versione":99,"scheda":{}}',
        ),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('versione più recente'),
          ),
        ),
      );
    });

    test('nome file leggibile', () {
      WorkoutPlan p(String name) =>
          WorkoutPlan(id: 'x', name: name, updatedAt: DateTime(2026));
      expect(PlanFile.fileNameFor(p('Forza 2026')), 'scheda-forza-2026.json');
      expect(PlanFile.fileNameFor(p('Scheda Più Massa')), 'scheda-piu-massa.json');
      expect(PlanFile.fileNameFor(p('!!!')), 'scheda.json');
    });
  });

  group('Backup', () {
    test('backup e scheda singola vengono riconosciuti', () {
      final plan = buildSamplePlan();
      final log = WorkoutLog(
        id: 'w1',
        planId: plan.id,
        planName: plan.name,
        dayId: plan.days.first.id,
        dayName: plan.days.first.name,
        startedAt: DateTime(2026, 11, 1, 18),
        endedAt: DateTime(2026, 11, 1, 19),
        exercises: [
          ExerciseLog(
            exerciseId: 'e',
            name: 'Panca piana',
            plannedSets: 1,
            plannedReps: '10',
            sets: [SetLog(weightKg: 60, reps: 10, at: DateTime(2026, 11, 1, 18))],
          ),
        ],
      );
      final text = BackupFile.encode(
        BackupData(plans: [plan], history: [log], activePlanId: plan.id),
        now: DateTime(2026, 11, 19),
      );
      final back = BackupFile.decodeAny(text);
      expect(back, isA<ImportedBackup>());
      final data = (back as ImportedBackup).data;
      expect(data.plans.single.id, plan.id);
      expect(data.history.single.exercises.single.sets.single.weightKg, 60);
      expect(data.activePlanId, plan.id);

      expect(BackupFile.decodeAny(PlanFile.encode(plan)), isA<ImportedPlan>());
      expect(() => BackupFile.decodeAny('ciao'), throwsFormatException);
      expect(
        BackupFile.fileName(DateTime(2026, 3, 7)),
        'backup-scheda-palestra-2026-03-07.json',
      );
    });
  });
}
