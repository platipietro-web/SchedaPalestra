import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../models/models.dart';
import 'common.dart';
import 'edit_plan_screen.dart';
import 'pro_screen.dart';

/// Elenco delle schede: scegli quella in uso, crea, importa, esporta...
class PlansScreen extends StatelessWidget {
  const PlansScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context).state;
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final plans = state.plans;
        final activeId = state.activePlan?.id;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Le mie schede'),
            actions: [
              IconButton(
                tooltip: 'Importa da file',
                icon: const Icon(Icons.file_open_outlined),
                onPressed: () async {
                  final imported = await importFromFileFlow(context);
                  if (imported && context.mounted) {
                    Navigator.pop(context);
                  }
                },
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            icon: const Icon(Icons.add),
            label: const Text('Nuova scheda'),
            onPressed: () async {
              if (!await canAddPlan(context) || !context.mounted) return;
              final name = await showTextDialog(
                context,
                title: 'Nuova scheda',
                hint: 'es. Scheda autunno',
                confirm: 'Crea',
              );
              if (name == null || !context.mounted) return;
              final plan = state.createPlan(name);
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => EditPlanScreen(planId: plan.id)),
              );
            },
          ),
          body: ResponsiveBody(
            child: plans.isEmpty
                ? const Center(child: Text('Nessuna scheda'))
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
                    children: [
                      for (final p in plans)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _PlanTile(plan: p, active: p.id == activeId),
                        ),
                    ],
                  ),
          ),
        );
      },
    );
  }
}

class _PlanTile extends StatelessWidget {
  const _PlanTile({required this.plan, required this.active});

  final WorkoutPlan plan;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final state = AppScope.of(context).state;
    final d = plan.updatedAt;
    final updated =
        '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
    final days = plan.days.length;

    return Card(
      color: active ? scheme.primaryContainer : null,
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
        leading: Icon(
          active ? Icons.check_circle : Icons.circle_outlined,
          color: active ? scheme.primary : scheme.outline,
        ),
        title: Text(plan.name, style: theme.textTheme.titleMedium),
        subtitle: Text(
          '${days == 1 ? '1 giorno' : '$days giorni'} · modificata il $updated'
          '${active ? '\nIn uso' : ''}',
        ),
        onTap: () {
          state.setActivePlan(plan.id);
          Navigator.pop(context);
        },
        trailing: Builder(
          builder: (menuContext) => PopupMenuButton<String>(
            tooltip: 'Opzioni scheda',
            onSelected: (v) async {
              switch (v) {
                case 'edit':
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => EditPlanScreen(planId: plan.id),
                    ),
                  );
                case 'rename':
                  final name = await showTextDialog(
                    context,
                    title: 'Rinomina scheda',
                    initial: plan.name,
                  );
                  if (name != null) {
                    state.savePlan(state.planById(plan.id)!.copyWith(name: name));
                  }
                case 'duplicate':
                  if (await canAddPlan(context)) state.duplicatePlan(plan.id);
                case 'export':
                  if (menuContext.mounted) exportPlanFlow(menuContext, plan);
                case 'delete':
                  final ok = await showConfirmDialog(
                    context,
                    title: 'Eliminare "${plan.name}"?',
                    message:
                        "La scheda verrà eliminata da questo dispositivo. Se "
                        "vuoi tenerne una copia, esportala prima.",
                  );
                  if (ok) state.deletePlan(plan.id);
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'edit',
                child: ListTile(
                  leading: Icon(Icons.edit_note),
                  title: Text('Modifica'),
                ),
              ),
              PopupMenuItem(
                value: 'rename',
                child: ListTile(
                  leading: Icon(Icons.edit_outlined),
                  title: Text('Rinomina'),
                ),
              ),
              PopupMenuItem(
                value: 'duplicate',
                child: ListTile(
                  leading: Icon(Icons.copy_outlined),
                  title: Text('Duplica'),
                ),
              ),
              PopupMenuItem(
                value: 'export',
                child: ListTile(
                  leading: Icon(Icons.ios_share),
                  title: Text('Esporta (file)'),
                ),
              ),
              PopupMenuItem(
                value: 'delete',
                child: ListTile(
                  leading: Icon(Icons.delete_outline),
                  title: Text('Elimina'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
