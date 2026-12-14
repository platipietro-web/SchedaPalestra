import 'package:flutter/material.dart';

import '../data/exercise_library.dart';
import '../l10n/strings.dart';
import '../models/models.dart';
import 'theme.dart';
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
          constraints: const BoxConstraints(maxWidth: 560, maxHeight: 860),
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
  late final Exercise _base = widget.initial ?? Exercise(id: newId(), name: '');
  late final _name = TextEditingController(text: _base.name);
  late final _reps = TextEditingController(text: _base.reps);
  late final _notes = TextEditingController(text: _base.notes);
  late final _tempo = TextEditingController(text: _base.tempo);
  late final List<TextEditingController> _perSet = [
    for (var i = 0; i < Exercise.maxSets; i++)
      TextEditingController(text: _base.repsFor(i)),
  ];
  final _nameFocus = FocusNode();
  late int _sets = _base.sets;
  late int _rest = _base.restSeconds;
  late double? _weightKg = _base.weightKg;
  late double? _weightStep = _base.weightStep;
  late bool _pyramid = _base.isPyramid;
  late int _warmups = _base.warmupSets;
  late int _drops = _base.dropSets;
  late MuscleGroup? _muscle = MuscleGroup.fromKey(_base.muscle);
  bool _triedSave = false;

  bool get _isNew => widget.initial == null;

  @override
  void dispose() {
    for (final c in [_name, _reps, _notes, _tempo, ..._perSet]) {
      c.dispose();
    }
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
    final reps = _reps.text.trim();
    Navigator.pop(
      context,
      ExerciseEditorResult(
        _base.copyWith(
          name: name,
          sets: _sets,
          reps: reps,
          repsPerSet: () => _pyramid
              ? [
                  for (var i = 0; i < _sets; i++)
                    _perSet[i].text.trim().isEmpty
                        ? reps
                        : _perSet[i].text.trim(),
                ]
              : null,
          warmupSets: _warmups,
          dropSets: _drops,
          restSeconds: _rest,
          weightKg: () => _weightKg,
          weightStep: () => _weightStep,
          tempo: _tempo.text.trim(),
          muscle: () => _muscle?.name,
          notes: _notes.text.trim(),
        ),
        addAnother: addAnother,
      ),
    );
  }

  Future<void> _openLibrary() async {
    final picked = await showModalBottomSheet<LibraryExercise>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const _LibrarySheet(),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _name.text = picked.name(S.current.lang);
      _muscle = picked.group;
      _triedSave = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = S.of(context);
    final theme = Theme.of(context);
    final suggestions = {
      ...widget.knownNames,
      for (final e in exerciseLibrary) e.name(t.lang),
    }.toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(_isNew ? t.newExercise : t.editExercise),
        leading: IconButton(
          tooltip: t.cancel,
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextButton(
              onPressed: _save,
              child: Text(
                t.save,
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
        padding: EdgeInsets.fromLTRB(
          20,
          8,
          20,
          32 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _NameField(
                  controller: _name,
                  focusNode: _nameFocus,
                  suggestions: suggestions,
                  autofocus: _isNew,
                  errorText: _triedSave && _name.text.trim().isEmpty
                      ? t.exerciseNameMissing
                      : null,
                  onChanged: () {
                    if (_triedSave) setState(() {});
                  },
                  onPicked: (name) {
                    final match = matchLibrary(name);
                    if (match != null) setState(() => _muscle = match.group);
                  },
                ),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: IconButton.filledTonal(
                  tooltip: t.exerciseLibrary,
                  iconSize: 26,
                  onPressed: _openLibrary,
                  icon: const Icon(Icons.menu_book_outlined),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _SectionLabel(t.muscleGroup),
          _Choices<MuscleGroup?>(
            values: const [null, ...MuscleGroup.values],
            selected: _muscle,
            labelOf: (g) => g == null ? t.none : t.muscleName(g),
            onSelected: (g) => setState(() => _muscle = g),
          ),
          const SizedBox(height: 24),
          _SectionLabel(t.setsLabel),
          _Stepper(
            value: '$_sets',
            what: t.setsWord,
            onMinus: _sets > 1 ? () => setState(() => _sets--) : null,
            onPlus: _sets < Exercise.maxSets
                ? () => setState(() => _sets++)
                : null,
          ),
          const SizedBox(height: 24),
          _SectionLabel(t.repsLabel),
          TextField(
            controller: _reps,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(hintText: t.repsHint),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          _Choices<String>(
            values: const ['6', '8', '10', '12', '15', '20'],
            selected: _reps.text.trim(),
            labelOf: (v) => v,
            onSelected: (v) => setState(() => _reps.text = v),
          ),
          const SizedBox(height: 4),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(t.pyramid),
            subtitle: Text(t.pyramidHint),
            value: _pyramid,
            onChanged: (v) => setState(() {
              _pyramid = v;
              if (v) {
                for (var i = 0; i < _sets; i++) {
                  if (_perSet[i].text.trim().isEmpty || !_base.isPyramid) {
                    _perSet[i].text = _reps.text.trim();
                  }
                }
              }
            }),
          ),
          if (_pyramid)
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (var i = 0; i < _sets; i++)
                  SizedBox(
                    width: 92,
                    child: TextField(
                      controller: _perSet[i],
                      textAlign: TextAlign.center,
                      decoration: InputDecoration(
                        labelText: t.setNumber(i + 1),
                        isDense: true,
                      ),
                    ),
                  ),
              ],
            ),
          const SizedBox(height: 24),
          _SectionLabel(t.restBetweenSets),
          _Stepper(
            value: formatRest(_rest),
            what: t.restWord,
            onMinus: _rest > 0
                ? () => setState(
                    () =>
                        _rest = (_rest - 15).clamp(0, Exercise.maxRestSeconds),
                  )
                : null,
            onPlus: _rest < Exercise.maxRestSeconds
                ? () => setState(
                    () =>
                        _rest = (_rest + 15).clamp(0, Exercise.maxRestSeconds),
                  )
                : null,
          ),
          const SizedBox(height: 8),
          _Choices<int>(
            values: const [30, 60, 90, 120, 180],
            selected: _rest,
            labelOf: formatRest,
            onSelected: (v) => setState(() => _rest = v),
          ),
          const SizedBox(height: 24),
          _SectionLabel(t.startingWeight),
          WeightStepper(
            kg: _weightKg,
            step: _weightStep,
            onChanged: (kg) => setState(() => _weightKg = kg),
          ),
          _Hint(t.startingWeightHint),
          const SizedBox(height: 16),
          _SectionLabel(t.weightIncrement),
          _Choices<double?>(
            values: const [null, ...Exercise.weightSteps],
            selected: _weightStep,
            labelOf: (v) => v == null ? t.auto : '${formatKg(v)} kg',
            onSelected: (v) => setState(() => _weightStep = v),
          ),
          _Hint(
            _weightStep == null
                ? t.autoIncrementHint
                : t.fixedIncrementHint(formatKg(_weightStep!)),
          ),
          const SizedBox(height: 28),
          Text(t.techniques, style: theme.textTheme.titleMedium),
          const SizedBox(height: 12),
          _SectionLabel(t.warmupSets),
          _Stepper(
            value: '$_warmups',
            what: t.warmupWord,
            onMinus: _warmups > 0 ? () => setState(() => _warmups--) : null,
            onPlus: _warmups < Exercise.maxWarmups
                ? () => setState(() => _warmups++)
                : null,
          ),
          _Hint(t.warmupSetsHint),
          const SizedBox(height: 16),
          _SectionLabel(t.dropSetsLabel),
          _Stepper(
            value: '$_drops',
            what: t.dropWord,
            onMinus: _drops > 0 ? () => setState(() => _drops--) : null,
            onPlus: _drops < Exercise.maxDrops
                ? () => setState(() => _drops++)
                : null,
          ),
          _Hint(t.dropSetsHint),
          const SizedBox(height: 16),
          _SectionLabel(t.tempoLabel),
          TextField(
            controller: _tempo,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(hintText: t.tempoHint),
          ),
          const SizedBox(height: 24),
          _SectionLabel(t.notesOptional),
          TextField(
            controller: _notes,
            minLines: 2,
            maxLines: 5,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(hintText: t.notesHint),
          ),
          const SizedBox(height: 32),
          FilledButton(onPressed: _save, child: Text(t.save)),
          if (_isNew) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.add),
              onPressed: () => _save(addAnother: true),
              label: Text(t.saveAndAddAnother),
            ),
          ],
        ],
      ),
    );
  }
}

