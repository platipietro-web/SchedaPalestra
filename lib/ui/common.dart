import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../data/backup_file.dart';
import 'pro_screen.dart';
import '../models/models.dart';

/// Limita la larghezza del contenuto: sul PC l'app non si "stira" a tutto
/// schermo.
class ResponsiveBody extends StatelessWidget {
  const ResponsiveBody({super.key, required this.child, this.maxWidth = 720});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

/// Testo con icone al posto dei segnaposto, es. "Trascina {drag} per
/// riordinare": mostra la stessa icona del pulsante a cui ci si riferisce.
class IconText extends StatelessWidget {
  const IconText(this.text, {super.key, this.style, this.textAlign});

  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;

  static const _icons = {
    'menu': (Icons.more_vert, 'tre puntini'),
    'drag': (Icons.drag_handle, 'maniglia'),
  };

  @override
  Widget build(BuildContext context) {
    final effective = DefaultTextStyle.of(context).style.merge(style);
    final spans = <InlineSpan>[];
    var last = 0;
    for (final m in RegExp(r'\{(\w+)\}').allMatches(text)) {
      final icon = _icons[m.group(1)];
      if (icon == null) continue;
      if (m.start > last) spans.add(TextSpan(text: text.substring(last, m.start)));
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Icon(
            icon.$1,
            size: (effective.fontSize ?? 14) * 1.3,
            color: effective.color,
            semanticLabel: icon.$2,
          ),
        ),
      );
      last = m.end;
    }
    if (last < text.length) spans.add(TextSpan(text: text.substring(last)));
    return Text.rich(TextSpan(children: spans), style: style, textAlign: textAlign);
  }
}

/// Dialogo con un campo di testo (nuovo nome, rinomina...).
Future<String?> showTextDialog(
  BuildContext context, {
  required String title,
  String initial = '',
  String label = 'Nome',
  String hint = '',
  String confirm = 'Salva',
}) {
  return showDialog<String>(
    context: context,
    builder: (context) => _TextDialog(
      title: title,
      initial: initial,
      label: label,
      hint: hint,
      confirm: confirm,
    ),
  );
}

class _TextDialog extends StatefulWidget {
  const _TextDialog({
    required this.title,
    required this.initial,
    required this.label,
    required this.hint,
    required this.confirm,
  });

  final String title, initial, label, hint, confirm;

  @override
  State<_TextDialog> createState() => _TextDialogState();
}

class _TextDialogState extends State<_TextDialog> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final value = _controller.text.trim();
    if (value.isNotEmpty) Navigator.pop(context, value);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          labelText: widget.label,
          hintText: widget.hint.isEmpty ? null : widget.hint,
        ),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annulla'),
        ),
        ListenableBuilder(
          listenable: _controller,
          builder: (context, _) => FilledButton(
            onPressed: _controller.text.trim().isEmpty ? null : _submit,
            child: Text(widget.confirm),
          ),
        ),
      ],
    );
  }
}

Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirm = 'Elimina',
  bool destructive = true,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) {
      final scheme = Theme.of(context).colorScheme;
      return AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annulla'),
          ),
          FilledButton(
            style: destructive
                ? FilledButton.styleFrom(
                    backgroundColor: scheme.error,
                    foregroundColor: scheme.onError,
                  )
                : null,
            onPressed: () => Navigator.pop(context, true),
            child: Text(confirm),
          ),
        ],
      );
    },
  );
  return result ?? false;
}

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Posizione di un widget sullo schermo (per il menu Condividi su iPad/Mac).
Rect? originOf(BuildContext context) {
  final box = context.findRenderObject() as RenderBox?;
  if (box == null || !box.hasSize) return null;
  return box.localToGlobal(Offset.zero) & box.size;
}

Future<void> exportPlanFlow(BuildContext context, WorkoutPlan plan) async {
  final scope = AppScope.of(context);
  final origin = originOf(context);
  try {
    await scope.files.exportPlan(plan, shareOrigin: origin);
  } catch (e) {
    if (context.mounted) showMessage(context, 'Esportazione non riuscita: $e');
  }
}

Future<void> exportBackupFlow(BuildContext context) async {
  final scope = AppScope.of(context);
  final origin = originOf(context);
  try {
    await scope.files.exportBackup(scope.state.backup(), shareOrigin: origin);
  } catch (e) {
    if (context.mounted) showMessage(context, 'Backup non riuscito: $e');
  }
}

/// Importa da file una scheda singola o un backup completo.
/// Ritorna true se qualcosa è stato importato.
Future<bool> importFromFileFlow(BuildContext context) async {
  final scope = AppScope.of(context);
  final ImportedFile? file;
  try {
    file = await scope.files.pickFile();
  } on FormatException catch (e) {
    if (context.mounted) showMessage(context, e.message);
    return false;
  } catch (e) {
    if (context.mounted) showMessage(context, 'Impossibile leggere il file: $e');
    return false;
  }
  if (file == null || !context.mounted) return false;
  switch (file) {
    case ImportedPlan(:final plan):
      return await _importPlan(context, plan) != null;
    case ImportedBackup(:final data):
      final ok = await showConfirmDialog(
        context,
        title: 'Ripristinare il backup?',
        message:
            'Il backup contiene ${data.plans.length} schede e '
            '${data.history.length} allenamenti. Verranno aggiunti quelli che '
            'mancano: niente di quello che hai già viene cancellato.',
        confirm: 'Ripristina',
        destructive: false,
      );
      if (!ok || !context.mounted) return false;
      final r = scope.state.mergeBackup(data);
      final parts = [
        if (r.newPlans > 0) '${r.newPlans} schede nuove',
        if (r.updatedPlans > 0) '${r.updatedPlans} schede aggiornate',
        if (r.newWorkouts > 0) '${r.newWorkouts} allenamenti',
      ];
      showMessage(
        context,
        parts.isEmpty
            ? 'Avevi già tutto: niente da aggiungere'
            : 'Backup ripristinato: ${parts.join(', ')}',
      );
      return parts.isNotEmpty;
  }
}

/// Se la scheda esiste già (stesso file importato prima), chiede se
/// sostituirla o aggiungerla come copia.
Future<WorkoutPlan?> _importPlan(BuildContext context, WorkoutPlan plan) async {
  final scope = AppScope.of(context);
  final existing = scope.state.planById(plan.id);
  var replace = false;
  if (existing != null) {
    final choice = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Scheda già presente'),
        content: Text(
          'Hai già la scheda "${existing.name}". Vuoi sostituirla con quella '
          'del file o tenerle entrambe?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annulla'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Tienile entrambe'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sostituisci'),
          ),
        ],
      ),
    );
    if (choice == null) return null;
    replace = choice;
  }
  // Aggiornare una scheda che c'è già è sempre gratis; aggiungerne una nuova
  // rientra nel limite della versione gratuita.
  if (!replace && context.mounted && !await canAddPlan(context)) return null;
  if (!context.mounted) return null;
  final imported = scope.state.importPlan(plan, replaceExisting: replace);
  if (context.mounted) {
    showMessage(context, 'Scheda "${imported.name}" importata');
  }
  return imported;
}

/// Prossima lettera libera per un nuovo giorno: "A", "B", "C"...
String nextDayLetter(WorkoutPlan plan) {
  const letters = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
  final n = plan.days.length;
  return n < letters.length ? letters[n] : '${n + 1}';
}
