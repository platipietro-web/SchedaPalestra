import '../l10n/strings.dart';

/// Gruppi muscolari (la chiave è salvata nella scheda: Exercise.muscle).
enum MuscleGroup {
  petto,
  schiena,
  spalle,
  bicipiti,
  tricipiti,
  gambe,
  femorali,
  glutei,
  polpacci,
  addome,
  cardio;

  static MuscleGroup? fromKey(String? key) =>
      values.where((g) => g.name == key).firstOrNull;
}

/// Un esercizio della libreria, con il nome in ogni lingua.
class LibraryExercise {
  const LibraryExercise(this.group, this.it, this.en);

  final MuscleGroup group;
  final String it;
  final String en;

  String name(AppLanguage lang) => switch (lang) {
    AppLanguage.it => it,
    AppLanguage.en => en,
  };
}

const _p = MuscleGroup.petto;
const _sc = MuscleGroup.schiena;
const _sp = MuscleGroup.spalle;
const _bi = MuscleGroup.bicipiti;
const _tr = MuscleGroup.tricipiti;
const _ga = MuscleGroup.gambe;
const _fe = MuscleGroup.femorali;
const _gl = MuscleGroup.glutei;
const _po = MuscleGroup.polpacci;
const _ad = MuscleGroup.addome;
const _ca = MuscleGroup.cardio;

