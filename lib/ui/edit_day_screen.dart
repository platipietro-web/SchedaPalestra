import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../data/exercise_library.dart';
import '../l10n/strings.dart';
import '../models/models.dart';
import 'common.dart';
import 'exercise_editor.dart';

/// Esercizi di un giorno: aggiungi, modifica, riordina, elimina.
class EditDayScreen extends StatelessWidget {
  const EditDayScreen({super.key, required this.planId, required this.dayId});

  final String planId;
  final String dayId;

  @override
  Widget build(BuildContext context) {
    final t = S.of(context);
    final state = AppScope.of(context).state;
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final plan = state.planById(planId);
        final day = plan?.dayById(dayId);
        if (plan == null || day == null) {
          return Scaffold(
            appBar: AppBar(),
            body: Center(child: Text(t.dayNotFound)),
          );
        }
        final theme = Theme.of(context);
        return Scaffold(
          appBar: AppBar(
            title: Text(day.name),
            actions: [
              IconButton(
                tooltip: t.renameDay,
                icon: const Icon(Icons.edit_outlined),
                onPressed: () async {
                  final name = await showTextDialog(
                    context,
                    title: t.renameDay,
                    initial: day.name,
                  );
                  if (name != null && context.mounted) {
                    _updateDay(context, (d) => d.copyWith(name: name));
                  }
                },
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _addExercise(context),
            icon: const Icon(Icons.add),
            label: Text(t.addExercise),
          ),
          body: ResponsiveBody(
            child: day.exercises.isEmpty
                ? _EmptyDay(onAdd: () => _addExercise(context))
                : ReorderableListView.builder(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      8,
                      16,
                      120 + MediaQuery.paddingOf(context).bottom,
                    ),
                    buildDefaultDragHandles: false,
                    header: Padding(
                      padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
                      child: IconText(
                        t.editDayHint,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    itemCount: day.exercises.length,
                    onReorderItem: (oldIndex, newIndex) {
                      _updateDay(context, (d) {
                        final list = [...d.exercises];
                        list.insert(newIndex, list.removeAt(oldIndex));
                        return d.copyWith(exercises: list);
                      });
                    },
                    itemBuilder: (context, i) {
                      final e = day.exercises[i];
                      final isLast = i == day.exercises.length - 1;
                      final linkedAbove =
                          i > 0 && day.exercises[i - 1].supersetNext;
                      final linkedBelow = e.supersetNext && !isLast;
                      return Column(
                        key: ValueKey(e.id),
                        children: [
                          _ExerciseTile(
                            exercise: e,
                            index: i,
                            linked: linkedAbove || linkedBelow,
                            onTap: () => _editExercise(context, e),
                            onDuplicate: () => _updateDay(context, (d) {
                              final list = [...d.exercises]
                                ..insert(i + 1, e.copyWith(id: newId()));
                              return d.copyWith(exercises: list);
                            }),
                            onDelete: () => _deleteExercise(context, e, i),
                          ),
                          if (!isLast)
                            _LinkButton(
                              linked: linkedBelow,
                              onPressed: () => _updateDay(context, (d) {
                                return d.copyWith(
                                  exercises: [
                                    for (final x in d.exercises)
                                      x.id == e.id
                                          ? x.copyWith(
                                              supersetNext: !x.supersetNext,
                                            )
                                          : x,
                                  ],
                                );
                              }),
                            )
                          else
                            const SizedBox(height: 10),
                        ],
                      );
                    },
                  ),
          ),
        );
      },
    );
  }

  void _updateDay(
    BuildContext context,
    WorkoutDay Function(WorkoutDay) change,
  ) {
    final state = AppScope.of(context).state;
    final plan = state.planById(planId);
    if (plan == null) return;
    state.savePlan(
      plan.copyWith(
        days: [for (final d in plan.days) d.id == dayId ? change(d) : d],
      ),
    );
  }

  Iterable<String> _knownNames(BuildContext context) => [
    for (final p in AppScope.of(context).state.plans)
      for (final d in p.days)
        for (final e in d.exercises) e.name,
  ];

  Future<void> _addExercise(BuildContext context) async {
    var addAnother = true;
    while (addAnother && context.mounted) {
      final result = await showExerciseEditor(
        context,
        knownNames: _knownNames(context),
      );
      if (result == null || !context.mounted) return;
      _updateDay(
        context,
        (d) => d.copyWith(exercises: [...d.exercises, result.exercise]),
      );
      addAnother = result.addAnother;
    }
  }

  Future<void> _editExercise(BuildContext context, Exercise e) async {
    final result = await showExerciseEditor(
      context,
      initial: e,
      knownNames: _knownNames(context),
    );
    if (result == null || !context.mounted) return;
    _updateDay(
      context,
      (d) => d.copyWith(
        exercises: [
          for (final x in d.exercises) x.id == e.id ? result.exercise : x,
        ],
      ),
    );
  }

  void _deleteExercise(BuildContext context, Exercise e, int index) {
    _updateDay(
      context,
      (d) => d.copyWith(
        exercises: [
          for (final x in d.exercises)
            if (x.id != e.id) x,
        ],
      ),
    );
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(S.of(context).exerciseDeleted(e.name)),
          persist: false,
          action: SnackBarAction(
            label: S.of(context).undo,
            onPressed: () => _updateDay(context, (d) {
              final list = [...d.exercises]
                ..insert(index.clamp(0, d.exercises.length), e);
              return d.copyWith(exercises: list);
            }),
          ),
        ),
      );
  }
}

