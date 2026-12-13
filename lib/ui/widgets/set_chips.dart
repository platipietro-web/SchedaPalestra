import 'package:flutter/material.dart';

import '../../l10n/strings.dart';
import '../../models/models.dart';
import '../theme.dart';

/// "60×10" (kg × ripetizioni), "12 rip.", "20 kg".
String shortSet(SetValues v) {
  final w = v.weightKg == null ? null : formatKg(v.weightKg!);
  final r = v.reps;
  if (w != null && r != null) return '$w×$r';
  if (w != null) return '$w kg';
  if (r != null) return '$r ${S.current.repsUnit}';
  return '✓';
}

/// Come [shortSet], con il tipo per riscaldamento e drop: "R 30×10".
String shortSetLog(SetLog s) => switch (s.kind) {
  SetKind.work => shortSet(s.values),
  SetKind.warmup => '${S.current.warmupPrefix} ${shortSet(s.values)}',
  SetKind.drop => '${S.current.dropPrefix} ${shortSet(s.values)}',
};

/// Serie come piccole etichette che vanno a capo intere: 60×10 62,5×10 ...
class SetChips extends StatelessWidget {
  const SetChips({
    super.key,
    required this.sets,
    this.style = SetChipsStyle.done,
  });

  final List<SetLog> sets;
  final SetChipsStyle style;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final doneColors = DoneColors.fromContext(context);
    final (bg, fg) = switch (style) {
      SetChipsStyle.done => (doneColors.container, doneColors.onContainer),
      SetChipsStyle.onDone => (
        doneColors.onContainer.withValues(alpha: 0.08),
        doneColors.onContainer,
      ),
      SetChipsStyle.neutral => (
        Surfaces.fromContext(context).inset,
        theme.colorScheme.onSurface,
      ),
    };
    return Semantics(
      label: sets.map((s) => formatSet(s.values)).join(', '),
      excludeSemantics: true,
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final s in sets)
            Opacity(
              // Riscaldamento e drop più tenui: non contano per i record.
              opacity: s.isWork ? 1 : 0.65,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  shortSetLog(s),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: fg,
                    fontWeight: s.isWork ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

enum SetChipsStyle { done, onDone, neutral }
