import 'package:flutter/material.dart';

import '../app_scope.dart';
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
    final state = AppScope.of(context).state;
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final plan = state.planById(planId);
        final day = plan?.dayById(dayId);
        if (plan == null || day == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('Giorno non trovato.')),
          );
        }
        final theme = Theme.of(context);
        return Scaffold(
          appBar: AppBar(
            title: Text(day.name),
            actions: [
              IconButton(
                tooltip: 'Rinomina giorno',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () async {
                  final name = await showTextDialog(
                    context,
                    title: 'Rinomina giorno',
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
            label: const Text('Aggiungi esercizio'),
          ),
          body: ResponsiveBody(
            child: day.exercises.isEmpty
                ? _EmptyDay(onAdd: () => _addExercise(context))
                : ReorderableListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
                    buildDefaultDragHandles: false,
                    header: Padding(
                      padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
                      child: IconText(
                        "Tocca un esercizio per modificarlo. Trascina {drag} "
                        "per cambiare l'ordine.",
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
                      return Padding(
                        key: ValueKey(e.id),
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _ExerciseTile(
                          exercise: e,
                          index: i,
                          onTap: () => _editExercise(context, e),
                          onDuplicate: () => _updateDay(context, (d) {
                            final list = [...d.exercises]
                              ..insert(i + 1, e.copyWith(id: newId()));
                            return d.copyWith(exercises: list);
                          }),
                          onDelete: () => _deleteExercise(context, e, i),
                        ),
                      );
                    },
                  ),
          ),
        );
      },
    );
  }

  void _updateDay(BuildContext context, WorkoutDay Function(WorkoutDay) change) {
    final state = AppScope.of(context).state;
    final plan = state.planById(planId);
    if (plan == null) return;
    state.savePlan(plan.copyWith(days: [
      for (final d in plan.days) d.id == dayId ? change(d) : d,
    ]));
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
      (d) => d.copyWith(exercises: [
        for (final x in d.exercises) x.id == e.id ? result.exercise : x,
      ]),
    );
  }

  void _deleteExercise(BuildContext context, Exercise e, int index) {
    _updateDay(
      context,
      (d) => d.copyWith(exercises: [
        for (final x in d.exercises)
          if (x.id != e.id) x,
      ]),
    );
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('"${e.name}" eliminato'),
          persist: false,
          action: SnackBarAction(
            label: 'Annulla',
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
    required this.onTap,
    required this.onDuplicate,
    required this.onDelete,
  });

  final Exercise exercise;
  final int index;
  final VoidCallback onTap;
  final VoidCallback onDuplicate;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final e = exercise;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(16, 6, 4, 6),
        title: Text(e.name, style: theme.textTheme.titleMedium),
        subtitle: Text(
          [
            formatSetsReps(e.sets, e.reps),
            if (e.weightKg != null) formatWeight(e.weightKg),
            if (e.restSeconds > 0) 'rec. ${formatRest(e.restSeconds)}',
          ].join(' · ') + (e.notes.isEmpty ? '' : '\n${e.notes}'),
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
        onTap: onTap,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            PopupMenuButton<String>(
              tooltip: 'Opzioni esercizio',
              onSelected: (v) => v == 'dup' ? onDuplicate() : onDelete(),
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'dup',
                  child: ListTile(
                    leading: Icon(Icons.copy_outlined),
                    title: Text('Duplica'),
                  ),
                ),
                PopupMenuItem(
                  value: 'del',
                  child: ListTile(
                    leading: Icon(Icons.delete_outline),
                    title: Text('Elimina'),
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
    );
  }
}

class _EmptyDay extends StatelessWidget {
  const _EmptyDay({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.fitness_center, size: 64, color: theme.colorScheme.outline),
            const SizedBox(height: 16),
            Text('Nessun esercizio', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            const Text(
              'Aggiungi gli esercizi di questo giorno nell\'ordine in cui li fai.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              icon: const Icon(Icons.add),
              label: const Text('Aggiungi il primo esercizio'),
              onPressed: onAdd,
            ),
          ],
        ),
      ),
    );
  }
}
