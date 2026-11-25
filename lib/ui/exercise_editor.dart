import 'package:flutter/material.dart';

import '../models/models.dart';
import 'widgets/value_stepper.dart';

class ExerciseEditorResult {
  const ExerciseEditorResult(this.exercise, {this.addAnother = false});

  final Exercise exercise;

  /// L'utente vuole inserire subito un altro esercizio.
  final bool addAnother;
}

/// Apre l'editor: a tutto schermo sul telefono, come finestra sul PC.
Future<ExerciseEditorResult?> showExerciseEditor(
  BuildContext context, {
  Exercise? initial,
  Iterable<String> knownNames = const [],
}) {
  final wide = MediaQuery.sizeOf(context).width >= 700;
  final editor = ExerciseEditor(initial: initial, knownNames: knownNames);
  if (wide) {
    return showDialog<ExerciseEditorResult>(
      context: context,
      builder: (_) => Dialog(
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560, maxHeight: 820),
          child: editor,
        ),
      ),
    );
  }
  return Navigator.push<ExerciseEditorResult>(
    context,
    MaterialPageRoute(fullscreenDialog: true, builder: (_) => editor),
  );
}

class ExerciseEditor extends StatefulWidget {
  const ExerciseEditor({super.key, this.initial, this.knownNames = const []});

  final Exercise? initial;
  final Iterable<String> knownNames;

  @override
  State<ExerciseEditor> createState() => _ExerciseEditorState();
}

class _ExerciseEditorState extends State<ExerciseEditor> {
  late final Exercise _base =
      widget.initial ?? Exercise(id: newId(), name: '');
  late final _name = TextEditingController(text: _base.name);
  late final _reps = TextEditingController(text: _base.reps);
  late final _notes = TextEditingController(text: _base.notes);
  final _nameFocus = FocusNode();
  late int _sets = _base.sets;
  late int _rest = _base.restSeconds;
  late double? _weightKg = _base.weightKg;
  late double? _weightStep = _base.weightStep;
  bool _triedSave = false;

  bool get _isNew => widget.initial == null;

  late final List<String> _suggestions = {
    ...widget.knownNames,
    ...commonExerciseNames,
  }.toList();

