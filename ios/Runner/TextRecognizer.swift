import Flutter
import ImageIO
import Vision

/// Legge il testo di una foto sul telefono (Vision), per importare la scheda
/// di carta. Restituisce i pezzi di testo con il loro riquadro (0–1, origine
/// in alto a sinistra): le righe della tabella le ricompone Dart.
final class TextRecognizer {
  static let shared = TextRecognizer()

  private var channel: FlutterMethodChannel?
  private let queue = DispatchQueue(label: "scheda_palestra.ocr", qos: .userInitiated)

  func attach(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(
      name: "scheda_palestra/ocr",
      binaryMessenger: messenger
    )
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self, call.method == "recognize",
        let args = call.arguments as? [String: Any],
        let path = args["path"] as? String
      else {
        result(FlutterMethodNotImplemented)
        return
      }
      let languages = args["languages"] as? [String] ?? ["it-IT", "en-US"]
      self.queue.async {
        let reply: Any
        do {
          reply = try self.recognize(path: path, languages: languages)
        } catch {
          reply = FlutterError(
            code: "ocr",
            message: error.localizedDescription,
            details: nil
          )
        }
        DispatchQueue.main.async { result(reply) }
      }
    }
    self.channel = channel
  }

  private func recognize(path: String, languages: [String]) throws -> [[String: Any]] {
    let url = URL(fileURLWithPath: path)
    guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
      let image = CGImageSourceCreateImageAtIndex(source, 0, nil)
    else {
      throw NSError(
        domain: "ocr",
        code: 1,
        userInfo: [NSLocalizedDescriptionKey: "Immagine non leggibile"]
      )
    }
    // Orientamento della foto (EXIF), così il testo risulta dritto.
    var orientation = CGImagePropertyOrientation.up
    if let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
      let raw = props[kCGImagePropertyOrientation] as? UInt32,
      let value = CGImagePropertyOrientation(rawValue: raw)
    {
      orientation = value
    }

    let request = VNRecognizeTextRequest()
    request.recognitionLevel = .accurate
    request.usesLanguageCorrection = true
    if #available(iOS 16.0, *) {
      request.revision = VNRecognizeTextRequestRevision3
      request.automaticallyDetectsLanguage = false
    }
    let supported = (try? request.supportedRecognitionLanguages()) ?? []
    let chosen = languages.filter { supported.contains($0) }
    if !chosen.isEmpty { request.recognitionLanguages = chosen }

    let handler = VNImageRequestHandler(cgImage: image, orientation: orientation, options: [:])
    try handler.perform([request])

    return (request.results ?? []).compactMap { observation in
      guard let text = observation.topCandidates(1).first?.string else { return nil }
      let box = observation.boundingBox
      return [
        "text": text,
        "x": box.minX,
        "y": 1 - box.maxY,
        "w": box.width,
        "h": box.height,
      ]
    }
  }
}
