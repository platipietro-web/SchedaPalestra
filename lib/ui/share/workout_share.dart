import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../app_scope.dart';
import '../../l10n/strings.dart';
import '../../legal/privacy_policy.dart' show kAppName;
import '../../models/models.dart';
import '../common.dart';
import '../widgets/app_logo.dart';

// =============================================================================
// Riepilogo dell'allenamento da condividere (storie di Instagram, WhatsApp…)
//
// Un'immagine 1080 × 1920 (9:16) disegnata come una card: data, giorno,
// tre numeri (minuti, serie, kg sollevati) e gli esercizi principali con il
// peso migliore. Il contenuto sta nella zona che le storie lasciano libera
// (in alto la barra del profilo, in basso il campo per rispondere); l'anello
// delle serie, lo stesso dell'app, fa da firma grafica nell'angolo.
// Nessun dato esce dal telefono se non quando l'utente sceglie di condividere.

/// Dati mostrati nell'immagine.
class ShareSummary {
  const ShareSummary({
    required this.dayName,
    required this.date,
    required this.duration,
    required this.sets,
    required this.plannedSets,
    required this.volume,
    required this.exercises,
  });

  /// Da un allenamento nello storico.
  factory ShareSummary.fromLog(WorkoutLog log) => ShareSummary(
    dayName: log.dayName,
    date: log.startedAt,
    duration: log.duration,
    sets: log.totalSets,
    plannedSets: log.plannedSets,
    volume: log.volume,
    exercises: [
      for (final e in log.exercises)
        if (e.sets.isNotEmpty) ShareExercise.fromSets(e.name, e.sets),
    ],
  );

  /// Dall'allenamento appena finito (non ancora salvato nello storico).
  factory ShareSummary.fromSession(WorkoutSession session, WorkoutDay day) {
    final exercises = <ShareExercise>[];
    var volume = 0.0;
    for (final e in day.exercises) {
      final logs = session.setsFor(e);
      if (logs.isEmpty) continue;
      exercises.add(ShareExercise.fromSets(e.name, logs));
      // Come il volume dello storico: lavoro e drop, non il riscaldamento.
      for (final s in logs) {
        if (s.kind != SetKind.warmup) {
          volume += (s.weightKg ?? 0) * (s.reps ?? 0);
        }
      }
    }
    return ShareSummary(
      dayName: day.name,
      date: session.startedAt,
      duration: session.updatedAt.difference(session.startedAt),
      sets: session.doneInDay(day),
      plannedSets: day.totalSets,
      volume: volume,
      exercises: exercises,
    );
  }

  final String dayName;
  final DateTime date;
  final Duration duration;

  /// Serie di lavoro fatte e previste.
  final int sets;
  final int plannedSets;

  /// Kg sollevati (peso × ripetizioni).
  final double volume;
  final List<ShareExercise> exercises;

  bool get complete => plannedSets > 0 && sets >= plannedSets;

  double get completion =>
      plannedSets == 0 ? 1 : (sets / plannedSets).clamp(0, 1).toDouble();

  String get fileName {
    String two(int n) => n.toString().padLeft(2, '0');
    return 'allenamento-${date.year}-${two(date.month)}-${two(date.day)}.png';
  }
}

/// Un esercizio nell'immagine: "Panca piana · 4 × 10 · 65 kg".
class ShareExercise {
  const ShareExercise({required this.name, required this.scheme, this.best});

  factory ShareExercise.fromSets(String name, List<SetLog> all) {
    final work = [
      for (final s in all)
        if (s.isWork) s,
    ];
    final sets = work.isEmpty ? all : work;
    final reps = {for (final s in sets) s.reps};
    final scheme = reps.length == 1 && reps.first != null
        ? '${sets.length} × ${reps.first}'
        : S.current.sets(sets.length);
    double? maxKg;
    for (final s in sets) {
      final kg = s.weightKg;
      if (kg != null && (maxKg == null || kg > maxKg)) maxKg = kg;
    }
    return ShareExercise(
      name: name,
      scheme: scheme,
      best: maxKg == null ? null : '${formatKg(maxKg)} kg',
    );
  }

  final String name;

  /// "4 × 10", oppure "4 serie" se le ripetizioni cambiano.
  final String scheme;

  /// Peso più alto usato ("65 kg"), se c'è.
  final String? best;
}

enum ShareCardStyle { dark, light, color }

/// Colori di uno stile dell'immagine.
class _Palette {
  const _Palette({
    required this.background,
    required this.text,
    required this.muted,
    required this.line,
    required this.accent,
    required this.pill,
    required this.onPill,
    required this.ring,
    required this.ringTrack,
  });

