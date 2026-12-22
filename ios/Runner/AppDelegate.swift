import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Necessario per far suonare la notifica di fine recupero anche con l'app aperta.
    UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate
    // App per Apple Watch: stato dell'allenamento e comandi dal polso.
    WatchBridge.shared.activate()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  /// La notifica di fine recupero creata dalla schermata di blocco non è
  /// del plugin delle notifiche: con l'app aperta suona soltanto (come quella
  /// creata da Flutter, che non mostra il banner).
  override func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    if notification.request.content.userInfo[RestActivityController.restNotificationMarker] != nil {
      completionHandler([.sound])
      return
    }
    super.userNotificationCenter(
      center,
      willPresent: notification,
      withCompletionHandler: completionHandler
    )
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    // Live Activity del recupero (schermata di blocco e Dynamic Island).
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "RestActivityController") {
      RestActivityController.shared.attach(messenger: registrar.messenger())
    }
    // Schede da codici QR e da file aperti con altre app.
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "IncomingController") {
      IncomingController.shared.attach(messenger: registrar.messenger())
      registrar.addSceneDelegate(IncomingController.shared)
    }
    // Apple Salute.
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "HealthController") {
      HealthController.shared.attach(messenger: registrar.messenger())
    }
    // Lettura della scheda di carta dalle foto.
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "TextRecognizer") {
      TextRecognizer.shared.attach(messenger: registrar.messenger())
    }
  }
}
