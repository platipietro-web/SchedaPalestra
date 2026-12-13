import 'dart:convert';

import 'package:archive/archive.dart';

import '../l10n/strings.dart';
import '../models/models.dart';
import 'plan_file.dart';

/// Link che contiene un'intera scheda, compressa, per i codici QR:
/// `schedapalestra://scheda?v=1&d=<zlib + base64url>`.
///
/// Inquadrato con la fotocamera dell'iPhone apre l'app e importa la scheda,
/// senza server né connessione.
class PlanLink {
  static const scheme = 'schedapalestra';
  static const host = 'scheda';
  static const version = 1;

  /// Oltre questa lunghezza il QR diventa troppo fitto per essere letto bene
  /// da uno schermo o da un foglio stampato.
  static const maxLength = 2300;

  static String encode(WorkoutPlan plan) {
    final json = jsonEncode(jsonDecode(PlanFile.encode(plan)));
    final packed = const ZLibEncoder().encodeBytes(utf8.encode(json), level: 9);
    final data = base64Url.encode(packed).replaceAll('=', '');
    return '$scheme://$host?v=$version&d=$data';
  }

  static bool fitsInQr(String link) => link.length <= maxLength;

  static bool isPlanLink(Uri uri) => uri.scheme == scheme && uri.host == host;

  /// Lancia [FormatException] con un messaggio leggibile se il link non è
  /// una scheda valida.
  static WorkoutPlan decode(Uri uri) {
    final s = S.current;
    if (!isPlanLink(uri)) throw FormatException(s.invalidPlanLink);
    final v = int.tryParse(uri.queryParameters['v'] ?? '');
    if (v == null) throw FormatException(s.invalidPlanLink);
    if (v > version) throw FormatException(s.planFromNewerApp);
    final data = uri.queryParameters['d'];
    if (data == null || data.isEmpty) throw FormatException(s.invalidPlanLink);
    final String json;
    try {
      final padded = data.padRight((data.length + 3) ~/ 4 * 4, '=');
      json = utf8.decode(
        const ZLibDecoder().decodeBytes(base64Url.decode(padded)),
      );
      jsonDecode(json);
    } catch (_) {
      throw FormatException(s.invalidPlanLink);
    }
    try {
      return PlanFile.decode(json);
    } on FormatException catch (e) {
      if (e.message == s.planFromNewerApp) rethrow;
      throw FormatException(s.invalidPlanLink);
    }
  }
}