/// Libreria degli esercizi: ricerca e gruppi muscolari.
class _LibrarySheet extends StatefulWidget {
  const _LibrarySheet();

  @override
  State<_LibrarySheet> createState() => _LibrarySheetState();
}

class _LibrarySheetState extends State<_LibrarySheet> {
  String _query = '';
  MuscleGroup? _group;

  @override
  Widget build(BuildContext context) {
    final t = S.of(context);
    final theme = Theme.of(context);
    final results = searchLibrary(_query, t.lang, group: _group);
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.8,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TextField(
                autofocus: false,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: t.searchExercise,
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
            ),
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  for (final g in [null, ...MuscleGroup.values])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(g == null ? t.allGroups : t.muscleName(g)),
                        selected: _group == g,
                        showCheckmark: false,
                        onSelected: (_) => setState(() => _group = g),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Expanded(
              child: results.isEmpty
                  ? Center(child: Text(t.noResults))
                  : ListView.builder(
                      itemCount: results.length,
                      itemBuilder: (context, i) {
                        final e = results[i];
                        return ListTile(
                          title: Text(e.name(t.lang)),
                          subtitle: Text(
                            t.muscleName(e.group),
                            style: theme.textTheme.bodySmall,
                          ),
                          onTap: () => Navigator.pop(context, e),
                        );
                      },
                    ),
            ),
          ],
        ),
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

