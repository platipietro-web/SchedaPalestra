import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../app_scope.dart';
import '../data/plan_text_parser.dart';
import '../l10n/strings.dart';
import '../models/models.dart';
import '../services/text_recognition.dart';
import 'common.dart';
import 'exercise_editor.dart';
import 'pro_screen.dart';

/// La lettura delle foto c'è solo sull'iPhone.
bool get photoImportAvailable => TextRecognition.isSupported;

/// Foto della scheda di carta → scheda nell'app.
///
/// La prima scheda da foto è gratis, poi fa parte di Pro. Il testo viene
/// letto sul telefono; prima di salvare l'utente controlla tutto.
Future<void> startPhotoImport(BuildContext context) async {
  final scope = AppScope.of(context);
  final t = S.of(context);
  if (!scope.pro.isPro && scope.state.freePhotoImportUsed) {
    if (!await requirePro(context, ProReason.photo) || !context.mounted) return;
  }

  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    showDragHandle: true,
    builder: (sheet) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
              child: Text(
                t.photoImportTitle,
                style: Theme.of(sheet).textTheme.titleLarge,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                t.photoTips,
                style: Theme.of(sheet).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(sheet).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            if (!scope.pro.isPro)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Row(
                  children: [
                    const ProBadge(),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        t.firstPhotoFree,
                        style: Theme.of(sheet).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(t.takePhoto),
              onTap: () => Navigator.pop(sheet, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(t.chooseFromPhotos),
              subtitle: Text(t.chooseFromPhotosSubtitle),
              onTap: () => Navigator.pop(sheet, ImageSource.gallery),
            ),
          ],
        ),
      ),
    ),
  );
  if (source == null || !context.mounted) return;

  final picker = ImagePicker();
  final List<XFile> photos;
  try {
    if (source == ImageSource.camera) {
      final photo = await picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 3000,
        maxHeight: 3000,
        imageQuality: 92,
      );
      photos = [?photo];
    } else {
      photos = await picker.pickMultiImage(
        maxWidth: 3000,
        maxHeight: 3000,
        imageQuality: 92,
        limit: 5,
      );
    }
  } on PlatformException {
    if (context.mounted) showMessage(context, t.photoAccessDenied);
    return;
  }
  if (photos.isEmpty || !context.mounted) return;

  final lines = await _recognize(context, photos);
  if (lines == null || !context.mounted) return;
  final parsed = parsePlanText(lines);
  if (parsed.exerciseCount == 0) {
    await showDialog<void>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(t.noExercisesFoundTitle),
        content: Text(t.noExercisesFoundMessage),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(dialog),
            child: Text(t.ok),
          ),
        ],
      ),
    );
    return;
  }
  await Navigator.push<void>(
    context,
    MaterialPageRoute(
      builder: (_) => PhotoReviewScreen(parsed: parsed, photos: photos),
    ),
  );
}

/// Legge il testo di tutte le foto, mostrando un'attesa. Null se fallisce.
Future<List<String>?> _recognize(
  BuildContext context,
  List<XFile> photos,
) async {
  final t = S.of(context);
  final languages = t.isItalian ? ['it-IT', 'en-US'] : ['en-US', 'it-IT'];
  final navigator = Navigator.of(context, rootNavigator: true);
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialog) => PopScope(
      canPop: false,
      child: AlertDialog(
        content: Row(
          children: [
            const SizedBox.square(
              dimension: 28,
              child: CircularProgressIndicator(strokeWidth: 3),
            ),
            const SizedBox(width: 20),
            Expanded(child: Text(t.readingPlan)),
          ],
        ),
      ),
    ),
  );
  try {
    final lines = <String>[];
    for (final photo in photos) {
      final boxes = await TextRecognition.recognize(
        photo.path,
        languages: languages,
      );
      lines.addAll(groupIntoLines(boxes));
    }
    return lines;
  } catch (e) {
    if (context.mounted) showMessage(context, t.photoReadFailed);
    return null;
  } finally {
    navigator.pop();
  }
}

// =============================================================================
// Revisione

