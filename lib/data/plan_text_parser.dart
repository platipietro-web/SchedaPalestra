import '../l10n/strings.dart';
import '../models/models.dart';
import 'exercise_library.dart';

/// Un pezzo di testo riconosciuto in una foto, con il suo riquadro in
/// coordinate normalizzate (0–1, origine in alto a sinistra).
class TextBox {
  const TextBox(this.text, this.x, this.y, this.width, this.height);

  final String text;
  final double x;
  final double y;
  final double width;
  final double height;

  double get centerY => y + height / 2;
}

/// Ricompone le righe di una tabella: i pezzi alla stessa altezza diventano
/// una riga, da sinistra a destra (le colonne sono separate da due spazi).
List<String> groupIntoLines(List<TextBox> boxes) {
  final sorted = [...boxes.where((b) => b.text.trim().isNotEmpty)]
    ..sort((a, b) => a.centerY.compareTo(b.centerY));
  final rows = <List<TextBox>>[];
  for (final box in sorted) {
    final row = rows.lastOrNull;
    if (row != null) {
      final top = row.map((b) => b.y).reduce((a, b) => a < b ? a : b);
      final bottom = row
          .map((b) => b.y + b.height)
          .reduce((a, b) => a > b ? a : b);
      final overlap =
          (bottom < box.y + box.height ? bottom : box.y + box.height) -
          (top > box.y ? top : box.y);
      final minHeight = box.height < bottom - top ? box.height : bottom - top;
      if (overlap > minHeight * 0.5) {
        row.add(box);
        continue;
      }
    }
    rows.add([box]);
  }
  return [
    for (final row in rows)
      (row..sort((a, b) => a.x.compareTo(b.x)))
          .map((b) => b.text.trim())
          .join('  '),
  ];
}

/// Un giorno letto dalla foto.
class ParsedDay {
  ParsedDay(this.name, [List<Exercise>? exercises])
    : exercises = exercises ?? [];

  String name;
  final List<Exercise> exercises;
}

/// Risultato della lettura: giorni con esercizi e righe non capite (che
/// l'utente può aggiungere a mano nella revisione).
class ParsedPlan {
  ParsedPlan(this.days, this.unrecognized, {this.title});

  final List<ParsedDay> days;
  final List<String> unrecognized;

  /// Titolo trovato in cima alla scheda (es. "Scheda massa"), se c'è.
  final String? title;

  int get exerciseCount => days.fold(0, (n, d) => n + d.exercises.length);
}

// -----------------------------------------------------------------------------
// Espressioni

const _repsUnit =
    r'''(?:\s*(?:"|s\b|sec\b|secondi\b|seconds\b|min\b|minuti\b|minutes\b))?''';

/// 4x10, 4 x 8-10, 4x12/10/8/6, 3x30", 3xmax.
final _schemeX = RegExp(
  r'(?<![\d.,])(\d{1,2})\s*x\s*(max|\d{1,3}(?:\s*[-/]\s*\d{1,3})*)' + _repsUnit,
  caseSensitive: false,
);

/// 4 serie da 10, 4 serie x 10, 3 sets of 12.
final _schemeWords = RegExp(
  r'(?<![\d.,])(\d{1,2})\s*(?:serie|sets?)\s*(?:da|di|x|of)?\s*(max|\d{1,3}(?:\s*[-/]\s*\d{1,3})*)' +
      _repsUnit,
  caseSensitive: false,
);

/// Recupero esplicito: rec 90", recupero 2', rest 60 s, rec: 1'30".
final _restKeyword = RegExp(
  r'''\b(?:rec(?:upero)?|rest|riposo|pausa)\.?\s*:?\s*(\d+(?:[.,]\d+)?)\s*(?:(')\s*(?:(\d{1,2})\s*"?)?|(min\b|m\b|"|s\b|sec\b))?''',
  caseSensitive: false,
);

