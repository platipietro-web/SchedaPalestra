import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../data/app_state.dart';
import '../l10n/strings.dart';
import '../models/models.dart';
import '../services/pro.dart';
import 'common.dart';
import 'pro_screen.dart';
import 'share/workout_share.dart';
import 'theme.dart';
import 'widgets/set_chips.dart';

String _date(BuildContext context, DateTime d) =>
    MaterialLocalizations.of(context).formatMediumDate(d);

String _shortDate(DateTime d) => formatShortDate(d);

String _ago(DateTime d, DateTime now) {
  final days = DateTime(
    now.year,
    now.month,
    now.day,
  ).difference(DateTime(d.year, d.month, d.day)).inDays;
  return S.current.daysAgo(days);
}

// =============================================================================
// Elenco: esercizi e allenamenti

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final state = scope.state;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(S.of(context).progressTitle),
          bottom: TabBar(
            tabs: [
              Tab(text: S.of(context).exercisesTab),
              Tab(text: S.of(context).workoutsTab),
            ],
          ),
        ),
        body: ListenableBuilder(
          listenable: Listenable.merge([state, scope.pro]),
          builder: (context, _) {
            if (state.history.isEmpty) return const _EmptyHistory();
            final since = scope.pro.historySince(DateTime.now());
            return TabBarView(
              children: [
                _ExercisesTab(since: since),
                _WorkoutsTab(since: since),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.insights, size: 64, color: theme.colorScheme.outline),
            const SizedBox(height: 16),
            Text(
              S.of(context).noWorkoutsYet,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(S.of(context).noWorkoutsYetHint, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class _ExercisesTab extends StatelessWidget {
  const _ExercisesTab({required this.since});

  final DateTime? since;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context).state;
    final summaries = state.exerciseSummaries(since: since);
    final hidden = state.hiddenBefore(since);
    return ResponsiveBody(
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          32 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          for (final s in summaries)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _ExerciseSummaryTile(summary: s, since: since),
            ),
          if (hidden > 0) HiddenHistoryCard(count: hidden),
        ],
      ),
    );
  }
}

/// Avviso gentile: ci sono allenamenti più vecchi, visibili con Pro.
class HiddenHistoryCard extends StatelessWidget {
  const HiddenHistoryCard({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      color: Surfaces.fromContext(context).inset,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(kRadius),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 12, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.history, color: scheme.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    S.of(context).olderWorkouts(count, FreeLimits.historyDays),
                    style: theme.textTheme.titleSmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              S.of(context).olderWorkoutsHint,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => requirePro(context, ProReason.history),
                child: Text(S.of(context).discoverPro),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExerciseSummaryTile extends StatelessWidget {
  const _ExerciseSummaryTile({required this.summary, required this.since});

  final ExerciseSummary summary;
  final DateTime? since;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = AppScope.of(context).state;
    final points = state.exerciseHistory(summary.key, since: since);
    final metric = _Metric.defaultFor(points.map((p) => p.$2));
    final values = [for (final p in points) ?metric.valueOf(p.$2)];
    final delta = values.length >= 2 ? values.last - values.first : null;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ExerciseProgressScreen(
              exerciseKey: summary.key,
              name: summary.name,
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(summary.name, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      '${S.of(context).times(summary.sessions)}'
                      ' · ${_ago(summary.lastDate, DateTime.now())}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      values.isEmpty
                          ? formatSet(summary.last.sets.last.values)
                          : '${metric.shortLabel}: ${metric.format(values.last)}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              if (values.length >= 2) ...[
                SizedBox(
                  width: 76,
                  height: 36,
                  child: _Sparkline(values: values),
                ),
                const SizedBox(width: 10),
              ],
              _DeltaBadge(delta: delta, metric: metric),
            ],
          ),
        ),
      ),
    );
  }
}

class _DeltaBadge extends StatelessWidget {
  const _DeltaBadge({required this.delta, required this.metric});

  final double? delta;
  final _Metric metric;

