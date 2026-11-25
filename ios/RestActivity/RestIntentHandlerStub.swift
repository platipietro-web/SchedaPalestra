// Solo nell'estensione: i pulsanti della Live Activity vengono eseguiti
// dall'app (vedi Runner/RestActivityController.swift), mai da qui.

enum RestIntentHandler {
  static func completeSet() async {}
  static func adjustWeight(direction: Int) async {}
  static func skip() async {}
  static func add(seconds: Int) async {}
}
