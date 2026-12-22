import Foundation
import WatchConnectivity

/// Ponte con l'app per Apple Watch.
///
/// Manda al Watch lo stato dell'allenamento (lo stesso della Live Activity:
/// serie da fare, peso, recupero, avanzamento) e riceve i suoi comandi:
/// "Fatta", − / + peso, +15s e "Salta". I comandi passano dallo stesso codice
/// dei pulsanti della schermata di blocco (RestActivityController), quindi
/// allenamento, recupero e notifica restano allineati ovunque e l'app Flutter
/// viene avvisata come per la schermata di blocco.
///
/// Nessun dato nuovo: il Watch mostra solo ciò che l'iPhone gli manda.
final class WatchBridge: NSObject, WCSessionDelegate {
  static let shared = WatchBridge()

  /// Ultimo stato, rimandato quando la connessione si attiva.
  private var lastState: [String: Any] = ["active": false]

  /// Da chiamare all'avvio dell'app (anche in background, quando è il Watch
  /// a svegliarla con un comando).
  func activate() {
    guard WCSession.isSupported() else { return }
    WCSession.default.delegate = self
    WCSession.default.activate()
  }

  /// Manda lo stato al Watch: "application context" (arriva anche se l'app
  /// sul Watch è chiusa) e, se è aperta, subito con un messaggio.
  func send(_ state: [String: Any]) {
    lastState = state
    guard WCSession.isSupported() else { return }
    let session = WCSession.default
    guard session.activationState == .activated,
      session.isPaired,
      session.isWatchAppInstalled
    else { return }
    var context = state
    // Il sistema non rimanda un contesto identico al precedente.
    context["sentAt"] = Date().timeIntervalSince1970
    try? session.updateApplicationContext(context)
    if session.isReachable {
      session.sendMessage(["state": context], replyHandler: nil, errorHandler: nil)
    }
  }

  // MARK: - Comandi dal Watch

  private func perform(_ command: String?) async {
    let controller = RestActivityController.shared
    switch command {
    case "done": await controller.completeSetFromLockScreen()
    case "weightUp": await controller.adjustWeightFromLockScreen(direction: 1)
    case "weightDown": await controller.adjustWeightFromLockScreen(direction: -1)
    case "add15": await controller.addFromLockScreen(seconds: 15)
    case "skip": await controller.skipFromLockScreen()
    default: break  // "sync": basta rispondere con lo stato attuale
    }
  }

  func session(
    _ session: WCSession,
    didReceiveMessage message: [String: Any],
    replyHandler: @escaping ([String: Any]) -> Void
  ) {
    let command = message["cmd"] as? String
    Task {
      await self.perform(command)
      let state = RestActivityController.shared.storedWatchState()
      self.lastState = state
      replyHandler(["state": state])
    }
  }

  func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
    let command = message["cmd"] as? String
    Task { await self.perform(command) }
  }

  /// Comandi messi in coda quando l'iPhone non era raggiungibile.
  func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
    let command = userInfo["cmd"] as? String
    Task { await self.perform(command) }
  }

  // MARK: - Ciclo di vita della connessione

  func session(
    _ session: WCSession,
    activationDidCompleteWith activationState: WCSessionActivationState,
    error: Error?
  ) {
    guard activationState == .activated else { return }
    send(RestActivityController.shared.storedWatchState())
  }

  func sessionDidBecomeInactive(_ session: WCSession) {}

  /// Cambio di Watch abbinato: si riattiva per quello nuovo.
  func sessionDidDeactivate(_ session: WCSession) {
    WCSession.default.activate()
  }

  func sessionWatchStateDidChange(_ session: WCSession) {
    send(lastState)
  }
}