  final Color background;
  final Color text;
  final Color muted;
  final Color line;
  final Color accent;
  final Color pill;
  final Color onPill;
  final Color ring;
  final Color ringTrack;

  factory _Palette.of(ShareCardStyle style, ColorScheme scheme) {
    final accent = scheme.primary;
    final onAccent = scheme.onPrimary;
    return switch (style) {
      ShareCardStyle.dark => _Palette(
        background: const Color(0xFF141211),
        text: Colors.white,
        muted: Colors.white.withValues(alpha: 0.6),
        line: Colors.white.withValues(alpha: 0.1),
        accent: accent,
        pill: accent,
        onPill: onAccent,
        ring: accent,
        ringTrack: Colors.white.withValues(alpha: 0.08),
      ),
      ShareCardStyle.light => _Palette(
        background: Colors.white,
        text: const Color(0xFF1C1917),
        muted: const Color(0xFF6B6460),
        line: const Color(0xFFECE8E4),
        accent: accent,
        pill: accent,
        onPill: onAccent,
        ring: accent,
        ringTrack: accent.withValues(alpha: 0.12),
      ),
      ShareCardStyle.color => _Palette(
        background: accent,
        text: onAccent,
        muted: onAccent.withValues(alpha: 0.75),
        line: onAccent.withValues(alpha: 0.2),
        accent: onAccent.withValues(alpha: 0.9),
        pill: onAccent.withValues(alpha: 0.18),
        onPill: onAccent,
        ring: onAccent,
        ringTrack: onAccent.withValues(alpha: 0.18),
      ),
    };
  }
}

/// L'immagine da condividere, a dimensione logica fissa (×3 = 1080 × 1920).
class WorkoutShareCard extends StatelessWidget {
  const WorkoutShareCard({
    super.key,
    required this.summary,
    this.style = ShareCardStyle.dark,
  });

  static const size = Size(360, 640);

  /// Esercizi mostrati al massimo (gli altri: "+ 2 altri esercizi").
  static const maxRows = 4;

  final ShareSummary summary;
  final ShareCardStyle style;

