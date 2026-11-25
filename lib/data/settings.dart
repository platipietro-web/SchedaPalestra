import 'package:flutter/material.dart';

import 'storage.dart';

/// Colori principali disponibili per l'app. Il primo è gratuito, gli altri
/// fanno parte di Pro.
enum AccentColor {
  arancio('Arancio', Color(0xFFE8590C)),
  blu('Blu', Color(0xFF1971C2)),
  viola('Viola', Color(0xFF7048E8)),
  rosa('Rosa', Color(0xFFD6336C)),
  grafite('Grafite', Color(0xFF495057));

  const AccentColor(this.label, this.seed);

  final String label;
  final Color seed;

  bool get isFree => this == AccentColor.arancio;
}

/// Preferenze dell'utente: aspetto (chiaro/scuro) e colore.
class AppSettings extends ChangeNotifier {
  AppSettings(this._store);

  static const _key = 'impostazioni_v1';

  final KeyValueStore _store;
  ThemeMode _themeMode = ThemeMode.system;
  AccentColor _accent = AccentColor.arancio;

  ThemeMode get themeMode => _themeMode;
  AccentColor get accent => _accent;

  Future<void> load() async {
    final raw = await _store.read(_key);
    if (raw == null) return;
    final parts = raw.split('|');
    _themeMode = ThemeMode.values.firstWhere(
      (m) => m.name == parts.first,
      orElse: () => ThemeMode.system,
    );
    if (parts.length > 1) {
      _accent = AccentColor.values.firstWhere(
        (a) => a.name == parts[1],
        orElse: () => AccentColor.arancio,
      );
    }
  }

  void setThemeMode(ThemeMode mode) {
    _themeMode = mode;
    _save();
  }

  void setAccent(AccentColor accent) {
    _accent = accent;
    _save();
  }

  /// Colore effettivo: quelli Pro tornano all'arancio se Pro non è attivo.
  AccentColor effectiveAccent({required bool isPro}) =>
      isPro || _accent.isFree ? _accent : AccentColor.arancio;

  void _save() {
    notifyListeners();
    _store.write(_key, '${_themeMode.name}|${_accent.name}');
  }
}
