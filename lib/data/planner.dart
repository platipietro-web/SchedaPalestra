import 'dart:math' as math;

import '../l10n/strings.dart';
import '../models/models.dart';

/// Un passo ancora da fare nell'allenamento: una serie di lavoro, di
/// riscaldamento o un drop, con i valori proposti e il recupero che segue.
class PlannedStep {
  PlannedStep({
    required this.exercise,
    required this.kind,
    required this.index,
    required this.count,
    required this.values,
    required this.groupIndex,
    required this.round,
  });

  final Exercise exercise;
  final SetKind kind;

  /// Posizione (da 0) tra i passi dello stesso tipo, e quanti sono in tutto.
  final int index;
  final int count;

  /// Peso e ripetizioni proposti.
  final SetValues values;

  /// Gruppo (superserie) e giro a cui appartiene la serie.
  final int groupIndex;
  final int round;

  /// Recupero dopo questo passo, in secondi (0 = si passa subito al
  /// successivo).
  int rest = 0;

  int get number => index + 1;

  StepKindName get kindName => switch (kind) {
    SetKind.work => StepKindName.work,
    SetKind.warmup => StepKindName.warmup,
    SetKind.drop => StepKindName.drop,
  };

  /// "Serie 2 di 4".
  String get title => S.current.stepTitle(kindName, number, count);

  /// "Panca piana · serie 2 di 4".
  String get label =>
      '${exercise.name} · ${S.current.stepShort(kindName, number, count)}';

  String get nextKey => nextValuesKey(exercise, kind);
}

/// Valori proposti per un passo; [previous] è il passo precedente dello
/// stesso esercizio (fatto o pianificato), utile per i drop.
typedef SuggestValues = SetValues Function(
  Exercise e,
  SetKind kind,
  int index,
  SetValues? previous,
);

/// Esercizi raggruppati: una superserie è una sequenza di esercizi
/// consecutivi collegati con "superserie con il successivo".
List<List<Exercise>> exerciseGroups(WorkoutDay day) {
  final groups = <List<Exercise>>[];
  var current = <Exercise>[];
  for (final e in day.exercises) {
    current.add(e);
    if (!e.supersetNext) {
      groups.add(current);
      current = [];
    }
  }
  if (current.isNotEmpty) groups.add(current);
  return groups;
}

/// Tutti i passi che mancano, nell'ordine in cui farli.
///
/// Si parte dall'esercizio aperto dall'utente ([WorkoutSession.focusId]),
/// altrimenti da quello già iniziato, altrimenti dal primo da fare; poi gli
/// altri gruppi nell'ordine della scheda. Nelle superserie gli esercizi si
/// alternano a giri (A1 B1, recupero, A2 B2...).
List<PlannedStep> planSteps(
  WorkoutDay day,
  WorkoutSession s,
  SuggestValues suggest,
) {
  final groups = exerciseGroups(day);
  bool groupDone(List<Exercise> g) => g.every(s.isExerciseDone);
  int groupOf(Exercise e) =>
      groups.indexWhere((g) => g.any((x) => x.id == e.id));

  final focus = day.exercises
      .where((e) => e.id == s.focusId && !s.isExerciseDone(e))
      .firstOrNull;
  var start = focus == null ? -1 : groupOf(focus);
  if (start < 0) {
    start = groups.indexWhere(
      (g) =>
          !groupDone(g) && g.any((e) => s.isStarted(e) && !s.isExerciseDone(e)),
    );
  }
  if (start < 0) start = groups.indexWhere((g) => !groupDone(g));
  if (start < 0) return [];

  final order = [
    start,
    for (var i = 0; i < groups.length; i++)
      if (i != start && !groupDone(groups[i])) i,
  ];
  final steps = <PlannedStep>[
    for (final gi in order)
      ..._groupSteps(
        gi,
        groups[gi].where((e) => !s.isExerciseDone(e)).toList(),
        s,
        suggest,
        gi == start ? focus : null,
      ),
  ];
  for (var i = 0; i < steps.length; i++) {
    steps[i].rest = restBetween(
      steps[i],
      i + 1 < steps.length ? steps[i + 1] : null,
    );
  }
  return steps;
}

