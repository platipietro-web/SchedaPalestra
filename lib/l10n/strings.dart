import 'package:flutter/widgets.dart';

import '../data/exercise_library.dart';
import '../services/pro.dart' show FreeLimits;
import '../ui/pro_screen.dart' show ProReason;

/// Lingue dell'app. Per aggiungerne una: nuovo valore qui e nuovo argomento
/// in [S._t] — il compilatore segnala ogni testo da tradurre.
enum AppLanguage {
  it('it', 'Italiano'),
  en('en', 'English');

  const AppLanguage(this.code, this.nativeName);

  final String code;
  final String nativeName;

  Locale get locale => Locale(code);

  static AppLanguage fromCode(String? code) =>
      values.where((l) => l.code == code).firstOrNull ?? AppLanguage.it;

  /// Lingua proposta al primo avvio in base a quella del telefono.
  static AppLanguage fromLocale(Locale locale) =>
      values.where((l) => l.code == locale.languageCode).firstOrNull ??
      AppLanguage.en;
}

/// Tutti i testi dell'app.
///
/// Nei widget: `S.of(context)` (si aggiorna quando cambia la lingua).
/// Fuori dai widget (notifiche, schermata di blocco, formattazione):
/// `S.current`.
class S {
  const S(this.lang);

  final AppLanguage lang;

  static S current = const S(AppLanguage.it);

  static S of(BuildContext context) =>
      S(AppLanguage.fromCode(Localizations.localeOf(context).languageCode));

  bool get isItalian => lang == AppLanguage.it;

  String _t(String it, String en) => switch (lang) {
    AppLanguage.it => it,
    AppLanguage.en => en,
  };

  // ---------------------------------------------------------------------------
  // Numeri e unità

  /// Virgola decimale (italiano) o punto (inglese).
  bool get decimalComma => isItalian;
  String get thousandsSeparator => _t('.', ',');
  String get kg => 'kg';
  String get repsUnit => _t('rip.', 'reps');
  String get repsUnitLong => _t('ripetizioni', 'reps');
  String get noWeight => _t('senza peso', 'no weight');
  String get noWeightTitle => _t('Senza peso', 'No weight');
  String get noRest => _t('nessun recupero', 'no rest');
  String sets(int n) =>
      _t(n == 1 ? '1 serie' : '$n serie', n == 1 ? '1 set' : '$n sets');
  String seconds(int s) => '$s s';
  String minutes(int m) => '$m min';

  // ---------------------------------------------------------------------------
  // Generali

  String get continueLabel => _t('Continua', 'Continue');
  String get languageChangeLater => _t(
    'Puoi cambiarla quando vuoi in Impostazioni.',
    'You can change it anytime in Settings.',
  );
  String get cancel => _t('Annulla', 'Cancel');
  String get save => _t('Salva', 'Save');
  String get create => _t('Crea', 'Create');
  String get add => _t('Aggiungi', 'Add');
  String get delete => _t('Elimina', 'Delete');
  String get rename => _t('Rinomina', 'Rename');
  String get duplicate => _t('Duplica', 'Duplicate');
  String get edit => _t('Modifica', 'Edit');
  String get close => _t('Chiudi', 'Close');
  String get undo => _t('Annulla', 'Undo');
  String get ok => 'OK';
  String get name => _t('Nome', 'Name');
  String get more => _t('Altro', 'More');
  String get back => _t('Indietro', 'Back');

  // ---------------------------------------------------------------------------
  // Passi dell'allenamento

  /// "Serie 2 di 4", "Riscaldamento 1 di 2", "Drop 1 di 2".
  String stepTitle(StepKindName kind, int number, int count) => switch (kind) {
    StepKindName.work => _t('Serie $number di $count', 'Set $number of $count'),
    StepKindName.warmup => _t(
      'Riscaldamento $number di $count',
      'Warm-up $number of $count',
    ),
    StepKindName.drop => _t('Drop $number di $count', 'Drop $number of $count'),
  };

  /// "serie 2 di 4" (dopo il nome dell'esercizio).
  String stepShort(StepKindName kind, int number, int count) => switch (kind) {
    StepKindName.work => _t('serie $number di $count', 'set $number of $count'),
    StepKindName.warmup => _t(
      'riscaldamento $number di $count',
      'warm-up $number of $count',
    ),
    StepKindName.drop => _t('drop $number di $count', 'drop $number of $count'),
  };

  /// "5/16 serie".
  String progress(int done, int total) =>
      _t('$done/$total serie', '$done/$total sets');

  // ---------------------------------------------------------------------------
  // Allenamento

