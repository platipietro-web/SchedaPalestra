import 'dart:math';

final Random _random = Random.secure();

/// Identificativo casuale breve, sufficiente per dati locali di un utente.
String newId() {
  const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
  return List.generate(12, (_) => chars[_random.nextInt(chars.length)]).join();
}

// =============================================================================
// Scheda

/// Un esercizio della scheda, es. "Panca piana 4 × 10, 60 kg, recupero 90 s".
class Exercise {
  const Exercise({
    required this.id,
    required this.name,
    this.sets = 3,
    this.reps = '10',
    this.restSeconds = 90,
    this.weightKg,
    this.weightStep,
    this.notes = '',
  });

  final String id;
  final String name;

  /// Numero di serie da fare.
  final int sets;

  /// Testo libero: "10", "8-12", "30 s", "max".
  final String reps;

  /// Recupero dopo ogni serie, in secondi (0 = nessun timer).
  final int restSeconds;

  /// Peso di partenza in kg (null = senza peso). In allenamento viene
  /// proposto quello usato l'ultima volta, se esiste.
  final double? weightKg;

  /// Di quanto cambia il peso con − / + (null = automatico, vedi
  /// [autoWeightStep]).
  final double? weightStep;

  final String notes;

  /// Incrementi selezionabili nella scheda.
  static const List<double> weightSteps = [0.5, 1, 1.25, 2, 2.5, 5];

  static const int maxSets = 20;
  static const int maxRestSeconds = 15 * 60;
  static const double maxWeightKg = 1000;

  /// Ripetizioni previste come numero (prima cifra: "8-12" → 8), null se
  /// non numeriche o se l'esercizio è a tempo ("30 s").
  int? get plannedReps => isTimed ? null : _firstInt(reps);

  /// "30 s", "1 min", "45''": esercizio a tempo, non si contano ripetizioni.
  bool get isTimed => RegExp(
    r"\d\s*(s|sec|secondi|min|minuti|'|’|\x22)(\b|$|\s)",
    caseSensitive: false,
  ).hasMatch(reps);

  Exercise copyWith({
    String? id,
    String? name,
    int? sets,
    String? reps,
    int? restSeconds,
    double? Function()? weightKg,
    double? Function()? weightStep,
    String? notes,
  }) {
    return Exercise(
      id: id ?? this.id,
      name: name ?? this.name,
      sets: sets ?? this.sets,
      reps: reps ?? this.reps,
      restSeconds: restSeconds ?? this.restSeconds,
      weightKg: weightKg != null ? weightKg() : this.weightKg,
      weightStep: weightStep != null ? weightStep() : this.weightStep,
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'nome': name,
    'serie': sets,
    'ripetizioni': reps,
    'recuperoSecondi': restSeconds,
    if (weightKg != null) 'pesoKg': weightKg,
    if (weightStep != null) 'incrementoKg': weightStep,
    if (notes.isNotEmpty) 'note': notes,
  };

  factory Exercise.fromJson(Map<String, dynamic> json) {
    final name = (json['nome'] as String?)?.trim() ?? '';
    if (name.isEmpty) {
      throw const FormatException('Esercizio senza nome');
    }
    var notes = (json['note']?.toString() ?? '').trim();
    double? weight = _kgOrNull(json['pesoKg']);
    // Versione 1 del formato: peso come testo libero ("60 kg", "corpo libero").
    final legacy = (json['peso']?.toString() ?? '').trim();
    if (weight == null && legacy.isNotEmpty) {
      weight = parseKg(legacy);
      if (weight == null) notes = notes.isEmpty ? legacy : '$legacy · $notes';
    }
    return Exercise(
      id: _idOrNew(json['id']),
      name: name,
      sets: _intIn(json['serie'], 1, maxSets, fallback: 3),
      reps: (json['ripetizioni']?.toString() ?? '').trim(),
      restSeconds: _intIn(
        json['recuperoSecondi'],
        0,
        maxRestSeconds,
        fallback: 90,
      ),
      weightKg: weight,
      weightStep: _stepOrNull(json['incrementoKg']),
      notes: notes,
    );
  }
}

double? _stepOrNull(Object? raw) {
  final v = raw is num ? raw.toDouble() : double.tryParse('${raw ?? ''}');
  if (v == null || v <= 0 || v > 50 || v.isNaN) return null;
  return v;
}

/// Incremento automatico: fine coi pesi leggeri (manubri), più ampio coi
/// carichi alti (bilanciere, macchine).
double autoWeightStep(double kg) => kg < 10
    ? 0.5
    : kg < 25
    ? 1
    : 2.5;

/// Peso dopo un tocco su − (direction −1) o + (direction +1).
/// Arrotonda al multiplo dell'incremento; sotto mezzo incremento diventa
/// "senza peso" (null).
double? stepWeight(double? kg, int direction, {double? step}) {
  double round(double v) => (v * 100).round() / 100;
  if (direction > 0) {
    if (kg == null) return step ?? 1;
    final s = step ?? autoWeightStep(kg);
    final next = ((kg / s) + 1e-9).floor() * s + s;
    return round(next.clamp(0, Exercise.maxWeightKg).toDouble());
  }
  if (kg == null) return null;
  final s = step ?? autoWeightStep(kg - 0.001);
  final next = ((kg / s) - 1e-9).ceil() * s - s;
  return next < s / 2 ? null : round(next);
}

/// Una giornata della scheda (es. "A – Petto e tricipiti").
class WorkoutDay {
  const WorkoutDay({
    required this.id,
    required this.name,
    this.exercises = const [],
  });

