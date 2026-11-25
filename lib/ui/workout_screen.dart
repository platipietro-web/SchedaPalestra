import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_scope.dart';
import '../models/models.dart';
import 'common.dart';
import 'progress_screens.dart';
import 'theme.dart';
import 'widgets/exercise_card.dart';
import 'widgets/rest_timer_bar.dart';
import 'widgets/value_stepper.dart';

/// Apre l'allenamento di un giorno. Riprende quello in corso se è lo stesso
/// giorno; se è in corso un altro giorno chiede conferma e lo salva nello
/// storico così com'è.
Future<void> openWorkout(
  BuildContext context,
  WorkoutPlan plan,
  WorkoutDay day,
) async {
  final scope = AppScope.of(context);
  final state = scope.state;
  if (!state.isSessionFor(plan.id, day.id)) {
    final s = state.session;
    final otherDay = state.planById(s?.planId)?.dayById(s?.dayId ?? '');
    if (s != null &&
        otherDay != null &&
        s.doneInDay(otherDay) > 0 &&
        !s.isDayDone(otherDay)) {
      final ok = await showConfirmDialog(
        context,
        title: 'Allenamento in corso',
        message:
            'Hai già iniziato "${otherDay.name}" '
            '(${s.doneInDay(otherDay)} di ${otherDay.totalSets} serie). '
            'Se inizi "${day.name}", "${otherDay.name}" viene chiuso e salvato '
            "nello storico così com'è.",
        confirm: 'Inizia ${day.name}',
        destructive: false,
      );
      if (!ok) return;
    }
    scope.rest.skip();
    state.startSession(plan.id, day.id);
  }
  if (!context.mounted) return;
  await Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => WorkoutScreen(planId: plan.id, dayId: day.id),
    ),
  );
}

class WorkoutScreen extends StatefulWidget {
  const WorkoutScreen({super.key, required this.planId, required this.dayId});

  final String planId;
  final String dayId;

