import 'dart:convert';

import '../models/models.dart';

/// Formato del file di scambio di una scheda (.json), es. per passarla dal
/// PC al telefono o da un personal trainer a un cliente.
class PlanFile {
  static const String format = 'scheda-palestra';

  /// 2: peso numerico ('pesoKg'). I file della versione 1 si leggono ancora.
  static const int version = 2;

  static String encode(WorkoutPlan plan) {
    return const JsonEncoder.withIndent('  ').convert({
      'formato': format,
      'versione': version,
      'scheda': plan.toJson(),
    });
  }

  /// Legge il contenuto di un file. Lancia [FormatException] con un messaggio
  /// leggibile dall'utente se il file non è una scheda valida.
  static WorkoutPlan decode(String content) {
    final Object? root;
    try {
      root = jsonDecode(content);
    } on FormatException {
      throw const FormatException('Il file non è una scheda valida.');
    }
    if (root is! Map || root['formato'] != format) {
      throw const FormatException(
        'Il file non è una scheda di Scheda Palestra.',
      );
    }
    final v = root['versione'];
    if (v is! int || v > version) {
      throw const FormatException(
        'Questa scheda è stata creata con una versione più recente '
        "dell'app. Aggiorna l'app e riprova.",
      );
    }
    final scheda = root['scheda'];
    if (scheda is! Map) {
      throw const FormatException('Il file non contiene una scheda.');
    }
    try {
      return WorkoutPlan.fromJson(
        scheda.map((k, v) => MapEntry(k.toString(), v)),
      );
    } on FormatException catch (e) {
      throw FormatException('Scheda non valida: ${e.message}.');
    } on TypeError {
      throw const FormatException('Scheda non valida o danneggiata.');
    }
  }

  /// Nome file leggibile, es. "Forza 2026" → "scheda-forza-2026.json".
  static String fileNameFor(WorkoutPlan plan) {
    const accents = {
      'à': 'a', 'á': 'a', 'è': 'e', 'é': 'e', 'ì': 'i', 'í': 'i',
      'ò': 'o', 'ó': 'o', 'ù': 'u', 'ú': 'u',
    };
    var slug = plan.name.toLowerCase().split('').map((c) => accents[c] ?? c).join();
    slug = slug
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    if (slug.length > 40) slug = slug.substring(0, 40);
    if (slug.isEmpty) return 'scheda.json';
    return slug.startsWith('scheda') ? '$slug.json' : 'scheda-$slug.json';
  }
}
