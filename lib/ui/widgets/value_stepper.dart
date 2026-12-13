import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/strings.dart';
import '../../models/models.dart';

/// Ripetizioni: ±1, minimo 1.
int? stepReps(int? reps, int direction, {int? fallback}) {
  if (reps == null) return direction > 0 ? (fallback ?? 1) : null;
  return (reps + direction).clamp(1, 999);
}

/// − valore + (toccando il valore si può scriverlo).
class ValueStepper extends StatelessWidget {
  const ValueStepper({
    super.key,
    required this.value,
    required this.unit,
    required this.onMinus,
    required this.onPlus,
    required this.onEdit,
    required this.what,
    this.compact = false,
  });

  final String value;
  final String unit;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;
  final VoidCallback onEdit;

  /// Per tooltip e VoiceOver, es. "peso".
  final String what;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final buttonSize = compact ? 40.0 : 48.0;
    return Row(
      children: [
        _RoundButton(
          icon: Icons.remove,
          tooltip: S.of(context).less(what),
          size: buttonSize,
          onPressed: onMinus,
        ),
        Expanded(
          child: Semantics(
            button: true,
            label: S.of(context).stepperSemantics(what, value, unit),
            excludeSemantics: true,
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: onEdit,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        value,
                        maxLines: 1,
                        style:
                            (compact
                                    ? theme.textTheme.titleLarge
                                    : theme.textTheme.headlineSmall)
                                ?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  height: 1.1,
                                ),
                      ),
                    ),
                    Text(
                      unit,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        _RoundButton(
          icon: Icons.add,
          tooltip: S.of(context).more2(what),
          size: buttonSize,
          onPressed: onPlus,
        ),
      ],
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.tooltip,
    required this.size,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final double size;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton.filledTonal(
      tooltip: tooltip,
      constraints: BoxConstraints.tightFor(width: size, height: size),
      padding: EdgeInsets.zero,
      iconSize: size * 0.5,
      onPressed: onPressed == null
          ? null
          : () {
              HapticFeedback.selectionClick();
              onPressed!();
            },
      icon: Icon(icon),
    );
  }
}

/// Stepper per peso (kg): ± con incremento automatico o fisso, e il valore
/// si può anche scrivere toccandolo.
class WeightStepper extends StatelessWidget {
  const WeightStepper({
    super.key,
    required this.kg,
    required this.onChanged,
    this.step,
    this.compact = false,
  });

  final double? kg;
  final ValueChanged<double?> onChanged;

  /// Incremento fisso; null = automatico in base al peso.
  final double? step;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return ValueStepper(
      what: S.of(context).weightWord,
      compact: compact,
      value: kg == null ? '—' : formatKg(kg!),
      unit: kg == null ? S.of(context).noWeight : 'kg',
      onMinus: kg == null
          ? null
          : () => onChanged(stepWeight(kg, -1, step: step)),
      onPlus: () => onChanged(stepWeight(kg, 1, step: step)),
      onEdit: () async {
        final v = await showNumberDialog(
          context,
          title: S.of(context).weightKgTitle,
          initial: kg == null ? '' : formatKg(kg!),
          decimal: true,
          emptyHint: S.of(context).weightEmptyHint,
        );
        if (v != null) onChanged(v.isEmpty ? null : parseKg(v));
      },
    );
  }
}

/// Stepper per ripetizioni.
class RepsStepper extends StatelessWidget {
  const RepsStepper({
    super.key,
    required this.reps,
    required this.onChanged,
    this.fallback,
    this.compact = false,
  });

  final int? reps;
  final ValueChanged<int?> onChanged;
  final int? fallback;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return ValueStepper(
      what: S.of(context).repsWord,
      compact: compact,
      value: reps?.toString() ?? '—',
      unit: compact ? S.of(context).repsUnit : S.of(context).repsUnitLong,
      onMinus: reps == null || reps! <= 1
          ? null
          : () => onChanged(stepReps(reps, -1)),
      onPlus: () => onChanged(stepReps(reps, 1, fallback: fallback)),
      onEdit: () async {
        final v = await showNumberDialog(
          context,
          title: S.of(context).repsLabel,
          initial: reps?.toString() ?? '',
          decimal: false,
        );
        if (v == null) return;
        final n = int.tryParse(v);
        onChanged(n == null || n <= 0 ? null : n.clamp(1, 999));
      },
    );
  }
}

/// Dialogo per scrivere un numero. Ritorna il testo (anche vuoto) o null
/// se annullato.
Future<String?> showNumberDialog(
  BuildContext context, {
  required String title,
  required String initial,
  required bool decimal,
  String? emptyHint,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _NumberDialog(
      title: title,
      initial: initial,
      decimal: decimal,
      emptyHint: emptyHint,
    ),
  );
}

class _NumberDialog extends StatefulWidget {
  const _NumberDialog({
    required this.title,
    required this.initial,
    required this.decimal,
    this.emptyHint,
  });

  final String title;
  final String initial;
  final bool decimal;
  final String? emptyHint;

  @override
  State<_NumberDialog> createState() => _NumberDialogState();
}

class _NumberDialogState extends State<_NumberDialog> {
  late final _controller = TextEditingController(text: widget.initial)
    ..selection = TextSelection(
      baseOffset: 0,
      extentOffset: widget.initial.length,
    );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: TextInputType.numberWithOptions(decimal: widget.decimal),
        inputFormatters: [
          FilteringTextInputFormatter.allow(
            widget.decimal ? RegExp(r'[0-9.,]') : RegExp(r'[0-9]'),
          ),
        ],
        style: Theme.of(context).textTheme.headlineSmall,
        decoration: InputDecoration(helperText: widget.emptyHint),
        onSubmitted: (v) => Navigator.pop(context, v.trim()),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(S.of(context).cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text.trim()),
          child: const Text('OK'),
        ),
      ],
    );
  }
}
