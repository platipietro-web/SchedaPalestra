import Foundation
import SwiftUI
import WatchConnectivity
import WatchKit

/// Stato dell'allenamento mandato dall'iPhone (WatchBridge).
struct WorkoutState: Equatable {
  var active = false
  var day = ""
  /// "6/16 serie".
  var progress = ""
  var done = 0
  var total = 0
  var finished = false
  /// Serie da fare adesso (o dopo il recupero).
  var name: String?
  /// "Serie 3 di 4".
  var info: String?
  /// "62,5 kg × 10".
  var load: String?
  /// "work", "warmup" o "drop".
  var kind: String?
  /// "Panca piana · serie 3 di 4".
  var next: String?
  var restStart: Date?
  var restEnd: Date?
  /// Colore ARGB: 64 bit, perché su molti Watch `Int` è a 32 bit.
  var accent: Int64 = 0xFFE8_590C
  var labels: [String: String] = [:]

  init() {}

  init(_ d: [String: Any]) {
    active = d["active"] as? Bool ?? false
    day = d["day"] as? String ?? ""
    progress = d["progress"] as? String ?? ""
    done = d["done"] as? Int ?? 0
    total = d["total"] as? Int ?? 0
    finished = d["finished"] as? Bool ?? false
    name = d["name"] as? String
    info = d["info"] as? String
    load = d["load"] as? String
    kind = d["kind"] as? String
    next = d["next"] as? String
    if let start = d["restStart"] as? Double, let end = d["restEnd"] as? Double {
      restStart = Date(timeIntervalSince1970: start)
      restEnd = Date(timeIntervalSince1970: end)
    }
    if let value = d["accent"] as? NSNumber { accent = value.int64Value }
    labels = d["labels"] as? [String: String] ?? [:]
  }

  func isResting(at now: Date = Date()) -> Bool {
    guard let start = restStart, let end = restEnd else { return false }
    return end > now && end > start
  }

  var fraction: Double { total == 0 ? 0 : min(1, Double(done) / Double(total)) }

  /// Colore dell'app scelto sull'iPhone, schiarito se è troppo scuro per il
  /// nero del Watch (es. grafite).
  var accentColor: Color {
    let r = Double((accent >> 16) & 0xFF) / 255
    let g = Double((accent >> 8) & 0xFF) / 255
    let b = Double(accent & 0xFF) / 255
    let luminance = 0.2126 * r + 0.7152 * g + 0.0722 * b
    guard luminance < 0.3 else { return Color(red: r, green: g, blue: b) }
    func lift(_ c: Double) -> Double { c + (1 - c) * 0.55 }
    return Color(red: lift(r), green: lift(g), blue: lift(b))
  }
}

/// Connessione con l'iPhone e comandi dal polso.
@MainActor
final class WatchModel: NSObject, ObservableObject {
  @Published private(set) var state = WorkoutState()
  /// Comando in attesa di risposta (blocca i doppi tocchi).
  @Published private(set) var pending: String?

  private var restTimer: Timer?
  private var savedLabels: [String: String]
  private let stateKey = "stato_v1"
  private let labelsKey = "testi_v1"

  override init() {
    savedLabels = UserDefaults.standard.dictionary(forKey: labelsKey) as? [String: String] ?? [:]
    super.init()
    // Subito l'ultimo stato conosciuto, poi quello aggiornato dall'iPhone.
    if let saved = UserDefaults.standard.dictionary(forKey: stateKey) {
      apply(saved, persist: false)
    }
    #if DEBUG
      if let demo = UserDefaults.standard.string(forKey: "demo") {
        apply(DemoStates.make(demo), persist: false)
        return
      }
    #endif
    guard WCSession.isSupported() else { return }
    WCSession.default.delegate = self
    WCSession.default.activate()
  }

  /// Testo nella lingua dell'app sull'iPhone (o del Watch, finché l'iPhone
  /// non ne ha mandati).
  func label(_ key: String) -> String {
    state.labels[key] ?? savedLabels[key] ?? Fallback.text(key)
  }

  /// "done", "weightUp", "weightDown", "add15", "skip".
  func send(_ command: String) {
    guard pending == nil else { return }
    WKInterfaceDevice.current().play(.click)
    let session = WCSession.default
    guard WCSession.isSupported(), session.activationState == .activated else { return }
    pending = command
    if session.isReachable {
      session.sendMessage(
        ["cmd": command],
        replyHandler: { reply in
          let fresh = reply["state"] as? [String: Any]
          Task { @MainActor in
            if let fresh { self.apply(fresh) }
            self.pending = nil
          }
        },
        errorHandler: { _ in
          // Non raggiungibile adesso: il comando parte appena possibile.
          session.transferUserInfo(["cmd": command])
          Task { @MainActor in self.pending = nil }
        }
      )
    } else {
      session.transferUserInfo(["cmd": command])
      pending = nil
    }
    // Rete lenta: dopo qualche secondo il pulsante torna utilizzabile.
    DispatchQueue.main.asyncAfter(deadline: .now() + 4) { [weak self] in
      if self?.pending == command { self?.pending = nil }
    }
  }