/// Recupero senza parola chiave: 90", 1'30", 2', 60 sec, 1,5 min.
final _restBare = RegExp(
  r'''(?<![\d.,x])(\d+(?:[.,]\d+)?)\s*(?:(')\s*(?:(\d{1,2})\s*")?|("|sec\b|s\b|min\b))''',
  caseSensitive: false,
);

final _weight = RegExp(r'(\d+(?:[.,]\d+)?)\s*kg\b', caseSensitive: false);

final _drop = RegExp(
  r'(?:\+\s*)?(\d)?\s*(?:drop(?:\s*-?\s*set)?|stripping)\b',
  caseSensitive: false,
);

final _warmup = RegExp(
  r'(\d)?\s*(?:serie\s*(?:di\s*)?)?(?:riscaldamento|warm\s*-?\s*up|attivazione)\b',
  caseSensitive: false,
);

final _tempo = RegExp(
  r'\b(?:tempo|tut)\s*:?\s*(\d(?:\s*[-/]?\s*\d){2,3})',
  caseSensitive: false,
);

/// "A1 Panca...", "B2) Croci..." (notazione delle superserie).
final _pairPrefix = RegExp(r'^([A-H])([1-9])\s*[.):-]?\s+');

final _supersetPrefix = RegExp(
  r'^(?:\+|&|ss\b|superserie\b|superset\b|in\s+superserie\b)\s*(?:con\s+)?',
  caseSensitive: false,
);

final _enumeration = RegExp(r'^\s*(?:\d{1,2}\s*[.)]|[-•·*–—>]|\(\d{1,2}\))\s*');

final _dayKeyword = RegExp(
  r'^(?:giorno|giornata|day|allenamento|workout|seduta|sessione|session)\b\s*([a-z0-9]{1,2}\b)?',
  caseSensitive: false,
);

/// "Scheda massa", "Programma di Mario": il titolo della scheda.
final _planTitle = RegExp(
  r'^(?:scheda|programma|piano|plan|program|routine)\b',
  caseSensitive: false,
);

final _weekday = RegExp(
  r'^(?:luned[iì]|marted[iì]|mercoled[iì]|gioved[iì]|venerd[iì]|sabato|domenica|monday|tuesday|wednesday|thursday|friday|saturday|sunday)(?![A-Za-zÀ-ÿ])',
  caseSensitive: false,
);

/// "A", "B - Petto e tricipiti", "C: gambe".
final _letterDay = RegExp(r'^([A-F])(?:\s*[-–—:.)]\s*(.*))?$');

const _headerWords = {
  'esercizio',
  'esercizi',
  'serie',
  'ripetizioni',
  'rip',
  'reps',
  'recupero',
  'rec',
  'carico',
  'kg',
  'peso',
  'note',
  'exercise',
  'exercises',
  'sets',
  'set',
  'rest',
  'weight',
  'notes',
  'tempo',
  'load',
  'x',
};

const _noiseWords = {
  'rec',
  'recupero',
  'rip',
  'ripetizioni',
  'reps',
  'rep',
  'serie',
  'sets',
  'set',
  'kg',
  'rest',
  'x',
  'da',
  'di',
  'of',
  'con',
  'e',
  'and',
  'tempo',
};

// -----------------------------------------------------------------------------
// Lettura

