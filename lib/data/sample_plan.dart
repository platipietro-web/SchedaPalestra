import '../models/models.dart';

/// Scheda di esempio per chi apre l'app la prima volta.
WorkoutPlan buildSamplePlan() {
  Exercise ex(String name, int sets, String reps, int rest,
          {double? kg, String notes = ''}) =>
      Exercise(
        id: newId(),
        name: name,
        sets: sets,
        reps: reps,
        restSeconds: rest,
        weightKg: kg,
        notes: notes,
      );

  return WorkoutPlan(
    id: newId(),
    name: 'Scheda di esempio',
    updatedAt: DateTime.now(),
    days: [
      WorkoutDay(id: newId(), name: 'A – Petto e tricipiti', exercises: [
        ex('Panca piana', 4, '10', 90, kg: 60.0),
        ex('Panca inclinata manubri', 3, '10', 90, kg: 20.0),
        ex('Croci ai cavi', 3, '12', 60),
        ex('Dip alle parallele', 3, '8-10', 90),
        ex('Pushdown al cavo', 3, '12', 60, notes: 'Gomiti fermi ai fianchi'),
      ]),
      WorkoutDay(id: newId(), name: 'B – Schiena e bicipiti', exercises: [
        ex('Lat machine', 4, '10', 90, kg: 50.0),
        ex('Rematore con bilanciere', 4, '8', 90, kg: 40.0),
        ex('Pulley basso', 3, '12', 60),
        ex('Curl con bilanciere', 3, '10', 60, kg: 25.0),
        ex('Curl a martello', 3, '12', 60, kg: 12.0),
      ]),
      WorkoutDay(id: newId(), name: 'C – Gambe e spalle', exercises: [
        ex('Squat', 4, '8', 120, kg: 70.0,
            notes: 'Scendi almeno al parallelo'),
        ex('Pressa', 3, '12', 90),
        ex('Leg curl', 3, '12', 60),
        ex('Lento avanti manubri', 4, '10', 90, kg: 16.0),
        ex('Alzate laterali', 3, '15', 60, kg: 8.0),
        ex('Plank', 3, '45 s', 45),
      ]),
    ],
  );
}
