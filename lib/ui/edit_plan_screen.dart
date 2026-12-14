import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../l10n/strings.dart';
import '../models/models.dart';
import 'common.dart';
import 'edit_day_screen.dart';

/// Modifica di una scheda: nome e giorni (aggiungi, riordina, rinomina...).
class EditPlanScreen extends StatelessWidget {
  const EditPlanScreen({super.key, required this.planId});

  final String planId;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context).state;
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final plan = state.planById(planId);
        if (plan == null) {
          return Scaffold(
            appBar: AppBar(),
            body: Center(child: Text(S.of(context).planNotFound)),
          );
        }
        return Scaffold(
          appBar: AppBar(title: Text(S.of(context).editPlan)),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _addDay(context, plan),
            icon: const Icon(Icons.add),
            label: Text(S.of(context).addDay),
          ),
          body: ResponsiveBody(
            child: ReorderableListView.builder(
              padding: EdgeInsets.fromLTRB(
                16,
                8,
                16,
                120 + MediaQuery.paddingOf(context).bottom,
              ),
              buildDefaultDragHandles: false,
              header: _PlanHeader(plan: plan),
              itemCount: plan.days.length,
              onReorderItem: (oldIndex, newIndex) {
                final days = [...plan.days];
                days.insert(newIndex, days.removeAt(oldIndex));
                state.savePlan(plan.copyWith(days: days));
              },
              itemBuilder: (context, i) {
                final day = plan.days[i];
                return Padding(
                  key: ValueKey(day.id),
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _DayTile(plan: plan, day: day, index: i),
                );
              },
            ),
          ),
        );
      },
    );
  }

  Future<void> _addDay(BuildContext context, WorkoutPlan plan) async {
    final state = AppScope.of(context).state;
    final name = await showTextDialog(
      context,
      title: S.of(context).newDay,
      initial: S.of(context).dayDefaultName(nextDayLetter(plan)),
      hint: S.of(context).newDayHint,
      confirm: S.of(context).add,
    );
    if (name == null || !context.mounted) return;
    final current = state.planById(plan.id)!;
    final day = WorkoutDay(id: newId(), name: name);
    state.savePlan(current.copyWith(days: [...current.days, day]));
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EditDayScreen(planId: plan.id, dayId: day.id),
      ),
    );
  }
}

class _PlanHeader extends StatelessWidget {
  const _PlanHeader({required this.plan});

  final WorkoutPlan plan;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = AppScope.of(context).state;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.fromLTRB(20, 8, 8, 8),
              title: Text(
                S.of(context).planName,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              subtitle: Text(plan.name, style: theme.textTheme.titleLarge),
              trailing: const Icon(Icons.edit_outlined),
              onTap: () async {
                final name = await showTextDialog(
                  context,
                  title: S.of(context).renamePlan,
                  initial: plan.name,
                );
                if (name != null) {
                  state.savePlan(state.planById(plan.id)!.copyWith(name: name));
                }
              },
            ),
          ),
          const SizedBox(height: 20),
          Text(S.of(context).days, style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          IconText(
            plan.days.isEmpty
                ? S.of(context).addDaysHint
                : S.of(context).daysHint,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _DayTile extends StatelessWidget {
  const _DayTile({required this.plan, required this.day, required this.index});

  final WorkoutPlan plan;
  final WorkoutDay day;
  final int index;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final state = AppScope.of(context).state;
    final n = day.exercises.length;
    final initial = day.name.trim().isEmpty
        ? '?'
        : day.name.trim().characters.first.toUpperCase();

    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
        leading: CircleAvatar(
          backgroundColor: scheme.primaryContainer,
          foregroundColor: scheme.onPrimaryContainer,
          child: Text(
            initial,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
        title: Text(day.name, style: theme.textTheme.titleMedium),
        subtitle: Text(
          n == 0
              ? S.of(context).noExercises
              : '${S.of(context).exercisesCount(n)} · ${S.of(context).sets(day.totalSets)}',
        ),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => EditDayScreen(planId: plan.id, dayId: day.id),
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            PopupMenuButton<String>(
              tooltip: S.of(context).dayOptions,
              onSelected: (v) async {
                final current = state.planById(plan.id)!;
                switch (v) {
                  case 'rename':
                    final name = await showTextDialog(
                      context,
                      title: S.of(context).renameDay,
                      initial: day.name,
                    );
                    if (name == null) return;
                    state.savePlan(
                      current.copyWith(
                        days: [
                          for (final d in state.planById(plan.id)!.days)
                            d.id == day.id ? d.copyWith(name: name) : d,
                        ],
                      ),
                    );
                  case 'duplicate':
                    final copy = day.copyWith(
                      id: newId(),
                      name: S.of(context).copyName(day.name),
                      exercises: [
                        for (final e in day.exercises) e.copyWith(id: newId()),
                      ],
                    );
                    final days = [...current.days]
                      ..insert(
                        current.days.indexWhere((d) => d.id == day.id) + 1,
                        copy,
                      );
                    state.savePlan(current.copyWith(days: days));
                  case 'delete':
                    final ok = await showConfirmDialog(
                      context,
                      title: S.of(context).deleteQuestion(day.name),
                      message: n == 0
                          ? S.of(context).deleteDayMessage
                          : S.of(context).deleteDayWithExercises(n),
                    );
                    if (!ok) return;
                    state.savePlan(
                      state
                          .planById(plan.id)!
                          .copyWith(
                            days: [
                              for (final d in state.planById(plan.id)!.days)
                                if (d.id != day.id) d,
                            ],
                          ),
                    );
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'rename',
                  child: ListTile(
                    leading: const Icon(Icons.edit_outlined),
                    title: Text(S.of(context).rename),
                  ),
                ),
                PopupMenuItem(
                  value: 'duplicate',
                  child: ListTile(
                    leading: const Icon(Icons.copy_outlined),
                    title: Text(S.of(context).duplicate),
                  ),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: ListTile(
                    leading: const Icon(Icons.delete_outline),
                    title: Text(S.of(context).delete),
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