/// Trasforma le righe lette da una foto in una scheda.
///
/// Riconosce i giorni ("Giorno A", "Lunedì", "B - Gambe"), gli esercizi con
/// serie × ripetizioni (anche piramidali e a tempo), recupero, peso,
/// riscaldamento, drop set e superserie ("A1/A2" o "+").
ParsedPlan parsePlanText(List<String> rawLines) {
  final s = S.current;
  final lines = _mergeSplitRows([
    for (final l in rawLines)
      if (_normalize(l).isNotEmpty) _normalize(l),
  ]);
  final days = <ParsedDay>[];
  final unrecognized = <String>[];
  String? title;
  String? lastPair;

  ParsedDay currentDay() {
    if (days.isEmpty) {
      days.add(ParsedDay(s.dayDefaultName(_letter(0))));
    }
    return days.last;
  }

  for (final line in lines) {
    if (_isTableHeader(line)) continue;
    if (title == null &&
        days.isEmpty &&
        _planTitle.hasMatch(line) &&
        _findScheme(line) == null) {
      title = _prettyTitle(line);
      continue;
    }
    final header = _dayHeader(line);
    if (header != null) {
      // Un titolo subito dopo un altro titolo vuoto lo completa (es. "GIORNO A"
      // e poi "PETTO E TRICIPITI").
      final last = days.lastOrNull;
      if (last != null &&
          last.exercises.isEmpty &&
          !_dayKeyword.hasMatch(header) &&
          !_weekday.hasMatch(header) &&
          !_letterDay.hasMatch(header)) {
        last.name = '${last.name} – $header';
      } else {
        days.add(ParsedDay(header));
      }
      lastPair = null;
      continue;
    }

    var text = line;
    var linkPrevious = false;
    final pair = _pairPrefix.firstMatch(text);
    if (pair != null) {
      final letter = pair.group(1)!;
      linkPrevious = lastPair == letter;
      lastPair = letter;
      text = text.substring(pair.end);
    } else {
      lastPair = null;
      final ss = _supersetPrefix.firstMatch(text);
      if (ss != null) {
        linkPrevious = true;
        text = text.substring(ss.end);
      }
    }

    final parsed = _parseExercise(text);
    if (parsed == null) {
      if (_letters(line) >= 3) unrecognized.add(line);
      continue;
    }
    final day = currentDay();
    if (linkPrevious && day.exercises.isNotEmpty) {
      final i = day.exercises.length - 1;
      day.exercises[i] = day.exercises[i].copyWith(supersetNext: true);
    }
    day.exercises.addAll(parsed);
  }

  final kept = days.where((d) => d.exercises.isNotEmpty).toList();
  return ParsedPlan(kept, unrecognized, title: title);
}

String _letter(int i) => String.fromCharCode(65 + i % 26);

String _normalize(String raw) {
  var s = raw
      .replaceAll(RegExp('[’‘′´`]'), "'")
      .replaceAll(RegExp('[″“”„]'), '"')
      .replaceAll("''", '"')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  // 4×10, 4X10, 4*10 → 4x10 (anche con spazi).
  s = s.replaceAllMapped(
    RegExp(r'(\d)\s*[xX×✕✖*]\s*(\d|max\b)', caseSensitive: false),
    (m) => '${m[1]}x${m[2]}',
  );
  // Le "o" lette al posto dello zero dentro i numeri: 1o → 10.
  s = s.replaceAllMapped(RegExp(r'(\d)[oO](?=\b|\d|")'), (m) => '${m[1]}0');
  return s;
}

int _letters(String s) => RegExp(r'[A-Za-zÀ-ÿ]').allMatches(s).length;

bool _isTableHeader(String line) {
  final words = line
      .toLowerCase()
      .split(RegExp(r'[^a-zà-ÿ]+'))
      .where((w) => w.isNotEmpty)
      .toList();
  return words.length >= 2 && words.every(_headerWords.contains);
}

/// Il titolo del giorno, o null se la riga non lo è.
String? _dayHeader(String line) {
  if (_findScheme(line) != null) return null;
  final digits = RegExp(r'\d').allMatches(line).length;
  if (_dayKeyword.hasMatch(line) || _weekday.hasMatch(line)) {
    return digits <= 2 ? _prettyTitle(line) : null;
  }
  final letter = _letterDay.firstMatch(line);
  if (letter != null && digits == 0) return _prettyTitle(line);
  if (digits > 0 || _letters(line) < 3) return null;
  if (matchLibrary(line) != null) return null;
  // Titoli di sezione: "PETTO E TRICIPITI", "Gambe:".
  final letters = line.replaceAll(RegExp(r'[^A-Za-zÀ-ÿ]'), '');
  final allCaps = letters == letters.toUpperCase() && letters.length >= 3;
  if (allCaps || line.endsWith(':')) {
    return _prettyTitle(line.replaceAll(RegExp(r':$'), ''));
  }
  return null;
}