  @override
  void dispose() {
    _name.dispose();
    _reps.dispose();
    _notes.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  void _save({bool addAnother = false}) {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _triedSave = true);
      _nameFocus.requestFocus();
      return;
    }
    Navigator.pop(
      context,
      ExerciseEditorResult(
        _base.copyWith(
          name: name,
          sets: _sets,
          reps: _reps.text.trim(),
          restSeconds: _rest,
          weightKg: () => _weightKg,
          weightStep: () => _weightStep,
          notes: _notes.text.trim(),
        ),
        addAnother: addAnother,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(_isNew ? 'Nuovo esercizio' : 'Modifica esercizio'),
        leading: IconButton(
          tooltip: 'Annulla',
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextButton(
              onPressed: _save,
              child: Text(
                'Salva',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          _NameField(
            controller: _name,
            focusNode: _nameFocus,
            suggestions: _suggestions,
            autofocus: _isNew,
            errorText: _triedSave && _name.text.trim().isEmpty
                ? 'Scrivi il nome dell\'esercizio'
                : null,
            onChanged: () {
              if (_triedSave) setState(() {});
            },
          ),
          const SizedBox(height: 24),
          const _SectionLabel('Serie'),
          _Stepper(
            value: '$_sets',
            what: 'serie',
            onMinus: _sets > 1 ? () => setState(() => _sets--) : null,
            onPlus: _sets < Exercise.maxSets
                ? () => setState(() => _sets++)
                : null,
          ),
          const SizedBox(height: 24),
          const _SectionLabel('Ripetizioni'),
          TextField(
            controller: _reps,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              hintText: 'es. 10, 8-12, 30 s, max',
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          _QuickChoices<String>(
            values: const ['6', '8', '10', '12', '15', '20'],
            selected: _reps.text.trim(),
            labelOf: (v) => v,
            onSelected: (v) => setState(() => _reps.text = v),
          ),
          const SizedBox(height: 24),
          const _SectionLabel('Recupero tra le serie'),
          _Stepper(
            value: formatRest(_rest),
            what: 'recupero',
            onMinus: _rest > 0
                ? () => setState(() => _rest = (_rest - 15).clamp(0, Exercise.maxRestSeconds))
                : null,
            onPlus: _rest < Exercise.maxRestSeconds
                ? () => setState(() => _rest = (_rest + 15).clamp(0, Exercise.maxRestSeconds))
                : null,
          ),
          const SizedBox(height: 8),
          _QuickChoices<int>(
            values: const [30, 60, 90, 120, 180],
            selected: _rest,
            labelOf: formatRest,
            onSelected: (v) => setState(() => _rest = v),
          ),
          const SizedBox(height: 24),
          const _SectionLabel('Peso di partenza'),
          WeightStepper(
            kg: _weightKg,
            step: _weightStep,
            onChanged: (kg) => setState(() => _weightKg = kg),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 2),
            child: Text(
              'In allenamento ti viene proposto il peso usato l\'ultima volta.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: 16),
          const _SectionLabel('Incremento con − / +'),
          _QuickChoices<double?>(
            values: const [null, ...Exercise.weightSteps],
            selected: _weightStep,
            labelOf: (v) => v == null ? 'Auto' : '${formatKg(v)} kg',
            onSelected: (v) => setState(() => _weightStep = v),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 2),
            child: Text(
              _weightStep == null
                  ? 'Auto: 0,5 kg sotto i 10 kg, 1 kg fino a 25 kg, poi 2,5 kg. '
                        'Puoi anche toccare il numero e scrivere il peso.'
                  : 'Ogni tocco su − / + cambia il peso di ${formatKg(_weightStep!)} kg.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: 24),
          const _SectionLabel('Note (facoltative)'),
          TextField(
            controller: _notes,
            minLines: 2,
            maxLines: 5,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              hintText: 'es. presa stretta, fermo 1 s in basso',
            ),
          ),
          const SizedBox(height: 32),
          FilledButton(onPressed: _save, child: const Text('Salva')),
          if (_isNew) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.add),
              onPressed: () => _save(addAnother: true),
              label: const Text('Salva e aggiungi un altro'),
            ),
          ],
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 2),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _NameField extends StatelessWidget {
  const _NameField({
    required this.controller,
    required this.focusNode,
    required this.suggestions,
    required this.autofocus,
    required this.errorText,
    required this.onChanged,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final List<String> suggestions;
  final bool autofocus;
  final String? errorText;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return RawAutocomplete<String>(
      textEditingController: controller,
      focusNode: focusNode,
      optionsBuilder: (value) {
        final q = value.text.trim().toLowerCase();
        if (q.length < 2) return const [];
        return suggestions
            .where((s) => s.toLowerCase().contains(q) && s.toLowerCase() != q)
            .take(6);
      },
      onSelected: (_) => onChanged(),
      fieldViewBuilder: (context, controller, focusNode, onSubmit) => TextField(
        controller: controller,
        focusNode: focusNode,
        autofocus: autofocus,
        textCapitalization: TextCapitalization.sentences,
        textInputAction: TextInputAction.next,
        style: Theme.of(context).textTheme.titleMedium,
        decoration: InputDecoration(
          labelText: 'Nome esercizio',
          hintText: 'es. Panca piana',
          errorText: errorText,
        ),
        onChanged: (_) => onChanged(),
      ),
      optionsViewBuilder: (context, onSelected, options) => Align(
        alignment: Alignment.topLeft,
        child: Material(
          elevation: 6,
          borderRadius: BorderRadius.circular(14),
          clipBehavior: Clip.antiAlias,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 280, maxWidth: 480),
            child: ListView(
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              children: [
                for (final o in options)
                  ListTile(title: Text(o), onTap: () => onSelected(o)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.value,
    required this.what,
    this.onMinus,
    this.onPlus,
  });

  final String value;

  /// Per i tooltip e VoiceOver: "serie", "recupero".
  final String what;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        IconButton.filledTonal(
          iconSize: 28,
          tooltip: 'Meno $what',
          onPressed: onMinus,
          icon: const Icon(Icons.remove),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        IconButton.filledTonal(
          iconSize: 28,
          tooltip: 'Più $what',
          onPressed: onPlus,
          icon: const Icon(Icons.add),
        ),
      ],
    );
  }
}

class _QuickChoices<T> extends StatelessWidget {
  const _QuickChoices({
    required this.values,
    required this.selected,
    required this.labelOf,
    required this.onSelected,
  });

  final List<T> values;
  final T selected;
  final String Function(T) labelOf;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final v in values)
          ChoiceChip(
            label: Text(labelOf(v)),
            selected: v == selected,
            showCheckmark: false,
            onSelected: (_) => onSelected(v),
          ),
      ],
    );
  }
}

/// Nomi comuni per i suggerimenti mentre si scrive.
const commonExerciseNames = [
  'Panca piana',
  'Panca inclinata',
  'Panca declinata',
  'Panca piana manubri',
  'Panca inclinata manubri',
  'Croci con manubri',
  'Croci ai cavi',
  'Chest press',
  'Pectoral machine',
  'Piegamenti sulle braccia',
  'Dip alle parallele',
  'Lat machine',
  'Lat machine presa inversa',
  'Trazioni alla sbarra',
  'Rematore con bilanciere',
  'Rematore con manubrio',
  'Pulley basso',
  'Pullover',
  'Stacco da terra',
  'Stacco rumeno',
  'Hyperextension',
  'Squat',
  'Front squat',
  'Pressa',
  'Affondi',
  'Affondi bulgari',
  'Leg extension',
  'Leg curl',
  'Hip thrust',
  'Calf raise in piedi',
  'Calf raise seduto',
  'Adductor machine',
  'Abductor machine',
  'Lento avanti',
  'Lento avanti manubri',
  'Military press',
  'Alzate laterali',
  'Alzate frontali',
  'Alzate posteriori',
  'Tirate al mento',
  'Face pull',
  'Shoulder press',
  'Scrollate',
  'Curl con bilanciere',
  'Curl con manubri',
  'Curl a martello',
  'Curl alla panca Scott',
  'Curl ai cavi',
  'French press',
  'Pushdown al cavo',
  'Estensioni sopra la testa',
  'Kickback',
  'Crunch',
  'Crunch inverso',
  'Plank',
  'Plank laterale',
  'Russian twist',
  'Leg raise',
  'Ab wheel',
  'Tapis roulant',
  'Cyclette',
  'Ellittica',
  'Vogatore',
];