  String get dayGone =>
      _t('Questo giorno non esiste più.', 'This day no longer exists.');
  String get workoutInProgress =>
      _t('Allenamento in corso', 'Workout in progress');
  String otherWorkoutStarted(String other, int done, int total, String day) =>
      _t(
        'Hai già iniziato "$other" ($done di $total serie). Se inizi "$day", '
            '"$other" viene chiuso e salvato nello storico così com\'è.',
        'You already started "$other" ($done of $total sets). If you start '
            '"$day", "$other" is closed and saved to your history as it is.',
      );
  String startDay(String day) => _t('Inizia $day', 'Start $day');
  String get workoutOptions => _t('Opzioni allenamento', 'Workout options');
  String get restartTitle => _t('Ricominciare da capo?', 'Start over?');
  String get restartMessage => _t(
    'Le serie segnate oggi vengono cancellate e non finiscono nello storico.',
    "Today's sets will be deleted and won't be saved to your history.",
  );
  String get restart => _t('Ricomincia', 'Start over');
  String get restartMenu => _t('Ricomincia da capo', 'Start over');
  String get endWorkout => _t('Termina allenamento', 'End workout');
  String exerciseCompletedUseMenu(String name) => _t(
    '$name è completato. Usa {menu} per correggere le serie.',
    '$name is complete. Use {menu} to fix its sets.',
  );
  String exerciseCompleted(String name, String set) =>
      _t('$name completato · $set', '$name complete · $set');
  String get rest => _t('Recupero', 'Rest');
  String get setsDoneToday => _t(
    'Serie fatte oggi · tocca per correggere',
    "Today's sets · tap to edit",
  );
  String get removeLastSet => _t("Togli l'ultima serie", 'Remove last set');
  String get markAllDone => _t('Segna tutto come fatto', 'Mark all as done');
  String markAllDoneSubtitle(String set) =>
      _t('Con $set per ogni serie', 'With $set for each set');
  String get resetExercise =>
      _t('Azzera questo esercizio', 'Reset this exercise');
  String startRestOnly(String rest) =>
      _t('Avvia recupero ($rest)', 'Start rest ($rest)');
  String get withoutLogging =>
      _t('Senza segnare una serie', 'Without logging a set');
  String get viewProgress => _t('Vedi progressi', 'View progress');
  String get skipWarmups => _t('Salta riscaldamento', 'Skip warm-up');
  String get skipDrops => _t('Salta drop', 'Skip drops');
  String get endConfirmTitle => _t("Terminare l'allenamento?", 'End workout?');
  String endConfirmMessage(int done, int total) => _t(
    'Hai fatto $done serie su $total. Quelle fatte vengono salvate nello storico.',
    'You did $done of $total sets. Completed sets are saved to your history.',
  );
  String get end => _t('Termina', 'End');
  String get savedToHistory =>
      _t('Allenamento salvato nello storico', 'Workout saved to history');
  String get view => _t('Vedi', 'View');
  String get workoutHint => _t(
    'Apri un esercizio, regola peso e ripetizioni e premi "Serie fatta": il '
        'recupero parte da solo. Con {menu} correggi le serie già fatte.',
    'Open an exercise, adjust weight and reps, then tap "Set done": the rest '
        'timer starts by itself. Use {menu} to fix logged sets.',
  );
  String get workoutComplete =>
      _t('Allenamento completato!', 'Workout complete!');
  String finishedSummary(int sets, int minutes, String? volume) {
    final m = minutes > 0
        ? _t(' in $minutes minuti', ' in $minutes minutes')
        : '';
    final v = volume == null
        ? ''
        : _t(' · $volume kg sollevati', ' · $volume kg lifted');
    return _t('$sets serie$m$v. Ottimo lavoro!', '$sets sets$m$v. Great job!');
  }

  String get endAndBack =>
      _t('Termina e torna alla scheda', 'Finish and go back');

  // Riepilogo da condividere (immagine per le storie)
  String get shareWorkout => _t('Condividi', 'Share');
  String get shareSummary => _t('Condividi il riepilogo', 'Share your summary');
  String get shareWorkoutTitle =>
      _t("Condividi l'allenamento", 'Share your workout');
  String get shareStyleDark => _t('Scuro', 'Dark');
  String get shareStyleLight => _t('Chiaro', 'Light');
  String get shareStyleColor => _t('Colore', 'Color');
  String get shareCompleted => _t('Allenamento completato', 'Workout complete');
  String get shareMinutes => _t('minuti', 'minutes');
  String shareSetsWord(int n) => _t('serie', n == 1 ? 'set' : 'sets');
  String get shareKgLifted => _t('kg sollevati', 'kg lifted');
  String shareExercisesWord(int n) =>
      _t(n == 1 ? 'esercizio' : 'esercizi', n == 1 ? 'exercise' : 'exercises');
  String shareMore(int n) => _t(
    n == 1 ? '+ 1 altro esercizio' : '+ $n altri esercizi',
    n == 1 ? '+ 1 more exercise' : '+ $n more exercises',
  );
  String shareFailed(String error) =>
      _t('Impossibile condividere: $error', "Couldn't share: $error");
  String get startWorkout => _t('Inizia allenamento', 'Start workout');
  String get superset => _t('SUPERSERIE', 'SUPERSET');
  String get circuit => _t('CIRCUITO', 'CIRCUIT');
  String get supersetHint =>
      _t('senza recupero tra gli esercizi', 'no rest between exercises');

  // Card dell'esercizio
  String get now => _t('ADESSO', 'NOW');
  String completedScheme(String scheme) =>
      _t('Completato · $scheme', 'Complete · $scheme');
  String remainingScheme(int remaining, String reps) =>
      _t('$remaining × $reps mancanti', '$remaining × $reps left');
  String get exerciseOptions => _t('Opzioni esercizio', 'Exercise options');
  String get setDone => _t('Serie fatta', 'Set done');
  String get warmupDone => _t('Riscaldamento fatto', 'Warm-up done');
  String get dropDone => _t('Drop fatto', 'Drop done');
  String lastTime(String sets) =>
      _t('Ultima volta (kg×rip.): $sets', 'Last time (kg×reps): $sets');
  String get tapToOpen => _t('Tocca per aprire', 'Tap to open');
  String cardSemantics(String name, int done, int total) => _t(
    '$name, $done serie su $total completate',
    '$name, $done of $total sets done',
  );
  String cardSemanticsNext(String set) => _t(', prossima $set', ', next $set');
  String tempo(String t) => 'Tempo $t';
  String warmupsBadge(int n) => _t('+$n risc.', '+$n warm-up');
  String dropsBadge(int n) => _t('$n drop', '$n drop');
  String get warmupPrefix => _t('R', 'W');
  String get dropPrefix => 'D';

  // ---------------------------------------------------------------------------
  // Editor dell'esercizio