/// Libreria degli esercizi più comuni.
const List<LibraryExercise> exerciseLibrary = [
  // Petto
  LibraryExercise(_p, 'Panca piana', 'Bench press'),
  LibraryExercise(_p, 'Panca inclinata', 'Incline bench press'),
  LibraryExercise(_p, 'Panca declinata', 'Decline bench press'),
  LibraryExercise(_p, 'Panca piana manubri', 'Dumbbell bench press'),
  LibraryExercise(_p, 'Panca inclinata manubri', 'Incline dumbbell press'),
  LibraryExercise(_p, 'Croci con manubri', 'Dumbbell flyes'),
  LibraryExercise(_p, 'Croci su panca inclinata', 'Incline dumbbell flyes'),
  LibraryExercise(_p, 'Croci ai cavi', 'Cable crossover'),
  LibraryExercise(_p, 'Croci ai cavi bassi', 'Low cable flyes'),
  LibraryExercise(_p, 'Chest press', 'Chest press machine'),
  LibraryExercise(_p, 'Pectoral machine', 'Pec deck'),
  LibraryExercise(_p, 'Piegamenti sulle braccia', 'Push-ups'),
  LibraryExercise(_p, 'Dip alle parallele', 'Dips'),
  LibraryExercise(_p, 'Pullover con manubrio', 'Dumbbell pullover'),
  // Schiena
  LibraryExercise(_sc, 'Lat machine', 'Lat pulldown'),
  LibraryExercise(
    _sc,
    'Lat machine presa inversa',
    'Reverse-grip lat pulldown',
  ),
  LibraryExercise(_sc, 'Lat machine presa stretta', 'Close-grip lat pulldown'),
  LibraryExercise(_sc, 'Trazioni alla sbarra', 'Pull-ups'),
  LibraryExercise(_sc, 'Trazioni presa inversa', 'Chin-ups'),
  LibraryExercise(_sc, 'Trazioni assistite', 'Assisted pull-ups'),
  LibraryExercise(_sc, 'Rematore con bilanciere', 'Barbell row'),
  LibraryExercise(_sc, 'Rematore con manubrio', 'Dumbbell row'),
  LibraryExercise(_sc, 'Pulley basso', 'Seated cable row'),
  LibraryExercise(_sc, 'Rematore al T-bar', 'T-bar row'),
  LibraryExercise(_sc, 'Low row', 'Machine row'),
  LibraryExercise(_sc, 'Pullover ai cavi', 'Straight-arm pulldown'),
  LibraryExercise(_sc, 'Stacco da terra', 'Deadlift'),
  LibraryExercise(_sc, 'Hyperextension', 'Back extension'),
  // Spalle
  LibraryExercise(_sp, 'Lento avanti', 'Overhead press'),
  LibraryExercise(_sp, 'Lento avanti manubri', 'Dumbbell shoulder press'),
  LibraryExercise(_sp, 'Military press', 'Military press'),
  LibraryExercise(_sp, 'Shoulder press', 'Shoulder press machine'),
  LibraryExercise(_sp, 'Arnold press', 'Arnold press'),
  LibraryExercise(_sp, 'Alzate laterali', 'Lateral raises'),
  LibraryExercise(_sp, 'Alzate laterali ai cavi', 'Cable lateral raises'),
  LibraryExercise(_sp, 'Alzate frontali', 'Front raises'),
  LibraryExercise(_sp, 'Alzate posteriori', 'Rear delt flyes'),
  LibraryExercise(_sp, 'Pectoral inversa', 'Reverse pec deck'),
  LibraryExercise(_sp, 'Tirate al mento', 'Upright row'),
  LibraryExercise(_sp, 'Face pull', 'Face pull'),
  LibraryExercise(_sp, 'Scrollate', 'Shrugs'),
  // Bicipiti
  LibraryExercise(_bi, 'Curl con bilanciere', 'Barbell curl'),
  LibraryExercise(_bi, 'Curl con bilanciere EZ', 'EZ-bar curl'),
  LibraryExercise(_bi, 'Curl con manubri', 'Dumbbell curl'),
  LibraryExercise(_bi, 'Curl alternato', 'Alternating dumbbell curl'),
  LibraryExercise(_bi, 'Curl a martello', 'Hammer curl'),
  LibraryExercise(_bi, 'Curl alla panca Scott', 'Preacher curl'),
  LibraryExercise(_bi, 'Curl ai cavi', 'Cable curl'),
  LibraryExercise(_bi, 'Curl concentrato', 'Concentration curl'),
  LibraryExercise(_bi, 'Curl su panca inclinata', 'Incline dumbbell curl'),
  // Tricipiti
  LibraryExercise(_tr, 'French press', 'Skull crushers'),
  LibraryExercise(_tr, 'Pushdown al cavo', 'Triceps pushdown'),
  LibraryExercise(_tr, 'Pushdown con corda', 'Rope pushdown'),
  LibraryExercise(
    _tr,
    'Estensioni sopra la testa',
    'Overhead triceps extension',
  ),
  LibraryExercise(_tr, 'Kickback', 'Triceps kickback'),
  LibraryExercise(_tr, 'Panca presa stretta', 'Close-grip bench press'),
  LibraryExercise(_tr, 'Dip tra panche', 'Bench dips'),
  // Gambe
  LibraryExercise(_ga, 'Squat', 'Back squat'),
  LibraryExercise(_ga, 'Front squat', 'Front squat'),
  LibraryExercise(_ga, 'Squat al multipower', 'Smith machine squat'),
  LibraryExercise(_ga, 'Goblet squat', 'Goblet squat'),
  LibraryExercise(_ga, 'Hack squat', 'Hack squat'),
  LibraryExercise(_ga, 'Pressa', 'Leg press'),
  LibraryExercise(_ga, 'Affondi', 'Lunges'),
  LibraryExercise(_ga, 'Affondi camminati', 'Walking lunges'),
  LibraryExercise(_ga, 'Affondi bulgari', 'Bulgarian split squat'),
  LibraryExercise(_ga, 'Step up', 'Step-ups'),
  LibraryExercise(_ga, 'Leg extension', 'Leg extension'),
  // Femorali
  LibraryExercise(_fe, 'Leg curl sdraiato', 'Lying leg curl'),
  LibraryExercise(_fe, 'Leg curl seduto', 'Seated leg curl'),
  LibraryExercise(_fe, 'Stacco rumeno', 'Romanian deadlift'),
  LibraryExercise(_fe, 'Stacco a gambe tese', 'Stiff-leg deadlift'),
  LibraryExercise(_fe, 'Good morning', 'Good morning'),
  LibraryExercise(_fe, 'Nordic curl', 'Nordic hamstring curl'),
  // Glutei
  LibraryExercise(_gl, 'Hip thrust', 'Hip thrust'),
  LibraryExercise(_gl, 'Ponte glutei', 'Glute bridge'),
  LibraryExercise(_gl, 'Abductor machine', 'Hip abduction machine'),
  LibraryExercise(_gl, 'Adductor machine', 'Hip adduction machine'),
  LibraryExercise(_gl, 'Slanci ai cavi', 'Cable kickbacks'),
  LibraryExercise(_gl, 'Sumo squat', 'Sumo squat'),
  // Polpacci
  LibraryExercise(_po, 'Calf raise in piedi', 'Standing calf raise'),
  LibraryExercise(_po, 'Calf raise seduto', 'Seated calf raise'),
  LibraryExercise(_po, 'Calf alla pressa', 'Leg press calf raise'),
  // Addome
  LibraryExercise(_ad, 'Crunch', 'Crunches'),
  LibraryExercise(_ad, 'Crunch inverso', 'Reverse crunches'),
  LibraryExercise(_ad, 'Crunch ai cavi', 'Cable crunch'),
  LibraryExercise(_ad, 'Sit-up', 'Sit-ups'),
  LibraryExercise(_ad, 'Plank', 'Plank'),
  LibraryExercise(_ad, 'Plank laterale', 'Side plank'),
  LibraryExercise(_ad, 'Russian twist', 'Russian twist'),
  LibraryExercise(_ad, 'Leg raise', 'Leg raises'),
  LibraryExercise(_ad, 'Leg raise alla sbarra', 'Hanging leg raises'),
  LibraryExercise(_ad, 'Ab wheel', 'Ab wheel rollout'),
  LibraryExercise(_ad, 'Mountain climber', 'Mountain climbers'),
  // Cardio
  LibraryExercise(_ca, 'Tapis roulant', 'Treadmill'),
  LibraryExercise(_ca, 'Cyclette', 'Stationary bike'),
  LibraryExercise(_ca, 'Ellittica', 'Elliptical'),
  LibraryExercise(_ca, 'Vogatore', 'Rowing machine'),
  LibraryExercise(_ca, 'Stair climber', 'Stair climber'),
  LibraryExercise(_ca, 'Salto della corda', 'Jump rope'),
  LibraryExercise(_ca, 'Burpees', 'Burpees'),
];

