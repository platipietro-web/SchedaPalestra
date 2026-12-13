import Flutter
import UIKit

/// Schede che arrivano da fuori: link `schedapalestra://` (codici QR) e file
/// .json aperti da altre app (WhatsApp, AirDrop, File, Mail...).
///
/// Riceve gli eventi della scena come delegato di Flutter; quelli arrivati
/// prima che Dart sia pronto (avvio dell'app da un QR) restano in attesa
/// finché Dart chiama "ready".
final class IncomingController: NSObject, FlutterSceneLifeCycleDelegate {
  static let shared = IncomingController()

  private var channel: FlutterMethodChannel?
  private var pending: [[String: Any]] = []
  private var dartReady = false

  func attach(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(
      name: "scheda_palestra/incoming",
      binaryMessenger: messenger
    )
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self, call.method == "ready" else {
        result(FlutterMethodNotImplemented)
        return
      }
      self.dartReady = true
      result(self.pending)
      self.pending.removeAll()
    }
    self.channel = channel
  }

  // MARK: - Scena

  func scene(
    _ scene: UIScene,
    willConnectTo session: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions?
  ) -> Bool {
    guard let contexts = connectionOptions?.urlContexts, !contexts.isEmpty else {
      return false
    }
    return receive(contexts)
  }

  func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) -> Bool {
    receive(URLContexts)
  }

  // MARK: - Interno

  private func receive(_ contexts: Set<UIOpenURLContext>) -> Bool {
    var handled = false
    for context in contexts {
      guard let item = Self.payload(for: context.url) else { continue }
      handled = true
      if dartReady, let channel {
        channel.invokeMethod("open", arguments: item)
      } else {
        pending.append(item)
      }
    }
    return handled
  }

  private static func payload(for url: URL) -> [String: Any]? {
    if url.isFileURL {
      let scoped = url.startAccessingSecurityScopedResource()
      defer { if scoped { url.stopAccessingSecurityScopedResource() } }
      guard let data = try? Data(contentsOf: url), data.count < 20_000_000 else {
        return nil
      }
      // iOS copia i file ricevuti in Documents/Inbox: non servono più.
      if url.path.contains("/Inbox/") {
        try? FileManager.default.removeItem(at: url)
      }
      return [
        "kind": "file",
        "data": FlutterStandardTypedData(bytes: data),
        "name": url.lastPathComponent,
      ]
    }
    guard url.scheme?.lowercased() == "schedapalestra" else { return nil }
    return ["kind": "url", "url": url.absoluteString]
  }
}