/// "GIORNO A - PETTO" → "Giorno A - Petto".
String _prettyTitle(String s) {
  final t = s.trim();
  final letters = t.replaceAll(RegExp(r'[^A-Za-zÀ-ÿ]'), '');
  if (letters != letters.toUpperCase()) return t;
  // Le parole brevi restano minuscole: "Petto e Tricipiti", "Scheda di Luca".
  const small = {
    'di',
    'e',
    'da',
    'in',
    'con',
    'su',
    'per',
    'tra',
    'fra',
    'il',
    'lo',
    'la',
    'i',
    'gli',
    'le',
    'del',
    'della',
    'dei',
    'delle',
    'al',
    'alla',
    'ai',
    'alle',
    'ed',
    'and',
    'of',
    'the',
    'with',
    'for',
    'to',
  };
  final words = t.split(' ');
  return [
    for (final (i, w) in words.indexed)
      if (i > 0 && small.contains(w.toLowerCase()) && words[i - 1].length > 1)
        w.toLowerCase()
      else if (w.length <= 1)
        w
      else
        w[0] + w.substring(1).toLowerCase(),
  ].join(' ');
}

/// Unisce un nome rimasto da solo con la riga sotto che contiene solo
/// serie e ripetizioni (succede con le tabelle su due righe).
List<String> _mergeSplitRows(List<String> lines) {
  final out = <String>[];
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    final next = i + 1 < lines.length ? lines[i + 1] : null;
    if (next != null &&
        _findScheme(line) == null &&
        !RegExp(r'\d').hasMatch(line) &&
        _letters(line) >= 3 &&
        !_dayKeyword.hasMatch(line) &&
        !_weekday.hasMatch(line) &&
        !_letterDay.hasMatch(line) &&
        !_planTitle.hasMatch(line) &&
        _isSchemeOnly(next)) {
      out.add('$line $next');
      i++;
      continue;
    }
    out.add(line);
  }
  return out;
}

bool _isSchemeOnly(String line) {
  final m = _findScheme(line);
  if (m == null) return false;
  final rest = line.replaceRange(m.start, m.end, ' ');
  final words = rest
      .toLowerCase()
      .split(RegExp(r'[^a-zà-ÿ]+'))
      .where((w) => w.isNotEmpty && !_noiseWords.contains(w));
  return words.join().length < 3;
}

RegExpMatch? _findScheme(String line) =>
    _schemeX.firstMatch(line) ?? _schemeWords.firstMatch(line);

