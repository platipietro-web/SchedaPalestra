import ActivityKit
import Flutter
import UIKit
import UserNotifications

/// Esegue i pulsanti della Live Activity (nell'app, anche se è chiusa).
enum RestIntentHandler {
  static func completeSet() async {
    await RestActivityController.shared.completeSetFromLockScreen()
  }

  static func adjustWeight(direction: Int) async {
    await RestActivityController.shared.adjustWeightFromLockScreen(direction: direction)
  }

  static func skip() async {
    await RestActivityController.shared.skipFromLockScreen()
  }

  static func add(seconds: Int) async {
    await RestActivityController.shared.addFromLockScreen(seconds: seconds)
  }
}

/// Serie che mancano, nell'ordine in cui farle (preparata da Flutter:
/// AppState.liveQueue).
struct LiveQueue: Codable {
  var planId: String
  var dayId: String
  var dayName: String
  /// Serie di lavoro del giorno (riscaldamento e drop non contano).
  var total: Int
  var done: Int
  var steps: [LiveStep]
  /// Testi e formati nella lingua dell'app (facoltativo: le code salvate
  /// dalle versioni precedenti non ce l'hanno).
  var strings: LiveStrings?
}

struct LiveStrings: Codable {
  var decimalComma: Bool?
  var reps: String?
  var noWeight: String?
  /// "%d/%d serie".
  var progress: String?
  var done: String?
  var restOver: String?
  var finished: String?
  var greatJob: String?
  var skipRest: String?
  var less: String?
  var more: String?
  var notificationTitle: String?
  /// "Ora: %@".
  var notificationBody: String?
  var notificationGeneric: String?
  // Apple Watch.
  var rest: String?
  var skip: String?
  /// "Poi: %@".
  var then: String?
  var idleTitle: String?
  var idleHint: String?
}

struct LiveStep: Codable {
  var exerciseId: String
  var name: String
  /// "work", "warmup" o "drop" (nil nelle code vecchie = "work").
  var kind: String?
  /// "Serie 3 di 4", "Riscaldamento 1 di 2", "Drop 1 di 2".
  var title: String?
  /// "Panca piana · serie 3 di 4".
  var label: String?
  var set: Int
  var sets: Int
  var kg: Double?
  var reps: Int?
  var repsLabel: String
  /// Recupero dopo questo passo (0 dentro una superserie o prima di un drop).
  var rest: Int
  var step: Double?
  /// Chiave dei valori scelti per le prossime serie (WorkoutSession.next).
  var nextKey: String?

  var kindName: String { kind ?? "work" }

  var displayTitle: String { title ?? "\(set)/\(sets)" }

  var displayLabel: String { label ?? "\(name) · \(set)/\(sets)" }

  /// Valore di SetLog.kind in JSON ('tipo'), nil per le serie di lavoro.
  var jsonKind: String? {
    switch kindName {
    case "warmup": return "riscaldamento"
    case "drop": return "drop"
    default: return nil
    }
  }

  /// Carico della serie: "62,5 kg × 10", "12 rip.", "20 kg · 45 s",
  /// "Senza peso".
  func load(_ strings: LiveStrings?) -> String {
    let comma = strings?.decimalComma ?? true
    let weight = kg.map { formatKg($0, decimalComma: comma) }
    if let reps {
      return weight.map { "\($0) × \(reps)" } ?? "\(reps) \(strings?.reps ?? "rip.")"
    }
    if !repsLabel.isEmpty {
      return weight.map { "\($0) · \(repsLabel)" } ?? repsLabel
    }
    return weight ?? (strings?.noWeight ?? "Senza peso")
  }
}

