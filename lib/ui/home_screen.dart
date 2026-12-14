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
import 'theme.dart';
import 'widgets/app_logo.dart';
import 'widgets/top_edge_bar.dart';
import 'widgets/ui_kit.dart';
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
    final suggestedId = _suggestedDayId(plan, state.history);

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
                padding: const EdgeInsets.only(bottom: 20),
                child: _ResumeCard(
                  plan: sessionPlan,
                  day: sessionDay,
                  session: session,
                ),
              ),
            if (plan.days.isEmpty)
              _EmptyPlan(plan: plan)
            else ...[
              SectionHeader(t.chooseToday),
              for (final day in plan.days)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _DayCard(
                    plan: plan,
                    day: day,
                    inProgress: state.isSessionFor(plan.id, day.id),
                    progress: state.isSessionFor(plan.id, day.id)
                        ? session!.doneInDay(day)
                        : 0,
                    suggested: session == null && day.id == suggestedId,
                    lastDone: state.history
                        .where((w) => w.dayId == day.id)
                        .firstOrNull
                        ?.startedAt,
                  ),
                ),
            ],
            if (state.history.isNotEmpty) ...[
              const SizedBox(height: 12),
              SectionHeader(t.yourProgress),
              _ProgressCard(history: state.history),
            ],
          ],
        ),
      ),
    );
  }
}

/// Il giorno da fare: quello dopo l'ultimo allenamento di questa scheda
/// (dal primo, se non ce ne sono). Solo un suggerimento visivo.
String? _suggestedDayId(WorkoutPlan plan, List<WorkoutLog> history) {
  final days = plan.days;
  if (days.length < 2) return null;
  final last = history.where((w) => w.planId == plan.id).firstOrNull;
  final from = last == null ? -1 : days.indexWhere((d) => d.id == last.dayId);
  for (var k = 1; k <= days.length; k++) {
    final d = days[(from + k) % days.length];
    if (d.exercises.isNotEmpty) return d.id;
  }
  return null;
}

/// Riepilogo dei progressi: allenamenti della settimana, totali, l'ultimo.
class _ProgressCard extends StatelessWidget {
  const _ProgressCard({required this.history});

  final List<WorkoutLog> history;

  @override
  Widget build(BuildContext context) {
    final t = S.of(context);
    final theme = Theme.of(context);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final weekStart = today.subtract(Duration(days: today.weekday - 1));
    final thisWeek = history.where((w) => !w.startedAt.isBefore(weekStart));
    final last = history.first.startedAt;
    final lastDays = today
        .difference(DateTime(last.year, last.month, last.day))
        .inDays;
    final lastLabel = t.daysAgo(lastDays);
    final stats = [
      ('${thisWeek.length}', t.thisWeek),
      ('${history.length}', t.totalWorkouts),
      (
        lastLabel.characters.first.toUpperCase() +
            lastLabel.characters.skip(1).string,
        t.lastWorkout,
      ),
    ];
    final divider = Container(
      width: 1,
      height: 36,
      color: Surfaces.fromContext(context).border,
    );
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const ProgressScreen()),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 16, 8, 16),
          child: Row(
            children: [
              for (final (i, (value, label)) in stats.indexed) ...[
                if (i > 0) divider,
                Expanded(
                  child: Column(
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          value,
                          maxLines: 1,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
              Icon(
                Icons.chevron_right,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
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
    required this.progress,
    required this.suggested,
    required this.lastDone,
  });

  final WorkoutPlan plan;
  final WorkoutDay day;
  final bool inProgress;

  /// Serie fatte, se il giorno è in corso.
  final int progress;

  /// Il giorno consigliato per oggi.
  final bool suggested;
  final DateTime? lastDone;

  @override
  Widget build(BuildContext context) {
    final t = S.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final n = day.exercises.length;
    final empty = n == 0;
    final highlight = suggested || inProgress;
    return Card(
      clipBehavior: Clip.antiAlias,
      shape: highlight
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(kRadius),
              side: BorderSide(
                color: scheme.primary.withValues(alpha: 0.55),
                width: 1.5,
              ),
            )
          : null,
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
          padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (inProgress || suggested)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: inProgress
                            ? Pill(
                                '${t.inProgress} · '
                                '${t.progress(progress, day.totalSets)}',
                                icon: Icons.timelapse_rounded,
                                color: scheme.primary,
                                onColor: scheme.onPrimary,
                              )
                            : Pill(
                                t.upNext,
                                icon: Icons.arrow_forward_rounded,
                                color: scheme.primaryContainer,
                                onColor: scheme.onPrimaryContainer,
                              ),
                      ),
                    Text(
                      day.name,
                      style: theme.textTheme.titleLarge?.copyWith(fontSize: 19),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      empty
                          ? t.noExercisesTapToAdd
                          : '${t.exercisesCount(n)} · ${t.sets(day.totalSets)}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (!empty) ...[
                      const SizedBox(height: 2),
                      Text(
                        day.exercises.map((e) => e.name).join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                    if (lastDone != null && !inProgress) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Icon(
                            Icons.history_rounded,
                            size: 15,
                            color: scheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              t.lastTimeOn(formatDate(lastDone!)),
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              RoundIcon(
                icon: empty ? Icons.add_rounded : Icons.play_arrow_rounded,
                filled: highlight,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Allenamento lasciato a metà: in cima alla home, ben visibile.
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
    final t = S.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final done = session.doneInDay(day);
    final total = day.totalSets;
    final otherPlan = plan.id != AppScope.of(context).state.activePlan?.id;
    final on = scheme.onPrimary;
    return Material(
      color: scheme.primary,
      borderRadius: BorderRadius.circular(kRadius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openWorkout(context, plan, day),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.workoutInProgress,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: on.withValues(alpha: 0.85),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          day.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: on,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (otherPlan)
                          Text(
                            plan.name,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: on.withValues(alpha: 0.8),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: on,
                      foregroundColor: scheme.primary,
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                    ),
                    onPressed: () => openWorkout(context, plan, day),
                    child: Text(t.resume),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: total == 0 ? 0 : done / total,
                        minHeight: 6,
                        color: on,
                        backgroundColor: on.withValues(alpha: 0.25),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    t.progress(done, total),
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: on,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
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
