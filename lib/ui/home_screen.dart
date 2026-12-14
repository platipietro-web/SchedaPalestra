import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../l10n/strings.dart';
import '../models/models.dart';
import 'common.dart';
import 'edit_day_screen.dart';
import 'edit_plan_screen.dart';
import 'photo_import_screen.dart';
import 'plans_screen.dart';
import 'pro_screen.dart';
import 'progress_screens.dart';
import 'qr_screen.dart';
import 'settings_screen.dart';
import 'widgets/app_logo.dart';
import 'widgets/top_edge_bar.dart';
import 'workout_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context).state;
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final plan = state.activePlan;
        if (plan == null) return const _WelcomeScreen();
        return _PlanHome(plan: plan);
      },
    );
  }
}

class _PlanHome extends StatelessWidget {
  const _PlanHome({required this.plan});

  final WorkoutPlan plan;

  @override
  Widget build(BuildContext context) {
    final t = S.of(context);
    final state = AppScope.of(context).state;
    final session = state.session;
    final sessionPlan = state.planById(session?.planId);
    final sessionDay = sessionPlan?.dayById(session!.dayId);

    return Scaffold(
      appBar: AppBar(
        title: _PlanSwitcher(plan: plan),
        actions: [
          IconButton(
            tooltip: t.progressTitle,
            icon: const Icon(Icons.insights),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ProgressScreen()),
            ),
          ),
          IconButton(
            tooltip: t.editPlan,
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => EditPlanScreen(planId: plan.id),
              ),
            ),
          ),
          Builder(
            builder: (context) {
              final isPro = AppScope.of(context).pro.isPro;
              return PopupMenuButton<String>(
                tooltip: t.more,
                onSelected: (v) async {
                  switch (v) {
                    case 'schede':
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const PlansScreen()),
                      );
                    case 'esporta':
                      exportPlanFlow(context, plan);
                    case 'qr':
                      showPlanQr(context, plan);
                    case 'importa':
                      importFromFileFlow(context);
                    case 'foto':
                      startPhotoImport(context);
                    case 'backup':
                      if (await requirePro(context, ProReason.backup) &&
                          context.mounted) {
                        exportBackupFlow(context);
                      }
                    case 'pro':
                      requirePro(context, ProReason.general);
                    case 'impostazioni':
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const SettingsScreen(),
                        ),
                      );
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'schede',
                    child: ListTile(
                      leading: const Icon(Icons.list_alt),
                      title: Text(t.myPlans),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'qr',
                    child: ListTile(
                      leading: const Icon(Icons.qr_code_2),
                      title: Text(t.sharePlanQr),
                      subtitle: Text(t.sharePlanQrSubtitle),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'esporta',
                    child: ListTile(
                      leading: const Icon(Icons.ios_share),
                      title: Text(t.exportPlanFile),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'importa',
                    child: ListTile(
                      leading: const Icon(Icons.file_open_outlined),
                      title: Text(t.importFromFile),
                      subtitle: Text(t.planOrBackup),
                    ),
                  ),
                  if (photoImportAvailable)
                    PopupMenuItem(
                      value: 'foto',
                      child: ListTile(
                        leading: const Icon(Icons.document_scanner_outlined),
                        title: Text(t.importFromPhoto),
                        subtitle: Text(t.importFromPhotoSubtitle),
                        trailing: isPro ? null : const ProBadge(),
                      ),
                    ),
                  PopupMenuItem(
                    value: 'backup',
                    child: ListTile(
                      leading: const Icon(Icons.backup_outlined),
                      title: Text(t.fullBackup),
                      subtitle: Text(t.fullBackupSubtitle),
                      trailing: isPro ? null : const ProBadge(),
                    ),
                  ),
                  const PopupMenuDivider(),
                  if (!isPro)
                    const PopupMenuItem(
                      value: 'pro',
                      child: ListTile(
                        leading: Icon(Icons.workspace_premium_outlined),
                        title: Text('Scheda Palestra Pro'),
                      ),
                    ),
                  PopupMenuItem(
                    value: 'impostazioni',
                    child: ListTile(
                      leading: const Icon(Icons.settings_outlined),
                      title: Text(t.settings),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
      body: ResponsiveBody(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            16,
            8,
            16,
            32 + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            if (session != null && sessionPlan != null && sessionDay != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: _ResumeCard(
                  plan: sessionPlan,
                  day: sessionDay,
                  session: session,
                ),
              ),
            if (plan.days.isEmpty)
              _EmptyPlan(plan: plan)
            else ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 4, 4, 12),
                child: Text(
                  t.chooseToday,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              for (final day in plan.days)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _DayCard(
                    plan: plan,
                    day: day,
                    inProgress: state.isSessionFor(plan.id, day.id),
                    lastDone: state.history
                        .where((w) => w.dayId == day.id)
                        .firstOrNull
                        ?.startedAt,
                  ),
                ),
            ],
            if (state.history.isNotEmpty) ...[
              const SizedBox(height: 12),
              _ProgressCard(
                count: state.history.length,
                last: state.history.first,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({required this.count, required this.last});

  final int count;
  final WorkoutLog last;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.secondaryContainer,
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(20, 10, 16, 10),
        leading: Icon(
          Icons.insights,
          color: theme.colorScheme.primary,
          size: 32,
        ),
        title: Text(
          S.of(context).yourProgress,
          style: theme.textTheme.titleMedium,
        ),
        subtitle: Text(
          S.of(context).progressSummary(count, formatDate(last.startedAt)),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const ProgressScreen()),
        ),
      ),
    );
  }
}

/// Titolo con il nome della scheda; toccandolo si cambia scheda.
class _PlanSwitcher extends StatelessWidget {
  const _PlanSwitcher({required this.plan});

  final WorkoutPlan plan;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context).state;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (sheetContext) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final p in state.plans)
                ListTile(
                  leading: Icon(
                    p.id == plan.id
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                  ),
                  title: Text(p.name),
                  subtitle: Text(S.of(context).daysCount(p.days.length)),
                  onTap: () {
                    state.setActivePlan(p.id);
                    Navigator.pop(sheetContext);
                  },
                ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.list_alt),
                title: Text(S.of(context).managePlans),
                onTap: () {
                  Navigator.pop(sheetContext);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const PlansScreen()),
                  );
                },
              ),
            ],
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(child: Text(plan.name, overflow: TextOverflow.ellipsis)),
            const Icon(Icons.arrow_drop_down),
          ],
        ),
      ),
    );
  }
}