/// Ponte tra Flutter e la Live Activity dell'allenamento.
///
/// Flutter manda la coda delle serie e il recupero con "update", oppure
/// "end". I pulsanti sulla schermata di blocco modificano direttamente
/// allenamento, recupero e coda salvati (le stesse chiavi che Flutter usa in
/// UserDefaults) e la notifica di fine recupero; poi avvisano Flutter con
/// "sessionChanged", che rilegge tutto.
final class RestActivityController {
  static let shared = RestActivityController()

  private var channel: FlutterMethodChannel?

  // Chiavi condivise con Flutter (AppState e RestTimer).
  private let sessionKey = "allenamento_v1"
  private let restKey = "recupero_v1"
  private let queueKey = "coda_live_v1"
  /// Id della notifica di fine recupero (RestNotifications).
  private let notificationId = "1"
  private let defaultAccent = 0xFFE8_590C

  private let iso: ISO8601DateFormatter = {
    let f = ISO8601DateFormatter()
    f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    return f
  }()

  func attach(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(
      name: "scheda_palestra/live_activity",
      binaryMessenger: messenger
    )
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self else {
        result(nil)
        return
      }
      switch call.method {
      case "update":
        if let args = call.arguments as? [String: Any] {
          if #available(iOS 16.2, *) {
            self.update(args)
          }
          self.sendToWatch(args)
        }
        result(nil)
      case "end":
        UserDefaults.standard.removeObject(forKey: self.queueKey)
        if #available(iOS 16.2, *) {
          self.endAll()
        }
        WatchBridge.shared.send(["active": false])
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    self.channel = channel
  }

  // MARK: - Stato mostrato

  @available(iOS 16.1, *)
  private func makeState(
    queue: LiveQueue?,
    restStart: Date?,
    restEnd: Date?,
    finished: Bool,
    accent: Int
  ) -> RestActivityAttributes.ContentState {
    let step = queue?.steps.first
    let strings = queue?.strings
    let format = strings?.progress ?? "%d/%d serie"
    var labels: [String: String] = [:]
    if let strings {
      labels["done"] = strings.done
      labels["restOver"] = strings.restOver
      labels["finished"] = strings.finished
      labels["greatJob"] = strings.greatJob
      labels["skipRest"] = strings.skipRest
      labels["less"] = strings.less
      labels["more"] = strings.more
    }
    return RestActivityAttributes.ContentState(
      progress: queue.map { String(format: format, $0.done, $0.total) } ?? "",
      restStart: restStart,
      restEnd: restEnd,
      finished: finished || (queue?.steps.isEmpty ?? false),
      accent: accent,
      hasStep: step != nil,
      stepName: step?.name ?? "",
      stepInfo: step?.displayTitle ?? "",
      stepWeight: step?.load(strings) ?? "",
      labels: labels.isEmpty ? nil : labels
    )
  }

  // MARK: - Da Flutter

  @available(iOS 16.2, *)
  private func update(_ args: [String: Any]) {
    func date(_ key: String) -> Date? {
      guard let ms = args[key] as? NSNumber else { return nil }
      return Date(timeIntervalSince1970: ms.doubleValue / 1000)
    }
    var queue: LiveQueue?
    if let raw = args["queue"],
      let data = try? JSONSerialization.data(withJSONObject: raw),
      let decoded = try? JSONDecoder().decode(LiveQueue.self, from: data)
    {
      queue = decoded
      saveQueue(decoded)
    }
    let dayName = args["dayName"] as? String ?? queue?.dayName ?? ""
    let state = makeState(
      queue: queue,
      restStart: date("restStartMs"),
      restEnd: date("restEndMs"),
      finished: args["finished"] as? Bool ?? false,
      accent: (args["accent"] as? NSNumber)?.intValue ?? defaultAccent
    )
    let content = ActivityContent(state: state, staleDate: state.restEnd)
    let activities = Activity<RestActivityAttributes>.activities
    if let current = activities.first(where: {
      $0.attributes.dayName == dayName && $0.activityState == .active
    }) {
      Task { await current.update(content) }
      for other in activities where other.id != current.id {
        Task { await other.end(nil, dismissalPolicy: .immediate) }
      }
      return
    }
    for other in activities {
      Task { await other.end(nil, dismissalPolicy: .immediate) }
    }
    guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
    do {
      _ = try Activity.request(
        attributes: RestActivityAttributes(dayName: dayName),
        content: content,
        pushType: nil
      )
    } catch {
      NSLog("Live Activity non avviata: \(error)")
    }
  }

  @available(iOS 16.2, *)
  private func endAll() {
    for activity in Activity<RestActivityAttributes>.activities {
      Task { await activity.end(nil, dismissalPolicy: .immediate) }
    }
  }

  // MARK: - Pulsanti sulla schermata di blocco

  /// "Fatta": registra la prima serie della coda e fa partire il recupero.
  func completeSetFromLockScreen() async {
    guard var queue = loadQueue(), !queue.steps.isEmpty,
      var session = loadJSON(sessionKey),
      session["planId"] as? String == queue.planId,
      session["dayId"] as? String == queue.dayId
    else { return }

    let step = queue.steps.removeFirst()
    let now = Date()

    // Allenamento: stessa forma di SetLog.toJson in Flutter.
    var entry: [String: Any] = ["at": iso.string(from: now)]
    if let kg = step.kg { entry["kg"] = kg }
    if let reps = step.reps { entry["rip"] = reps }
    if let kind = step.jsonKind { entry["tipo"] = kind }
    var sets = session["sets"] as? [String: Any] ?? [:]
    var list = sets[step.exerciseId] as? [Any] ?? []
    list.append(entry)
    sets[step.exerciseId] = list
    session["sets"] = sets
    // Il drop successivo si calcola da questo (come AppState.logStep).
    if step.kindName == "drop", let key = step.nextKey,
      var next = session["next"] as? [String: Any]
    {
      next.removeValue(forKey: key)
      session["next"] = next
    }
    // L'esercizio aperto nell'app diventa quello del passo successivo.
    session["focus"] = queue.steps.first?.exerciseId ?? step.exerciseId
    session["updatedAt"] = iso.string(from: now)
    saveJSON(session, sessionKey)

    if step.kindName == "work" { queue.done += 1 }
    // Drop subito dopo: tre quarti del peso appena usato.
    if let next = queue.steps.first, next.kindName == "drop",
      next.exerciseId == step.exerciseId
    {
      queue.steps[0].kg = scaledWeight(step.kg, factor: 0.75, step: step.step)
    }
    saveQueue(queue)

    // Recupero (se c'è una serie dopo questa e non è in superserie o un drop).
    var restStart: Date?
    var restEnd: Date?
    if let next = queue.steps.first, step.rest > 0 {
      let end = now.addingTimeInterval(TimeInterval(step.rest))
      restStart = now
      restEnd = end
      saveJSON(
        [
          "fine": iso.string(from: end),
          "fineMs": Int64(end.timeIntervalSince1970 * 1000),
          "totale": step.rest,
          "prossimo": next.displayLabel,
        ],
        restKey
      )
      await scheduleRestNotification(at: end, label: next.displayLabel, strings: queue.strings)
    } else {
      UserDefaults.standard.removeObject(forKey: restKey)
      UNUserNotificationCenter.current()
        .removePendingNotificationRequests(withIdentifiers: [notificationId])
    }

    if #available(iOS 16.2, *) {
      for activity in Activity<RestActivityAttributes>.activities {
        let state = makeState(
          queue: queue,
          restStart: restStart,
          restEnd: restEnd,
          finished: queue.steps.isEmpty,
          accent: activity.content.state.accent
        )
        await activity.update(ActivityContent(state: state, staleDate: restEnd))
      }
    }
    WatchBridge.shared.send(storedWatchState())
    notifyFlutter("sessionChanged")
  }

  /// − / + peso della prossima serie; vale anche per le serie successive
  /// dello stesso esercizio e dello stesso tipo (come nell'app).
  func adjustWeightFromLockScreen(direction: Int) async {
    guard var queue = loadQueue(), let first = queue.steps.first else { return }
    let kg = stepWeight(first.kg, direction: direction, step: first.step)
    for i in queue.steps.indices
    where queue.steps[i].exerciseId == first.exerciseId
      && queue.steps[i].kindName == first.kindName
    {
      queue.steps[i].kg = kg
    }
    saveQueue(queue)
    let load = queue.steps[0].load(queue.strings)

    // Nell'app: valori scelti per le prossime serie (WorkoutSession.next).
    if var session = loadJSON(sessionKey) {
      var values: [String: Any] = [:]
      if let kg { values["kg"] = kg }
      if let reps = first.reps { values["rip"] = reps }
      var next = session["next"] as? [String: Any] ?? [:]
      next[first.nextKey ?? first.exerciseId] = values
      session["next"] = next
      session["updatedAt"] = iso.string(from: Date())
      saveJSON(session, sessionKey)
    }

    if #available(iOS 16.2, *) {
      for activity in Activity<RestActivityAttributes>.activities {
        var state = activity.content.state
        state.stepWeight = load
        await activity.update(ActivityContent(state: state, staleDate: state.restEnd))
      }
    }
    WatchBridge.shared.send(storedWatchState())
    notifyFlutter("sessionChanged")
  }

  func skipFromLockScreen() async {
    UserDefaults.standard.removeObject(forKey: restKey)
    UNUserNotificationCenter.current()
      .removePendingNotificationRequests(withIdentifiers: [notificationId])
    if #available(iOS 16.2, *) {
      for activity in Activity<RestActivityAttributes>.activities {
        var state = activity.content.state
        state.restStart = nil
        state.restEnd = nil
        await activity.update(ActivityContent(state: state, staleDate: nil))
      }
    }
    WatchBridge.shared.send(storedWatchState())
    notifyFlutter("restChanged")
  }

  func addFromLockScreen(seconds: Int) async {
    guard var json = loadJSON(restKey),
      let endMs = (json["fineMs"] as? NSNumber)?.doubleValue
    else { return }
    let oldEnd = Date(timeIntervalSince1970: endMs / 1000)
    guard oldEnd > Date() else { return }  // recupero già finito
    let newEnd = oldEnd.addingTimeInterval(TimeInterval(seconds))

    json["fineMs"] = Int64(newEnd.timeIntervalSince1970 * 1000)
    json["fine"] = iso.string(from: newEnd)
    json["totale"] = ((json["totale"] as? NSNumber)?.intValue ?? 0) + seconds
    saveJSON(json, restKey)

    await moveRestNotification(to: newEnd)
    if #available(iOS 16.2, *) {
      for activity in Activity<RestActivityAttributes>.activities {
        var state = activity.content.state
        state.restEnd = newEnd
        await activity.update(ActivityContent(state: state, staleDate: newEnd))
      }
    }
    WatchBridge.shared.send(storedWatchState())
    notifyFlutter("restChanged")
  }

  // MARK: - Apple Watch

  /// Colore dell'app, ricordato per i comandi che arrivano con l'app chiusa.
  private let accentKey = "accento_watch_v1"

  private func sendToWatch(_ args: [String: Any]) {
    func date(_ key: String) -> Date? {
      guard let ms = args[key] as? NSNumber else { return nil }
      return Date(timeIntervalSince1970: ms.doubleValue / 1000)
    }
    var queue: LiveQueue?
    if let raw = args["queue"],
      let data = try? JSONSerialization.data(withJSONObject: raw)
    {
      queue = try? JSONDecoder().decode(LiveQueue.self, from: data)
    }
    let accent = (args["accent"] as? NSNumber)?.intValue ?? defaultAccent
    UserDefaults.standard.set(accent, forKey: accentKey)
    WatchBridge.shared.send(
      watchState(
        queue: queue,
        restStart: date("restStartMs"),
        restEnd: date("restEndMs"),
        finished: args["finished"] as? Bool ?? false,
        accent: accent
      )
    )
  }

  /// Stato attuale dai dati salvati (coda e recupero), come lo vede la
  /// schermata di blocco.
  func storedWatchState() -> [String: Any] {
    guard let queue = loadQueue() else { return ["active": false] }
    var restStart: Date?
    var restEnd: Date?
    if let json = loadJSON(restKey),
      let endMs = (json["fineMs"] as? NSNumber)?.doubleValue
    {
      let end = Date(timeIntervalSince1970: endMs / 1000)
      if end > Date() {
        let total = (json["totale"] as? NSNumber)?.doubleValue ?? 0
        restEnd = end
        restStart = end.addingTimeInterval(-total)
      }
    }
    let stored = UserDefaults.standard.object(forKey: accentKey) as? Int
    return watchState(
      queue: queue,
      restStart: restStart,
      restEnd: restEnd,
      finished: queue.steps.isEmpty,
      accent: stored ?? defaultAccent
    )
  }

  /// Contenuto per l'app del Watch (solo tipi ammessi da WatchConnectivity).
  private func watchState(
    queue: LiveQueue?,
    restStart: Date?,
    restEnd: Date?,
    finished: Bool,
    accent: Int
  ) -> [String: Any] {
    guard let queue else { return ["active": false] }
    let strings = queue.strings
    var state: [String: Any] = [
      "active": true,
      "day": queue.dayName,
      "done": queue.done,
      "total": queue.total,
      "progress": String(format: strings?.progress ?? "%d/%d serie", queue.done, queue.total),
      "finished": finished || queue.steps.isEmpty,
      "accent": accent,
    ]
    if let step = queue.steps.first {
      state["name"] = step.name
      state["info"] = step.displayTitle
      state["load"] = step.load(strings)
      state["kind"] = step.kindName
      state["next"] = step.displayLabel
    }
    if let start = restStart, let end = restEnd, end > start {
      state["restStart"] = start.timeIntervalSince1970
      state["restEnd"] = end.timeIntervalSince1970
    }
    var labels: [String: String] = [:]
    labels["done"] = strings?.done
    labels["skip"] = strings?.skip
    labels["rest"] = strings?.rest
    labels["then"] = strings?.then
    labels["restOver"] = strings?.restOver
    labels["finished"] = strings?.finished
    labels["greatJob"] = strings?.greatJob
    labels["less"] = strings?.less
    labels["more"] = strings?.more
    labels["idleTitle"] = strings?.idleTitle
    labels["idleHint"] = strings?.idleHint
    state["labels"] = labels
    return state
  }

  // MARK: - Notifica di fine recupero

  /// Stessi testi di RestNotifications in Flutter. Riconosciuta da
  /// AppDelegate per farla suonare anche con l'app aperta.
  private func scheduleRestNotification(
    at date: Date,
    label: String,
    strings: LiveStrings?
  ) async {
    let content = UNMutableNotificationContent()
    content.title = strings?.notificationTitle ?? "Recupero finito 💪"
    let body = (strings?.notificationBody ?? "Ora: %@")
      .replacingOccurrences(of: "%@", with: label)
    content.body = label.isEmpty
      ? (strings?.notificationGeneric ?? "Vai con la prossima serie!") : body
    content.sound = .default
    content.userInfo = [Self.restNotificationMarker: true]
    let center = UNUserNotificationCenter.current()
    center.removePendingNotificationRequests(withIdentifiers: [notificationId])
    try? await center.add(
      UNNotificationRequest(
        identifier: notificationId,
        content: content,
        trigger: UNTimeIntervalNotificationTrigger(
          timeInterval: max(1, date.timeIntervalSinceNow),
          repeats: false
        )
      )
    )
  }

  static let restNotificationMarker = "schedaPalestraRecupero"

  /// Sposta la notifica di fine recupero, mantenendo testo e suono.
  private func moveRestNotification(to date: Date) async {
    let center = UNUserNotificationCenter.current()
    let pending = await center.pendingNotificationRequests()
    guard let old = pending.first(where: { $0.identifier == notificationId }) else {
      return
    }
    center.removePendingNotificationRequests(withIdentifiers: [notificationId])
    try? await center.add(
      UNNotificationRequest(
        identifier: notificationId,
        content: old.content,
        trigger: UNTimeIntervalNotificationTrigger(
          timeInterval: max(1, date.timeIntervalSinceNow),
          repeats: false
        )
      )
    )
  }

  // MARK: - Utilità

  private func loadQueue() -> LiveQueue? {
    guard let raw = UserDefaults.standard.string(forKey: queueKey),
      let data = raw.data(using: .utf8)
    else { return nil }
    return try? JSONDecoder().decode(LiveQueue.self, from: data)
  }

  private func saveQueue(_ queue: LiveQueue) {
    guard let data = try? JSONEncoder().encode(queue),
      let text = String(data: data, encoding: .utf8)
    else { return }
    UserDefaults.standard.set(text, forKey: queueKey)
  }

  private func loadJSON(_ key: String) -> [String: Any]? {
    guard let raw = UserDefaults.standard.string(forKey: key),
      let data = raw.data(using: .utf8)
    else { return nil }
    return (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
  }

  private func saveJSON(_ json: [String: Any], _ key: String) {
    guard let data = try? JSONSerialization.data(withJSONObject: json),
      let text = String(data: data, encoding: .utf8)
    else { return }
    UserDefaults.standard.set(text, forKey: key)
  }

  private func notifyFlutter(_ method: String) {
    DispatchQueue.main.async {
      self.channel?.invokeMethod(method, arguments: nil)
    }
  }
}