  @override
  Widget build(BuildContext context) {
    final t = S.of(context);
    final theme = Theme.of(context);
    final p = _Palette.of(style, theme.colorScheme);
    final text = theme.textTheme;
    const tabular = [ui.FontFeature.tabularFigures()];

    final minutes = summary.duration.inMinutes;
    final stats = <(String, String)>[
      if (minutes > 0) ('$minutes', t.shareMinutes),
      ('${summary.sets}', t.shareSetsWord(summary.sets)),
      if (summary.volume > 0)
        (formatThousands(summary.volume), t.shareKgLifted)
      else
        (
          '${summary.exercises.length}',
          t.shareExercisesWord(summary.exercises.length),
        ),
    ];
    final rows = summary.exercises.take(maxRows).toList();
    final more = summary.exercises.length - rows.length;

    return SizedBox.fromSize(
      size: size,
      child: ColoredBox(
        color: p.background,
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            // Firma grafica: l'anello delle serie, tagliato dall'angolo.
            Positioned(
              right: -146,
              bottom: -168,
              child: CustomPaint(
                size: const Size.square(300),
                painter: _RingPainter(
                  progress: summary.completion,
                  color: p.ring,
                  track: p.ringTrack,
                  width: 28,
                ),
              ),
            ),
            Padding(
              // In alto e in basso restano libere le zone coperte dalle storie.
              padding: const EdgeInsets.fromLTRB(28, 88, 28, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const AppLogo(size: 22),
                      const SizedBox(width: 8),
                      Text(
                        kAppName,
                        style: text.labelLarge?.copyWith(
                          color: p.text,
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Text(
                    t.longDate(summary.date).toUpperCase(),
                    style: text.labelMedium?.copyWith(
                      color: p.accent,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.3,
                      fontSize: 11.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    summary.dayName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.headlineMedium?.copyWith(
                      color: p.text,
                      fontSize: 28,
                      height: 1.1,
                      letterSpacing: -0.8,
                    ),
                  ),
                  if (summary.complete) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.fromLTRB(7, 3, 10, 3),
                      decoration: BoxDecoration(
                        color: p.pill,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.check_rounded, size: 14, color: p.onPill),
                          const SizedBox(width: 4),
                          Text(
                            t.shareCompleted,
                            style: text.labelMedium?.copyWith(
                              color: p.onPill,
                              fontWeight: FontWeight.w700,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      for (final (value, label) in stats)
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  value,
                                  maxLines: 1,
                                  style: text.headlineMedium?.copyWith(
                                    color: p.text,
                                    fontSize: 30,
                                    height: 1.05,
                                    letterSpacing: -1,
                                    fontFeatures: tabular,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.bodySmall?.copyWith(
                                  color: p.muted,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  for (final e in rows)
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      decoration: BoxDecoration(
                        border: Border(top: BorderSide(color: p.line)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  e.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: text.bodyMedium?.copyWith(
                                    color: p.text,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                    height: 1.25,
                                  ),
                                ),
                                Text(
                                  e.scheme,
                                  style: text.bodySmall?.copyWith(
                                    color: p.muted,
                                    fontSize: 11.5,
                                    fontFeatures: tabular,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (e.best != null) ...[
                            const SizedBox(width: 12),
                            Text(
                              e.best!,
                              style: text.titleSmall?.copyWith(
                                color: p.text,
                                fontWeight: FontWeight.w800,
                                fontSize: 14.5,
                                fontFeatures: tabular,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  if (more > 0)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.only(top: 8),
                      decoration: BoxDecoration(
                        border: Border(top: BorderSide(color: p.line)),
                      ),
                      child: Text(
                        t.shareMore(more),
                        style: text.bodySmall?.copyWith(
                          color: p.muted,
                          fontSize: 11.5,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Anello di completamento (traccia piena + arco dall'alto in senso orario).
class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.progress,
    required this.color,
    required this.track,
    required this.width,
  });

  final double progress;
  final Color color;
  final Color track;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(width / 2);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, math.pi * 2, false, base..color = track);
    if (progress > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * progress,
        false,
        base..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress ||
      old.color != color ||
      old.track != track ||
      old.width != width;
}

/// Apre l'anteprima del riepilogo, con la scelta dello stile e "Condividi".
Future<void> openWorkoutShare(BuildContext context, ShareSummary summary) =>
    Navigator.push(
      context,
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => WorkoutShareScreen(summary: summary),
      ),
    );

class WorkoutShareScreen extends StatefulWidget {
  const WorkoutShareScreen({super.key, required this.summary});

  final ShareSummary summary;

  @override
  State<WorkoutShareScreen> createState() => _WorkoutShareScreenState();
}

class _WorkoutShareScreenState extends State<WorkoutShareScreen> {
  final _cardKey = GlobalKey();
  ShareCardStyle _style = ShareCardStyle.dark;
  bool _busy = false;

  Future<void> _share(BuildContext buttonContext) async {
    final t = S.of(context);
    final files = AppScope.of(context).files;
    final origin = originOf(buttonContext);
    setState(() => _busy = true);
    try {
      final boundary =
          _cardKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(
        pixelRatio: 1080 / WorkoutShareCard.size.width,
      );
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (data == null) return;
      await files.shareImage(
        data.buffer.asUint8List(),
        fileName: widget.summary.fileName,
        shareOrigin: origin,
      );
    } catch (e) {
      if (mounted) showMessage(context, t.shareFailed('$e'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = S.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(t.shareWorkoutTitle),
        leading: IconButton(
          tooltip: t.close,
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 4, 24, 16),
                child: Center(
                  child: AspectRatio(
                    aspectRatio: 9 / 16,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(
                              alpha: theme.brightness == Brightness.dark
                                  ? 0.5
                                  : 0.18,
                            ),
                            blurRadius: 30,
                            offset: const Offset(0, 12),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(22),
                        child: FittedBox(
                          child: RepaintBoundary(
                            key: _cardKey,
                            child: WorkoutShareCard(
                              summary: widget.summary,
                              style: _style,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            ResponsiveBody(
              maxWidth: 480,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SegmentedButton<ShareCardStyle>(
                      showSelectedIcon: false,
                      segments: [
                        ButtonSegment(
                          value: ShareCardStyle.dark,
                          label: Text(t.shareStyleDark),
                        ),
                        ButtonSegment(
                          value: ShareCardStyle.light,
                          label: Text(t.shareStyleLight),
                        ),
                        ButtonSegment(
                          value: ShareCardStyle.color,
                          label: Text(t.shareStyleColor),
                        ),
                      ],
                      selected: {_style},
                      onSelectionChanged: (s) =>
                          setState(() => _style = s.single),
                    ),
                    const SizedBox(height: 12),
                    Builder(
                      builder: (buttonContext) => FilledButton.icon(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(54),
                        ),
                        onPressed: _busy ? null : () => _share(buttonContext),
                        icon: _busy
                            ? const SizedBox.square(
                                dimension: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                ),
                              )
                            : const Icon(Icons.ios_share_rounded),
                        label: Text(t.shareWorkout),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