  String get newExercise => _t('Nuovo esercizio', 'New exercise');
  String get editExercise => _t('Modifica esercizio', 'Edit exercise');
  String get exerciseName => _t('Nome esercizio', 'Exercise name');
  String get exerciseNameHint => _t('es. Panca piana', 'e.g. Bench press');
  String get exerciseNameMissing =>
      _t("Scrivi il nome dell'esercizio", 'Enter the exercise name');
  String get exerciseLibrary => _t('Libreria esercizi', 'Exercise library');
  String get searchExercise => _t('Cerca un esercizio', 'Search an exercise');
  String get allGroups => _t('Tutti', 'All');
  String get noResults => _t('Nessun risultato', 'No results');
  String get muscleGroup => _t('Gruppo muscolare', 'Muscle group');
  String get none => _t('Nessuno', 'None');
  String get setsLabel => _t('Serie', 'Sets');
  String get setsWord => _t('serie', 'sets');
  String get repsLabel => _t('Ripetizioni', 'Reps');
  String get repsHint =>
      _t('es. 10, 8-12, 30 s, max', 'e.g. 10, 8-12, 30 s, max');
  String get pyramid => _t('Piramidale', 'Pyramid');
  String get pyramidHint => _t(
    'Ripetizioni diverse per ogni serie, es. 12/10/8/6',
    'Different reps for each set, e.g. 12/10/8/6',
  );
  String setNumber(int n) => _t('Serie $n', 'Set $n');
  String get restBetweenSets =>
      _t('Recupero tra le serie', 'Rest between sets');
  String get restWord => _t('recupero', 'rest');
  String get startingWeight => _t('Peso di partenza', 'Starting weight');
  String get startingWeightHint => _t(
    "In allenamento ti viene proposto il peso usato l'ultima volta.",
    'During workouts you get the weight you used last time.',
  );
  String get weightIncrement => _t('Incremento con − / +', 'Step for − / +');
  String get auto => _t('Auto', 'Auto');
  String get autoIncrementHint => _t(
    'Auto: 0,5 kg sotto i 10 kg, 1 kg fino a 25 kg, poi 2,5 kg. Puoi anche '
        'toccare il numero e scrivere il peso.',
    'Auto: 0.5 kg below 10 kg, 1 kg up to 25 kg, then 2.5 kg. You can also '
        'tap the number and type the weight.',
  );
  String fixedIncrementHint(String kg) => _t(
    'Ogni tocco su − / + cambia il peso di $kg kg.',
    'Each tap on − / + changes the weight by $kg kg.',
  );
  String get techniques => _t('Tecniche', 'Techniques');
  String get warmupSets => _t('Serie di riscaldamento', 'Warm-up sets');
  String get warmupWord => _t('riscaldamento', 'warm-up');
  String get warmupSetsHint => _t(
    'Prima delle serie, con metà peso e recupero breve. Non contano per i record.',
    "Before the working sets, at half weight with short rest. They don't count for records.",
  );
  String get dropSetsLabel => _t('Drop set', 'Drop sets');
  String get dropWord => 'drop';
  String get dropSetsHint => _t(
    "Subito dopo l'ultima serie, senza recupero, con circa il 25% di peso in meno.",
    'Right after the last set, no rest, with about 25% less weight.',
  );
  String get tempoLabel => _t('Tempo di esecuzione', 'Tempo');
  String get tempoHint =>
      _t('es. 3-1-1 (discesa-pausa-salita)', 'e.g. 3-1-1 (down-pause-up)');
  String get notesOptional => _t('Note (facoltative)', 'Notes (optional)');
  String get notesHint => _t(
    'es. presa stretta, fermo 1 s in basso',
    'e.g. close grip, 1 s pause at the bottom',
  );
  String get saveAndAddAnother =>
      _t('Salva e aggiungi un altro', 'Save and add another');
  String less(String what) => _t('Meno $what', 'Less $what');
  String more2(String what) => _t('Più $what', 'More $what');

  String muscleName(MuscleGroup g) => switch (g) {
    MuscleGroup.petto => _t('Petto', 'Chest'),
    MuscleGroup.schiena => _t('Schiena', 'Back'),
    MuscleGroup.spalle => _t('Spalle', 'Shoulders'),
    MuscleGroup.bicipiti => _t('Bicipiti', 'Biceps'),
    MuscleGroup.tricipiti => _t('Tricipiti', 'Triceps'),
    MuscleGroup.gambe => _t('Gambe', 'Legs'),
    MuscleGroup.femorali => _t('Femorali', 'Hamstrings'),
    MuscleGroup.glutei => _t('Glutei', 'Glutes'),
    MuscleGroup.polpacci => _t('Polpacci', 'Calves'),
    MuscleGroup.addome => _t('Addome', 'Abs'),
    MuscleGroup.cardio => 'Cardio',
  };

  // ---------------------------------------------------------------------------
  // Modifica scheda e giorno

  String get dayNotFound => _t('Giorno non trovato.', 'Day not found.');
  String get renameDay => _t('Rinomina giorno', 'Rename day');
  String get addExercise => _t('Aggiungi esercizio', 'Add exercise');
  String get editDayHint => _t(
    "Tocca un esercizio per modificarlo. Trascina {drag} per cambiare l'ordine. "
        'Collega due esercizi per farli in superserie.',
    'Tap an exercise to edit it. Drag {drag} to reorder. Link two exercises '
        'to do them as a superset.',
  );
  String exerciseDeleted(String name) =>
      _t('"$name" eliminato', '"$name" deleted');
  String get restShort => _t('rec.', 'rest');
  String get linkSuperset => _t('Collega in superserie', 'Link as superset');
  String get linkedSuperset =>
      _t('In superserie · tocca per scollegare', 'Superset · tap to unlink');
  String get noExercises => _t('Nessun esercizio', 'No exercises');
  String get noExercisesHint => _t(
    "Aggiungi gli esercizi di questo giorno nell'ordine in cui li fai.",
    "Add this day's exercises in the order you do them.",
  );
  String get addFirstExercise =>
      _t('Aggiungi il primo esercizio', 'Add the first exercise');

  // ---------------------------------------------------------------------------
  // Schede e giorni