class _Hint extends StatelessWidget {
  const _Hint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 6, left: 2),
      child: Text(
        text,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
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
    required this.onPicked,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final List<String> suggestions;
  final bool autofocus;
  final String? errorText;
  final VoidCallback onChanged;
  final ValueChanged<String> onPicked;

  @override
  Widget build(BuildContext context) {
    final t = S.of(context);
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
      onSelected: (v) {
        onPicked(v);
        onChanged();
      },
      fieldViewBuilder: (context, controller, focusNode, onSubmit) => TextField(
        controller: controller,
        focusNode: focusNode,
        autofocus: autofocus,
        textCapitalization: TextCapitalization.sentences,
        textInputAction: TextInputAction.next,
        style: Theme.of(context).textTheme.titleMedium,
        decoration: InputDecoration(
          labelText: t.exerciseName,
          hintText: t.exerciseNameHint,
          errorText: errorText,
        ),
        onChanged: (_) => onChanged(),
      ),
      optionsViewBuilder: (context, onSelected, options) => Align(
        alignment: Alignment.topLeft,
        child: Material(
          elevation: 6,
          color: Surfaces.fromContext(context).card,
          borderRadius: BorderRadius.circular(14),
          clipBehavior: Clip.antiAlias,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 280, maxWidth: 460),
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
    final t = S.of(context);
    final theme = Theme.of(context);
    return Row(
      children: [
        IconButton.filled(
          style: stepperButtonStyle(context),
          constraints: const BoxConstraints.tightFor(width: 52, height: 52),
          iconSize: 26,
          tooltip: t.less(what),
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
        IconButton.filled(
          style: stepperButtonStyle(context),
          constraints: const BoxConstraints.tightFor(width: 52, height: 52),
          iconSize: 26,
          tooltip: t.more2(what),
          onPressed: onPlus,
          icon: const Icon(Icons.add),
        ),
      ],
    );
  }
}

class _Choices<T> extends StatelessWidget {
  const _Choices({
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
