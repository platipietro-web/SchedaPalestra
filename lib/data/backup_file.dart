import 'dart:convert';

import '../models/models.dart';
import 'plan_file.dart';

/// Backup completo: tutte le schede e lo storico degli allenamenti.
/// Serve per passare tutto a un nuovo telefono o al PC, e come copia di
/// sicurezza (i dati dell'app restano solo sul dispositivo).
class BackupData {
  const BackupData({required this.plans, required this.history, this.activePlanId});

  final List<WorkoutPlan> plans;
  final List<WorkoutLog> history;
  final String? activePlanId;
}

/// Contenuto di un file importato: una scheda singola o un backup.
sealed class ImportedFile {
  const ImportedFile();
}

class ImportedPlan extends ImportedFile {
  const ImportedPlan(this.plan);
  final WorkoutPlan plan;
}

class ImportedBackup extends ImportedFile {
  const ImportedBackup(this.data);
  final BackupData data;
}

class BackupFile {
  static const String format = 'scheda-palestra-backup';
  static const int version = 1;

  static String encode(BackupData data, {required DateTime now}) {
    return const JsonEncoder.withIndent('  ').convert({
      'formato': format,
      'versione': version,
      'creatoIl': now.toUtc().toIso8601String(),
      'schedaAttiva': data.activePlanId,
      'schede': data.plans.map((p) => p.toJson()).toList(),
      'storico': data.history.map((w) => w.toJson()).toList(),
    });
  }

  static String fileName(DateTime now) =>
      'backup-scheda-palestra-${now.year}-${now.month.toString().padLeft(2, '0')}-'
      '${now.day.toString().padLeft(2, '0')}.json';

  /// Riconosce scheda singola o backup. Lancia [FormatException] con un
  /// messaggio per l'utente se il file non è valido.
  static ImportedFile decodeAny(String content) {
    final Object? root;
    try {
      root = jsonDecode(content);
    } on FormatException {
      throw const FormatException('Il file non è una scheda né un backup valido.');
    }
    if (root is Map && root['formato'] == format) return ImportedBackup(_decode(root));
    return ImportedPlan(PlanFile.decode(content));
  }

  static BackupData _decode(Map root) {
    final v = root['versione'];
    if (v is! int || v > version) {
      throw const FormatException(
        "Questo backup è stato creato con una versione più recente dell'app. "
        "Aggiorna l'app e riprova.",
      );
    }
    try {
      Map<String, dynamic> m(Object? o) =>
          (o as Map).map((k, v) => MapEntry(k.toString(), v));
      return BackupData(
        plans: [for (final p in (root['schede'] as List? ?? const [])) WorkoutPlan.fromJson(m(p))],
        history: [
          for (final w in (root['storico'] as List? ?? const [])) WorkoutLog.fromJson(m(w)),
        ],
        activePlanId: root['schedaAttiva']?.toString(),
      );
    } on FormatException catch (e) {
      throw FormatException('Backup non valido: ${e.message}.');
    } on TypeError {
      throw const FormatException('Backup non valido o danneggiato.');
    }
  }
}