  @override
  State<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends State<WorkoutScreen> {
  bool _celebrated = false;

  /// Ultima card aperta: quando cambia, la si porta tutta in vista.
  String? _lastOpenId;

  final Map<String, GlobalKey> _cardKeys = {};

  GlobalKey _cardKey(String exerciseId) =>
      _cardKeys.putIfAbsent(exerciseId, GlobalKey.new);

  void _reveal(String exerciseId) {
    final ctx = _cardKey(exerciseId).currentContext;
    if (ctx == null || !ctx.mounted) return;
    Scrollable.ensureVisible(
      ctx,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
      alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Il permesso per le notifiche serve per sentire la fine del recupero a
    // schermo bloccato. iOS lo chiede una sola volta.
    AppScope.of(context).notifications?.requestPermission();
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final state = scope.state;
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final plan = state.planById(widget.planId);
        final day = plan?.dayById(widget.dayId);
        final session = state.isSessionFor(widget.planId, widget.dayId)
            ? state.session
            : null;
        if (plan == null || day == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('Questo giorno non esiste più.')),
          );
        }
        if (session == null) return _NotStarted(plan: plan, day: day);
        return _buildWorkout(context, plan, day, session);
      },
    );
  }

  Widget _buildWorkout(
    BuildContext context,
    WorkoutPlan plan,
    WorkoutDay day,
    WorkoutSession session,
  ) {
    final scope = AppScope.of(context);
    final theme = Theme.of(context);
    final done = session.doneInDay(day);
    final total = day.totalSets;
    final finished = session.isDayDone(day);
    // Esercizio aperto: quello scelto dall'utente se non è finito,
    // altrimenti quello da fare adesso.
    final openId = scope.state.nextExercise(day)?.id;
    if (openId != _lastOpenId) {
      _lastOpenId = openId;
      if (openId != null) {
        // Al frame successivo la card aperta ha già la sua altezza finale.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _reveal(openId);
        });
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(day.name),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Opzioni allenamento',
            onSelected: (v) async {
              if (v == 'restart') {
                final ok = await showConfirmDialog(
                  context,
                  title: 'Ricominciare da capo?',
                  message:
                      'Le serie segnate oggi vengono cancellate e non '
                      'finiscono nello storico.',
                  confirm: 'Ricomincia',
                );
                if (ok) {
                  scope.rest.skip();
                  scope.state.restartSession();
                  _celebrated = false;
                }
              } else if (v == 'end' && context.mounted) {
                _end(context);
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'restart',
                child: ListTile(
                  leading: Icon(Icons.restart_alt),
                  title: Text('Ricomincia da capo'),
                ),
              ),
              PopupMenuItem(
                value: 'end',
                child: ListTile(
                  leading: Icon(Icons.flag_outlined),
                  title: Text('Termina allenamento'),
                ),
              ),
            ],
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(34),
          child: ResponsiveBody(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Row(
                children: [
                  Expanded(
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(end: total == 0 ? 0 : done / total),
                      duration: const Duration(milliseconds: 400),
                      curve: Curves.easeOutCubic,
                      builder: (context, v, _) => LinearProgressIndicator(
                        value: v,
                        minHeight: 10,
                        borderRadius: BorderRadius.circular(5),
                        color: finished
                            ? DoneColors.fromContext(context).accent
                            : null,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '$done/$total serie',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: RestTimerBar(rest: scope.rest),
      body: ResponsiveBody(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            if (finished)
              _FinishedCard(session: session, day: day, onEnd: () => _end(context))
            else if (done == 0)
              const _Hint(),
            for (final e in day.exercises)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: ExerciseCard(
                  key: _cardKey(e.id),
                  exercise: e,
                  done: session.setsFor(e),
                  suggestion: scope.state.suggestionFor(e),
                  lastTime: scope.state.lastLogFor(e.name),
                  expanded: openId == e.id,
                  onTap: () => _open(context, e),
                  onDone: () => _markSetDone(context, day, e),
                  onMore: () => _showActions(context, day, e),
                  onChangeNext: (v) => scope.state.setNextValues(e, v),
                ),
              ),
            if (!finished) ...[
              const SizedBox(height: 8),
              Center(
                child: TextButton.icon(
                  icon: const Icon(Icons.flag_outlined),
                  label: const Text('Termina allenamento'),
                  onPressed: () => _end(context),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Tocco su una card: la apre (se l'esercizio non è già finito).
  void _open(BuildContext context, Exercise e) {
    final session = AppScope.of(context).state.session;
    if (session != null && session.isExerciseDone(e)) {
      HapticFeedback.selectionClick();
      _snack(
        ScaffoldMessenger.of(context),
        '${e.name} è completato. Usa {menu} per correggere le serie.',
      );
      return;
    }
    HapticFeedback.selectionClick();
    AppScope.of(context).state.setFocus(e);
  }

  /// "Serie fatta": registra la serie e fa partire il recupero.
  void _markSetDone(BuildContext context, WorkoutDay day, Exercise e) {
    final scope = AppScope.of(context);
    final state = scope.state;
    final messenger = ScaffoldMessenger.of(context);

    if (!state.completeSet(e)) return;
    HapticFeedback.mediumImpact();

    final s = state.session!;
    // Esercizio finito: si apre da solo il prossimo (vedi nextExercise).
    final dayDone = s.isDayDone(day);
    final restStarted = !dayDone && e.restSeconds > 0;
    if (restStarted) {
      scope.rest.start(e.restSeconds, state.afterRestLabel(day, e));
    } else {
      scope.rest.skip();
    }

    final doneNow = s.doneFor(e);
    final logged = formatSet(s.setsFor(e).last.values);
    _snack(
      messenger,
      doneNow >= e.sets
          ? '${e.name} completato · $logged'
          : 'Serie $doneNow di ${e.sets} · $logged',
      undo: () {
        state.undoSet(e);
        if (restStarted) scope.rest.skip();
        _celebrated = false;
      },
    );

    if (dayDone && !_celebrated) {
      _celebrated = true;
      HapticFeedback.heavyImpact();
    }
  }

  void _snack(
    ScaffoldMessengerState messenger,
    String text, {
    VoidCallback? undo,
  }) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: IconText(text),
          duration: const Duration(seconds: 3),
          persist: false,
          action: undo == null
              ? null
              : SnackBarAction(label: 'Annulla', onPressed: undo),
        ),
      );
  }

  Future<void> _showActions(
    BuildContext context,
    WorkoutDay day,
    Exercise e,
  ) async {
    HapticFeedback.selectionClick();
    final scope = AppScope.of(context);
    final state = scope.state;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => ListenableBuilder(
        listenable: state,
        builder: (sheetContext, _) {
          final theme = Theme.of(sheetContext);
          final sets = state.session?.setsFor(e) ?? const <SetLog>[];
          final done = sets.length;
          void close() => Navigator.pop(sheetContext);
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(e.name, style: theme.textTheme.titleLarge),
                        const SizedBox(height: 4),
                        Text(
                          [
                            formatSetsReps(e.sets, e.reps),
                            'recupero ${formatRest(e.restSeconds)}',
                          ].join(' · '),
                          style: theme.textTheme.bodyMedium,
                        ),
                        if (e.notes.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(e.notes, style: theme.textTheme.bodyMedium),
                        ],
                      ],
                    ),
                  ),
                  if (sets.isNotEmpty) ...[
                    const Divider(),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                      child: Text(
                        'Serie fatte oggi · tocca per correggere',
                        style: theme.textTheme.labelLarge,
                      ),
                    ),
                    for (var i = 0; i < sets.length; i++)
                      ListTile(
                        dense: true,
                        leading: CircleAvatar(
                          radius: 14,
                          backgroundColor: DoneColors.fromContext(sheetContext).container,
                          child: Text(
                            '${i + 1}',
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        title: Text(
                          formatSet(sets[i].values),
                          style: theme.textTheme.titleMedium,
                        ),
                        trailing: const Icon(Icons.edit_outlined),
                        onTap: () => _editSet(sheetContext, e, i, sets[i]),
                      ),
                  ],
                  const Divider(),
                  if (done > 0)
                    ListTile(
                      leading: const Icon(Icons.undo),
                      title: const Text("Togli l'ultima serie"),
                      onTap: () {
                        state.undoSet(e);
                        _celebrated = false;
                        close();
                      },
                    ),
                  if (done < e.sets)
                    ListTile(
                      leading: const Icon(Icons.done_all),
                      title: const Text('Segna tutto come fatto'),
                      subtitle: Text(
                        'Con ${formatSet(state.suggestionFor(e))} per ogni serie',
                      ),
                      onTap: () {
                        state.completeAll(e);
                        close();
                      },
                    ),
                  if (done > 0)
                    ListTile(
                      leading: const Icon(Icons.restart_alt),
                      title: const Text('Azzera questo esercizio'),
                      onTap: () {
                        state.resetExercise(e);
                        _celebrated = false;
                        close();
                      },
                    ),
                  if (e.restSeconds > 0)
                    ListTile(
                      leading: const Icon(Icons.timer_outlined),
                      title: Text(
                        'Avvia recupero (${formatRest(e.restSeconds)})',
                      ),
                      subtitle: const Text('Senza segnare una serie'),
                      onTap: () {
                        final s = state.session;
                        scope.rest.start(
                          e.restSeconds,
                          s == null ? e.name : state.afterRestLabel(day, e),
                        );
                        close();
                      },
                    ),
                  ListTile(
                    leading: const Icon(Icons.show_chart),
                    title: const Text('Vedi progressi'),
                    onTap: () {
                      close();
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ExerciseProgressScreen(
                            exerciseKey: exerciseKey(e.name),
                            name: e.name,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _editSet(
    BuildContext context,
    Exercise e,
    int index,
    SetLog set,
  ) async {
    var values = set.values;
    final result = await showDialog<SetValues>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text('Serie ${index + 1} · ${e.name}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              WeightStepper(
                kg: values.weightKg,
                step: e.weightStep,
                onChanged: (kg) => setDialogState(
                  () => values = values.copyWith(weightKg: () => kg),
                ),
              ),
              if (!e.isTimed) ...[
                const SizedBox(height: 16),
                RepsStepper(
                  reps: values.reps,
                  fallback: e.plannedReps,
                  onChanged: (r) => setDialogState(
                    () => values = values.copyWith(reps: () => r),
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Annulla'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, values),
              child: const Text('Salva'),
            ),
          ],
        ),
      ),
    );
    if (result != null && context.mounted) {
      AppScope.of(context).state.editSet(e, index, result);
    }
  }

  Future<void> _end(BuildContext context) async {
    final scope = AppScope.of(context);
    final s = scope.state.session;
    final day = scope.state.planById(widget.planId)?.dayById(widget.dayId);
    final unfinished =
        s != null && day != null && !s.isDayDone(day) && s.doneInDay(day) > 0;
    if (unfinished) {
      final ok = await showConfirmDialog(
        context,
        title: 'Terminare l\'allenamento?',
        message:
            'Hai fatto ${s.doneInDay(day)} serie su ${day.totalSets}. '
            'Quelle fatte vengono salvate nello storico.',
        confirm: 'Termina',
        destructive: false,
      );
      if (!ok) return;
    }
    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    scope.rest.skip();
    final log = scope.state.endSession();
    navigator.pop();
    if (log != null) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: const Text('Allenamento salvato nello storico'),
            persist: false,
            action: SnackBarAction(
              label: 'Vedi',
              onPressed: () => navigator.push(
                MaterialPageRoute(
                  builder: (_) => WorkoutDetailScreen(logId: log.id),
                ),
              ),
            ),
          ),
        );
    }
  }
}

class _Hint extends StatelessWidget {
  const _Hint();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          Icon(Icons.touch_app_outlined, color: scheme.primary),
          const SizedBox(width: 10),
          Expanded(
            child: IconText(
              'Apri un esercizio, regola peso e ripetizioni e premi '
              '"Serie fatta": il recupero parte da solo. Con {menu} correggi le '
              'serie già fatte.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FinishedCard extends StatelessWidget {
  const _FinishedCard({
    required this.session,
    required this.day,
    required this.onEnd,
  });

  final WorkoutSession session;
  final WorkoutDay day;
  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final done = DoneColors.fromContext(context);
    final minutes = session.updatedAt.difference(session.startedAt).inMinutes;
    final volume = session.sets.values
        .expand((l) => l)
        .fold<double>(0, (sum, s) => sum + (s.weightKg ?? 0) * (s.reps ?? 0));
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.85, end: 1),
      duration: const Duration(milliseconds: 450),
      curve: Curves.elasticOut,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: done.accent,
          borderRadius: BorderRadius.circular(kRadius),
        ),
        child: Column(
          children: [
            Icon(Icons.emoji_events_rounded, size: 48, color: done.onAccent),
            const SizedBox(height: 8),
            Text(
              'Allenamento completato!',
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall?.copyWith(
                color: done.onAccent,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${day.totalSets} serie'
              '${minutes > 0 ? ' in $minutes minuti' : ''}'
              '${volume > 0 ? ' · ${formatThousands(volume)} kg sollevati' : ''}'
              '. Ottimo lavoro!',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(color: done.onAccent),
            ),
            const SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: done.onAccent,
                foregroundColor: done.accent,
              ),
              onPressed: onEnd,
              child: const Text('Termina e torna alla scheda'),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotStarted extends StatelessWidget {
  const _NotStarted({required this.plan, required this.day});

  final WorkoutPlan plan;
  final WorkoutDay day;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(day.name)),
      body: Center(
        child: FilledButton.icon(
          icon: const Icon(Icons.play_arrow),
          label: const Text('Inizia allenamento'),
          onPressed: () {
            AppScope.of(context).rest.skip();
            AppScope.of(context).state.startSession(plan.id, day.id);
          },
        ),
      ),
    );
  }
}