  String get planNotFound => _t('Scheda non trovata.', 'Plan not found.');
  String get editPlan => _t('Modifica scheda', 'Edit plan');
  String get addDay => _t('Aggiungi giorno', 'Add day');
  String get newDay => _t('Nuovo giorno', 'New day');
  String dayDefaultName(String letter) => _t('Giorno $letter', 'Day $letter');
  String get newDayHint =>
      _t('es. A – Petto e tricipiti', 'e.g. A – Chest and triceps');
  String get planName => _t('Nome scheda', 'Plan name');
  String get renamePlan => _t('Rinomina scheda', 'Rename plan');
  String get days => _t('Giorni', 'Days');
  String get addDaysHint => _t(
    'Aggiungi i giorni della tua scheda, es. A, B e C.',
    'Add the days of your plan, e.g. A, B and C.',
  );
  String get daysHint => _t(
    'Tocca un giorno per i suoi esercizi. Trascina {drag} per riordinare.',
    'Tap a day to see its exercises. Drag {drag} to reorder.',
  );
  String exercisesCount(int n) => isItalian
      ? (n == 1 ? '1 esercizio' : '$n esercizi')
      : (n == 1 ? '1 exercise' : '$n exercises');
  String daysCount(int n) => isItalian
      ? (n == 1 ? '1 giorno' : '$n giorni')
      : (n == 1 ? '1 day' : '$n days');
  String get dayOptions => _t('Opzioni giorno', 'Day options');
  String copyName(String name) => _t('$name (copia)', '$name (copy)');
  String deleteQuestion(String name) =>
      _t('Eliminare "$name"?', 'Delete "$name"?');
  String get deleteDayMessage =>
      _t('Il giorno verrà eliminato.', 'The day will be deleted.');
  String deleteDayWithExercises(int n) => _t(
    'Verranno eliminati anche i suoi $n esercizi.',
    'Its $n exercises will be deleted too.',
  );
  String get myPlans => _t('Le mie schede', 'My plans');
  String get importFromFile => _t('Importa da file', 'Import from file');
  String get importFromPhoto => _t('Importa da foto', 'Import from photo');
  String get newPlan => _t('Nuova scheda', 'New plan');
  String get newPlanHint => _t('es. Scheda autunno', 'e.g. Autumn plan');
  String get noPlans => _t('Nessuna scheda', 'No plans');
  String modifiedOn(String date) => _t('modificata il $date', 'edited $date');
  String get inUse => _t('In uso', 'In use');
  String get planOptions => _t('Opzioni scheda', 'Plan options');
  String get deletePlanMessage => _t(
    'La scheda verrà eliminata da questo dispositivo. Se vuoi tenerne una '
        'copia, esportala prima.',
    'The plan will be deleted from this device. To keep a copy, export it first.',
  );
  String get showQr => _t('Mostra QR', 'Show QR code');
  String get exportFile => _t('Esporta (file)', 'Export (file)');

  // ---------------------------------------------------------------------------
  // Progressi

  static const _weekdaysLongIt = [
    'lunedì',
    'martedì',
    'mercoledì',
    'giovedì',
    'venerdì',
    'sabato',
    'domenica',
  ];
  static const _weekdaysLongEn = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  static const _monthsLongIt = [
    'gennaio',
    'febbraio',
    'marzo',
    'aprile',
    'maggio',
    'giugno',
    'luglio',
    'agosto',
    'settembre',
    'ottobre',
    'novembre',
    'dicembre',
  ];
  static const _monthsLongEn = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  /// "lunedì 22 dicembre" / "Monday, December 22".
  String longDate(DateTime d) => isItalian
      ? '${_weekdaysLongIt[d.weekday - 1]} ${d.day} ${_monthsLongIt[d.month - 1]}'
      : '${_weekdaysLongEn[d.weekday - 1]}, ${_monthsLongEn[d.month - 1]} ${d.day}';

  static const _monthsIt = [
    'gen',
    'feb',
    'mar',
    'apr',
    'mag',
    'giu',
    'lug',
    'ago',
    'set',
    'ott',
    'nov',
    'dic',
  ];
  static const _monthsEn = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  /// "26 nov" / "Nov 26".
  String shortDate(DateTime d) => isItalian
      ? '${d.day} ${_monthsIt[d.month - 1]}'
      : '${_monthsEn[d.month - 1]} ${d.day}';

  /// "26 nov 2026" / "Nov 26, 2026".
  String date(DateTime d) => isItalian
      ? '${d.day} ${_monthsIt[d.month - 1]} ${d.year}'
      : '${_monthsEn[d.month - 1]} ${d.day}, ${d.year}';

  String daysAgo(int days) {
    if (isItalian) {
      if (days <= 0) return 'oggi';
      if (days == 1) return 'ieri';
      if (days < 7) return '$days giorni fa';
      if (days < 14) return '1 settimana fa';
      if (days < 60) return '${days ~/ 7} settimane fa';
      return '${days ~/ 30} mesi fa';
    }
    if (days <= 0) return 'today';
    if (days == 1) return 'yesterday';
    if (days < 7) return '$days days ago';
    if (days < 14) return '1 week ago';
    if (days < 60) return '${days ~/ 7} weeks ago';
    return '${days ~/ 30} months ago';
  }

