import '../l10n/strings.dart';
import '../models/models.dart';

/// Scheda di esempio per chi apre l'app la prima volta, nella lingua
/// dell'app. Mostra anche piramidali, superserie, riscaldamento e drop set.
WorkoutPlan buildSamplePlan() {
  final it = S.current.isItalian;
  String t(String italian, String english) => it ? italian : english;

  Exercise ex(
    String name,
    int sets,
    String reps,
    int rest, {
    double? kg,
    String notes = '',
    List<String>? perSet,
    int warmups = 0,
    int drops = 0,
    bool superset = false,
    String? muscle,
  }) => Exercise(
    id: newId(),
    name: name,
    sets: sets,
    reps: reps,
    repsPerSet: perSet,
    restSeconds: rest,
    weightKg: kg,
    notes: notes,
    warmupSets: warmups,
    dropSets: drops,
    supersetNext: superset,
    muscle: muscle,
  );

  return WorkoutPlan(
    id: newId(),
    name: t('Scheda di esempio', 'Sample plan'),
    updatedAt: DateTime.now(),
    days: [
      WorkoutDay(
        id: newId(),
        name: t('A – Petto e tricipiti', 'A – Chest and triceps'),
        exercises: [
          ex(
            t('Panca piana', 'Bench press'),
            4,
            '10',
            90,
            kg: 60.0,
            muscle: 'petto',
          ),
          ex(
            t('Panca inclinata con manubri', 'Incline dumbbell press'),
            3,
            '10',
            90,
            kg: 20.0,
            muscle: 'petto',
          ),
          ex(t('Croci ai cavi', 'Cable fly'), 3, '12', 60, muscle: 'petto'),
          ex(
            t('Dip alle parallele', 'Dips'),
            3,
            '8-10',
            90,
            muscle: 'tricipiti',
          ),
          ex(
            t('Pushdown al cavo', 'Triceps pushdown'),
            3,
            '12',
            60,
            notes: t(
              'Gomiti fermi ai fianchi',
              'Keep your elbows at your sides',
            ),
            drops: 1,
            muscle: 'tricipiti',
          ),
        ],
      ),
      WorkoutDay(
        id: newId(),
        name: t('B – Schiena e bicipiti', 'B – Back and biceps'),
        exercises: [
          ex(
            'Lat machine',
            4,
            '10',
            90,
            kg: 50.0,
            perSet: ['12', '10', '8', '6'],
            muscle: 'schiena',
          ),
          ex(
            t('Rematore con bilanciere', 'Barbell row'),
            4,
            '8',
            90,
            kg: 40.0,
            muscle: 'schiena',
          ),
          ex(
            t('Pulley basso', 'Seated cable row'),
            3,
            '12',
            60,
            muscle: 'schiena',
          ),
          ex(
            t('Curl con bilanciere', 'Barbell curl'),
            3,
            '10',
            60,
            kg: 25.0,
            superset: true,
            muscle: 'bicipiti',
          ),
          ex(
            t('Curl a martello', 'Hammer curl'),
            3,
            '12',
            60,
            kg: 12.0,
            muscle: 'bicipiti',
          ),
        ],
      ),
      WorkoutDay(
        id: newId(),
        name: t('C – Gambe e spalle', 'C – Legs and shoulders'),
        exercises: [
          ex(
            'Squat',
            4,
            '8',
            120,
            kg: 70.0,
            warmups: 2,
            notes: t(
              'Scendi almeno al parallelo',
              'Go down at least to parallel',
            ),
            muscle: 'gambe',
          ),
          ex(t('Pressa', 'Leg press'), 3, '12', 90, muscle: 'gambe'),
          ex('Leg curl', 3, '12', 60, muscle: 'femorali'),
          ex(
            t('Lento avanti con manubri', 'Dumbbell shoulder press'),
            4,
            '10',
            90,
            kg: 16.0,
            muscle: 'spalle',
          ),
          ex(
            t('Alzate laterali', 'Lateral raise'),
            3,
            '15',
            60,
            kg: 8.0,
            muscle: 'spalle',
          ),
          ex('Plank', 3, '45 s', 45, muscle: 'addome'),
        ],
      ),
    ],
  );
}