class PhotoReviewScreen extends StatefulWidget {
  const PhotoReviewScreen({
    super.key,
    required this.parsed,
    required this.photos,
  });

  final ParsedPlan parsed;
  final List<XFile> photos;

  @override
  State<PhotoReviewScreen> createState() => _PhotoReviewScreenState();
}

class _PhotoReviewScreenState extends State<PhotoReviewScreen> {
  late final List<ParsedDay> _days = [
    for (final d in widget.parsed.days) ParsedDay(d.name, [...d.exercises]),
  ];
  late final List<String> _unrecognized = [...widget.parsed.unrecognized];
  late final _name = TextEditingController(
    text: widget.parsed.title ?? S.current.planFromPhotoName,
  );

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  int get _count => _days.fold(0, (n, d) => n + d.exercises.length);

  Iterable<String> get _knownNames =>
      _days.expand((d) => d.exercises).map((e) => e.name);

  Future<void> _edit(ParsedDay day, int index) async {
    final result = await showExerciseEditor(
      context,
      initial: day.exercises[index],
      knownNames: _knownNames,
    );
    if (result == null || !mounted) return;
    setState(() => day.exercises[index] = result.exercise);
    if (result.addAnother) await _add(day, at: index + 1);
  }

  Future<void> _add(ParsedDay day, {int? at, String name = ''}) async {
    var position = at ?? day.exercises.length;
    var initial = Exercise(id: newId(), name: name);
    while (mounted) {
      final result = await showExerciseEditor(
        context,
        initial: initial,
        knownNames: _knownNames,
      );
      if (result == null || !mounted) return;
      setState(() => day.exercises.insert(position++, result.exercise));
      if (!result.addAnother) return;
      initial = Exercise(id: newId(), name: '');
    }
  }

  Future<void> _addUnrecognized(String line) async {
    if (_days.isEmpty) {
      setState(() => _days.add(ParsedDay(S.current.dayDefaultName('A'))));
    }
    final day = _days.last;
    final before = day.exercises.length;
    await _add(day, name: line.replaceAll(RegExp(r'\s{2,}'), ' ').trim());
    if (mounted && day.exercises.length > before) {
      setState(() => _unrecognized.remove(line));
    }
  }

  Future<void> _renameDay(ParsedDay day) async {
    final name = await showTextDialog(
      context,
      title: S.of(context).renameDay,
      initial: day.name,
    );
    if (name != null && mounted) setState(() => day.name = name);
  }

