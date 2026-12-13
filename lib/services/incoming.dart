import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Qualcosa arrivato da fuori: un link (codice QR) o un file aperto da
/// un'altra app (WhatsApp, AirDrop, File, Mail...).
sealed class IncomingItem {
  const IncomingItem();
}

class IncomingLink extends IncomingItem {
  const IncomingLink(this.uri);

  final Uri uri;
}

class IncomingFile extends IncomingItem {
  const IncomingFile(this.bytes, this.name);

  final Uint8List bytes;
  final String name;
}

/// Riceve link e file dall'iPhone. Quelli arrivati prima che l'app fosse
/// pronta (avvio da QR o da file) vengono consegnati appena si chiama [start].
class IncomingLinks {
  IncomingLinks._();

  static final IncomingLinks instance = IncomingLinks._();

  static const _channel = MethodChannel('scheda_palestra/incoming');

  bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  Future<void> start(void Function(IncomingItem item) onItem) async {
    if (!isSupported) return;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'open') {
        final item = _parse(call.arguments);
        if (item != null) onItem(item);
      }
    });
    try {
      final pending = await _channel.invokeListMethod<Object?>('ready');
      for (final raw in pending ?? const []) {
        final item = _parse(raw);
        if (item != null) onItem(item);
      }
    } on MissingPluginException {
      // Build senza la parte nativa (es. test).
    } on PlatformException catch (e) {
      debugPrint('Link in arrivo non disponibili: $e');
    }
  }

  static IncomingItem? _parse(Object? raw) {
    if (raw is! Map) return null;
    switch (raw['kind']) {
      case 'url':
        final uri = Uri.tryParse(raw['url']?.toString() ?? '');
        return uri == null ? null : IncomingLink(uri);
      case 'file':
        final data = raw['data'];
        if (data is! Uint8List) return null;
        return IncomingFile(data, raw['name']?.toString() ?? '');
    }
    return null;
  }
}
