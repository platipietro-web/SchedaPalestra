import 'package:shared_preferences/shared_preferences.dart';

/// Archivio chiave/valore. Sull'iPhone sono le preferenze dell'app, sul web
/// il localStorage del browser. Astratto per poterlo sostituire nei test.
abstract class KeyValueStore {
  Future<String?> read(String key);
  Future<void> write(String key, String? value);

  /// Rilegge i dati salvati (se qualcun altro, es. la Live Activity, li ha
  /// cambiati mentre l'app era in background).
  Future<void> reload() async {}
}

class SharedPrefsStore extends KeyValueStore {
  SharedPrefsStore._(this._prefs);

  final SharedPreferencesWithCache _prefs;

  static Future<SharedPrefsStore> open() async {
    final prefs = await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(),
    );
    return SharedPrefsStore._(prefs);
  }

  @override
  Future<String?> read(String key) async => _prefs.getString(key);

  @override
  Future<void> reload() => _prefs.reloadCache();

  @override
  Future<void> write(String key, String? value) async {
    if (value == null) {
      await _prefs.remove(key);
    } else {
      await _prefs.setString(key, value);
    }
  }
}

class MemoryStore extends KeyValueStore {
  final Map<String, String> values = {};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String? value) async {
    if (value == null) {
      values.remove(key);
    } else {
      values[key] = value;
    }
  }
}