  final String id;
  final String name;
  final List<Exercise> exercises;

  int get totalSets => exercises.fold(0, (sum, e) => sum + e.sets);

  WorkoutDay copyWith({String? id, String? name, List<Exercise>? exercises}) {
    return WorkoutDay(
      id: id ?? this.id,
      name: name ?? this.name,
      exercises: exercises ?? this.exercises,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'nome': name,
    'esercizi': exercises.map((e) => e.toJson()).toList(),
  };

  factory WorkoutDay.fromJson(Map<String, dynamic> json) {
    final name = (json['nome'] as String?)?.trim() ?? '';
    return WorkoutDay(
      id: _idOrNew(json['id']),
      name: name.isEmpty ? 'Giorno' : name,
      exercises: _list(
        json['esercizi'],
      ).map((e) => Exercise.fromJson(_map(e))).toList(),
    );
  }
}

/// Una scheda di allenamento: nome + giornate.
class WorkoutPlan {
  const WorkoutPlan({
    required this.id,
    required this.name,
    this.days = const [],
    required this.updatedAt,
  });

  final String id;
  final String name;
  final List<WorkoutDay> days;
  final DateTime updatedAt;

  WorkoutDay? dayById(String id) {
    for (final d in days) {
      if (d.id == id) return d;
    }
    return null;
  }

  WorkoutPlan copyWith({
    String? id,
    String? name,
    List<WorkoutDay>? days,
    DateTime? updatedAt,
  }) {
    return WorkoutPlan(
      id: id ?? this.id,
      name: name ?? this.name,
      days: days ?? this.days,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'nome': name,
    'aggiornataIl': updatedAt.toUtc().toIso8601String(),
    'giorni': days.map((d) => d.toJson()).toList(),
  };

  factory WorkoutPlan.fromJson(Map<String, dynamic> json) {
    final name = (json['nome'] as String?)?.trim() ?? '';
    return WorkoutPlan(
      id: _idOrNew(json['id']),
      name: name.isEmpty ? 'Scheda' : name,
      updatedAt:
          DateTime.tryParse(
            json['aggiornataIl']?.toString() ?? '',
          )?.toLocal() ??
          DateTime.now(),
      days: _list(
        json['giorni'],
      ).map((d) => WorkoutDay.fromJson(_map(d))).toList(),
    );
  }
}

// =============================================================================
// Serie e allenamenti

/// Peso e ripetizioni di una serie (proposti o eseguiti).
class SetValues {
  const SetValues({this.weightKg, this.reps});

  final double? weightKg;
  final int? reps;

  SetValues copyWith({double? Function()? weightKg, int? Function()? reps}) =>
      SetValues(
        weightKg: weightKg != null ? weightKg() : this.weightKg,
        reps: reps != null ? reps() : this.reps,
      );

  Map<String, dynamic> toJson() => {
    if (weightKg != null) 'kg': weightKg,
    if (reps != null) 'rip': reps,
  };

