// Condiviso tra l'app (Runner) e l'estensione della Live Activity.

import ActivityKit
import AppIntents
import Foundation

/// Live Activity dell'allenamento: schermata di blocco e Dynamic Island.
@available(iOS 16.1, *)
struct RestActivityAttributes: ActivityAttributes {
  struct ContentState: Codable, Hashable {
    /// "5/16 serie".
    var progress: String
    /// Recupero in corso (nil = nessun recupero).
    var restStart: Date?
    var restEnd: Date?
    /// Tutte le serie del giorno sono fatte.
    var finished: Bool
    /// Colore principale dell'app (ARGB).
    var accent: Int
    /// Serie da fare adesso (o dopo il recupero).
    var hasStep: Bool
    /// "Panca piana".
    var stepName: String
    /// "Serie 3 di 4".
    var stepInfo: String
    /// Carico della serie: "62,5 kg × 10", "12 rip.", "Senza peso".
    var stepWeight: String
    /// Testi nella lingua dell'app ("done", "restOver", "finished",
    /// "greatJob", "skipRest", "less", "more"). Facoltativo: le attività
    /// avviate dalle versioni precedenti non ce l'hanno.
    var labels: [String: String]? = nil

    func label(_ key: String, _ fallback: String) -> String {
      labels?[key] ?? fallback
    }

    var restRange: ClosedRange<Date>? {
      guard let start = restStart, let end = restEnd, end > start else { return nil }
      return start...end
    }
  }

  /// Nome del giorno, es. "A – Petto e tricipiti".
  var dayName: String
}

// I pulsanti della Live Activity vengono eseguiti dall'app (anche se è
// chiusa: iOS la avvia in background), non dall'estensione.

/// "Fatta": registra la serie e fa partire il recupero.
@available(iOS 17.0, *)
struct CompleteSetIntent: LiveActivityIntent {
  static var title: LocalizedStringResource = "Serie fatta"
  static var isDiscoverable: Bool = false

  init() {}

  func perform() async throws -> some IntentResult {
    await RestIntentHandler.completeSet()
    return .result()
  }
}

/// − / + peso della prossima serie.
@available(iOS 17.0, *)
struct AdjustWeightIntent: LiveActivityIntent {
  static var title: LocalizedStringResource = "Cambia il peso"
  static var isDiscoverable: Bool = false

  @Parameter(title: "Direzione")
  var direction: Int

  init() {
    direction = 1
  }

  init(direction: Int) {
    self.direction = direction
  }

  func perform() async throws -> some IntentResult {
    await RestIntentHandler.adjustWeight(direction: direction)
    return .result()
  }
}

/// "Salta" il recupero.
@available(iOS 17.0, *)
struct SkipRestIntent: LiveActivityIntent {
  static var title: LocalizedStringResource = "Salta il recupero"
  static var isDiscoverable: Bool = false

  init() {}

  func perform() async throws -> some IntentResult {
    await RestIntentHandler.skip()
    return .result()
  }
}

/// "+15s" al recupero.
@available(iOS 17.0, *)
struct AddRestTimeIntent: LiveActivityIntent {
  static var title: LocalizedStringResource = "Aggiungi 15 secondi al recupero"
  static var isDiscoverable: Bool = false

  init() {}

  func perform() async throws -> some IntentResult {
    await RestIntentHandler.add(seconds: 15)
    return .result()
  }
}
