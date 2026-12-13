import 'package:flutter_test/flutter_test.dart';
import 'package:scheda_palestra/data/plan_text_parser.dart';
import 'package:scheda_palestra/l10n/strings.dart';

void main() {
  setUp(() => S.current = const S(AppLanguage.it));

  String describe(ParsedPlan p) => [
    for (final d in p.days)
      '${d.name}: ${d.exercises.map((e) => '${e.name} ${e.sets}x${e.repsSummary} ${e.restSeconds}s'
          '${e.weightKg == null ? '' : ' ${e.weightKg}kg'}'
          '${e.supersetNext ? ' +' : ''}').join(', ')}',
  ].join('\n');

  test('scheda classica a righe', () {
    final p = parsePlanText([
      'SCHEDA MASSA',
      'GIORNO A - PETTO E TRICIPITI',
      'Panca piana 4x10 rec 90"',
      'Croci con manubri 3 x 12 1\'',
      'Pushdown ai cavi 3X15 rec 60',
      'Giorno B',
      '1. Squat 5x5 rec 2\' 80 kg',
      '2. Leg press 4×12/10/8/6 rec 1\'30"',
      '3) Plank 3x30" rec 45"',
    ]);
    expect(p.title, 'Scheda Massa');
    expect(
      describe(p),
      'Giorno A - Petto e Tricipiti: Panca piana 4x10 90s, Croci con manubri 3x12 60s, '
      'Pushdown al cavo 3x15 60s\n'
      'Giorno B: Squat 5x5 120s 80.0kg, Leg press 4x12/10/8/6 90s, Plank 3x30s 45s',
    );
    final plank = p.days[1].exercises.last;
    expect(plank.isTimed, isTrue);
    expect(p.days[0].exercises.first.muscle, 'petto');
    expect(p.unrecognized, isEmpty);
  });

  test('tabella a colonne (righe ricomposte dalla foto)', () {
    final lines = groupIntoLines(const [
      TextBox('Esercizio', 0.05, 0.10, 0.2, 0.03),
      TextBox('Serie', 0.45, 0.10, 0.1, 0.03),
      TextBox('Rip', 0.60, 0.105, 0.1, 0.03),
      TextBox('Rec', 0.75, 0.10, 0.1, 0.03),
      TextBox('Lat machine', 0.05, 0.20, 0.25, 0.03),
      TextBox('4', 0.45, 0.205, 0.03, 0.03),
      TextBox('10', 0.60, 0.20, 0.05, 0.03),
      TextBox('90"', 0.75, 0.198, 0.05, 0.03),
      TextBox('Rematore con bilanciere', 0.05, 0.30, 0.35, 0.03),
      TextBox('3', 0.45, 0.30, 0.03, 0.03),
      TextBox('8-10', 0.60, 0.30, 0.08, 0.03),
      TextBox("2'", 0.75, 0.30, 0.05, 0.03),
    ]);
    expect(lines[1], 'Lat machine  4  10  90"');
    final p = parsePlanText(lines);
    expect(
      describe(p),
      'Giorno A: Lat machine 4x10 90s, Rematore con bilanciere 3x8-10 120s',
    );
  });

  test('superserie A1/A2 e con il "+"', () {
    final p = parsePlanText([
      'A1 Curl con bilanciere 3x10',
      'A2 French press 3x10 rec 90"',
      'B1 Alzate laterali 3x15',
      'Crunch 3x20',
      'Curl a martello + Pushdown ai cavi 3x12',
    ]);
    final names = p.days.single.exercises;
    expect(names.map((e) => e.supersetNext), [
      true,
      false,
      false,
      false,
      true,
      false,
    ]);
    expect(names[4].name, 'Curl a martello');
    expect(names[5].sets, 3);
  });

  test('nome e schema su due righe; riscaldamento e drop', () {
    final p = parsePlanText([
      'Lunedì',
      'Stacchi da terra',
      '4x6 rec 3\'',
      'Panca inclinata con manubri 3x10 + drop',
      'Squat 2 serie riscaldamento 4x8',
    ]);
    final day = p.days.single;
    expect(day.name, 'Lunedì');
    expect(day.exercises[0].name, 'Stacco da terra');
    expect(
      (
        day.exercises[0].sets,
        day.exercises[0].reps,
        day.exercises[0].restSeconds,
      ),
      (4, '6', 180),
    );
    expect(day.exercises[1].dropSets, 1);
    expect(day.exercises[2].warmupSets, 2);
    expect(day.exercises[2].sets, 4);
  });

  test('errori di lettura comuni e righe non capite', () {
    final p = parsePlanText([
      'Nome: Mario Rossi',
      'Pancа piana 4x1o',
      '12/03/2026',
      'Trazioni 4xmax rec 2\'',
    ]);
    expect(p.days.single.exercises.map((e) => '${e.name} ${e.repsSummary}'), [
      'Panca piana 10',
      'Trazioni max',
    ]);
    expect(p.unrecognized, ['Nome: Mario Rossi']);
  });

  test('"4 serie da 10" e inglese', () {
    final p = parsePlanText([
      'Day 1 - Push',
      'Bench press 4 sets of 8 rest 2 min',
      'Shoulder press 3 serie da 12',
    ]);
    expect(
      describe(p),
      'Day 1 - Push: Bench press 4x8 120s, Shoulder press 3x12 90s',
    );
  });
}