  String get progressTitle => _t('Progressi', 'Progress');
  String get exercisesTab => _t('Esercizi', 'Exercises');
  String get workoutsTab => _t('Allenamenti', 'Workouts');
  String get noWorkoutsYet =>
      _t('Ancora nessun allenamento', 'No workouts yet');
  String get noWorkoutsYetHint => _t(
    'Quando concludi un allenamento, qui trovi i pesi di ogni serie e i '
        'grafici dei tuoi miglioramenti.',
    'When you finish a workout, you will find the weight of every set and '
        'charts of your progress here.',
  );
  String olderWorkouts(int n, int days) => isItalian
      ? (n == 1
            ? '1 allenamento più vecchio di $days giorni'
            : '$n allenamenti più vecchi di $days giorni')
      : (n == 1
            ? '1 workout older than $days days'
            : '$n workouts older than $days days');
  String get olderWorkoutsHint => _t(
    "Sono salvati sul telefono. Con Pro rivedi tutto lo storico e i grafici dall'inizio.",
    'They are saved on your phone. With Pro you see your whole history and '
        'charts from the start.',
  );
  String get discoverPro => _t('Scopri Pro', 'Discover Pro');
  String times(int n) => isItalian
      ? (n == 1 ? '1 volta' : '$n volte')
      : (n == 1 ? 'once' : '$n times');
  String metricLabel(int i) => [
    _t('Peso massimo', 'Max weight'),
    _t('Massimale stimato', 'Estimated 1RM'),
    _t('Volume', 'Volume'),
    _t('Ripetizioni massime', 'Max reps'),
  ][i];
  String metricShortLabel(int i) => [
    _t('Peso max', 'Max weight'),
    _t('1RM stimato', 'Est. 1RM'),
    _t('Volume', 'Volume'),
    _t('Rip. max', 'Max reps'),
  ][i];
  String metricHelp(int i) => [
    _t(
      'Il peso più alto usato in ogni allenamento.',
      'The heaviest weight used in each workout.',
    ),
    _t(
      'Quanto potresti sollevare per una sola ripetizione, stimato da peso e '
          'ripetizioni (formula di Epley). Utile per confrontare serie diverse.',
      'How much you could lift for a single rep, estimated from weight and '
          'reps (Epley formula). Useful to compare different sets.',
    ),
    _t(
      'Peso × ripetizioni, sommato su tutte le serie.',
      'Weight × reps, summed over all sets.',
    ),
    _t(
      'Le ripetizioni migliori in una serie.',
      'The most reps in a single set.',
    ),
  ][i];
  String get exerciseNotInHistory => _t(
    'Questo esercizio non è ancora in nessun allenamento concluso.',
    'This exercise is not in any finished workout yet.',
  );
  String get chartAppearsLater => _t(
    'Il grafico appare dal secondo allenamento con questo esercizio.',
    'The chart appears from the second workout with this exercise.',
  );
  String get everyWorkout => _t('Ogni allenamento', 'Every workout');
  String get record => _t('Record', 'Best');
  String get lastTimeLabel => _t('Ultima volta', 'Last time');
  String get progressLabel => _t('Progresso', 'Progress');
  String get sinceFirst => _t('dal primo', 'since the first');
  String since(String date) => _t('dal $date', 'since $date');
  String chartSemantics(String metric, String from, String to, int n) => _t(
    '$metric: da $from a $to in $n allenamenti',
    '$metric: from $from to $to in $n workouts',
  );
  String get workoutDeleted => _t('Allenamento eliminato', 'Workout deleted');
  String get deleteFromHistory =>
      _t('Elimina dallo storico', 'Delete from history');
  String get deleteWorkoutTitle =>
      _t('Eliminare questo allenamento?', 'Delete this workout?');
  String get deleteWorkoutMessage => _t(
    'Le sue serie spariranno dallo storico e dai grafici.',
    'Its sets will disappear from your history and charts.',
  );
  String get doneCaption => _t('fatte', 'done');
  String get duration => _t('Durata', 'Duration');
  String get durationCaption =>
      _t("dalla prima all'ultima serie", 'first to last set');
  String get volume => _t('Volume', 'Volume');
  String get volumeCaption => _t('peso × ripetizioni', 'weight × reps');

  // ---------------------------------------------------------------------------
  // Home

  String get sharePlanQr => _t('Condividi con QR', 'Share with QR code');
  String get sharePlanQrSubtitle => _t(
    'Inquadralo con la fotocamera di un iPhone',
    'Scan it with an iPhone camera',
  );
  String get exportPlanFile =>
      _t('Esporta scheda (file)', 'Export plan (file)');
  String get planOrBackup => _t('Scheda o backup', 'Plan or backup');
  String get importFromPhotoSubtitle =>
      _t('Fotografa la scheda di carta', 'Take a photo of a paper plan');
  String get fullBackup => _t('Backup completo', 'Full backup');
  String get fullBackupSubtitle =>
      _t('Schede e storico in un file', 'Plans and history in one file');
  String get settings => _t('Impostazioni', 'Settings');
  String get chooseToday =>
      _t('Scegli il giorno di oggi', "Choose today's workout");
  String get yourProgress => _t('I tuoi progressi', 'Your progress');
  String get upNext => _t('Prossimo', 'Up next');
  String get thisWeek => _t('Questa settimana', 'This week');
  String get totalWorkouts => _t('Allenamenti', 'Workouts');
  String get lastWorkout => _t('Ultimo', 'Last');
  String progressSummary(int count, String date) => isItalian
      ? '${count == 1 ? '1 allenamento' : '$count allenamenti'} · ultimo $date'
      : '${count == 1 ? '1 workout' : '$count workouts'} · last $date';
  String get managePlans => _t('Gestisci schede', 'Manage plans');
  String get noExercisesTapToAdd => _t(
    'Nessun esercizio: tocca per aggiungerli',
    'No exercises: tap to add some',
  );
  String lastTimeOn(String date) =>
      _t('Ultima volta: $date', 'Last time: $date');
  String get inProgress => _t('In corso', 'In progress');
  String get resume => _t('Riprendi', 'Resume');
  String get planEmpty => _t('La scheda è vuota', 'The plan is empty');
  String get planEmptyHint => _t(
    'Aggiungi i giorni di allenamento (es. A, B, C) e i loro esercizi.',
    'Add your workout days (e.g. A, B, C) and their exercises.',
  );
  String get buildPlan => _t('Componi la scheda', 'Build the plan');
  String get welcomeText => _t(
    "Inserisci la tua scheda una volta sola. In palestra apri l'esercizio e "
        'premi "Serie fatta": il recupero parte da solo, anche a schermo bloccato.',
    'Enter your plan once. At the gym, open the exercise and tap "Set done": '
        'the rest timer starts by itself, even on the lock screen.',
  );
  String get createMyPlan => _t('Crea la mia scheda', 'Create my plan');
  String get photographPaperPlan =>
      _t('Fotografa la scheda di carta', 'Scan a paper plan');
  String get trySamplePlan =>
      _t('Prova con una scheda di esempio', 'Try a sample plan');
  String get welcomeQrHint => _t(
    'Il tuo personal trainer ti ha dato un QR? Inquadralo con la fotocamera '
        "dell'iPhone: la scheda si apre qui.",
    'Did your trainer give you a QR code? Scan it with the iPhone camera: '
        'the plan opens here.',
  );

  // ---------------------------------------------------------------------------
  // Impostazioni

