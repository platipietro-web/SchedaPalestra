import Flutter
import HealthKit

/// Apple Salute: salva gli allenamenti conclusi come "allenamento di forza".
/// Solo scrittura: l'app non legge nessun dato.
final class HealthController {
  static let shared = HealthController()

  private lazy var store = HKHealthStore()
  private var channel: FlutterMethodChannel?

  func attach(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(
      name: "scheda_palestra/health",
      binaryMessenger: messenger
    )
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self else {
        result(false)
        return
      }
      switch call.method {
      case "isAvailable":
        result(HKHealthStore.isHealthDataAvailable())
      case "authorize":
        self.authorize(result)
      case "saveWorkout":
        self.save(call.arguments as? [String: Any] ?? [:], result)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    self.channel = channel
  }

  private func authorize(_ result: @escaping FlutterResult) {
    guard HKHealthStore.isHealthDataAvailable() else {
      result(false)
      return
    }
    let type = HKObjectType.workoutType()
    store.requestAuthorization(toShare: [type], read: nil) { [weak self] success, error in
      if let error { NSLog("Salute: \(error)") }
      DispatchQueue.main.async {
        result(success && self?.store.authorizationStatus(for: type) == .sharingAuthorized)
      }
    }
  }

  private func save(_ args: [String: Any], _ result: @escaping FlutterResult) {
    let type = HKObjectType.workoutType()
    guard HKHealthStore.isHealthDataAvailable(),
      store.authorizationStatus(for: type) == .sharingAuthorized,
      let startMs = (args["start"] as? NSNumber)?.doubleValue,
      let endMs = (args["end"] as? NSNumber)?.doubleValue,
      endMs > startMs
    else {
      result(false)
      return
    }
    let start = Date(timeIntervalSince1970: startMs / 1000)
    let end = Date(timeIntervalSince1970: endMs / 1000)

    let configuration = HKWorkoutConfiguration()
    configuration.activityType = .traditionalStrengthTraining
    configuration.locationType = .indoor
    let builder = HKWorkoutBuilder(
      healthStore: store,
      configuration: configuration,
      device: .local()
    )
    func finish(_ ok: Bool) {
      DispatchQueue.main.async { result(ok) }
    }
    builder.beginCollection(withStart: start) { ok, error in
      guard ok else {
        NSLog("Salute: \(String(describing: error))")
        return finish(false)
      }
      builder.addMetadata([HKMetadataKeyIndoorWorkout: true]) { _, _ in
        builder.endCollection(withEnd: end) { ok, error in
          guard ok else {
            NSLog("Salute: \(String(describing: error))")
            return finish(false)
          }
          builder.finishWorkout { workout, error in
            if let error { NSLog("Salute: \(error)") }
            finish(workout != nil)
          }
        }
      }
    }
  }
}
