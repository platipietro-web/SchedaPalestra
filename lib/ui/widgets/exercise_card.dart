import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../theme.dart';
import 'set_chips.dart';
import 'value_stepper.dart';

/// Card di un esercizio in allenamento.
///
/// Si tocca per aprirla: compaiono peso e ripetizioni della prossima serie,
/// da regolare, e il pulsante "Serie fatta" che la registra e fa partire il
/// recupero. Con ⋮ (o tenendo premuto) si correggono le serie già fatte.
class ExerciseCard extends StatelessWidget {
  const ExerciseCard({
    super.key,
    required this.exercise,
    required this.done,
    required this.suggestion,
    required this.lastTime,
    required this.expanded,
    required this.onTap,
    required this.onDone,
    required this.onMore,
    required this.onChangeNext,
  });

  final Exercise exercise;

  /// Serie già fatte oggi.
  final List<SetLog> done;

  /// Peso e ripetizioni proposti per la prossima serie.
  final SetValues suggestion;

  /// L'ultima volta che è stato fatto questo esercizio (null se mai).
  final ExerciseLog? lastTime;

  /// Card aperta (esercizio su cui si sta lavorando).
  final bool expanded;

  /// Tocco sulla card: la apre.
  final VoidCallback onTap;

  /// "Serie fatta".
  final VoidCallback onDone;

  /// ⋮ o pressione lunga: opzioni e correzioni.
  final VoidCallback onMore;

  final ValueChanged<SetValues> onChangeNext;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final doneColors = DoneColors.fromContext(context);
    final e = exercise;
    final doneCount = done.length.clamp(0, e.sets);
    final remaining = e.sets - doneCount;
    final completed = remaining <= 0;
    final open = expanded && !completed;

    final surfaces = Surfaces.fromContext(context);
    final background = completed ? doneColors.container : surfaces.card;
    final onBackground = completed ? doneColors.onContainer : scheme.onSurface;
    final muted = completed
        ? doneColors.onContainer.withValues(alpha: 0.75)
        : scheme.onSurfaceVariant;

    final details = <(IconData, String)>[
      if (!open && !completed)
        (Icons.fitness_center, formatWeight(suggestion.weightKg)),
      if (e.restSeconds > 0) (Icons.timer_outlined, formatRest(e.restSeconds)),
    ];

    return Semantics(
      container: true,
      label:
          '${e.name}, $doneCount serie su ${e.sets} completate'
          '${completed ? '' : ', prossima ${formatSet(suggestion)}'}',
      hint: completed || open ? null : 'Tocca per aprire',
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
                                  text: 'ADESSO',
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
                                completed
                                    ? 'Completato · ${formatSetsReps(e.sets, e.reps)}'
                                    : doneCount == 0
                                    ? formatSetsReps(e.sets, e.reps)
                                    : '${formatSetsReps(remaining, e.reps)} mancanti',
                                key: ValueKey(remaining),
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
                            if (done.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              SetChips(
                                sets: done,
                                style: completed
                                    ? SetChipsStyle.onDone
                                    : SetChipsStyle.done,
                              ),
                            ],
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Opzioni esercizio',
                        visualDensity: VisualDensity.compact,
                        icon: Icon(Icons.more_vert, color: muted),
                        onPressed: onMore,
                      ),
                    ],
                  ),
                  if (open) ...[
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: _NextSetPanel(
                        exercise: e,
                        setNumber: doneCount + 1,
                        values: suggestion,
                        lastTime: lastTime,
                        onChanged: onChangeNext,
                        onDone: onDone,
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

/// Peso e ripetizioni della prossima serie, modificabili, e "Serie fatta".
class _NextSetPanel extends StatelessWidget {
  const _NextSetPanel({
    required this.exercise,
    required this.setNumber,
    required this.values,
    required this.lastTime,
    required this.onChanged,
    required this.onDone,
  });

  final Exercise exercise;
  final int setNumber;
  final SetValues values;
  final ExerciseLog? lastTime;
  final ValueChanged<SetValues> onChanged;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final doneColors = DoneColors.fromContext(context);
    final showReps = !exercise.isTimed;
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
      decoration: BoxDecoration(
        color: Surfaces.fromContext(context).inset,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Serie $setNumber di ${exercise.sets}',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: WeightStepper(
                  compact: true,
                  kg: values.weightKg,
                  step: exercise.weightStep,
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
                    fallback: exercise.plannedReps,
                    onChanged: (r) => onChanged(values.copyWith(reps: () => r)),
                  ),
                ),
              ],
            ],
          ),
          if (lastTime != null) ...[
            const SizedBox(height: 8),
            Text(
              'Ultima volta (kg×rip.): '
              '${lastTime!.sets.map((s) => shortSet(s.values)).join(' · ')}',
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
            label: const Text('Serie fatta'),
          ),
        ],
      ),
    );
  }
}

/// Anello con le serie fatte; al centro le serie che mancano (o la spunta).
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
            // Serie completate su quelle previste: 0/4 → 4/4.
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