/// Uno o più esercizi (due se la riga è "Curl + French press 3x10").
List<Exercise>? _parseExercise(String line) {
  var text = line.replaceFirst(_enumeration, '');
  int? sets;
  String reps = '10';
  List<String>? repsPerSet;
  String name;
  String after;

  final scheme = _findScheme(text);
  if (scheme != null) {
    sets = int.parse(scheme.group(1)!);
    final parsedReps = _parseReps(scheme.group(2)!, scheme.group(0)!, sets);
    reps = parsedReps.$1;
    repsPerSet = parsedReps.$2;
    if (repsPerSet != null) sets = repsPerSet.length;
    name = text.substring(0, scheme.start);
    after = text.substring(scheme.end);
    if (_letters(name) < 3) {
      // "4x10 Panca piana": il nome viene dopo.
      name = after;
      after = '';
    }
  } else {
    // Colonne senza "x": "Panca piana  4  10  90"".
    final m = RegExp(
      r'^(.*?[A-Za-zÀ-ÿ].*?)\s+(\d{1,2})\s+(\d{1,3}(?:\s*[-/]\s*\d{1,3})*|max)\b(?!\s*(?:kg|\x27|"|sec|s\b|min))(.*)$',
      caseSensitive: false,
    ).firstMatch(text);
    if (m == null) return null;
    sets = int.parse(m.group(2)!);
    if (sets < 1 || sets > 12) return null;
    final parsedReps = _parseReps(m.group(3)!, m.group(3)!, sets);
    reps = parsedReps.$1;
    repsPerSet = parsedReps.$2;
    if (repsPerSet != null) sets = repsPerSet.length;
    name = m.group(1)!;
    after = m.group(4)!;
  }
  if (sets < 1 || sets > 12) return null;

  // Dettagli cercati sia dopo sia prima dello schema.
  var details = after;
  var rest = 90;
  double? weight;
  var drops = 0;
  var warmups = 0;
  var tempo = '';

  (int, String)? takeRest(String s) {
    final m = _restKeyword.firstMatch(s) ?? _restBare.firstMatch(s);
    if (m == null) return null;
    return (_restSeconds(m), s.replaceRange(m.start, m.end, ' '));
  }

  final w = _weight.firstMatch(details) ?? _weight.firstMatch(name);
  if (w != null) {
    weight = double.tryParse(w.group(1)!.replaceAll(',', '.'));
    details = details.replaceAll(w.group(0)!, ' ');
    name = name.replaceAll(w.group(0)!, ' ');
  }
  final t = _tempo.firstMatch(details) ?? _tempo.firstMatch(name);
  if (t != null) {
    tempo = t.group(1)!.replaceAll(RegExp(r'\s+'), '');
    details = details.replaceAll(t.group(0)!, ' ');
    name = name.replaceAll(t.group(0)!, ' ');
  }
  final r = takeRest(details);
  if (r != null) {
    rest = r.$1;
    details = r.$2;
  } else {
    final rn = _restKeyword.firstMatch(name);
    if (rn != null) {
      rest = _restSeconds(rn);
      name = name.replaceRange(rn.start, rn.end, ' ');
    }
  }
  final d = _drop.firstMatch(details) ?? _drop.firstMatch(name);
  if (d != null) {
    drops = int.tryParse(d.group(1) ?? '') ?? 1;
    details = details.replaceAll(d.group(0)!, ' ');
    name = name.replaceAll(d.group(0)!, ' ');
  }
  final wu = _warmup.firstMatch(details) ?? _warmup.firstMatch(name);
  if (wu != null) {
    warmups = int.tryParse(wu.group(1) ?? '') ?? 1;
    details = details.replaceAll(wu.group(0)!, ' ');
    name = name.replaceAll(wu.group(0)!, ' ');
  }

  final names = _cleanName(name)
      .split(RegExp(r'\s+\+\s+|\s+&\s+'))
      .map(_cleanName)
      .where((n) => _letters(n) >= 2)
      .toList();
  if (names.isEmpty) return null;

  final notes = _cleanNotes(details);
  return [
    for (final (i, n) in names.indexed)
      _build(
        n,
        sets: sets,
        reps: reps,
        repsPerSet: repsPerSet,
        rest: rest,
        weight: weight,
        drops: drops,
        warmups: warmups,
        tempo: tempo,
        notes: i == names.length - 1 ? notes : '',
        supersetNext: i < names.length - 1,
      ),
  ];
}

Exercise _build(
  String rawName, {
  required int sets,
  required String reps,
  required List<String>? repsPerSet,
  required int rest,
  required double? weight,
  required int drops,
  required int warmups,
  required String tempo,
  required String notes,
  required bool supersetNext,
}) {
  final match = matchLibrary(rawName);
  var name = _capitalize(rawName);
  if (match != null) {
    // Nome della libreria nella lingua in cui era scritto (corregge i
    // piccoli errori di lettura).
    final it = _distanceTo(rawName, match.it);
    final en = _distanceTo(rawName, match.en);
    name = it <= en ? match.it : match.en;
  }
  return Exercise(
    id: newId(),
    name: name,
    sets: sets,
    reps: reps,
    repsPerSet: repsPerSet,
    restSeconds: rest,
    weightKg: weight,
    dropSets: drops.clamp(0, Exercise.maxDrops),
    warmupSets: warmups.clamp(0, Exercise.maxWarmups),
    tempo: tempo,
    muscle: match?.group.name,
    supersetNext: supersetNext,
    notes: notes,
  );
}