/// Recupero tra un passo e il successivo.
int restBetween(PlannedStep current, PlannedStep? next) {
  if (next == null) return 0; // giorno finito
  final e = current.exercise;
  // Drop: subito, senza recupero.
  if (next.kind == SetKind.drop && next.exercise.id == e.id) return 0;
  // Superserie: si passa all'esercizio successivo dello stesso giro.
  final sameRound =
      next.groupIndex == current.groupIndex &&
      next.exercise.id != e.id &&
      next.round == current.round &&
      next.kind != SetKind.warmup &&
      current.kind != SetKind.warmup;
  if (sameRound) return 0;
  if (current.kind == SetKind.warmup) return math.min(e.restSeconds, 60);
  return e.restSeconds;
}

List<PlannedStep> _groupSteps(
  int groupIndex,
  List<Exercise> members,
  WorkoutSession s,
  SuggestValues suggest,
  Exercise? focus,
) {
  if (members.isEmpty) return const [];
  final out = <PlannedStep>[];
  final work = {for (final e in members) e.id: s.doneFor(e)};
  final warmLeft = {for (final e in members) e.id: s.warmupsLeft(e)};
  final warmDone = {for (final e in members) e.id: s.warmupsDone(e)};
  final dropLeft = {for (final e in members) e.id: s.dropsLeft(e)};
  final dropDone = {for (final e in members) e.id: s.dropsDone(e)};
  final previous = {
    for (final e in members) e.id: s.setsFor(e).lastOrNull?.values,
  };
  bool hasWork(Exercise e) => work[e.id]! < e.sets;

  void emit(Exercise e, SetKind kind, int index, int count, int round) {
    final v = suggest(e, kind, index, previous[e.id]);
    previous[e.id] = v;
    out.add(
      PlannedStep(
        exercise: e,
        kind: kind,
        index: index,
        count: count,
        values: v,
        groupIndex: groupIndex,
        round: round,
      ),
    );
  }

  void warmups(Exercise e) {
    while (warmLeft[e.id]! > 0) {
      emit(e, SetKind.warmup, warmDone[e.id]!, e.warmupSets, -1);
      warmDone[e.id] = warmDone[e.id]! + 1;
      warmLeft[e.id] = warmLeft[e.id]! - 1;
    }
  }

  void drops(Exercise e, int round) {
    while (dropLeft[e.id]! > 0) {
      emit(e, SetKind.drop, dropDone[e.id]!, e.dropSets, round);
      dropDone[e.id] = dropDone[e.id]! + 1;
      dropLeft[e.id] = dropLeft[e.id]! - 1;
    }
  }

  void workSet(Exercise e) {
    final round = work[e.id]!;
    emit(e, SetKind.work, round, e.sets, round);
    work[e.id] = round + 1;
    if (!hasWork(e)) drops(e, round);
  }

  // 1. L'esercizio aperto dall'utente: il suo prossimo passo per primo.
  var focusDidWork = false;
  if (focus != null && members.any((e) => e.id == focus.id)) {
    if (warmLeft[focus.id]! > 0) {
      warmups(focus);
    } else if (hasWork(focus)) {
      workSet(focus);
      focusDidWork = true;
    } else {
      drops(focus, work[focus.id]! - 1);
    }
  }

  // 2. Drop rimasti in sospeso dopo l'ultima serie.
  for (final e in members) {
    if (!hasWork(e)) drops(e, work[e.id]! - 1);
  }

  // 3. Riscaldamenti. Il giro in corso parte dall'esercizio aperto, o da
  //    quello dopo se ha già fatto la sua serie di questo giro.
  final focusAt = focus == null
      ? -1
      : members.indexWhere((e) => e.id == focus.id);
  final startAt = focusAt < 0 ? 0 : (focusDidWork ? focusAt + 1 : focusAt);
  final rotated = [
    ...members.sublist(startAt % members.length),
    ...members.sublist(0, startAt % members.length),
  ];
  for (final e in rotated) {
    warmups(e);
  }

  // 4. Serie di lavoro a giri.
  var firstRound = true;
  while (members.any(hasWork)) {
    final r = members.where(hasWork).map((e) => work[e.id]!).reduce(math.min);
    for (final e in firstRound ? rotated : members) {
      if (hasWork(e) && work[e.id] == r) workSet(e);
    }
    firstRound = false;
  }
  return out;
}