  factory SetValues.fromJson(Map<String, dynamic> json) =>
      SetValues(weightKg: _kgOrNull(json['kg']), reps: _intOrNull(json['rip']));

  @override
  bool operator ==(Object other) =>
      other is SetValues && other.weightKg == weightKg && other.reps == reps;

  @override
  int get hashCode => Object.hash(weightKg, reps);
}

/// Una serie eseguita.
class SetLog {
  const SetLog({this.weightKg, this.reps, required this.at});

  final double? weightKg;
  final int? reps;
  final DateTime at;

  SetValues get values => SetValues(weightKg: weightKg, reps: reps);

  /// Massimale stimato (formula di Epley), null senza peso o ripetizioni.
  double? get estimatedOneRepMax {
    final w = weightKg, r = reps;
    if (w == null || r == null || r <= 0 || w <= 0) return null;
    return r == 1 ? w : w * (1 + r / 30);
  }

  SetLog withValues(SetValues v) =>
      SetLog(weightKg: v.weightKg, reps: v.reps, at: at);

  Map<String, dynamic> toJson() => {
    ...values.toJson(),
    'at': at.toUtc().toIso8601String(),
  };

  factory SetLog.fromJson(Map<String, dynamic> json) => SetLog(
    weightKg: _kgOrNull(json['kg']),
    reps: _intOrNull(json['rip']),
    at: DateTime.tryParse(json['at']?.toString() ?? '')?.toLocal() ??
        DateTime.now(),
  );
}

/// Allenamento in corso: serie fatte per ogni esercizio e valori proposti
/// per la prossima serie se l'utente li ha cambiati.
class WorkoutSession {
  WorkoutSession({
    required this.planId,
    required this.dayId,
    required this.startedAt,
    DateTime? updatedAt,
    this.sets = const {},
    this.next = const {},
    this.focusId,
  }) : updatedAt = updatedAt ?? startedAt;

  final String planId;
  final String dayId;
  final DateTime startedAt;

  /// Ultima modifica (per capire se l'allenamento è stato abbandonato).
  final DateTime updatedAt;

  /// id esercizio → serie eseguite, in ordine.
  final Map<String, List<SetLog>> sets;

  /// id esercizio → valori scelti dall'utente per le prossime serie.
  final Map<String, SetValues> next;

  /// Esercizio aperto dall'utente (seguito anche dalla schermata di blocco).
  final String? focusId;

  List<SetLog> setsFor(Exercise e) => sets[e.id] ?? const [];

  int doneFor(Exercise e) => setsFor(e).length.clamp(0, e.sets);

  bool isExerciseDone(Exercise e) => doneFor(e) >= e.sets;

  int doneInDay(WorkoutDay day) =>
      day.exercises.fold(0, (sum, e) => sum + doneFor(e));

  int get totalLogged => sets.values.fold(0, (sum, l) => sum + l.length);

  bool isDayDone(WorkoutDay day) =>
      day.exercises.isNotEmpty && day.exercises.every(isExerciseDone);

  WorkoutSession copyWith({
    DateTime? updatedAt,
    Map<String, List<SetLog>>? sets,
    Map<String, SetValues>? next,
    String? Function()? focusId,
  }) {
    return WorkoutSession(
      planId: planId,
      dayId: dayId,
      startedAt: startedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      sets: sets ?? this.sets,
      next: next ?? this.next,
      focusId: focusId != null ? focusId() : this.focusId,
    );
  }

  WorkoutSession withSets(String exerciseId, List<SetLog> list, DateTime now) =>
      copyWith(updatedAt: now, sets: {...sets, exerciseId: list});

  Map<String, dynamic> toJson() => {
    'planId': planId,
    'dayId': dayId,
    'startedAt': startedAt.toUtc().toIso8601String(),
    'updatedAt': updatedAt.toUtc().toIso8601String(),
    'sets': sets.map((k, v) => MapEntry(k, v.map((s) => s.toJson()).toList())),
    'next': next.map((k, v) => MapEntry(k, v.toJson())),
    if (focusId != null) 'focus': focusId,
  };

