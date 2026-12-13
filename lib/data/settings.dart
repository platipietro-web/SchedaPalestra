import 'dart:convert';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';

import '../l10n/strings.dart';

import 'storage.dart';

/// Colori principali disponibili per l'app. Il primo è gratuito, gli altri
/// fanno parte di Pro.
enum AccentColor {
  arancio(Color(0xFFE8590C)),
  blu(Color(0xFF1971C2)),
  viola(Color(0xFF7048E8)),
  rosa(Color(0xFFD6336C)),
  grafite(Color(0xFF495057));

  const AccentColor(this.seed);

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
  AppLanguage? _language;
  bool _healthEnabled = false;

  ThemeMode get themeMode => _themeMode;
  AccentColor get accent => _accent;

  /// Lingua scelta (null = non ancora scelta: al primo avvio si chiede).
  AppLanguage? get language => _language;

  /// Lingua in uso: quella scelta o, finché non c'è, quella del telefono.
  AppLanguage get effectiveLanguage =>
      _language ?? AppLanguage.fromLocale(PlatformDispatcher.instance.locale);

  /// Salvare gli allenamenti in Apple Salute.
  bool get healthEnabled => _healthEnabled;

  Future<void> load() async {
    final raw = await _store.read(_key);
    if (raw != null) {
      try {
        final json = jsonDecode(raw) as Map<String, dynamic>;
        _themeMode = _themeFrom(json['tema']);
        _accent = _accentFrom(json['colore']);
        _language = json['lingua'] == null
            ? null
            : AppLanguage.fromCode(json['lingua'] as String);
        _healthEnabled = json['salute'] == true;
      } on FormatException {
        // Formato precedente: "tema|colore".
        final parts = raw.split('|');
        _themeMode = _themeFrom(parts.first);
        if (parts.length > 1) _accent = _accentFrom(parts[1]);
      }
    }
    S.current = S(effectiveLanguage);
  }

  static ThemeMode _themeFrom(Object? name) => ThemeMode.values.firstWhere(
    (m) => m.name == name,
    orElse: () => ThemeMode.system,
  );

  static AccentColor _accentFrom(Object? name) => AccentColor.values.firstWhere(
    (a) => a.name == name,
    orElse: () => AccentColor.arancio,
  );

  void setThemeMode(ThemeMode mode) {
    _themeMode = mode;
    _save();
  }

  void setAccent(AccentColor accent) {
    _accent = accent;
    _save();
  }

  void setLanguage(AppLanguage language) {
    _language = language;
    S.current = S(language);
    _save();
  }

  void setHealthEnabled(bool value) {
    _healthEnabled = value;
    _save();
  }

  /// Colore effettivo: quelli Pro tornano all'arancio se Pro non è attivo.
  AccentColor effectiveAccent({required bool isPro}) =>
      isPro || _accent.isFree ? _accent : AccentColor.arancio;

  void _save() {
    notifyListeners();
    _store.write(
      _key,
      jsonEncode({
        'tema': _themeMode.name,
        'colore': _accent.name,
        if (_language != null) 'lingua': _language!.code,
        'salute': _healthEnabled,
      }),
    );
  }
}