/// Come stepWeight in Flutter (models.dart): incremento automatico (0,5 kg
/// sotto i 10, 1 kg fino a 25, poi 2,5) oppure fisso.
func stepWeight(_ kg: Double?, direction: Int, step: Double?) -> Double? {
  func auto(_ value: Double) -> Double { value < 10 ? 0.5 : (value < 25 ? 1 : 2.5) }
  func round2(_ value: Double) -> Double { (value * 100).rounded() / 100 }
  if direction > 0 {
    guard let kg else { return step ?? 1 }
    let s = step ?? auto(kg)
    return round2(min(1000, (kg / s + 1e-9).rounded(.down) * s + s))
  }
  guard let kg else { return nil }
  let s = step ?? auto(kg - 0.001)
  let next = (kg / s - 1e-9).rounded(.up) * s - s
  return next < s / 2 ? nil : round2(next)
}

/// "62,5 kg" (o "62.5 kg" in inglese), "60 kg".
func formatKg(_ kg: Double, decimalComma: Bool = true) -> String {
  let rounded = (kg * 100).rounded() / 100
  if rounded == rounded.rounded() { return "\(Int(rounded)) kg" }
  var text = String(format: "%.2f", rounded)
  while text.hasSuffix("0") { text.removeLast() }
  return (decimalComma ? text.replacingOccurrences(of: ".", with: ",") : text) + " kg"
}

/// Come scaledWeight in Flutter: percentuale del peso arrotondata per
/// difetto all'incremento (nil sotto mezzo incremento).
func scaledWeight(_ kg: Double?, factor: Double, step: Double?) -> Double? {
  guard let kg else { return nil }
  let target = kg * factor
  let s = step ?? (target < 10 ? 0.5 : (target < 25 ? 1 : 2.5))
  let v = (target / s + 1e-9).rounded(.down) * s
  return v < s / 2 ? nil : (v * 100).rounded() / 100
}