String _normalize(String s) {
  const accents = {
    'à': 'a',
    'á': 'a',
    'è': 'e',
    'é': 'e',
    'ì': 'i',
    'í': 'i',
    'ò': 'o',
    'ó': 'o',
    'ù': 'u',
    'ú': 'u',
  };
  final lower = s.toLowerCase().split('').map((c) => accents[c] ?? c).join();
  return lower.replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
}

int _levenshtein(String a, String b) {
  if (a == b) return 0;
  if (a.isEmpty) return b.length;
  if (b.isEmpty) return a.length;
  var prev = List<int>.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    final cur = List<int>.filled(b.length + 1, 0);
    cur[0] = i;
    for (var j = 1; j <= b.length; j++) {
      final cost = a[i - 1] == b[j - 1] ? 0 : 1;
      cur[j] = [
        prev[j] + 1,
        cur[j - 1] + 1,
        prev[j - 1] + cost,
      ].reduce((x, y) => x < y ? x : y);
    }
    prev = cur;
  }
  return prev[b.length];
}

/// Esercizio della libreria più simile a [name] (in qualsiasi lingua), se
/// abbastanza vicino: serve a correggere i nomi letti da una foto ("Panca
/// pana" → "Panca piana") e a riconoscere il gruppo muscolare.
LibraryExercise? matchLibrary(String name) {
  final n = _normalize(name);
  if (n.length < 3) return null;
  LibraryExercise? best;
  var bestScore = 1.0;
  for (final e in exerciseLibrary) {
    for (final candidate in [e.it, e.en]) {
      final c = _normalize(candidate);
      final d =
          _levenshtein(n, c) / (c.length > n.length ? c.length : n.length);
      if (d < bestScore) {
        bestScore = d;
        best = e;
      }
    }
  }
  return bestScore <= 0.2 ? best : null;
}

/// Ricerca per la libreria: nome che contiene [query] (senza accenti).
List<LibraryExercise> searchLibrary(
  String query,
  AppLanguage lang, {
  MuscleGroup? group,
}) {
  final q = _normalize(query);
  return [
    for (final e in exerciseLibrary)
      if ((group == null || e.group == group) &&
          (q.isEmpty ||
              _normalize(e.name(lang)).contains(q) ||
              _normalize(e.it).contains(q) ||
              _normalize(e.en).contains(q)))
        e,
  ];
}