  Future<void> _create() async {
    final t = S.of(context);
    final scope = AppScope.of(context);
    final name = _name.text.trim().isEmpty
        ? t.planFromPhotoName
        : _name.text.trim();
    if (!await canAddPlan(context) || !mounted) return;
    final plan = WorkoutPlan(
      id: newId(),
      name: name,
      updatedAt: DateTime.now(),
      days: [
        for (final d in _days)
          if (d.exercises.isNotEmpty)
            WorkoutDay(
              id: newId(),
              name: d.name,
              exercises: [
                for (final (i, e) in d.exercises.indexed)
                  // L'ultimo esercizio del giorno non può essere legato al successivo.
                  i == d.exercises.length - 1 && e.supersetNext
                      ? e.copyWith(supersetNext: false)
                      : e,
              ],
            ),
      ],
    );
    scope.state.addPlan(plan);
    if (!scope.pro.isPro) scope.state.markFreePhotoImportUsed();
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).popUntil((r) => r.isFirst);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(t.planCreated(name))));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final t = S.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(t.checkPlan)),
      body: ResponsiveBody(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            Card(
              color: scheme.secondaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.auto_awesome,
                      color: scheme.onSecondaryContainer,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        t.photoReadSummary(_count, _days.length),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSecondaryContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (widget.photos.isNotEmpty) ...[
              const SizedBox(height: 12),
              SizedBox(
                height: 84,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: widget.photos.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, i) =>
                      _PhotoThumb(photo: widget.photos[i]),
                ),
              ),
            ],
            const SizedBox(height: 16),
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: t.planName,
                border: const OutlineInputBorder(),
              ),
            ),
            for (final day in _days) ...[
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => _renameDay(day),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 6,
                          horizontal: 4,
                        ),
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                day.name,
                                style: theme.textTheme.titleMedium,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Icon(
                              Icons.edit_outlined,
                              size: 18,
                              color: scheme.outline,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: t.delete,
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => setState(() => _days.remove(day)),
                  ),
                ],
              ),
              Card(
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    for (final (i, e) in day.exercises.indexed) ...[
                      if (i > 0) const Divider(height: 1),
                      ListTile(
                        contentPadding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
                        title: Text(e.name),
                        subtitle: Text(_summary(e)),
                        onTap: () => _edit(day, i),
                        trailing: IconButton(
                          tooltip: t.delete,
                          icon: const Icon(Icons.close),
                          onPressed: () =>
                              setState(() => day.exercises.removeAt(i)),
                        ),
                      ),
                      if (e.supersetNext && i < day.exercises.length - 1)
                        Padding(
                          padding: const EdgeInsets.only(left: 16, bottom: 4),
                          child: Row(
                            children: [
                              Icon(
                                Icons.link,
                                size: 16,
                                color: scheme.tertiary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                t.superset,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: scheme.tertiary,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                    if (day.exercises.isNotEmpty) const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.add),
                      title: Text(t.addExercise),
                      onTap: () => _add(day),
                    ),
                  ],
                ),
              ),
            ],
            if (_unrecognized.isNotEmpty) ...[
              const SizedBox(height: 24),
              Text(t.unrecognizedLines, style: theme.textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(
                t.unrecognizedHint,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              Card(
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    for (final (i, line) in _unrecognized.indexed) ...[
                      if (i > 0) const Divider(height: 1),
                      ListTile(
                        contentPadding: const EdgeInsets.fromLTRB(16, 0, 4, 0),
                        leading: Icon(
                          Icons.add_circle_outline,
                          color: scheme.primary,
                        ),
                        title: Text(line, style: theme.textTheme.bodyMedium),
                        onTap: () => _addUnrecognized(line),
                        trailing: IconButton(
                          tooltip: t.ignore,
                          icon: const Icon(Icons.close),
                          onPressed: () =>
                              setState(() => _unrecognized.remove(line)),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                icon: const Icon(Icons.check),
                label: Text(t.createPlanWithCount(_count)),
                onPressed: _count == 0 ? null : _create,
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _summary(Exercise e) => [
    formatScheme(e),
    '${S.current.restShort} ${formatRest(e.restSeconds)}',
    if (e.weightKg != null) formatWeight(e.weightKg),
    if (e.warmupSets > 0) S.current.warmupsBadge(e.warmupSets),
    if (e.dropSets > 0) S.current.dropsBadge(e.dropSets),
    if (e.notes.isNotEmpty) e.notes,
  ].join(' · ');
}

class _PhotoThumb extends StatefulWidget {
  const _PhotoThumb({required this.photo});

  final XFile photo;

  @override
  State<_PhotoThumb> createState() => _PhotoThumbState();
}

class _PhotoThumbState extends State<_PhotoThumb> {
  late final Future<Uint8List> _bytes = widget.photo.readAsBytes();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List>(
      future: _bytes,
      builder: (context, snap) {
        final bytes = snap.data;
        return ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            width: 84,
            height: 84,
            child: bytes == null
                ? ColoredBox(
                    color: Theme.of(context)
                        .colorScheme
                        .surfaceContainerHighest,
                  )
                : InkWell(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        fullscreenDialog: true,
                        builder: (_) => Scaffold(
                          backgroundColor: Colors.black,
                          appBar: AppBar(
                            backgroundColor: Colors.black,
                            foregroundColor: Colors.white,
                          ),
                          body: InteractiveViewer(
                            maxScale: 6,
                            child: Center(child: Image.memory(bytes)),
                          ),
                        ),
                      ),
                    ),
                    child: Image.memory(
                      bytes,
                      fit: BoxFit.cover,
                      cacheWidth: 250,
                    ),
                  ),
          ),
        );
      },
    );
  }
}