class _DayCard extends StatelessWidget {
  const _DayCard({
    required this.plan,
    required this.day,
    required this.inProgress,
    required this.lastDone,
  });

  final WorkoutPlan plan;
  final WorkoutDay day;
  final bool inProgress;
  final DateTime? lastDone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final n = day.exercises.length;
    final empty = n == 0;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          if (empty) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => EditDayScreen(planId: plan.id, dayId: day.id),
              ),
            );
          } else {
            openWorkout(context, plan, day);
          }
        },
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 12, 18),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(day.name, style: theme.textTheme.titleLarge),
                    const SizedBox(height: 4),
                    Text(
                      empty
                          ? S.of(context).noExercisesTapToAdd
                          : '${S.of(context).exercisesCount(n)} · '
                                '${S.of(context).sets(day.totalSets)}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    if (lastDone != null && !inProgress) ...[
                      const SizedBox(height: 2),
                      Text(
                        S.of(context).lastTimeOn(formatDate(lastDone!)),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    if (inProgress) ...[
                      const SizedBox(height: 8),
                      Chip(
                        label: Text(S.of(context).inProgress),
                        avatar: const Icon(Icons.timelapse, size: 18),
                        visualDensity: VisualDensity.compact,
                        side: BorderSide.none,
                        backgroundColor: scheme.primaryContainer,
                      ),
                    ],
                  ],
                ),
              ),
              Icon(
                empty ? Icons.add_circle_outline : Icons.play_circle_fill,
                size: 44,
                color: empty ? scheme.outline : scheme.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResumeCard extends StatelessWidget {
  const _ResumeCard({
    required this.plan,
    required this.day,
    required this.session,
  });

  final WorkoutPlan plan;
  final WorkoutDay day;
  final WorkoutSession session;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final done = session.doneInDay(day);
    final total = day.totalSets;
    return Card(
      color: scheme.primaryContainer,
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(20, 8, 12, 8),
        title: Text(S.of(context).workoutInProgress),
        subtitle: Text(
          '${day.name} · ${S.of(context).progress(done, total)}'
          '${plan.id == AppScope.of(context).state.activePlan?.id ? '' : '\n${plan.name}'}',
        ),
        trailing: FilledButton(
          onPressed: () => openWorkout(context, plan, day),
          child: Text(S.of(context).resume),
        ),
        onTap: () => openWorkout(context, plan, day),
      ),
    );
  }
}

class _EmptyPlan extends StatelessWidget {
  const _EmptyPlan({required this.plan});

  final WorkoutPlan plan;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(
        children: [
          Icon(
            Icons.calendar_view_week,
            size: 64,
            color: theme.colorScheme.outline,
          ),
          const SizedBox(height: 16),
          Text(S.of(context).planEmpty, style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(S.of(context).planEmptyHint, textAlign: TextAlign.center),
          const SizedBox(height: 24),
          FilledButton.icon(
            icon: const Icon(Icons.edit_outlined),
            label: Text(S.of(context).buildPlan),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => EditPlanScreen(planId: plan.id),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WelcomeScreen extends StatelessWidget {
  const _WelcomeScreen();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = S.of(context);
    final state = AppScope.of(context).state;
    return Scaffold(
      appBar: TopEdgeBar.maybeOf(),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: AppLogo(size: 104)),
                  const SizedBox(height: 16),
                  Text(
                    'Scheda Palestra',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    t.welcomeText,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 32),
                  FilledButton.icon(
                    icon: const Icon(Icons.add),
                    label: Text(t.createMyPlan),
                    onPressed: () async {
                      final name = await showTextDialog(
                        context,
                        title: t.newPlan,
                        hint: t.newPlanHint,
                        confirm: t.create,
                      );
                      if (name == null || !context.mounted) return;
                      if (!await canAddPlan(context) || !context.mounted) {
                        return;
                      }
                      final plan = state.createPlan(name);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => EditPlanScreen(planId: plan.id),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  if (photoImportAvailable) ...[
                    OutlinedButton.icon(
                      icon: const Icon(Icons.document_scanner_outlined),
                      label: Text(t.photographPaperPlan),
                      onPressed: () => startPhotoImport(context),
                    ),
                    const SizedBox(height: 12),
                  ],
                  OutlinedButton.icon(
                    icon: const Icon(Icons.file_open_outlined),
                    label: Text(t.importFromFile),
                    onPressed: () => importFromFileFlow(context),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: state.addSamplePlan,
                    child: Text(t.trySamplePlan),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    t.welcomeQrHint,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
