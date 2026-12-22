import 'dart:convert';
import 'dart:ui';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:share_plus/share_plus.dart';

import '../data/backup_file.dart';
import '../data/plan_file.dart';
import '../l10n/strings.dart';
import '../models/models.dart';

/// Esporta/importa una scheda come file .json.
///
/// - Web (PC): esportare scarica il file; importare apre la scelta file.
/// - iPhone: esportare apre il menu Condividi (AirDrop, File, WhatsApp...);
///   importare apre l'app File.
class FileTransfer {
  const FileTransfer();

  /// Ritorna false se l'utente ha annullato.
  Future<bool> exportPlan(WorkoutPlan plan, {Rect? shareOrigin}) => _export(
    PlanFile.fileNameFor(plan),
    PlanFile.encode(plan),
    plan.name,
    shareOrigin,
  );

  Future<bool> exportBackup(BackupData data, {Rect? shareOrigin}) {
    final now = DateTime.now();
    return _export(
      BackupFile.fileName(now),
      BackupFile.encode(data, now: now),
      S.current.backupSubject,
      shareOrigin,
    );
  }

  Future<bool> _export(
    String fileName,
    String content,
    String subject,
    Rect? shareOrigin,
  ) async {
    final bytes = Uint8List.fromList(utf8.encode(content));
    if (kIsWeb) {
      final uri = await FilePicker.saveFile(
        fileName: fileName,
        bytes: bytes,
        mimeType: 'application/json',
      );
      return uri != null;
    }
    final result = await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile.fromData(bytes, name: fileName, mimeType: 'application/json'),
        ],
        fileNameOverrides: [fileName],
        subject: subject,
        sharePositionOrigin: shareOrigin,
      ),
    );
    return result.status != ShareResultStatus.dismissed;
  }

  /// Condivide un'immagine PNG (riepilogo dell'allenamento): menu Condividi
  /// su iPhone e nei browser che lo permettono (Safari su iPhone), altrimenti
  /// la scarica. Ritorna false se l'utente ha annullato.
  Future<bool> shareImage(
    Uint8List png, {
    required String fileName,
    Rect? shareOrigin,
  }) async {
    final file = XFile.fromData(png, name: fileName, mimeType: 'image/png');
    try {
      final result = await SharePlus.instance.share(
        ShareParams(
          files: [file],
          fileNameOverrides: [fileName],
          sharePositionOrigin: shareOrigin,
        ),
      );
      if (result.status != ShareResultStatus.unavailable) {
        return result.status != ShareResultStatus.dismissed;
      }
    } catch (_) {
      if (!kIsWeb) rethrow;
    }
    // Browser senza menu Condividi (es. computer): si scarica.
    final uri = await FilePicker.saveFile(
      fileName: fileName,
      bytes: png,
      mimeType: 'image/png',
    );
    return uri != null;
  }

  /// Ritorna null se l'utente ha annullato; lancia [FormatException] se il
  /// file non è una scheda o un backup valido.
  Future<ImportedFile?> pickFile() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['json'],
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    final String text;
    try {
      text = utf8.decode(bytes);
    } on FormatException {
      throw FormatException(S.current.invalidPlanFile);
    }
    return BackupFile.decodeAny(text);
  }

  /// Legge un file arrivato da un'altra app (WhatsApp, AirDrop, File...).
  static ImportedFile decodeBytes(List<int> bytes) {
    final String text;
    try {
      text = utf8.decode(bytes);
    } on FormatException {
      throw FormatException(S.current.invalidPlanFile);
    }
    return BackupFile.decodeAny(text);
  }
}
