import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/models.dart';
import 'backup_file.dart';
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

  final KeyValueStore _store;
  final DateTime Function() _clock;

  List<WorkoutPlan> _plans = [];
  String? _activePlanId;
  WorkoutSession? _session;

  /// Allenamenti conclusi, dal più recente.
  List<WorkoutLog> _history = [];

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
        _history = (jsonDecode(rawHistory) as List)
            .map((w) => WorkoutLog.fromJson(w as Map<String, dynamic>))
            .toList()
          ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
      } catch (e) {
        debugPrint('Storico illeggibile, ignorato: $e');
      }
    }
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
    final plan = WorkoutPlan(
      id: newId(),
      name: name,
      updatedAt: _clock(),
    );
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
      name: name ?? '${source.name} (copia)',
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
        : plan.copyWith(id: newId(), name: '${plan.name} (importata)');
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
    _session = WorkoutSession(planId: planId, dayId: dayId, startedAt: _clock());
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

  /// L'esercizio da fare adesso: quello aperto dall'utente, altrimenti
  /// quello già iniziato, altrimenti il primo ancora da fare (null se il
  /// giorno è finito).
  Exercise? nextExercise(WorkoutDay day) {
    final s = session;
    if (s == null) return null;
    for (final e in day.exercises) {
      if (e.id == s.focusId && !s.isExerciseDone(e)) return e;
    }
    for (final e in day.exercises) {
      final d = s.doneFor(e);
      if (d > 0 && d < e.sets) return e;
    }
    for (final e in day.exercises) {
      if (!s.isExerciseDone(e)) return e;
    }
    return null;
  }

  /// "Panca piana · serie 3 di 4".
  String nextSetLabel(Exercise e) =>
      '${e.name} · serie ${(session?.doneFor(e) ?? 0) + 1} di ${e.sets}';

  /// Cosa fare dopo il recupero che segue una serie di [current].
  String afterRestLabel(WorkoutDay day, Exercise current) {
    final s = session;
    if (s != null && !s.isExerciseDone(current)) return nextSetLabel(current);
    final next = nextExercise(day);
    return next == null ? '' : nextSetLabel(next);
  }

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
        fresh = WorkoutSession.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {
        fresh = null;
      }
    }
    if (fresh == null && _session == null) return;
    _session = fresh;
    notifyListeners();
  }

  /// Coda delle serie che mancano, nell'ordine in cui farle, con peso e
  /// ripetizioni proposti: serve alla schermata di blocco per segnare le
  /// serie anche con l'app chiusa.
  Map<String, Object?>? liveQueue() {
    final s = session;
    final day = sessionDay;
    if (s == null || day == null) return null;
    final first = nextExercise(day);
    final order = [
      ?first,
      for (final e in day.exercises)
        if (e.id != first?.id && !s.isExerciseDone(e)) e,
    ];
    return {
      'planId': s.planId,
      'dayId': s.dayId,
      'dayName': day.name,
      'total': day.totalSets,
      'done': s.doneInDay(day),
      'steps': [
        for (final e in order)
          for (var i = s.doneFor(e); i < e.sets; i++)
            () {
              final v = suggestionForSet(e, i);
              return <String, Object?>{
                'exerciseId': e.id,
                'name': e.name,
                'set': i + 1,
                'sets': e.sets,
                'kg': v.weightKg,
                'reps': v.reps,
                'repsLabel': e.isTimed
                    ? e.reps
                    : (v.reps == null ? '' : '${v.reps} rip.'),
                'rest': e.restSeconds,
                'step': e.weightStep,
              };
            }(),
      ],
    };
  }

  /// Valori proposti per la prossima serie di un esercizio:
  /// 1. quelli scelti dall'utente durante questo allenamento;
  /// 2. altrimenti quelli della stessa serie dell'ultimo allenamento con
  ///    questo esercizio;
  /// 3. altrimenti peso e ripetizioni della scheda.
  SetValues suggestionFor(Exercise e) =>
      suggestionForSet(e, session?.setsFor(e).length ?? 0);

  /// Come [suggestionFor], per la serie numero [index] (da 0).
  SetValues suggestionForSet(Exercise e, int index) {
    final s = session;
    final override = s?.next[e.id];
    if (override != null) return override;
    final done = index;
    final last = lastLogFor(e.name);
    if (last != null && last.sets.isNotEmpty) {
      final v = last.sets[done.clamp(0, last.sets.length - 1)];
      return SetValues(
        weightKg: v.weightKg,
        reps: e.isTimed ? null : (v.reps ?? e.plannedReps),
      );
    }
    return SetValues(weightKg: e.weightKg, reps: e.plannedReps);
  }

  /// L'utente cambia peso o ripetizioni per le prossime serie.
  void setNextValues(Exercise e, SetValues values) {
    final s = session;
    if (s == null) return;
    _session = s.copyWith(
      updatedAt: _clock(),
      next: {...s.next, e.id: values},
    );
    _changedSession();
  }

  /// Segna una serie come fatta con i valori proposti.
  /// Ritorna false se l'esercizio era già finito.
  bool completeSet(Exercise e) {
    final s = session;
    if (s == null || s.isExerciseDone(e)) return false;
    final v = suggestionFor(e);
    _session = s.withSets(e.id, [
      ...s.setsFor(e),
      SetLog(weightKg: v.weightKg, reps: v.reps, at: _clock()),
    ], _clock());
    _changedSession();
    return true;
  }

  void undoSet(Exercise e) {
    final s = session;
    if (s == null || s.setsFor(e).isEmpty) return;
    final list = [...s.setsFor(e)]..removeLast();
    _session = s.withSets(e.id, list, _clock());
    _changedSession();
  }

  /// Corregge una serie già fatta.
  void editSet(Exercise e, int index, SetValues values) {
    final s = session;
    if (s == null || index < 0 || index >= s.setsFor(e).length) return;
    final list = [...s.setsFor(e)];
    list[index] = list[index].withValues(values);
    _session = s.withSets(e.id, list, _clock());
    _changedSession();
  }

  /// Segna come fatte tutte le serie mancanti, con i valori proposti.
  void completeAll(Exercise e) {
    while (session != null && !session!.isExerciseDone(e)) {
      if (!completeSet(e)) break;
    }
  }

  void resetExercise(Exercise e) {
    final s = session;
    if (s == null) return;
    _session = s.withSets(e.id, const [], _clock());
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
      : [for (final w in _history) if (!w.startedAt.isBefore(since)) w];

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
  ({int newPlans, int updatedPlans, int newWorkouts}) mergeBackup(BackupData data) {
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
    final added = [for (final w in data.history) if (!known.contains(w.id)) w];
    newWorkouts = added.length;
    _plans = plans;
    if (_activePlanId == null || planById(_activePlanId) == null) {
      _activePlanId = planById(data.activePlanId)?.id ?? _plans.firstOrNull?.id;
    }
    _history = [..._history, ...added]
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    _changedPlans();
    _saveHistory();
    return (newPlans: newPlans, updatedPlans: updatedPlans, newWorkouts: newWorkouts);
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
