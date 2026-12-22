import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scheda_palestra/l10n/strings.dart';
import 'package:scheda_palestra/models/models.dart';
import 'package:scheda_palestra/ui/share/workout_share.dart';
import 'package:scheda_palestra/ui/theme.dart';

void main() {
  final start = DateTime(2026, 12, 22, 18);
  SetLog set(double? kg, int? reps, {SetKind kind = SetKind.work}) =>
      SetLog(weightKg: kg, reps: reps, at: start, kind: kind);

  const panca = Exercise(id: 'p', name: 'Panca piana', sets: 3, reps: '10');
  const plank = Exercise(id: 'k', name: 'Plank', sets: 2, reps: '45 s');
  const croci = Exercise(id: 'c', name: 'Croci ai cavi', sets: 3, reps: '12');
  const day = WorkoutDay(
    id: 'a',
    name: 'A – Petto e tricipiti',
    exercises: [panca, plank, croci],
  );

  setUp(() => S.current = const S(AppLanguage.it));

  group('riepilogo dall\'allenamento appena finito', () {
    final session = WorkoutSession(
      planId: 'x',
      dayId: 'a',
      startedAt: start,
      updatedAt: start.add(const Duration(minutes: 48)),
      sets: {
        'p': [
          set(30, 10, kind: SetKind.warmup),
          set(60, 10),
          set(62.5, 10),
          set(62.5, 10),
          set(45, 8, kind: SetKind.drop),
        ],
        'k': [set(null, null), set(null, null)],
      },
    );
    final summary = ShareSummary.fromSession(session, day);

    test('serie di lavoro, durata e completamento', () {
      expect(summary.sets, 5);
      expect(summary.plannedSets, 8);
      expect(summary.complete, isFalse);
      expect(summary.duration.inMinutes, 48);
      expect(summary.completion, closeTo(5 / 8, 1e-9));
    });

    test('volume: lavoro e drop, non il riscaldamento', () {
      expect(summary.volume, 600 + 625 + 625 + 360);
    });

    test('solo gli esercizi fatti, con schema e peso migliore', () {
      expect(summary.exercises.map((e) => e.name), ['Panca piana', 'Plank']);
      final p = summary.exercises.first;
      expect(p.scheme, '3 × 10');
      expect(p.best, '62,5 kg');
      final k = summary.exercises.last;
      expect(k.scheme, '2 serie');
      expect(k.best, isNull);
    });

    test('nome del file con la data', () {
      expect(summary.fileName, 'allenamento-2026-12-22.png');
    });
  });

  test('ripetizioni diverse: "4 serie" invece di "4 × …"', () {
    final e = ShareExercise.fromSets('Lat machine', [
      set(50, 12),
      set(52.5, 10),
      set(55, 8),
      set(57.5, 6),
    ]);
    expect(e.scheme, '4 serie');
    expect(e.best, '57,5 kg');
  });

  for (final lang in AppLanguage.values) {
    for (final style in ShareCardStyle.values) {
      testWidgets('immagine senza sbordare (${lang.code}, ${style.name})', (
        tester,
      ) async {
        S.current = S(lang);
        final summary = ShareSummary(
          dayName: 'B – Schiena, bicipiti e avambracci con nome molto lungo',
          date: start,
          duration: const Duration(minutes: 125),
          sets: 24,
          plannedSets: 24,
          volume: 12345,
          exercises: [
            for (var i = 0; i < 7; i++)
              ShareExercise(
                name: 'Rematore con bilanciere presa supina numero $i',
                scheme: '4 × 12',
                best: '127,5 kg',
              ),
          ],
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: buildTheme(Brightness.light),
            locale: lang.locale,
            supportedLocales: [for (final l in AppLanguage.values) l.locale],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: Center(
              child: WorkoutShareCard(summary: summary, style: style),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
        expect(find.text(S(lang).shareMore(3)), findsOneWidget);
        S.current = const S(AppLanguage.it);
      });
    }
  }
}
