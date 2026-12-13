import 'package:flutter/material.dart';

import '../../data/planner.dart';
import '../../l10n/strings.dart';
import '../../models/models.dart';
import '../theme.dart';
import 'set_chips.dart';
import 'value_stepper.dart';

/// Card di un esercizio in allenamento.
///
/// Si tocca per aprirla: compare il prossimo passo (riscaldamento, serie o
/// drop) con peso e ripetizioni da regolare e il pulsante per segnarlo, che
/// fa partire il recupero. Con ⋮ (o tenendo premuto) si correggono le serie
/// già fatte.
class ExerciseCard extends StatelessWidget {
  const ExerciseCard({
    super.key,
    required this.exercise,
    required this.logs,
    required this.step,
    required this.nextValues,
    required this.lastTime,
    required this.onTap,
    required this.onDone,
    required this.onMore,
    required this.onChangeValues,
    required this.onSkip,
  });

  final Exercise exercise;

  /// Tutte le serie fatte oggi (lavoro, riscaldamento, drop).
  final List<SetLog> logs;

  /// Passo da fare se la card è aperta (null = chiusa o esercizio finito).
  final PlannedStep? step;

  /// Valori proposti per la prossima serie (mostrati a card chiusa).
  final SetValues nextValues;

  /// L'ultima volta che è stato fatto questo esercizio (null se mai).
  final ExerciseLog? lastTime;

  final VoidCallback onTap;
  final VoidCallback onDone;
  final VoidCallback onMore;
  final ValueChanged<SetValues> onChangeValues;

  /// Salta i riscaldamenti o i drop rimasti.
  final ValueChanged<SetKind> onSkip;

