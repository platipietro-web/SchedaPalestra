import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../theme.dart';

/// "60×10" (kg × ripetizioni), "12 rip.", "20 kg".
String shortSet(SetValues v) {
  final w = v.weightKg == null ? null : formatKg(v.weightKg!);
  final r = v.reps;
  if (w != null && r != null) return '$w×$r';
  if (w != null) return '$w kg';
  if (r != null) return '$r rip.';
  return 'fatta';
}

/// Serie come piccole etichette che vanno a capo intere: 60×10 62,5×10 ...
class SetChips extends StatelessWidget {
  const SetChips({super.key, required this.sets, this.style = SetChipsStyle.done});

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
        theme.colorScheme.surfaceContainerHighest,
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
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                shortSet(s.values),
                style: theme.textTheme.labelMedium?.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

enum SetChipsStyle { done, onDone, neutral }