  fileprivate func apply(_ dict: [String: Any], persist: Bool = true) {
    let fresh = WorkoutState(dict)
    if !fresh.labels.isEmpty {
      savedLabels.merge(fresh.labels) { $1 }
      UserDefaults.standard.set(savedLabels, forKey: labelsKey)
    }
    if persist {
      var copy = dict
      copy.removeValue(forKey: "sentAt")
      UserDefaults.standard.set(copy, forKey: stateKey)
    }
    state = fresh
    scheduleRestEnd()
  }

  /// A fine recupero: vibrazione (con l'app aperta) e si passa alla serie.
  private func scheduleRestEnd() {
    restTimer?.invalidate()
    restTimer = nil
    guard let end = state.restEnd, state.isResting() else { return }
    restTimer = Timer.scheduledTimer(
      withTimeInterval: end.timeIntervalSinceNow,
      repeats: false
    ) { [weak self] _ in
      Task { @MainActor in
        WKInterfaceDevice.current().play(.stop)
        self?.objectWillChange.send()
      }
    }
  }

  fileprivate func requestSync() {
    let session = WCSession.default
    guard session.activationState == .activated, session.isReachable else { return }
    session.sendMessage(
      ["cmd": "sync"],
      replyHandler: { reply in
        let fresh = reply["state"] as? [String: Any]
        Task { @MainActor in
          if let fresh { self.apply(fresh) }
        }
      },
      errorHandler: nil
    )
  }
}

extension WatchModel: WCSessionDelegate {
  nonisolated func session(
    _ session: WCSession,
    activationDidCompleteWith activationState: WCSessionActivationState,
    error: Error?
  ) {
    let context = session.receivedApplicationContext
    Task { @MainActor in
      if !context.isEmpty { self.apply(context) }
      self.requestSync()
    }
  }

  nonisolated func session(
    _ session: WCSession,
    didReceiveApplicationContext applicationContext: [String: Any]
  ) {
    Task { @MainActor in self.apply(applicationContext) }
  }

  nonisolated func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
    guard let fresh = message["state"] as? [String: Any] else { return }
    Task { @MainActor in self.apply(fresh) }
  }

  nonisolated func sessionReachabilityDidChange(_ session: WCSession) {
    guard session.isReachable else { return }
    Task { @MainActor in self.requestSync() }
  }
}

/// Testi di riserva nella lingua del Watch.
enum Fallback {
  static let italian = Locale.preferredLanguages.first?.hasPrefix("it") ?? false

  static func text(_ key: String) -> String {
    let it = [
      "done": "Fatta", "skip": "Salta", "rest": "Recupero", "then": "Poi: %@",
      "finished": "Allenamento completato", "greatJob": "Ottimo lavoro!",
      "less": "Meno peso", "more": "Più peso",
      "idleTitle": "Nessun allenamento in corso",
      "idleHint": "Inizia un giorno sull'iPhone e seguilo da qui.",
    ]
    let en = [
      "done": "Done", "skip": "Skip", "rest": "Rest", "then": "Next: %@",
      "finished": "Workout complete", "greatJob": "Great job!",
      "less": "Less weight", "more": "More weight",
      "idleTitle": "No workout in progress",
      "idleHint": "Start a day on your iPhone and follow it here.",
    ]
    return (italian ? it : en)[key] ?? key
  }
}

#if DEBUG
  /// Stati di prova per controllare la grafica nel simulatore:
  /// `xcrun simctl launch <watch> <bundle> -demo set|rest|done|idle`.
  enum DemoStates {
    static func make(_ name: String) -> [String: Any] {
      let now = Date().timeIntervalSince1970
      var state: [String: Any] = [
        "active": true,
        "day": "A – Petto e tricipiti",
        "done": 6,
        "total": 16,
        "progress": "6/16 serie",
        "finished": false,
        "accent": NSNumber(value: Int64(0xFFE8_590C)),
        "name": "Panca inclinata con manubri",
        "info": "Serie 3 di 3",
        "load": "22,5 kg × 10",
        "kind": "work",
        "next": "Panca inclinata con manubri · serie 3 di 3",
        "labels": [String: String](),
      ]
      switch name {
      case "rest":
        state["restStart"] = now - 31
        state["restEnd"] = now + 59
      case "done":
        state["finished"] = true
        state["done"] = 16
        state["progress"] = "16/16 serie"
      case "idle":
        state = ["active": false]
      default:
        break
      }
      return state
    }
  }
#endif