  factory WorkoutSession.fromJson(Map<String, dynamic> json) {
    final started =
        DateTime.tryParse(json['startedAt']?.toString() ?? '')?.toLocal() ??
        DateTime.now();
    final Map<String, List<SetLog>> sets;
    if (json['sets'] is Map) {
      sets = _map(json['sets']).map(
        (k, v) => MapEntry(
          k,
          _list(v).map((s) => SetLog.fromJson(_map(s))).toList(),
        ),
      );
    } else {
      // Formato precedente: solo il numero di serie fatte.
      sets = _map(json['doneSets'] ?? const {}).map(
        (k, v) => MapEntry(
          k,
          List.generate(_intOrNull(v) ?? 0, (_) => SetLog(at: started)),
        ),
      );
    }
    return WorkoutSession(
      planId: json['planId'] as String,
      dayId: json['dayId'] as String,
      startedAt: started,
      updatedAt:
          DateTime.tryParse(json['updatedAt']?.toString() ?? '')?.toLocal() ??
          started,
      sets: sets,
      next: _map(
        json['next'] ?? const {},
      ).map((k, v) => MapEntry(k, SetValues.fromJson(_map(v)))),
      focusId: json['focus'] as String?,
    );
  }
}

/// Un esercizio di un allenamento concluso.
class ExerciseLog {
  const ExerciseLog({
    required this.exerciseId,
    required this.name,
    required this.plannedSets,
    required this.plannedReps,
    required this.sets,
  });

  final String exerciseId;
  final String name;
  final int plannedSets;
  final String plannedReps;
  final List<SetLog> sets;

  /// Chiave per riconoscere lo stesso esercizio tra schede diverse.
  String get key => exerciseKey(name);

  double? get maxWeight => _maxOf(sets.map((s) => s.weightKg));
  double? get bestOneRepMax => _maxOf(sets.map((s) => s.estimatedOneRepMax));
  int? get maxReps =>
      _maxOf(sets.map((s) => s.reps?.toDouble()))?.round();

  /// Volume: somma di peso × ripetizioni.
  double get volume => sets.fold(
    0,
    (sum, s) => sum + (s.weightKg ?? 0) * (s.reps ?? 0),
  );

  Map<String, dynamic> toJson() => {
    'esercizioId': exerciseId,
    'nome': name,
    'seriePreviste': plannedSets,
    'ripetizioniPreviste': plannedReps,
    'serie': sets.map((s) => s.toJson()).toList(),
  };

  factory ExerciseLog.fromJson(Map<String, dynamic> json) => ExerciseLog(
    exerciseId: json['esercizioId']?.toString() ?? '',
    name: json['nome']?.toString() ?? '',
    plannedSets: _intOrNull(json['seriePreviste']) ?? 0,
    plannedReps: json['ripetizioniPreviste']?.toString() ?? '',
    sets: _list(json['serie']).map((s) => SetLog.fromJson(_map(s))).toList(),
  );
}

/// Un allenamento concluso, salvato nello storico.
class WorkoutLog {
  const WorkoutLog({
    required this.id,
    required this.planId,
    required this.planName,
    required this.dayId,
    required this.dayName,
    required this.startedAt,
    required this.endedAt,
    required this.exercises,
  });

  final String id;
  final String planId;
  final String planName;
  final String dayId;
  final String dayName;
  final DateTime startedAt;
  final DateTime endedAt;
  final List<ExerciseLog> exercises;

  int get totalSets => exercises.fold(0, (sum, e) => sum + e.sets.length);
  int get plannedSets => exercises.fold(0, (sum, e) => sum + e.plannedSets);
  double get volume => exercises.fold(0, (sum, e) => sum + e.volume);
  Duration get duration => endedAt.difference(startedAt);

  ExerciseLog? exerciseByKey(String key) {
    for (final e in exercises) {
      if (e.key == key) return e;
    }
    return null;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'schedaId': planId,
    'scheda': planName,
    'giornoId': dayId,
    'giorno': dayName,
    'inizio': startedAt.toUtc().toIso8601String(),
    'fine': endedAt.toUtc().toIso8601String(),
    'esercizi': exercises.map((e) => e.toJson()).toList(),
  };