  @override
  Widget build(BuildContext context) {
    final d = delta;
    if (d == null || d.abs() < 0.01) {
      return const Icon(Icons.chevron_right);
    }
    final theme = Theme.of(context);
    final up = d > 0;
    final done = DoneColors.fromContext(context);
    final color = up ? done.container : Surfaces.fromContext(context).inset;
    final onColor = up ? done.onContainer : theme.colorScheme.onSurfaceVariant;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            up ? Icons.trending_up : Icons.trending_down,
            size: 16,
            color: onColor,
          ),
          const SizedBox(width: 4),
          Text(
            '${up ? '+' : '−'}${metric.format(d.abs())}',
            style: theme.textTheme.labelMedium?.copyWith(
              color: onColor,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _Sparkline extends StatelessWidget {
  const _Sparkline({required this.values});

  final List<double> values;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final minY = values.reduce((a, b) => a < b ? a : b);
    final maxY = values.reduce((a, b) => a > b ? a : b);
    // Scala minima (30% del valore): piccole variazioni restano piccole.
    final minSpan = maxY.abs() * 0.3;
    final span = maxY - minY;
    final pad = span < minSpan
        ? (minSpan - span) / 2 + span * 0.15
        : span * 0.15;
    return ExcludeSemantics(
      child: LineChart(
        LineChartData(
          minY: minY - pad,
          maxY: maxY + pad,
          gridData: const FlGridData(show: false),
          titlesData: const FlTitlesData(show: false),
          borderData: FlBorderData(show: false),
          lineTouchData: const LineTouchData(enabled: false),
          lineBarsData: [
            LineChartBarData(
              spots: [
                for (var i = 0; i < values.length; i++)
                  FlSpot(i.toDouble(), values[i]),
              ],
              color: scheme.primary,
              barWidth: 2,
              isStrokeCapRound: true,
              dotData: FlDotData(
                checkToShowDot: (spot, bar) => spot.x == bar.spots.last.x,
                getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                  radius: 3,
                  color: scheme.primary,
                  strokeWidth: 0,
                ),
              ),
              belowBarData: BarAreaData(
                show: true,
                color: scheme.primary.withValues(alpha: 0.1),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WorkoutsTab extends StatelessWidget {
  const _WorkoutsTab({required this.since});

  final DateTime? since;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context).state;
    final history = state.historySince(since);
    final hidden = state.hiddenBefore(since);
    return ResponsiveBody(
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          32 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          for (final log in history)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _WorkoutTile(log: log),
            ),
          if (hidden > 0) HiddenHistoryCard(count: hidden),
        ],
      ),
    );
  }
}

class _WorkoutTile extends StatelessWidget {
  const _WorkoutTile({required this.log});

  final WorkoutLog log;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final minutes = log.duration.inMinutes;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
        title: Text(log.dayName, style: theme.textTheme.titleMedium),
        subtitle: Text(
          '${_date(context, log.startedAt)} · '
          '${S.of(context).progress(log.totalSets, log.plannedSets)}'
          '${minutes > 0 ? ' · $minutes min' : ''}'
          '${log.volume > 0 ? ' · ${formatThousands(log.volume)} kg' : ''}',
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => WorkoutDetailScreen(logId: log.id)),
        ),
      ),
    );
  }
}

// =============================================================================
// Andamento di un esercizio

enum _Metric {
  maxWeight,
  oneRepMax,
  volume,
  reps;

  String get label => S.current.metricLabel(index);
  String get shortLabel => S.current.metricShortLabel(index);

  double? valueOf(ExerciseLog e) => switch (this) {
    _Metric.maxWeight => e.maxWeight,
    _Metric.oneRepMax => e.bestOneRepMax,
    _Metric.volume => e.volume > 0 ? e.volume : null,
    _Metric.reps => e.maxReps?.toDouble(),
  };

  String format(double v) => switch (this) {
    _Metric.maxWeight || _Metric.oneRepMax => '${formatKg(v)} kg',
    _Metric.volume => '${formatThousands(v)} kg',
    _Metric.reps => '${v.round()} ${S.current.repsUnit}',
  };

  /// Grafici disponibili solo con Pro.
  bool get isPro => this == _Metric.oneRepMax || this == _Metric.volume;

  String get help => S.current.metricHelp(index);

  static List<_Metric> availableFor(Iterable<ExerciseLog> logs) {
    final hasWeight = logs.any((e) => e.maxWeight != null);
    final hasReps = logs.any((e) => e.maxReps != null);
    return [
      if (hasWeight) _Metric.maxWeight,
      if (hasWeight && hasReps) _Metric.oneRepMax,
      if (hasWeight && hasReps) _Metric.volume,
      if (hasReps && !hasWeight) _Metric.reps,
    ];
  }

