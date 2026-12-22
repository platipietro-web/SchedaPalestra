import SwiftUI

/// App per Apple Watch: segui l'allenamento in corso sull'iPhone e segna le
/// serie dal polso. Non salva dati propri: mostra ciò che manda l'iPhone.
@main
struct SchedaWatchApp: App {
  @StateObject private var model = WatchModel()

  var body: some Scene {
    WindowGroup {
      ContentView()
        .environmentObject(model)
    }
  }
}