  @override
  Widget build(BuildContext context) {
    final t = S.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final doneColors = DoneColors.fromContext(context);
    final surfaces = Surfaces.fromContext(context);
    final e = exercise;
    final doneCount = logs.where((s) => s.isWork).length.clamp(0, e.sets);
    final remaining = e.sets - doneCount;
    final open = step != null;
    final completed = remaining <= 0 && !open;

    final background = completed ? doneColors.container : surfaces.card;
    final onBackground = completed ? doneColors.onContainer : scheme.onSurface;
    final muted = completed
        ? doneColors.onContainer.withValues(alpha: 0.75)
        : scheme.onSurfaceVariant;

    final remainingReps = [
      for (var i = doneCount; i < e.sets; i++) e.repsFor(i),
    ];
    final status = completed
        ? t.completedScheme(formatScheme(e))
        : doneCount == 0
        ? formatScheme(e)
        : t.remainingScheme(
            remaining,
            e.isPyramid ? remainingReps.join('/') : e.reps,
          );

    final details = <(IconData, String)>[
      if (!open && !completed)
        (Icons.fitness_center, formatWeight(nextValues.weightKg)),
      if (e.restSeconds > 0) (Icons.timer_outlined, formatRest(e.restSeconds)),
      if (e.tempo.isNotEmpty) (Icons.speed, t.tempo(e.tempo)),
      if (e.warmupSets > 0)
        (Icons.local_fire_department_outlined, t.warmupsBadge(e.warmupSets)),
      if (e.dropSets > 0) (Icons.trending_down, t.dropsBadge(e.dropSets)),
    ];

    return Semantics(
      container: true,
      label:
          t.cardSemantics(e.name, doneCount, e.sets) +
          (completed ? '' : t.cardSemanticsNext(formatSet(nextValues))),
      hint: completed || open ? null : t.tapToOpen,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(kRadius),
          border: Border.all(
            color: open
                ? scheme.primary
                : completed
                ? Colors.transparent
                : surfaces.border,
            width: open ? 2 : 1,
          ),
          // L'esercizio aperto "si stacca" appena dallo sfondo (in chiaro).
          boxShadow: open && theme.brightness == Brightness.light
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.07),
                    blurRadius: 20,
                    offset: const Offset(0, 6),
                  ),
                ]
              : const [],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(kRadius),
            onTap: open ? null : onTap,
            onLongPress: onMore,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 4, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _SetsRing(
                        done: doneCount,
                        total: e.sets,
                        completed: completed,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (open)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: _Badge(
                                  text: t.now,
                                  color: scheme.primary,
                                  onColor: scheme.onPrimary,
                                ),
                              ),
                            Text(
                              e.name,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: onBackground,
                                fontSize: 18,
                              ),
                            ),
                            const SizedBox(height: 4),
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 250),
                              transitionBuilder: (child, a) => FadeTransition(
                                opacity: a,
                                child: SizeTransition(
                                  sizeFactor: a,
                                  child: child,
                                ),
                              ),
                              child: Text(
                                status,
                                key: ValueKey(status),
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: completed
                                      ? doneColors.accent
                                      : scheme.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (details.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 14,
                                runSpacing: 4,
                                children: [
                                  for (final (icon, text) in details)
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(icon, size: 16, color: muted),
                                        const SizedBox(width: 4),
                                        Text(
                                          text,
                                          style: theme.textTheme.bodyMedium
                                              ?.copyWith(color: muted),
                                        ),
                                      ],
                                    ),
                                ],
                              ),
                            ],
                            if (logs.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              SetChips(
                                sets: logs,
                                style: completed
                                    ? SetChipsStyle.onDone
                                    : SetChipsStyle.done,
                              ),
                            ],
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: t.exerciseOptions,
                        visualDensity: VisualDensity.compact,
                        icon: Icon(Icons.more_vert, color: muted),
                        onPressed: onMore,
                      ),
                    ],
                  ),
                  if (step != null) ...[
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: _StepPanel(
                        step: step!,
                        lastTime: lastTime,
                        onChanged: onChangeValues,
                        onDone: onDone,
                        onSkip: onSkip,
                      ),
                    ),
                  ],
                  if (e.notes.isNotEmpty && !completed) ...[
                    const SizedBox(height: 8),
                    Padding(
                      padding: EdgeInsets.only(left: open ? 0 : 74, right: 10),
                      child: Text(
                        e.notes,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: muted,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Il passo da fare: peso e ripetizioni modificabili e il pulsante per
/// segnarlo.
class _StepPanel extends StatelessWidget {
  const _StepPanel({
    required this.step,
    required this.lastTime,
    required this.onChanged,
    required this.onDone,
    required this.onSkip,
  });

  final PlannedStep step;
  final ExerciseLog? lastTime;
  final ValueChanged<SetValues> onChanged;
  final VoidCallback onDone;
  final ValueChanged<SetKind> onSkip;

  @override
  Widget build(BuildContext context) {
    final t = S.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final doneColors = DoneColors.fromContext(context);
    final e = step.exercise;
    final values = step.values;
    final setIndex = step.kind == SetKind.work ? step.index : 0;
    final showReps = !e.isTimedFor(setIndex);
    final extra = step.kind != SetKind.work;
    final lastWork = lastTime?.workSets ?? const <SetLog>[];
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
      decoration: BoxDecoration(
        color: Surfaces.fromContext(context).inset,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (extra) ...[
                Icon(
                  step.kind == SetKind.warmup
                      ? Icons.local_fire_department_outlined
                      : Icons.trending_down,
                  size: 18,
                  color: scheme.tertiary,
                ),
                const SizedBox(width: 6),
              ],
              Text(
                step.title,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: extra ? scheme.tertiary : null,
                ),
              ),
            ],
          ),
          if (!showReps && e.repsFor(setIndex).isNotEmpty)
            Text(
              e.repsFor(setIndex),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: WeightStepper(
                  compact: true,
                  kg: values.weightKg,
                  step: e.weightStep,
                  onChanged: (kg) =>
                      onChanged(values.copyWith(weightKg: () => kg)),
                ),
              ),
              if (showReps) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: RepsStepper(
                    compact: true,
                    reps: values.reps,
                    fallback: e.plannedRepsFor(setIndex),
                    onChanged: (r) => onChanged(values.copyWith(reps: () => r)),
                  ),
                ),
              ],
            ],
          ),
          if (step.kind == SetKind.work && lastWork.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              t.lastTime(lastWork.map((s) => shortSet(s.values)).join(' · ')),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: 10),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: doneColors.accent,
              foregroundColor: doneColors.onAccent,
              minimumSize: const Size.fromHeight(56),
            ),
            onPressed: onDone,
            icon: const Icon(Icons.check_rounded, size: 26),
            label: Text(switch (step.kind) {
              SetKind.work => t.setDone,
              SetKind.warmup => t.warmupDone,
              SetKind.drop => t.dropDone,
            }),
          ),
          if (extra)
            TextButton(
              onPressed: () => onSkip(step.kind),
              child: Text(
                step.kind == SetKind.warmup ? t.skipWarmups : t.skipDrops,
              ),
            ),
        ],
      ),
    );
  }
}

/// Anello con le serie di lavoro fatte su quelle previste (0/4 → 4/4).
class _SetsRing extends StatelessWidget {
  const _SetsRing({
    required this.done,
    required this.total,
    required this.completed,
  });

  final int done;
  final int total;
  final bool completed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final doneColors = DoneColors.fromContext(context);
    final color = completed ? doneColors.accent : scheme.primary;
    const size = 60.0;

    return SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(end: total == 0 ? 0 : done / total),
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => SizedBox.square(
              dimension: size,
              child: CircularProgressIndicator(
                value: value,
                strokeWidth: 6,
                strokeCap: StrokeCap.round,
                color: color,
                backgroundColor: color.withValues(alpha: 0.18),
              ),
            ),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            transitionBuilder: (child, a) =>
                ScaleTransition(scale: a, child: child),
            child: FittedBox(
              key: ValueKey(done),
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '$done',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: completed ? color : scheme.onSurface,
                        ),
                      ),
                      TextSpan(
                        text: '/$total',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: completed ? color : scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.text,
    required this.color,
    required this.onColor,
  });

  final String text;
  final Color color;
  final Color onColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: onColor,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}