  String get language => _t('Lingua', 'Language');
  String get appearance => _t('Aspetto', 'Appearance');
  String get themeAuto => _t('Automatico', 'Automatic');
  String get themeLight => _t('Chiaro', 'Light');
  String get themeDark => _t('Scuro', 'Dark');
  String get color => _t('Colore', 'Color');
  String accentName(String key) => switch (key) {
    'arancio' => _t('Arancio', 'Orange'),
    'blu' => _t('Blu', 'Blue'),
    'viola' => _t('Viola', 'Purple'),
    'rosa' => _t('Rosa', 'Pink'),
    _ => _t('Grafite', 'Graphite'),
  };
  String get appleHealth => _t('Apple Salute', 'Apple Health');
  String get saveToHealth =>
      _t('Salva gli allenamenti in Salute', 'Save workouts to Health');
  String get saveToHealthSubtitle => _t(
    "Ogni allenamento concluso compare in Salute e nell'app Fitness, con "
        'durata e orario. Nient\'altro viene letto o scritto.',
    'Every finished workout appears in Health and the Fitness app, with its '
        'duration and time. Nothing else is read or written.',
  );
  String get healthEnabledMessage => _t(
    'Fatto: i prossimi allenamenti finiranno in Salute',
    'Done: your next workouts will be saved to Health',
  );
  String get healthDenied => _t(
    'Permesso non concesso. Puoi attivarlo in Impostazioni › Salute › '
        'Accesso ai dati e dispositivi.',
    'Permission not granted. You can allow it in Settings › Health › Data '
        'Access & Devices.',
  );
  String get yourData => _t('I tuoi dati', 'Your data');
  String get dataStaysHere => _t(
    "I tuoi dati restano solo su questo dispositivo: l'app non ha account e "
        'non raccoglie nessun dato.',
    'Your data stays on this device only: the app has no accounts and '
        'collects no data.',
  );
  String get purchases => _t('Acquisti', 'Purchases');
  String get restorePurchases => _t('Ripristina acquisti', 'Restore purchases');
  String get restorePurchasesSubtitle => _t(
    'Se hai già comprato Pro con questo ID Apple',
    'If you already bought Pro with this Apple ID',
  );
  String get purchaseRestored =>
      _t('Acquisto ripristinato', 'Purchase restored');
  String get noPurchaseFound => _t(
    'Nessun acquisto Pro trovato per questo ID Apple.',
    'No Pro purchase found for this Apple ID.',
  );
  String get information => _t('Informazioni', 'About');
  String get noDataCollected => _t('Nessun dato raccolto', 'No data collected');
  String get openSourceLicenses =>
      _t('Licenze open source', 'Open source licenses');
  String get contactSupport =>
      _t('Contatti e assistenza', 'Contact and support');
  String get emailCopied =>
      _t('Indirizzo email copiato', 'Email address copied');
  String get proActive => _t('Pro attivo', 'Pro active');
  String get proDeveloper => _t(
    'Sbloccato su questo telefono (versione sviluppatore)',
    'Unlocked on this phone (developer build)',
  );
  String get thanksForSupport =>
      _t('Grazie per il supporto!', 'Thanks for your support!');
  String get proCardText => _t(
    'Schede illimitate, tutto lo storico, grafici avanzati, foto della '
        'scheda, backup e colori. Pagamento unico.',
    'Unlimited plans, full history, advanced charts, plan photos, backup '
        'and colors. One-time payment.',
  );

  // ---------------------------------------------------------------------------
  // Pro

  String? proReasonMessage(ProReason r) => switch (r) {
    ProReason.general => null,
    ProReason.plans => _t(
      'Con la versione gratuita puoi avere ${FreeLimits.maxPlans} schede. Con Pro non hai limiti.',
      'The free version lets you have ${FreeLimits.maxPlans} plans. With Pro there are no limits.',
    ),
    ProReason.history => _t(
      'La versione gratuita mostra gli ultimi ${FreeLimits.historyDays} giorni. '
          'I tuoi allenamenti più vecchi sono al sicuro: con Pro li rivedi tutti.',
      'The free version shows the last ${FreeLimits.historyDays} days. Your '
          'older workouts are safe: with Pro you see them all.',
    ),
    ProReason.charts => _t(
      'Massimale stimato e volume sono grafici Pro.',
      'Estimated 1RM and volume are Pro charts.',
    ),
    ProReason.photo => _t(
      'Hai già usato la scheda da foto gratuita. Con Pro ne importi quante vuoi.',
      "You've used your free plan from a photo. With Pro you can import as many as you like.",
    ),
    ProReason.backup => _t(
      'Il backup completo di schede e storico fa parte di Pro.',
      'The full backup of plans and history is part of Pro.',
    ),
    ProReason.colors => _t(
      "I colori dell'app fanno parte di Pro.",
      'App colors are part of Pro.',
    ),
  };
  String proBenefitTitle(ProReason r) => switch (r) {
    ProReason.plans => _t('Schede illimitate', 'Unlimited plans'),
    ProReason.history => _t('Tutto lo storico', 'Full history'),
    ProReason.charts => _t('Grafici avanzati', 'Advanced charts'),
    ProReason.photo => _t('Scheda da foto', 'Plans from photos'),
    ProReason.backup => _t('Backup completo', 'Full backup'),
    _ => _t("Colori dell'app", 'App colors'),
  };
  String proBenefitSubtitle(ProReason r) => switch (r) {
    ProReason.plans => _t(
      'Una per ogni periodo, obiettivo o allenatore.',
      'One for every period, goal or trainer.',
    ),
    ProReason.history => _t(
      'Ogni allenamento dal primo giorno, non solo gli ultimi ${FreeLimits.historyDays} giorni.',
      'Every workout since day one, not just the last ${FreeLimits.historyDays} days.',
    ),
    ProReason.charts => _t(
      'Massimale stimato e volume per ogni esercizio.',
      'Estimated 1RM and volume for every exercise.',
    ),
    ProReason.photo => _t(
      'Fotografa la scheda di carta: esercizi, serie e ripetizioni si compilano da soli.',
      'Take a photo of a paper plan: exercises, sets and reps fill in by themselves.',
    ),
    ProReason.backup => _t(
      'Schede e storico in un file, per cambiare telefono o usarli sul PC.',
      'Plans and history in one file, to switch phones or use them on your PC.',
    ),
    _ => _t('Scegli il colore che preferisci.', 'Pick the color you like.'),
  };
  String get unlockForever =>
      _t('Sblocca tutto, per sempre.', 'Unlock everything, forever.');
  String get alwaysFree => _t(
    'Sempre gratis: allenamento, timer di recupero, peso proposto, Salute e '
        'condivisione delle schede.',
    'Always free: workouts, rest timer, suggested weight, Health and plan sharing.',
  );
  String get purchasePending => _t(
    'Acquisto in attesa di approvazione: Pro si attiverà da solo.',
    'Purchase waiting for approval: Pro will turn on by itself.',
  );
  String get purchaseFailed => _t(
    'Acquisto non riuscito. Riprova tra poco.',
    'Purchase failed. Try again shortly.',
  );
  String get storeUnavailable => _t(
    'Il negozio non è disponibile in questo momento.',
    'The store is not available right now.',
  );
  String get proOnIphone => _t(
    "Pro si acquista dall'app Scheda Palestra per iPhone.",
    'Pro is purchased in the Scheda Palestra iPhone app.',
  );
  String get unlockPro => _t('Sblocca Pro', 'Unlock Pro');
  String get oneTimePayment => _t(
    'Pagamento unico, nessun abbonamento. Vale su tutti i tuoi dispositivi '
        'con lo stesso ID Apple.',
    'One-time payment, no subscription. Works on all your devices with the '
        'same Apple ID.',
  );
  String get storeUnreachable => _t(
    'Il negozio non è raggiungibile in questo momento. Riprova più tardi.',
    "The store can't be reached right now. Try again later.",
  );
  String get thanksUnlocked => _t(
    'Grazie per il supporto! Ora hai tutto sbloccato.',
    'Thanks for your support! Everything is unlocked now.',
  );

