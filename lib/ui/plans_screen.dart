import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../l10n/strings.dart';
import '../models/models.dart';
import 'common.dart';
import 'edit_plan_screen.dart';
import 'photo_import_screen.dart';
import 'pro_screen.dart';
import 'qr_screen.dart';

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
            title: Text(S.of(context).myPlans),
            actions: [
              if (photoImportAvailable)
                IconButton(
                  tooltip: S.of(context).importFromPhoto,
                  icon: const Icon(Icons.document_scanner_outlined),
                  onPressed: () => startPhotoImport(context),
                ),
              IconButton(
                tooltip: S.of(context).importFromFile,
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
            label: Text(S.of(context).newPlan),
            onPressed: () async {
              if (!await canAddPlan(context) || !context.mounted) return;
              final name = await showTextDialog(
                context,
                title: S.of(context).newPlan,
                hint: S.of(context).newPlanHint,
                confirm: S.of(context).create,
              );
              if (name == null || !context.mounted) return;
              final plan = state.createPlan(name);
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => EditPlanScreen(planId: plan.id),
                ),
              );
            },
          ),
          body: ResponsiveBody(
            child: plans.isEmpty
                ? Center(child: Text(S.of(context).noPlans))
                : ListView(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      8,
                      16,
                      120 + MediaQuery.paddingOf(context).bottom,
                    ),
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
    final updated = formatDate(d);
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
          '${S.of(context).daysCount(days)} · ${S.of(context).modifiedOn(updated)}'
          '${active ? '\n${S.of(context).inUse}' : ''}',
        ),
        onTap: () {
          state.setActivePlan(plan.id);
          Navigator.pop(context);
        },
        trailing: Builder(
          builder: (menuContext) => PopupMenuButton<String>(
            tooltip: S.of(context).planOptions,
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
                    title: S.of(context).renamePlan,
                    initial: plan.name,
                  );
                  if (name != null) {
                    state.savePlan(
                      state.planById(plan.id)!.copyWith(name: name),
                    );
                  }
                case 'duplicate':
                  if (await canAddPlan(context)) state.duplicatePlan(plan.id);
                case 'export':
                  if (menuContext.mounted) exportPlanFlow(menuContext, plan);
                case 'qr':
                  showPlanQr(context, plan);
                case 'delete':
                  final ok = await showConfirmDialog(
                    context,
                    title: S.of(context).deleteQuestion(plan.name),
                    message: S.of(context).deletePlanMessage,
                  );
                  if (ok) state.deletePlan(plan.id);
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'edit',
                child: ListTile(
                  leading: const Icon(Icons.edit_note),
                  title: Text(S.of(context).edit),
                ),
              ),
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
                value: 'qr',
                child: ListTile(
                  leading: const Icon(Icons.qr_code_2),
                  title: Text(S.of(context).showQr),
                ),
              ),
              PopupMenuItem(
                value: 'export',
                child: ListTile(
                  leading: const Icon(Icons.ios_share),
                  title: Text(S.of(context).exportFile),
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
        ),
      ),
    );
  }
}
