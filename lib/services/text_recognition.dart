import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../data/plan_text_parser.dart';

/// Riconoscimento del testo nelle foto, fatto sul telefono (Vision di iOS):
/// nessuna immagine lascia il dispositivo.
class TextRecognition {
  TextRecognition._();

  static const _channel = MethodChannel('scheda_palestra/ocr');

  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  /// I pezzi di testo trovati nella foto, con la loro posizione.
  static Future<List<TextBox>> recognize(
    String path, {
    required List<String> languages,
  }) async {
    final raw = await _channel.invokeListMethod<Object?>('recognize', {
      'path': path,
      'languages': languages,
    });
    return [
      for (final item in raw ?? const [])
        if (item is Map)
          TextBox(
            item['text']?.toString() ?? '',
            (item['x'] as num?)?.toDouble() ?? 0,
            (item['y'] as num?)?.toDouble() ?? 0,
            (item['w'] as num?)?.toDouble() ?? 0,
            (item['h'] as num?)?.toDouble() ?? 0,
          ),
    ];
  }
}