  // ---------------------------------------------------------------------------
  // Scheda da foto

  String get photoImportTitle => _t('Scheda da foto', 'Plan from a photo');
  String get photoTips => _t(
    'Foglio dritto e ben illuminato, tutta la pagina nell\'inquadratura. Se '
        'la scheda è su più pagine, scegli più foto.',
    'Keep the sheet flat and well lit, with the whole page in the frame. If '
        'the plan has several pages, pick several photos.',
  );
  String get firstPhotoFree => _t(
    'La prima scheda da foto è gratis.',
    'Your first plan from a photo is free.',
  );
  String get takePhoto => _t('Scatta una foto', 'Take a photo');
  String get chooseFromPhotos => _t('Scegli dalle foto', 'Choose from photos');
  String get chooseFromPhotosSubtitle =>
      _t('Anche più pagine, fino a 5', 'Several pages too, up to 5');
  String get photoAccessDenied => _t(
    'Non riesco ad aprire fotocamera o foto. Controlla i permessi in '
        'Impostazioni › Scheda Palestra.',
    "Can't open the camera or photos. Check the permissions in Settings › "
        'Scheda Palestra.',
  );
  String get readingPlan => _t('Leggo la scheda…', 'Reading the plan…');
  String get photoReadFailed => _t(
    'Non sono riuscito a leggere la foto. Riprova.',
    "Couldn't read the photo. Please try again.",
  );
  String get noExercisesFoundTitle =>
      _t('Nessun esercizio trovato', 'No exercises found');
  String get noExercisesFoundMessage => _t(
    'Non ho trovato righe del tipo "Panca piana 4x10". Riprova con una foto '
        'più nitida, dritta e con più luce, oppure inserisci la scheda a mano.',
    'I found no lines like "Bench press 4x10". Try again with a sharper, '
        'straighter and brighter photo, or enter the plan by hand.',
  );
  String get checkPlan => _t('Controlla la scheda', 'Check the plan');
  String photoReadSummary(int exercises, int days) => _t(
    'Ho letto ${exercisesCount(exercises)} in ${daysCount(days)}. Controlla '
        'serie, ripetizioni e recuperi: tocca un esercizio per correggerlo.',
    'I read ${exercisesCount(exercises)} in ${daysCount(days)}. Check sets, '
        'reps and rest: tap an exercise to fix it.',
  );
  String get planFromPhotoName => _t('Scheda da foto', 'Plan from photo');
  String get unrecognizedLines =>
      _t('Righe non riconosciute', 'Unrecognized lines');
  String get unrecognizedHint => _t(
    "Tocca una riga per aggiungerla come esercizio all'ultimo giorno.",
    'Tap a line to add it as an exercise to the last day.',
  );
  String get ignore => _t('Ignora', 'Ignore');
  String createPlanWithCount(int n) => _t(
    'Crea scheda · ${exercisesCount(n)}',
    'Create plan · ${exercisesCount(n)}',
  );
  String planCreated(String name) =>
      _t('Scheda "$name" creata', 'Plan "$name" created');

  // ---------------------------------------------------------------------------
  // Finestre comuni, file e importazione

