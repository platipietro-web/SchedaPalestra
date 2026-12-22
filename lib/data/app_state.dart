import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/models.dart';
import '../l10n/strings.dart';
import 'backup_file.dart';
import 'planner.dart';
import 'sample_plan.dart';
import 'storage.dart';

/// Stato dell'app: schede salvate, scheda attiva, allenamento in corso e
/// storico degli allenamenti. Ogni modifica viene salvata subito in locale.
class AppState extends ChangeNotifier {
  AppState(this._store, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  /// Un allenamento senza serie segnate da così tanto tempo è considerato
  /// finito: viene salvato nello storico e la volta dopo si riparte da zero.
  static const staleAfter = Duration(hours: 6);

  static const _plansKey = 'schede_v1';
  static const _sessionKey = 'allenamento_v1';
  static const _historyKey = 'storico_v1';
  static const _freePhotoKey = 'foto_gratis_usata_v1';

  final KeyValueStore _store;
  final DateTime Function() _clock;

  List<WorkoutPlan> _plans = [];
  String? _activePlanId;
  WorkoutSession? _session;

  /// Allenamenti conclusi, dal più recente.
  List<WorkoutLog> _history = [];

  bool _freePhotoUsed = false;

  /// Chiamato ogni volta che un allenamento finisce nello storico (es. per
  /// salvarlo in Apple Salute).
  void Function(WorkoutLog log)? onWorkoutArchived;

  /// La scheda gratuita da foto è già stata usata.
  bool get freePhotoImportUsed => _freePhotoUsed;

  void markFreePhotoImportUsed() {
    if (_freePhotoUsed) return;
    _freePhotoUsed = true;
    _store.write(_freePhotoKey, '1');
    notifyListeners();
  }

  List<WorkoutPlan> get plans => List.unmodifiable(_plans);

  List<WorkoutLog> get history => List.unmodifiable(_history);

  WorkoutPlan? get activePlan => planById(_activePlanId) ?? _plans.firstOrNull;

  /// Allenamento in corso (null se non c'è o se è stato abbandonato).
  WorkoutSession? get session {
    final s = _session;
    if (s == null || _isStale(s)) return null;
    return s;
  }

  bool _isStale(WorkoutSession s) =>
      _clock().difference(s.updatedAt) > staleAfter;

  WorkoutPlan? planById(String? id) {
    if (id == null) return null;
    for (final p in _plans) {
      if (p.id == id) return p;
    }
    return null;
  }

  // ---------------------------------------------------------------------------
  // Caricamento e salvataggio

  Future<void> load() async {
    final raw = await _store.read(_plansKey);
    if (raw != null) {
      try {
        final json = jsonDecode(raw) as Map<String, dynamic>;
        _plans = (json['schede'] as List)
            .map((p) => WorkoutPlan.fromJson(p as Map<String, dynamic>))
            .toList();
        _activePlanId = json['attiva'] as String?;
      } catch (e) {
        debugPrint('Dati salvati illeggibili, ignorati: $e');
      }
    }
    final rawHistory = await _store.read(_historyKey);
    if (rawHistory != null) {
      try {
        _history =
            (jsonDecode(rawHistory) as List)
                .map((w) => WorkoutLog.fromJson(w as Map<String, dynamic>))
                .toList()
              ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
      } catch (e) {
        debugPrint('Storico illeggibile, ignorato: $e');
      }
    }
    _freePhotoUsed = await _store.read(_freePhotoKey) != null;
    final rawSession = await _store.read(_sessionKey);
    if (rawSession != null) {
      try {
        _session = WorkoutSession.fromJson(
          jsonDecode(rawSession) as Map<String, dynamic>,
        );
      } catch (_) {
        _session = null;
      }
    }
    _dropSessionIfOrphan();
    final s = _session;
    if (s != null && _isStale(s)) {
      _archive(s);
      _session = null;
      _saveSession();
    }
    notifyListeners();
  }

  Future<void> _savePlans() => _store.write(
    _plansKey,
    jsonEncode({
      'attiva': _activePlanId,
      'schede': _plans.map((p) => p.toJson()).toList(),
    }),
  );

  Future<void> _saveHistory() => _store.write(
    _historyKey,
    jsonEncode(_history.map((w) => w.toJson()).toList()),
  );

  Future<void> _saveSession() => _store.write(
    _sessionKey,
    _session == null ? null : jsonEncode(_session!.toJson()),
  );

  void _changedPlans() {
    _dropSessionIfOrphan();
    notifyListeners();
    _savePlans();
  }

  void _changedSession() {
    notifyListeners();
    _saveSession();
  }

  /// Se la scheda o il giorno dell'allenamento in corso non esistono più,
  /// l'allenamento viene chiuso.
  void _dropSessionIfOrphan() {
    final s = _session;
    if (s == null) return;
    if (planById(s.planId)?.dayById(s.dayId) == null) {
      _session = null;
      _saveSession();
    }
  }

  // ---------------------------------------------------------------------------
  // Schede

  void setActivePlan(String id) {
    if (planById(id) == null) return;
    _activePlanId = id;
    _changedPlans();
  }

  WorkoutPlan createPlan(String name) {
    final plan = WorkoutPlan(id: newId(), name: name, updatedAt: _clock());
    addPlan(plan);
    return plan;
  }

  WorkoutPlan addSamplePlan() {
    final plan = buildSamplePlan();
    addPlan(plan);
    return plan;
  }

  /// Aggiunge una scheda e la rende attiva.
  void addPlan(WorkoutPlan plan) {
    _plans = [..._plans, plan];
    _activePlanId = plan.id;
    _changedPlans();
  }

  /// Sostituisce la scheda con lo stesso id (dopo una modifica).
  void savePlan(WorkoutPlan plan) {
    _plans = [
      for (final p in _plans)
        if (p.id == plan.id) plan.copyWith(updatedAt: _clock()) else p,
    ];
    _changedPlans();
  }

  void deletePlan(String id) {
    _plans = _plans.where((p) => p.id != id).toList();
    if (_activePlanId == id) _activePlanId = _plans.firstOrNull?.id;
    _changedPlans();
  }

  WorkoutPlan duplicatePlan(String id, {String? name}) {
    final source = planById(id)!;
    final copy = source.copyWith(
      id: newId(),
      name: name ?? S.current.copyName(source.name),
      updatedAt: _clock(),
    );
    addPlan(copy);
    return copy;
  }

  /// Importa una scheda letta da file. Con [replaceExisting] sovrascrive la
  /// scheda che ha lo stesso id, altrimenti la aggiunge come nuova scheda.
  WorkoutPlan importPlan(WorkoutPlan plan, {required bool replaceExisting}) {
    if (replaceExisting && planById(plan.id) != null) {
      _plans = [for (final p in _plans) p.id == plan.id ? plan : p];
      _activePlanId = plan.id;
      _changedPlans();
      return plan;
    }
    final toAdd = planById(plan.id) == null
        ? plan
        : plan.copyWith(id: newId(), name: S.current.importedName(plan.name));
    addPlan(toAdd);
    return toAdd;
  }

  // ---------------------------------------------------------------------------
  // Allenamento in corso

  bool isSessionFor(String planId, String dayId) =>
      session?.planId == planId && session?.dayId == dayId;

  /// Inizia l'allenamento di un giorno. Se ce n'era un altro con delle
  /// serie fatte, viene salvato nello storico.
  void startSession(String planId, String dayId) {
    final previous = _session;
    if (previous != null) _archive(previous);
    _session = WorkoutSession(
      planId: planId,
      dayId: dayId,
      startedAt: _clock(),
    );
    _changedSession();
  }

  /// Ricomincia da zero lo stesso giorno, scartando le serie fatte.
  void restartSession() {
    final s = _session;
    if (s == null) return;
    _session = WorkoutSession(
      planId: s.planId,
      dayId: s.dayId,
      startedAt: _clock(),
    );
    _changedSession();
  }

  /// Chiude l'allenamento e lo salva nello storico (se c'è almeno una serie).
  WorkoutLog? endSession() {
    final s = _session;
    final log = s == null ? null : _archive(s);
    _session = null;
    _changedSession();
    return log;
  }

  /// Giorno dell'allenamento in corso.
  WorkoutDay? get sessionDay {
    final s = session;
    return s == null ? null : planById(s.planId)?.dayById(s.dayId);
  }

  /// Passi che mancano nel giorno dell'allenamento, nell'ordine in cui
  /// farli (vedi [planSteps]).
  List<PlannedStep> plannedSteps([WorkoutDay? day]) {
    final s = session;
    final d = day ?? sessionDay;
    if (s == null || d == null) return const [];
    return planSteps(d, s, suggestionForStep);
  }

  /// L'esercizio da fare adesso (null se il giorno è finito).
  Exercise? nextExercise(WorkoutDay day) =>
      plannedSteps(day).firstOrNull?.exercise;

  /// L'utente apre un esercizio (anche la schermata di blocco lo segue).
  void setFocus(Exercise e) {
    final s = session;
    if (s == null || s.focusId == e.id) return;
    _session = s.copyWith(focusId: () => e.id);
    _changedSession();
  }

  /// Rilegge l'allenamento salvato: dalla schermata di blocco si possono
  /// segnare serie e cambiare il peso mentre l'app è in background.
  Future<void> reloadSession() async {
    await _store.reload();
    final raw = await _store.read(_sessionKey);
    WorkoutSession? fresh;
    if (raw != null) {
      try {
        fresh = WorkoutSession.fromJson(
          jsonDecode(raw) as Map<String, dynamic>,
        );
      } catch (_) {
        fresh = null;
      }
    }
    if (fresh == null && _session == null) return;
    _session = fresh;
    notifyListeners();
  }

  /// Coda dei passi che mancano, con peso e ripetizioni proposti e il
  /// recupero dopo ciascuno: serve alla schermata di blocco per segnare le
  /// serie anche con l'app chiusa.
  Map<String, Object?>? liveQueue() {
    final s = session;
    final day = sessionDay;
    if (s == null || day == null) return null;
    final t = S.current;
    return {
      'planId': s.planId,
      'dayId': s.dayId,
      'dayName': day.name,
      'total': day.totalSets,
      'done': s.doneInDay(day),
      'steps': [
        for (final step in plannedSteps(day))
          <String, Object?>{
            'exerciseId': step.exercise.id,
            'name': step.exercise.name,
            'kind': step.kind.name,
            'title': step.title,
            'label': step.label,
            'set': step.number,
            'sets': step.count,
            'kg': step.values.weightKg,
            'reps': step.values.reps,
            'repsLabel': step.exercise.isTimedFor(step.index)
                ? step.exercise.repsFor(step.index)
                : '',
            'rest': step.rest,
            'step': step.exercise.weightStep,
            'nextKey': step.nextKey,
          },
      ],
      // Testi e formati per la parte nativa, nella lingua scelta.
      'strings': {
        'decimalComma': t.decimalComma,
        'reps': t.repsUnit,
        'noWeight': t.noWeightTitle,
        'progress': t.progress(0, 0).replaceAll('0/0', '%d/%d'),
        'done': t.liveDone,
        'restOver': t.liveRestOver,
        'finished': t.liveFinished,
        'greatJob': t.liveGreatJob,
        'skipRest': t.skipRestLabel,
        'less': t.less(t.weightWord),
        'more': t.more2(t.weightWord),
        'notificationTitle': t.restNotificationTitle,
        'notificationBody': t.restNotificationBody('%@'),
        'notificationGeneric': t.restNotificationGeneric,
        // Apple Watch.
        'rest': t.rest,
        'skip': t.skip,
        'then': t.thenLabel('%@'),
        'idleTitle': t.watchIdleTitle,
        'idleHint': t.watchIdleHint,
      },
    };
  }

  /// Valori proposti per un passo:
  /// 1. quelli scelti dall'utente durante questo allenamento;
  /// 2. altrimenti quelli della stessa serie dell'ultimo allenamento con
  ///    questo esercizio;
  /// 3. altrimenti quelli della scheda (riscaldamento ≈ metà peso, drop ≈
  ///    tre quarti del peso precedente).
  SetValues suggestionForStep(
    Exercise e,
    SetKind kind,
    int index, [
    SetValues? previous,
  ]) {
    final override = session?.next[nextValuesKey(e, kind)];
    if (override != null) return override;
    final setIndex = switch (kind) {
      SetKind.work => index,
      SetKind.warmup => 0,
      SetKind.drop => e.sets - 1,
    };
    final timed = e.isTimedFor(setIndex);
    final planned = e.plannedRepsFor(setIndex);
    final last = lastLogFor(e.name)?.sets.where((x) => x.kind == kind).toList();
    if (last != null && last.isNotEmpty) {
      final v = last[index.clamp(0, last.length - 1)];
      return SetValues(
        weightKg: v.weightKg,
        reps: timed ? null : (v.reps ?? planned),
      );
    }
    return switch (kind) {
      SetKind.work => SetValues(weightKg: e.weightKg, reps: planned),
      SetKind.warmup => SetValues(
        weightKg: scaledWeight(
          suggestionForStep(e, SetKind.work, 0).weightKg,
          0.5,
          step: e.weightStep,
        ),
        reps: planned,
      ),
      SetKind.drop => SetValues(
        weightKg: scaledWeight(
          previous?.weightKg ??
              suggestionForStep(e, SetKind.work, e.sets - 1).weightKg,
          0.75,
          step: e.weightStep,
        ),
        reps: planned,
      ),
    };
  }

  /// Valori proposti per la prossima serie di lavoro (compatibilità).
  SetValues suggestionFor(Exercise e) =>
      suggestionForStep(e, SetKind.work, session?.doneFor(e) ?? 0);

  /// Come [suggestionFor], per la serie di lavoro numero [index] (da 0).
  SetValues suggestionForSet(Exercise e, int index) =>
      suggestionForStep(e, SetKind.work, index);

  /// L'utente cambia peso o ripetizioni per i prossimi passi di quel tipo.
  void setStepValues(Exercise e, SetKind kind, SetValues values) {
    final s = session;
    if (s == null) return;
    _session = s.copyWith(
      updatedAt: _clock(),
      next: {...s.next, nextValuesKey(e, kind): values},
    );
    _changedSession();
  }

  /// Come [setStepValues] per le serie di lavoro.
  void setNextValues(Exercise e, SetValues values) =>
      setStepValues(e, SetKind.work, values);

  /// Registra un passo fatto e apre il successivo. Ritorna il recupero da
  /// fare e il passo che segue (null se il giorno è finito).
  ({int rest, PlannedStep? next}) logStep(PlannedStep step, SetValues values) {
    final s = session;
    if (s == null) return (rest: 0, next: null);
    final e = step.exercise;
    final now = _clock();
    var updated = s.withSets(e.id, [
      ...s.setsFor(e),
      SetLog(
        weightKg: values.weightKg,
        reps: values.reps,
        at: now,
        kind: step.kind,
      ),
    ], now);
    // Il drop successivo si calcola da questo, non dal valore scelto.
    if (step.kind == SetKind.drop) {
      updated = updated.copyWith(
        next: {...updated.next}..remove(nextValuesKey(e, SetKind.drop)),
      );
    }
    // Prossimo passo secondo la sequenza (superserie comprese), senza
    // forzare l'esercizio appena fatto.
    final day = planById(s.planId)?.dayById(s.dayId);
    final next = day == null
        ? null
        : planSteps(
            day,
            updated.copyWith(focusId: () => null),
            suggestionForStep,
          ).firstOrNull;
    _session = updated.copyWith(focusId: () => next?.exercise.id ?? e.id);
    _changedSession();
    return (rest: restBetween(step, next), next: next);
  }

  /// Primo passo da fare per un esercizio (aprendolo).
  PlannedStep? nextStepFor(Exercise e) {
    final s = session;
    final day = sessionDay;
    if (s == null || day == null) return null;
    return planSteps(
      day,
      s.copyWith(focusId: () => e.id),
      suggestionForStep,
    ).where((p) => p.exercise.id == e.id).firstOrNull;
  }

  /// Segna come fatto il prossimo passo dell'esercizio con i valori
  /// proposti. Ritorna false se l'esercizio era già finito.
  bool completeSet(Exercise e) {
    final step = nextStepFor(e);
    if (step == null) return false;
    logStep(step, step.values);
    return true;
  }

  /// Salta i riscaldamenti o i drop rimasti di un esercizio.
  void skipKind(Exercise e, SetKind kind) {
    final s = session;
    if (s == null || kind == SetKind.work) return;
    _session = s.copyWith(
      updatedAt: _clock(),
      skipped: {...s.skipped, nextValuesKey(e, kind)},
    );
    _changedSession();
  }

  void undoSet(Exercise e) {
    final s = session;
    if (s == null || s.setsFor(e).isEmpty) return;
    final list = [...s.setsFor(e)]..removeLast();
    _session = s.withSets(e.id, list, _clock());
    _changedSession();
  }

  /// Corregge una serie già fatta (indice tra tutte le serie dell'esercizio).
  void editSet(Exercise e, int index, SetValues values) {
    final s = session;
    if (s == null || index < 0 || index >= s.setsFor(e).length) return;
    final list = [...s.setsFor(e)];
    list[index] = list[index].withValues(values);
    _session = s.withSets(e.id, list, _clock());
    _changedSession();
  }

  /// Segna come fatte le serie mancanti (e i drop) con i valori proposti;
  /// i riscaldamenti non fatti vengono saltati.
  void completeAll(Exercise e) {
    if ((session?.warmupsLeft(e) ?? 0) > 0) skipKind(e, SetKind.warmup);
    while (session != null && !session!.isExerciseDone(e)) {
      if (!completeSet(e)) break;
    }
  }

  void resetExercise(Exercise e) {
    final s = session;
    if (s == null) return;
    _session = s
        .withSets(e.id, const [], _clock())
        .copyWith(
          skipped: {
            for (final k in s.skipped)
              if (!k.startsWith('${e.id}#')) k,
          },
        );
    _changedSession();
  }

  // ---------------------------------------------------------------------------
  // Storico

  WorkoutLog? _archive(WorkoutSession s) {
    if (s.totalLogged == 0) return null;
    final plan = planById(s.planId);
    final day = plan?.dayById(s.dayId);
    if (plan == null || day == null) return null;
    final log = WorkoutLog(
      id: newId(),
      planId: plan.id,
      planName: plan.name,
      dayId: day.id,
      dayName: day.name,
      startedAt: s.startedAt,
      endedAt: s.updatedAt,
      exercises: [
        for (final e in day.exercises)
          if (s.setsFor(e).isNotEmpty)
            ExerciseLog(
              exerciseId: e.id,
              name: e.name,
              plannedSets: e.sets,
              plannedReps: e.reps,
              sets: s.setsFor(e),
            ),
      ],
    );
    if (log.exercises.isEmpty) return null;
    _history = [log, ..._history]
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    _saveHistory();
    onWorkoutArchived?.call(log);
    return log;
  }

  /// L'ultima volta che è stato fatto un esercizio (riconosciuto per nome).
  ExerciseLog? lastLogFor(String exerciseName) {
    final key = exerciseKey(exerciseName);
    for (final w in _history) {
      final e = w.exerciseByKey(key);
      if (e != null && e.sets.isNotEmpty) return e;
    }
    return null;
  }

  /// Allenamenti a partire da [since] (tutti se null), dal più recente.
  /// Quelli più vecchi restano salvati: sono solo nascosti.
  List<WorkoutLog> historySince(DateTime? since) => since == null
      ? history
      : [
          for (final w in _history)
            if (!w.startedAt.isBefore(since)) w,
        ];

  /// Quanti allenamenti sono più vecchi di [since].
  int hiddenBefore(DateTime? since) =>
      since == null ? 0 : _history.length - historySince(since).length;

  /// Tutte le volte che è stato fatto un esercizio, dalla più vecchia.
  List<(WorkoutLog, ExerciseLog)> exerciseHistory(
    String key, {
    DateTime? since,
  }) => [
    for (final w in historySince(since).reversed)
      if (w.exerciseByKey(key) case final e? when e.sets.isNotEmpty) (w, e),
  ];

  /// Esercizi presenti nello storico, dal più recente.
  List<ExerciseSummary> exerciseSummaries({DateTime? since}) {
    final byKey = <String, ExerciseSummary>{};
    for (final w in historySince(since)) {
      for (final e in w.exercises) {
        if (e.sets.isEmpty) continue;
        final current = byKey[e.key];
        if (current == null) {
          byKey[e.key] = ExerciseSummary(
            key: e.key,
            name: e.name,
            lastDate: w.startedAt,
            sessions: 1,
            last: e,
          );
        } else {
          byKey[e.key] = current.withAnotherSession();
        }
      }
    }
    return byKey.values.toList();
  }

  BackupData backup() => BackupData(
    plans: _plans,
    history: _history,
    activePlanId: activePlan?.id,
  );

  /// Unisce un backup ai dati presenti, senza cancellare nulla: aggiunge le
  /// schede e gli allenamenti che mancano; se una scheda c'è già tiene la
  /// versione modificata più di recente.
  ({int newPlans, int updatedPlans, int newWorkouts}) mergeBackup(
    BackupData data,
  ) {
    var newPlans = 0, updatedPlans = 0, newWorkouts = 0;
    final plans = [..._plans];
    for (final incoming in data.plans) {
      final i = plans.indexWhere((p) => p.id == incoming.id);
      if (i < 0) {
        plans.add(incoming);
        newPlans++;
      } else if (incoming.updatedAt.isAfter(plans[i].updatedAt)) {
        plans[i] = incoming;
        updatedPlans++;
      }
    }
    final known = {for (final w in _history) w.id};
    final added = [
      for (final w in data.history)
        if (!known.contains(w.id)) w,
    ];
    newWorkouts = added.length;
    _plans = plans;
    if (_activePlanId == null || planById(_activePlanId) == null) {
      _activePlanId = planById(data.activePlanId)?.id ?? _plans.firstOrNull?.id;
    }
    _history = [..._history, ...added]
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    _changedPlans();
    _saveHistory();
    return (
      newPlans: newPlans,
      updatedPlans: updatedPlans,
      newWorkouts: newWorkouts,
    );
  }

  void deleteWorkoutLog(String id) {
    _history = _history.where((w) => w.id != id).toList();
    notifyListeners();
    _saveHistory();
  }

  void restoreWorkoutLog(WorkoutLog log) {
    _history = [log, ..._history.where((w) => w.id != log.id)]
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    notifyListeners();
    _saveHistory();
  }
}

/// Riassunto di un esercizio nello storico.
class ExerciseSummary {
  const ExerciseSummary({
    required this.key,
    required this.name,
    required this.lastDate,
    required this.sessions,
    required this.last,
  });

  final String key;
  final String name;
  final DateTime lastDate;
  final int sessions;
  final ExerciseLog last;

  ExerciseSummary withAnotherSession() => ExerciseSummary(
    key: key,
    name: name,
    lastDate: lastDate,
    sessions: sessions + 1,
    last: last,
  );
}