  factory WorkoutLog.fromJson(Map<String, dynamic> json) {
    final start =
        DateTime.tryParse(json['inizio']?.toString() ?? '')?.toLocal() ??
        DateTime.now();
    return WorkoutLog(
      id: _idOrNew(json['id']),
      planId: json['schedaId']?.toString() ?? '',
      planName: json['scheda']?.toString() ?? '',
      dayId: json['giornoId']?.toString() ?? '',
      dayName: json['giorno']?.toString() ?? '',
      startedAt: start,
      endedAt:
          DateTime.tryParse(json['fine']?.toString() ?? '')?.toLocal() ?? start,
      exercises: _list(
        json['esercizi'],
      ).map((e) => ExerciseLog.fromJson(_map(e))).toList(),
    );
  }
}

// =============================================================================
// Utilità

/// "Panca  Piana " → "panca piana": stesso esercizio anche se scritto
/// in modo leggermente diverso.
String exerciseKey(String name) =>
    name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

/// "62,5 kg" → 62.5; null se non c'è un numero.
double? parseKg(String text) {
  final m = RegExp(r'(\d+(?:[.,]\d+)?)').firstMatch(text);
  if (m == null) return null;
  final v = double.tryParse(m.group(1)!.replaceAll(',', '.'));
  if (v == null || v <= 0) return null;
  return v.clamp(0, Exercise.maxWeightKg).toDouble();
}

/// 62.5 → "62,5"; 60.0 → "60".
String formatKg(double kg) {
  final rounded = (kg * 100).round() / 100;
  if (rounded == rounded.roundToDouble()) return rounded.toInt().toString();
  var s = rounded.toStringAsFixed(2);
  s = s.replaceAll(RegExp(r'0+$'), '');
  return s.replaceAll('.', ',');
}

/// "62,5 kg", oppure "senza peso".
String formatWeight(double? kg) => kg == null ? 'senza peso' : '${formatKg(kg)} kg';

/// "62,5 kg × 10", "12 rip.", "60 kg".
String formatSet(SetValues v) {
  final w = v.weightKg == null ? null : '${formatKg(v.weightKg!)} kg';
  final r = v.reps;
  if (w != null && r != null) return '$w × $r';
  if (w != null) return w;
  if (r != null) return '$r rip.';
  return 'fatta';
}

/// 4320 → "4.320".
String formatThousands(double value) {
  final digits = value.round().toString();
  final out = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) out.write('.');
    out.write(digits[i]);
  }
  return out.toString();
}

/// "1:30" per 90 secondi, "45 s" sotto il minuto.
String formatRest(int seconds) {
  if (seconds <= 0) return 'nessun recupero';
  if (seconds < 60) return '$seconds s';
  final m = seconds ~/ 60;
  final s = seconds % 60;
  return s == 0 ? '$m min' : '$m:${s.toString().padLeft(2, '0')}';
}

/// "4 × 10".
String formatSetsReps(int sets, String reps) =>
    reps.isEmpty ? '$sets serie' : '$sets × $reps';

double? _maxOf(Iterable<double?> values) {
  double? best;
  for (final v in values) {
    if (v != null && (best == null || v > best)) best = v;
  }
  return best;
}

int? _firstInt(String s) {
  final m = RegExp(r'\d+').firstMatch(s);
  return m == null ? null : int.tryParse(m.group(0)!);
}

String _idOrNew(Object? raw) {
  final s = raw?.toString().trim() ?? '';
  return s.isEmpty ? newId() : s;
}

int _intIn(Object? raw, int min, int max, {required int fallback}) {
  final v = _intOrNull(raw);
  if (v == null) return fallback;
  return v.clamp(min, max);
}

int? _intOrNull(Object? raw) =>
    raw is num ? raw.round() : int.tryParse('${raw ?? ''}');

double? _kgOrNull(Object? raw) {
  final v = raw is num ? raw.toDouble() : double.tryParse('${raw ?? ''}');
  if (v == null || v <= 0 || v.isNaN) return null;
  return v.clamp(0, Exercise.maxWeightKg).toDouble();
}

List<dynamic> _list(Object? raw) => raw is List ? raw : const [];

Map<String, dynamic> _map(Object? raw) {
  if (raw is Map) return raw.map((k, v) => MapEntry(k.toString(), v));
  throw const FormatException('Dati non validi');
}