class _ExerciseTile extends StatelessWidget {
  const _ExerciseTile({
    required this.exercise,
    required this.index,
    required this.linked,
    required this.onTap,
    required this.onDuplicate,
    required this.onDelete,
  });

  final Exercise exercise;
  final int index;

  /// Fa parte di una superserie: bordo colorato a sinistra.
  final bool linked;
  final VoidCallback onTap;
  final VoidCallback onDuplicate;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final t = S.of(context);
    final theme = Theme.of(context);
    final e = exercise;
    final muscle = MuscleGroup.fromKey(e.muscle);
    final info = [
      formatScheme(e),
      if (e.weightKg != null) formatWeight(e.weightKg),
      if (e.restSeconds > 0) '${t.restShort} ${formatRest(e.restSeconds)}',
      if (e.warmupSets > 0) t.warmupsBadge(e.warmupSets),
      if (e.dropSets > 0) t.dropsBadge(e.dropSets),
      if (e.tempo.isNotEmpty) t.tempo(e.tempo),
      if (muscle != null) t.muscleName(muscle),
    ].join(' · ');
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: linked
            ? BoxDecoration(
                border: Border(
                  left: BorderSide(color: theme.colorScheme.tertiary, width: 4),
                ),
              )
            : null,
        child: ListTile(
          contentPadding: const EdgeInsets.fromLTRB(16, 6, 4, 6),
          title: Text(e.name, style: theme.textTheme.titleMedium),
          subtitle: Text(
            info + (e.notes.isEmpty ? '' : '\n${e.notes}'),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
          onTap: onTap,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              PopupMenuButton<String>(
                tooltip: t.exerciseOptions,
                onSelected: (v) => v == 'dup' ? onDuplicate() : onDelete(),
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'dup',
                    child: ListTile(
                      leading: const Icon(Icons.copy_outlined),
                      title: Text(t.duplicate),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'del',
                    child: ListTile(
                      leading: const Icon(Icons.delete_outline),
                      title: Text(t.delete),
                    ),
                  ),
                ],
              ),
              ReorderableDragStartListener(
                index: index,
                child: const Padding(
                  padding: EdgeInsets.all(12),
                  child: Icon(Icons.drag_handle),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tra due esercizi: collega o scollega in superserie.
class _LinkButton extends StatelessWidget {
  const _LinkButton({required this.linked, required this.onPressed});

  final bool linked;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final t = S.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Center(
        child: TextButton.icon(
          style: TextButton.styleFrom(
            minimumSize: const Size(0, 36),
            foregroundColor: linked ? scheme.tertiary : scheme.onSurfaceVariant,
            textStyle: Theme.of(context).textTheme.labelMedium?.copyWith(
              fontWeight: linked ? FontWeight.w800 : FontWeight.w500,
            ),
          ),
          onPressed: onPressed,
          icon: Icon(linked ? Icons.link : Icons.add_link, size: 18),
          label: Text(linked ? t.linkedSuperset : t.linkSuperset),
        ),
      ),
    );
  }
}

class _EmptyDay extends StatelessWidget {
  const _EmptyDay({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final t = S.of(context);
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.fitness_center,
              size: 64,
              color: theme.colorScheme.outline,
            ),
            const SizedBox(height: 16),
            Text(t.noExercises, style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(t.noExercisesHint, textAlign: TextAlign.center),
            const SizedBox(height: 24),
            FilledButton.icon(
              icon: const Icon(Icons.add),
              label: Text(t.addFirstExercise),
              onPressed: onAdd,
            ),
          ],
        ),
      ),
    );
  }
}