  String get menuIconLabel => _t('tre puntini', 'three dots');
  String get dragIconLabel => _t('maniglia', 'handle');
  String exportFailed(String e) =>
      _t('Esportazione non riuscita: $e', 'Export failed: $e');
  String backupFailed(String e) =>
      _t('Backup non riuscito: $e', 'Backup failed: $e');
  String cannotReadFile(String e) =>
      _t('Impossibile leggere il file: $e', "Couldn't read the file: $e");
  String get restoreBackupTitle =>
      _t('Ripristinare il backup?', 'Restore backup?');
  String restoreBackupMessage(int plans, int workouts) => _t(
    'Il backup contiene $plans schede e $workouts allenamenti. Verranno '
        'aggiunti quelli che mancano: niente di quello che hai già viene cancellato.',
    'The backup contains $plans plans and $workouts workouts. Missing ones '
        "will be added: nothing you already have is deleted.",
  );
  String get restore => _t('Ripristina', 'Restore');
  String newPlansCount(int n) => _t('$n schede nuove', '$n new plans');
  String updatedPlansCount(int n) =>
      _t('$n schede aggiornate', '$n updated plans');
  String workoutsCount(int n) => _t('$n allenamenti', '$n workouts');
  String get backupNothingNew => _t(
    'Avevi già tutto: niente da aggiungere',
    'You already had everything: nothing to add',
  );
  String backupRestored(String parts) =>
      _t('Backup ripristinato: $parts', 'Backup restored: $parts');
  String get planExistsTitle =>
      _t('Scheda già presente', 'Plan already exists');
  String planExistsMessage(String name) => _t(
    'Hai già la scheda "$name". Vuoi sostituirla con quella del file o tenerle entrambe?',
    'You already have the plan "$name". Replace it with the new one or keep both?',
  );
  String get keepBoth => _t('Tienile entrambe', 'Keep both');
  String get replace => _t('Sostituisci', 'Replace');
  String planImported(String name) =>
      _t('Scheda "$name" importata', 'Plan "$name" imported');

  // File, link e codici QR
  String get invalidPlanFile =>
      _t('Il file non è una scheda valida.', 'The file is not a valid plan.');
  String get notAPlanFile => _t(
    'Il file non è una scheda di Scheda Palestra.',
    'The file is not a Scheda Palestra plan.',
  );
  String get planFromNewerApp => _t(
    "Questa scheda è stata creata con una versione più recente dell'app. "
        "Aggiorna l'app e riprova.",
    'This plan was created with a newer version of the app. Update the app '
        'and try again.',
  );
  String get noPlanInFile =>
      _t('Il file non contiene una scheda.', 'The file contains no plan.');
  String invalidPlanReason(String reason) =>
      _t('Scheda non valida: $reason.', 'Invalid plan: $reason.');
  String get exerciseWithoutName =>
      _t('esercizio senza nome', 'exercise without a name');
  String get damagedPlan =>
      _t('Scheda non valida o danneggiata.', 'Invalid or damaged plan.');
  String get notPlanOrBackup => _t(
    'Il file non è una scheda né un backup valido.',
    'The file is neither a valid plan nor a backup.',
  );
  String get backupFromNewerApp => _t(
    "Questo backup è stato creato con una versione più recente dell'app. "
        "Aggiorna l'app e riprova.",
    'This backup was created with a newer version of the app. Update the '
        'app and try again.',
  );
  String invalidBackupReason(String reason) =>
      _t('Backup non valido: $reason.', 'Invalid backup: $reason.');
  String get damagedBackup =>
      _t('Backup non valido o danneggiato.', 'Invalid or damaged backup.');
  String get backupSubject =>
      _t('Backup Scheda Palestra', 'Scheda Palestra backup');
  String get invalidPlanLink => _t(
    'Il codice non contiene una scheda valida.',
    'The code does not contain a valid plan.',
  );
  String importedName(String name) =>
      _t('$name (importata)', '$name (imported)');
  String get qrTitle => _t('Condividi con QR', 'Share with QR code');
  String get qrHowTo => _t(
    "Inquadra il codice con la fotocamera dell'iPhone e tocca il link che "
        'compare: la scheda si apre in Scheda Palestra.',
    'Point the iPhone camera at the code and tap the link that appears: the '
        'plan opens in Scheda Palestra.',
  );
  String get qrNeedsApp => _t(
    "Chi la riceve deve avere l'app installata. Il codice contiene tutta la "
        'scheda: non serve internet.',
    'The person receiving it needs the app installed. The code contains the '
        'whole plan: no internet needed.',
  );
  String get qrTooBig => _t(
    'Questa scheda è troppo lunga per un codice QR: condividila come file.',
    'This plan is too long for a QR code: share it as a file.',
  );
  String get shareAsFile => _t('Condividi come file', 'Share as a file');
  String qrSemantics(String name) =>
      _t('Codice QR della scheda $name', 'QR code of the plan $name');

  // Selettori e timer
  String stepperSemantics(String what, String value, String unit) => _t(
    '$what: $value $unit. Tocca per scrivere il valore',
    '$what: $value $unit. Tap to type the value',
  );
  String get weightWord => _t('peso', 'weight');
  String get repsWord => _t('ripetizioni', 'reps');
  String get weightKgTitle => _t('Peso (kg)', 'Weight (kg)');
  String get weightEmptyHint =>
      _t('Lascia vuoto se non usi pesi', 'Leave empty if you use no weight');
  String restSemantics(int seconds) =>
      _t('Recupero, $seconds secondi rimanenti', 'Rest, $seconds seconds left');
  String thenLabel(String label) => _t('Poi: $label', 'Next: $label');
  String get skip => _t('Salta', 'Skip');
  String get skipRestLabel => _t('Salta il recupero', 'Skip rest');

  // ---------------------------------------------------------------------------
  // Schermata di blocco e notifica di fine recupero

  String get liveDone => _t('Fatta', 'Done');
  String get liveRestOver => _t('Recupero finito, vai!', 'Rest over, go!');
  String get liveFinished => _t('Allenamento completato', 'Workout complete');
  String get liveGreatJob => _t('Ottimo lavoro!', 'Great job!');
  String get restNotificationTitle => _t('Recupero finito 💪', 'Rest over 💪');
  String restNotificationBody(String label) =>
      _t('Ora: $label', 'Next: $label');
  String get restNotificationGeneric =>
      _t('Vai con la prossima serie!', 'Time for your next set!');

  // Apple Watch
  String get watchIdleTitle =>
      _t('Nessun allenamento in corso', 'No workout in progress');
  String get watchIdleHint => _t(
    "Inizia un giorno sull'iPhone e seguilo da qui.",
    'Start a day on your iPhone and follow it here.',
  );
}

/// Tipo di passo per i testi (rispecchia SetKind dei modelli, senza
/// dipendere da essi).
enum StepKindName { work, warmup, drop }
