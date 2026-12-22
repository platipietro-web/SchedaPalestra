import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_scope.dart';
import '../data/planner.dart';
import '../l10n/strings.dart';
import '../models/models.dart';
import 'common.dart';
import 'progress_screens.dart';
import 'share/workout_share.dart';
import 'theme.dart';
import 'widgets/exercise_card.dart';
import 'widgets/rest_timer_bar.dart';
import 'widgets/set_chips.dart';
import 'widgets/value_stepper.dart';

/// Apre l'allenamento di un giorno. Riprende quello in corso se è lo stesso
/// giorno; se è in corso un altro giorno chiede conferma e lo salva nello
/// storico così com'è.
Future<void> openWorkout(
  BuildContext context,
  WorkoutPlan plan,
  WorkoutDay day,
) async {
  final t = S.of(context);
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
        title: t.workoutInProgress,
        message: t.otherWorkoutStarted(
          otherDay.name,
          s.doneInDay(otherDay),
          otherDay.totalSets,
          day.name,
        ),
        confirm: t.startDay(day.name),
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
    final t = S.of(context);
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
            body: Center(child: Text(t.dayGone)),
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
    final t = S.of(context);
    final scope = AppScope.of(context);
    final state = scope.state;
    final theme = Theme.of(context);
    final done = session.doneInDay(day);
    final total = day.totalSets;
    final finished = session.isDayDone(day);
    // Passo da fare adesso: decide quale card è aperta.
    final current = state.plannedSteps(day).firstOrNull;
    final openId = current?.exercise.id;
    if (openId != _lastOpenId) {
      _lastOpenId = openId;
      if (openId != null) {
        // Al frame successivo la card aperta ha già la sua altezza finale.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _reveal(openId);
        });
      }
    }

    Widget card(Exercise e) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ExerciseCard(
        key: _cardKey(e.id),
        exercise: e,
        logs: session.setsFor(e),
        step: current?.exercise.id == e.id ? current : null,
        nextValues: state.suggestionFor(e),
        lastTime: state.lastLogFor(e.name),
        onTap: () => _open(context, e),
        onDone: () => _markStepDone(context, current!),
        onMore: () => _showActions(context, day, e),
        onChangeValues: (v) => state.setStepValues(e, current!.kind, v),
        onSkip: (kind) => state.skipKind(e, kind),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(day.name),
        actions: [
          PopupMenuButton<String>(
            tooltip: t.workoutOptions,
            onSelected: (v) async {
              if (v == 'restart') {
                final ok = await showConfirmDialog(
                  context,
                  title: t.restartTitle,
                  message: t.restartMessage,
                  confirm: t.restart,
                );
                if (ok) {
                  scope.rest.skip();
                  state.restartSession();
                  _celebrated = false;
                }
              } else if (v == 'end' && context.mounted) {
                _end(context);
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'restart',
                child: ListTile(
                  leading: const Icon(Icons.restart_alt),
                  title: Text(t.restartMenu),
                ),
              ),
              PopupMenuItem(
                value: 'end',
                child: ListTile(
                  leading: const Icon(Icons.flag_outlined),
                  title: Text(t.endWorkout),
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
                    t.progress(done, total),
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
          padding: EdgeInsets.fromLTRB(
            16,
            12,
            16,
            24 + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            if (finished)
              _FinishedCard(
                session: session,
                day: day,
                onEnd: () => _end(context),
              )
            else if (session.totalLogged == 0)
              const _Hint(),
            for (final group in exerciseGroups(day))
              if (group.length == 1)
                card(group.single)
              else
                _GroupFrame(
                  circuit: group.length > 2,
                  children: [for (final e in group) card(e)],
                ),
            if (!finished) ...[
              const SizedBox(height: 8),
              Center(
                child: TextButton.icon(
                  icon: const Icon(Icons.flag_outlined),
                  label: Text(t.endWorkout),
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
    final t = S.of(context);
    final session = AppScope.of(context).state.session;
    HapticFeedback.selectionClick();
    if (session != null && session.isExerciseDone(e)) {
      _snack(ScaffoldMessenger.of(context), t.exerciseCompletedUseMenu(e.name));
      return;
    }
    AppScope.of(context).state.setFocus(e);
  }

  /// "Fatto": registra il passo e fa partire il recupero; si apre da solo il
  /// passo successivo (anche di un altro esercizio, nelle superserie).
  void _markStepDone(BuildContext context, PlannedStep step) {
    final t = S.of(context);
    final scope = AppScope.of(context);
    final state = scope.state;
    final messenger = ScaffoldMessenger.of(context);
    final e = step.exercise;
    final values = step.values;

    final result = state.logStep(step, values);
    HapticFeedback.mediumImpact();
    final restStarted = result.rest > 0 && result.next != null;
    if (restStarted) {
      scope.rest.start(result.rest, result.next!.label);
    } else {
      scope.rest.skip();
    }

    final logged = formatSet(values);
    final s = state.session!;
    _snack(
      messenger,
      s.isExerciseDone(e)
          ? t.exerciseCompleted(e.name, logged)
          : '${step.title} · $logged',
      undo: () {
        state.undoSet(e);
        state.setFocus(e);
        if (restStarted) scope.rest.skip();
        _celebrated = false;
      },
    );

    final day = state.sessionDay;
    if (day != null && s.isDayDone(day) && !_celebrated) {
      _celebrated = true;
      HapticFeedback.heavyImpact();
    }
  }

  void _snack(
    ScaffoldMessengerState messenger,
    String text, {
    VoidCallback? undo,
  }) {
    final t = S.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: IconText(text),
          duration: const Duration(seconds: 3),
          persist: false,
          action: undo == null
              ? null
              : SnackBarAction(label: t.undo, onPressed: undo),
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
      useSafeArea: true,
      builder: (sheetContext) => ListenableBuilder(
        listenable: state,
        builder: (sheetContext, _) {
          final t = S.of(sheetContext);
          final theme = Theme.of(sheetContext);
          final session = state.session;
          final sets = session?.setsFor(e) ?? const <SetLog>[];
          final workDone = session?.doneFor(e) ?? 0;
          final warmupsLeft = session?.warmupsLeft(e) ?? 0;
          final dropsLeft = session?.dropsLeft(e) ?? 0;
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
                            formatScheme(e),
                            '${t.rest} ${formatRest(e.restSeconds)}',
                            if (e.tempo.isNotEmpty) t.tempo(e.tempo),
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
                        t.setsDoneToday,
                        style: theme.textTheme.labelLarge,
                      ),
                    ),
                    for (var i = 0; i < sets.length; i++)
                      ListTile(
                        dense: true,
                        leading: CircleAvatar(
                          radius: 14,
                          backgroundColor: DoneColors.fromContext(sheetContext)
                              .container,
                          child: Text(
                            '${i + 1}',
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        title: Text(
                          shortSetLog(sets[i]),
                          style: theme.textTheme.titleMedium,
                        ),
                        trailing: const Icon(Icons.edit_outlined),
                        onTap: () => _editSet(sheetContext, e, i, sets[i]),
                      ),
                  ],
                  const Divider(),
                  if (sets.isNotEmpty)
                    ListTile(
                      leading: const Icon(Icons.undo),
                      title: Text(t.removeLastSet),
                      onTap: () {
                        state.undoSet(e);
                        _celebrated = false;
                        close();
                      },
                    ),
                  if (workDone < e.sets)
                    ListTile(
                      leading: const Icon(Icons.done_all),
                      title: Text(t.markAllDone),
                      subtitle: Text(
                        t.markAllDoneSubtitle(
                          formatSet(state.suggestionFor(e)),
                        ),
                      ),
                      onTap: () {
                        state.completeAll(e);
                        close();
                      },
                    ),
                  if (warmupsLeft > 0)
                    ListTile(
                      leading: const Icon(Icons.local_fire_department_outlined),
                      title: Text(t.skipWarmups),
                      onTap: () {
                        state.skipKind(e, SetKind.warmup);
                        close();
                      },
                    ),
                  if (dropsLeft > 0 && workDone > 0)
                    ListTile(
                      leading: const Icon(Icons.trending_down),
                      title: Text(t.skipDrops),
                      onTap: () {
                        state.skipKind(e, SetKind.drop);
                        close();
                      },
                    ),
                  if (sets.isNotEmpty)
                    ListTile(
                      leading: const Icon(Icons.restart_alt),
                      title: Text(t.resetExercise),
                      onTap: () {
                        state.resetExercise(e);
                        _celebrated = false;
                        close();
                      },
                    ),
                  if (e.restSeconds > 0)
                    ListTile(
                      leading: const Icon(Icons.timer_outlined),
                      title: Text(t.startRestOnly(formatRest(e.restSeconds))),
                      subtitle: Text(t.withoutLogging),
                      onTap: () {
                        final next = state.plannedSteps(day).firstOrNull;
                        scope.rest.start(e.restSeconds, next?.label ?? e.name);
                        close();
                      },
                    ),
                  ListTile(
                    leading: const Icon(Icons.show_chart),
                    title: Text(t.viewProgress),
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
    final t = S.of(context);
    var values = set.values;
    final timed = e.isTimedFor(set.isWork ? index : 0);
    final result = await showDialog<SetValues>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text('${shortSetLog(set)} · ${e.name}'),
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
              if (!timed) ...[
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
              child: Text(t.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, values),
              child: Text(t.save),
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
    final t = S.of(context);
    final scope = AppScope.of(context);
    final s = scope.state.session;
    final day = scope.state.planById(widget.planId)?.dayById(widget.dayId);
    final unfinished =
        s != null && day != null && !s.isDayDone(day) && s.totalLogged > 0;
    if (unfinished) {
      final ok = await showConfirmDialog(
        context,
        title: t.endConfirmTitle,
        message: t.endConfirmMessage(s.doneInDay(day), day.totalSets),
        confirm: t.end,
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
            content: Text(t.savedToHistory),
            persist: false,
            action: SnackBarAction(
              label: t.view,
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

/// Cornice di una superserie o di un circuito: gli esercizi si alternano
/// senza recupero tra uno e l'altro.
class _GroupFrame extends StatelessWidget {
  const _GroupFrame({required this.circuit, required this.children});

  final bool circuit;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final t = S.of(context);
    final theme = Theme.of(context);
    final color = theme.colorScheme.tertiary;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 6),
            child: Row(
              children: [
                Icon(Icons.link, size: 18, color: color),
                const SizedBox(width: 6),
                Text(
                  circuit ? t.circuit : t.superset,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    t.supersetHint,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.only(left: 10),
            decoration: BoxDecoration(
              border: Border(left: BorderSide(color: color, width: 3)),
            ),
            child: Column(children: children),
          ),
        ],
      ),
    );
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
              S.of(context).workoutHint,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: scheme.onSurfaceVariant),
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
    final t = S.of(context);
    final theme = Theme.of(context);
    final done = DoneColors.fromContext(context);
    final minutes = session.updatedAt.difference(session.startedAt).inMinutes;
    final volume = session.sets.values
        .expand((l) => l)
        .where((s) => s.kind != SetKind.warmup)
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
              t.workoutComplete,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall?.copyWith(
                color: done.onAccent,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              t.finishedSummary(
                day.totalSets,
                minutes,
                volume > 0 ? formatThousands(volume) : null,
              ),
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
              child: Text(t.endAndBack),
            ),
            const SizedBox(height: 4),
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: done.onAccent),
              onPressed: () => openWorkoutShare(
                context,
                ShareSummary.fromSession(session, day),
              ),
              icon: const Icon(Icons.ios_share_rounded, size: 20),
              label: Text(t.shareSummary),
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
          label: Text(S.of(context).startWorkout),
          onPressed: () {
            AppScope.of(context).rest.skip();
            AppScope.of(context).state.startSession(plan.id, day.id);
          },
        ),
      ),
    );
  }
}