int _distanceTo(String a, String b) {
  final x = a.toLowerCase().trim();
  final y = b.toLowerCase();
  var same = 0;
  for (var i = 0; i < x.length && i < y.length; i++) {
    if (x[i] == y[i]) same++;
  }
  return (x.length > y.length ? x.length : y.length) - same;
}

/// (ripetizioni, ripetizioni per serie se piramidale).
(String, List<String>?) _parseReps(String raw, String whole, int sets) {
  final lower = whole.toLowerCase();
  if (raw.toLowerCase() == 'max') return ('max', null);
  final tail = lower.substring(lower.indexOf(raw.toLowerCase()) + raw.length);
  final timed = RegExp(r'("|\bs\b|sec|secondi|seconds)').hasMatch(tail);
  final minutes = RegExp(r'\bmin').hasMatch(tail);
  String unit(String n) => timed
      ? '${n}s'
      : minutes
      ? '$n min'
      : n;

  final separators = RegExp(r'\s*[-/]\s*');
  final nums = raw.split(separators).where((n) => n.isNotEmpty).toList();
  if (nums.length == 1) return (unit(nums.first), null);
  final usesDash = raw.contains('-') && !raw.contains('/');
  if (nums.length == 2 && (usesDash || sets != 2)) {
    return (unit('${nums[0]}-${nums[1]}'), null);
  }
  // Piramidale: una ripetizione per ogni serie.
  final perSet = [
    for (var i = 0; i < (nums.length > sets ? nums.length : sets); i++)
      unit(nums[i < nums.length ? i : nums.length - 1]),
  ];
  return (perSet.first, perSet);
}

/// Gruppi: 1 valore, 2 apostrofo dei minuti, 3 secondi dopo i minuti
/// (1'30"), 4 altra unità.
int _restSeconds(RegExpMatch m) {
  final v = double.tryParse(m.group(1)!.replaceAll(',', '.')) ?? 90;
  final u = (m.group(2) ?? m.group(4))?.toLowerCase();
  final extra = int.tryParse(m.group(3) ?? '') ?? 0;
  final isMinutes = u == "'" || u == 'min' || u == 'm' || (u == null && v <= 5);
  final seconds = isMinutes ? (v * 60).round() + extra : v.round();
  return seconds.clamp(0, 600);
}

String _cleanName(String s) => s
    .replaceFirst(_enumeration, '')
    .replaceAll(RegExp(r'[|:;]+'), ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .replaceAll(RegExp(r'^[\s\-–—.,]+|[\s\-–—.,(]+$'), '')
    .trim();

String _cleanNotes(String s) {
  final cleaned = s
      .replaceAll(RegExp(r'[|]+'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .replaceAll(RegExp(r'^[\s\-–—.,:;()]+|[\s\-–—.,:;(]+$'), '')
      .trim();
  final words = cleaned
      .toLowerCase()
      .split(RegExp(r'[^a-zà-ÿ]+'))
      .where((w) => w.length > 1 && !_noiseWords.contains(w));
  return words.join().length >= 3 ? cleaned : '';
}

String _capitalize(String s) {
  final t = s.trim();
  if (t.isEmpty) return t;
  final letters = t.replaceAll(RegExp(r'[^A-Za-zÀ-ÿ]'), '');
  final base = letters == letters.toUpperCase() ? t.toLowerCase() : t;
  return base[0].toUpperCase() + base.substring(1);
}