  static _Metric defaultFor(Iterable<ExerciseLog> logs) {
    final list = availableFor(logs);
    return list.isEmpty ? _Metric.maxWeight : list.first;
  }
}

class ExerciseProgressScreen extends StatefulWidget {
  const ExerciseProgressScreen({
    super.key,
    required this.exerciseKey,
    required this.name,
  });

  final String exerciseKey;
  final String name;

  @override
  State<ExerciseProgressScreen> createState() => _ExerciseProgressScreenState();
}

class _ExerciseProgressScreenState extends State<ExerciseProgressScreen> {
  _Metric? _metric;

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final state = scope.state;
    final pro = scope.pro;
    return ListenableBuilder(
      listenable: Listenable.merge([state, pro]),
      builder: (context, _) {
        final theme = Theme.of(context);
        final since = pro.historySince(DateTime.now());
        final points = state.exerciseHistory(widget.exerciseKey, since: since);
        final hidden =
            state.exerciseHistory(widget.exerciseKey).length - points.length;
        final metrics = _Metric.availableFor(points.map((p) => p.$2));
        final metric =
            metrics.contains(_metric) && (pro.isPro || !_metric!.isPro)
            ? _metric!
            : (metrics.firstOrNull ?? _Metric.maxWeight);
        final series = [
          for (final p in points)
            if (metric.valueOf(p.$2) case final v?) (p.$1, v),
        ];

        return Scaffold(
          appBar: AppBar(title: Text(widget.name)),
          body: ResponsiveBody(
            child: points.isEmpty
                ? ListView(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      16,
                      16,
                      16 + MediaQuery.paddingOf(context).bottom,
                    ),
                    children: [
                      if (hidden > 0)
                        HiddenHistoryCard(count: hidden)
                      else
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            S.of(context).exerciseNotInHistory,
                            textAlign: TextAlign.center,
                          ),
                        ),
                    ],
                  )
                : ListView(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      8,
                      16,
                      32 + MediaQuery.paddingOf(context).bottom,
                    ),
                    children: [
                      if (metrics.length > 1)
                        SegmentedButton<_Metric>(
                          expandedInsets: EdgeInsets.zero,
                          showSelectedIcon: false,
                          segments: [
                            for (final m in metrics)
                              ButtonSegment(
                                value: m,
                                icon: m.isPro && !pro.isPro
                                    ? const Icon(Icons.lock_outline, size: 16)
                                    : null,
                                label: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(m.shortLabel, maxLines: 1),
                                ),
                              ),
                          ],
                          selected: {metric},
                          onSelectionChanged: (s) async {
                            final m = s.first;
                            if (m.isPro &&
                                !await requirePro(context, ProReason.charts)) {
                              return;
                            }
                            setState(() => _metric = m);
                          },
                        ),
                      const SizedBox(height: 16),
                      _StatsRow(metric: metric, series: series),
                      const SizedBox(height: 16),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(12, 16, 20, 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(left: 8),
                                child: Text(
                                  metric.label,
                                  style: theme.textTheme.titleMedium,
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(8, 2, 0, 12),
                                child: Text(
                                  metric.help,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                              SizedBox(
                                height: 220,
                                child: series.length < 2
                                    ? Center(
                                        child: Text(
                                          S.of(context).chartAppearsLater,
                                          textAlign: TextAlign.center,
                                          style: theme.textTheme.bodyMedium,
                                        ),
                                      )
                                    : _ProgressChart(
                                        metric: metric,
                                        series: series,
                                      ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        S.of(context).everyWorkout,
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      for (final (w, e) in points.reversed)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Card(
                            child: ListTile(
                              contentPadding: const EdgeInsets.fromLTRB(
                                16,
                                8,
                                12,
                                10,
                              ),
                              title: Text(
                                '${_date(context, w.startedAt)} · ${w.dayName}',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: SetChips(
                                  sets: e.sets,
                                  style: SetChipsStyle.neutral,
                                ),
                              ),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      WorkoutDetailScreen(logId: w.id),
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (hidden > 0) HiddenHistoryCard(count: hidden),
                    ],
                  ),
          ),
        );
      },
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.metric, required this.series});

  final _Metric metric;
  final List<(WorkoutLog, double)> series;

  @override
  Widget build(BuildContext context) {
    if (series.isEmpty) return const SizedBox.shrink();
    final best = series.reduce((a, b) => b.$2 > a.$2 ? b : a);
    final last = series.last;
    final first = series.first;
    final delta = last.$2 - first.$2;
    return Row(
      children: [
        Expanded(
          child: _StatTile(
            label: S.of(context).record,
            value: metric.format(best.$2),
            caption: _shortDate(best.$1.startedAt),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatTile(
            label: S.of(context).lastTimeLabel,
            value: metric.format(last.$2),
            caption: _shortDate(last.$1.startedAt),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatTile(
            label: S.of(context).progressLabel,
            value: series.length < 2
                ? '—'
                : '${delta >= 0 ? '+' : '−'}${metric.format(delta.abs())}',
            caption: series.length < 2
                ? S.of(context).sinceFirst
                : S.of(context).since(_shortDate(first.$1.startedAt)),
            positive: series.length >= 2 && delta > 0,
          ),
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.caption,
    this.positive = false,
  });

  final String label;
  final String value;
  final String caption;
  final bool positive;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final done = DoneColors.fromContext(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: positive ? done.container : Surfaces.fromContext(context).card,
        borderRadius: BorderRadius.circular(16),
        border: positive
            ? null
            : Border.all(color: Surfaces.fromContext(context).border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: positive
                  ? done.onContainer
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: positive ? done.onContainer : null,
              ),
            ),
          ),
          Text(
            caption,
            style: theme.textTheme.labelSmall?.copyWith(
              color: positive
                  ? done.onContainer
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// Andamento nel tempo: una serie, un punto per allenamento.
class _ProgressChart extends StatelessWidget {
  const _ProgressChart({required this.metric, required this.series});

  final _Metric metric;
  final List<(WorkoutLog, double)> series;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final values = series.map((s) => s.$2).toList();
    var minY = values.reduce((a, b) => a < b ? a : b);
    var maxY = values.reduce((a, b) => a > b ? a : b);
    final span = maxY - minY;
    final pad = span == 0 ? (maxY.abs() * 0.1 + 1) : span * 0.15;
    minY = (minY - pad).clamp(0, double.infinity).toDouble();
    maxY = maxY + pad;
    final interval = _niceInterval((maxY - minY) / 4);
    final labelStyle = theme.textTheme.labelSmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    final n = series.length;
    final labelEvery = (n / 4).ceil().clamp(1, n);

    return Semantics(
      label: S
          .of(context)
          .chartSemantics(
            metric.label,
            metric.format(values.first),
            metric.format(values.last),
            n,
          ),
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: (n - 1).toDouble(),
          minY: (minY / interval).floor() * interval,
          maxY: (maxY / interval).ceil() * interval,
          clipData: const FlClipData.none(),
          gridData: FlGridData(
            drawVerticalLine: false,
            horizontalInterval: interval,
            getDrawingHorizontalLine: (_) => FlLine(
              color: scheme.outlineVariant.withValues(alpha: 0.6),
              strokeWidth: 1,
            ),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 44,
                interval: interval,
                getTitlesWidget: (value, meta) {
                  if (value == meta.min || value == meta.max) {
                    return const SizedBox.shrink();
                  }
                  return SideTitleWidget(
                    meta: meta,
                    child: Text(_axisNumber(value), style: labelStyle),
                  );
                },
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: 1,
                reservedSize: 28,
                getTitlesWidget: (value, meta) {
                  final i = value.round();
                  if (i < 0 || i >= n || value != i.toDouble()) {
                    return const SizedBox.shrink();
                  }
                  final isLast = i == n - 1;
                  if (!isLast &&
                      (i % labelEvery != 0 || n - 1 - i < labelEvery)) {
                    return const SizedBox.shrink();
                  }
                  return SideTitleWidget(
                    meta: meta,
                    child: Text(
                      _shortDate(series[i].$1.startedAt),
                      style: labelStyle,
                    ),
                  );
                },
              ),
            ),
          ),
          lineTouchData: LineTouchData(
            touchSpotThreshold: 24,
            getTouchedSpotIndicator: (bar, indexes) => [
              for (final _ in indexes)
                TouchedSpotIndicatorData(
                  FlLine(color: scheme.outline, strokeWidth: 1),
                  FlDotData(
                    getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                      radius: 6,
                      color: scheme.primary,
                      strokeWidth: 2,
                      strokeColor: Surfaces.fromContext(context).card,
                    ),
                  ),
                ),
            ],
            touchTooltipData: LineTouchTooltipData(
              tooltipBorderRadius: BorderRadius.circular(10),
              fitInsideHorizontally: true,
              fitInsideVertically: true,
              getTooltipColor: (_) => scheme.inverseSurface,
              getTooltipItems: (spots) => [
                for (final s in spots)
                  LineTooltipItem(
                    '${metric.format(s.y)}\n',
                    theme.textTheme.labelLarge!.copyWith(
                      color: scheme.onInverseSurface,
                      fontWeight: FontWeight.w800,
                    ),
                    children: [
                      TextSpan(
                        text: _shortDate(series[s.x.round()].$1.startedAt),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onInverseSurface,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: [
                for (var i = 0; i < n; i++) FlSpot(i.toDouble(), values[i]),
              ],
              color: scheme.primary,
              barWidth: 2,
              isStrokeCapRound: true,
              isStrokeJoinRound: true,
              dotData: FlDotData(
                getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                  radius: 4,
                  color: scheme.primary,
                  strokeWidth: 2,
                  strokeColor: Surfaces.fromContext(context).card,
                ),
              ),
              belowBarData: BarAreaData(
                show: true,
                color: scheme.primary.withValues(alpha: 0.1),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static double _niceInterval(double raw) {
    if (raw <= 0) return 1;
    const steps = [
      0.5,
      1,
      2,
      2.5,
      5,
      10,
      20,
      25,
      50,
      100,
      200,
      250,
      500,
      1000,
      2000,
      5000,
    ];
    for (final s in steps) {
      if (raw <= s) return s.toDouble();
    }
    return 10000;
  }

  static String _axisNumber(double v) =>
      v >= 1000 ? formatThousands(v) : formatKg(v);
}

// =============================================================================
// Dettaglio di un allenamento

class WorkoutDetailScreen extends StatelessWidget {
  const WorkoutDetailScreen({super.key, required this.logId});

  final String logId;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context).state;
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final log = state.history.where((w) => w.id == logId).firstOrNull;
        if (log == null) {
          return Scaffold(
            appBar: AppBar(),
            body: Center(child: Text(S.of(context).workoutDeleted)),
          );
        }
        final theme = Theme.of(context);
        final minutes = log.duration.inMinutes;
        return Scaffold(
          appBar: AppBar(
            title: Text(log.dayName),
            actions: [
              IconButton(
                tooltip: S.of(context).shareWorkout,
                icon: const Icon(Icons.ios_share_rounded),
                onPressed: () =>
                    openWorkoutShare(context, ShareSummary.fromLog(log)),
              ),
              IconButton(
                tooltip: S.of(context).deleteFromHistory,
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  final ok = await showConfirmDialog(
                    context,
                    title: S.of(context).deleteWorkoutTitle,
                    message: S.of(context).deleteWorkoutMessage,
                  );
                  if (!ok || !context.mounted) return;
                  final messenger = ScaffoldMessenger.of(context);
                  Navigator.pop(context);
                  state.deleteWorkoutLog(log.id);
                  messenger
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      SnackBar(
                        content: Text(S.of(context).workoutDeleted),
                        persist: false,
                        action: SnackBarAction(
                          label: S.of(context).undo,
                          onPressed: () => state.restoreWorkoutLog(log),
                        ),
                      ),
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
                Text(
                  _date(context, log.startedAt),
                  style: theme.textTheme.titleMedium,
                ),
                Text(
                  log.planName,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _StatTile(
                        label: S.of(context).setsLabel,
                        value: '${log.totalSets}/${log.plannedSets}',
                        caption: S.of(context).doneCaption,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatTile(
                        label: S.of(context).duration,
                        value: minutes > 0 ? '$minutes min' : '—',
                        caption: S.of(context).durationCaption,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatTile(
                        label: S.of(context).volume,
                        value: log.volume > 0
                            ? '${formatThousands(log.volume)} kg'
                            : '—',
                        caption: S.of(context).volumeCaption,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                for (final e in log.exercises)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      clipBehavior: Clip.antiAlias,
                      child: ListTile(
                        contentPadding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
                        title: Text(e.name, style: theme.textTheme.titleMedium),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: SetChips(
                            sets: e.sets,
                            style: SetChipsStyle.neutral,
                          ),
                        ),
                        trailing: const Icon(Icons.show_chart),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ExerciseProgressScreen(
                              exerciseKey: e.key,
                              name: e.name,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
