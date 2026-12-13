// Estensione: aspetto della Live Activity su schermata di blocco e
// Dynamic Island.
//
// Un'unica disposizione, valida sempre:
//   1. esercizio e "Serie 3 di 4";
//   2. solo durante il recupero: conto alla rovescia, barra, +15s, salta;
//   3. sempre: − carico + e "Fatta".
// I comandi della serie restano visibili anche durante il recupero: a schermo
// spento iOS può ritardare il ridisegno a fine recupero (resterebbe "0:00"),
// e così "Fatta" è comunque a portata di dito.

import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

@main
struct RestActivityBundle: WidgetBundle {
  var body: some Widget {
    RestLiveActivity()
  }
}

private let doneGreen = Color(red: 0.18, green: 0.62, blue: 0.27)

struct RestLiveActivity: Widget {
  var body: some WidgetConfiguration {
    ActivityConfiguration(for: RestActivityAttributes.self) { context in
      LockScreenView(info: Info(context: context))
        .activityBackgroundTint(Color(red: 0.09, green: 0.07, blue: 0.06).opacity(0.94))
        .activitySystemActionForegroundColor(.white)
    } dynamicIsland: { context in
      let info = Info(context: context)
      return DynamicIsland {
        DynamicIslandExpandedRegion(.leading) {
          Image(systemName: info.symbol)
            .font(.title3.weight(.bold))
            .foregroundStyle(info.accent)
            .padding(.leading, 6)
        }
        DynamicIslandExpandedRegion(.trailing) {
          Text(info.progress)
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)
            .padding(.trailing, 6)
        }
        DynamicIslandExpandedRegion(.center) {
          Text(info.title)
            .font(.headline)
            .foregroundStyle(.white)
            .lineLimit(1)
        }
        DynamicIslandExpandedRegion(.bottom) {
          ActivityBody(info: info)
            .padding(.horizontal, 6)
        }
      } compactLeading: {
        Image(systemName: info.symbol)
          .foregroundStyle(info.accent)
      } compactTrailing: {
        if let range = info.restRange {
          Text(timerInterval: range, countsDown: true)
            .monospacedDigit()
            .font(.caption.weight(.semibold))
            .foregroundStyle(info.accent)
            .frame(maxWidth: 46)
        } else {
          Text(info.progress.components(separatedBy: " ").first ?? "")
            .font(.caption.weight(.semibold))
            .foregroundStyle(info.accent)
        }
      } minimal: {
        Image(systemName: info.symbol)
          .foregroundStyle(info.accent)
      }
      .keylineTint(info.accent)
    }
  }
}

/// Testi e stato calcolati una volta per tutte le viste.
private struct Info {
  let finished: Bool
  let title: String
  let setLabel: String
  let load: String
  let symbol: String
  let progress: String
  let accent: Color
  /// Recupero in corso (nil se non c'è o se iOS l'ha già segnato finito).
  let restRange: ClosedRange<Date>?
  /// iOS ha ridisegnato dopo la fine del recupero.
  let restOver: Bool
  let state: RestActivityAttributes.ContentState

  init(context: ActivityViewContext<RestActivityAttributes>) {
    let state = context.state
    self.state = state
    accent = Color(argb: state.accent)
    progress = state.progress
    load = state.stepWeight
    setLabel = state.stepInfo
    finished = state.finished || !state.hasStep
    // Dopo la fine del recupero l'attività diventa "stale" (vedi staleDate),
    // quando e se iOS la ridisegna.
    let hasRest = state.restRange != nil
    restRange = hasRest && !context.isStale ? state.restRange : nil
    restOver = hasRest && context.isStale
    if finished {
      title = state.finished
        ? state.label("finished", "Allenamento completato") : context.attributes.dayName
      symbol = state.finished ? "trophy.fill" : "dumbbell.fill"
    } else {
      title = state.stepName
      symbol = restRange != nil ? "timer" : (restOver ? "bolt.fill" : "dumbbell.fill")
    }
  }
}

private struct LockScreenView: View {
  let info: Info

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack(spacing: 8) {
        Image(systemName: info.symbol)
          .font(.subheadline.weight(.bold))
          .foregroundStyle(info.accent)
        Text(info.title)
          .font(.headline)
          .foregroundStyle(.white)
          .lineLimit(1)
        Spacer(minLength: 8)
        Text(info.finished ? info.progress : info.setLabel)
          .font(.subheadline.weight(.semibold))
          .foregroundStyle(.white.opacity(0.7))
          .lineLimit(1)
      }
      ActivityBody(info: info)
    }
    .padding(.horizontal, 16)
    .padding(.vertical, 14)
  }
}

/// Contenuto principale, uguale su schermata di blocco e Dynamic Island.
private struct ActivityBody: View {
  let info: Info

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      if info.finished {
        Text(info.state.label("greatJob", "Ottimo lavoro!"))
          .font(.subheadline.weight(.medium))
          .foregroundStyle(.white.opacity(0.85))
      } else {
        if let range = info.restRange {
          RestRow(range: range, accent: info.accent, state: info.state)
        } else if info.restOver {
          Label(info.state.label("restOver", "Recupero finito, vai!"), systemImage: "bolt.fill")
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(info.accent)
        }
        SetControls(load: info.load, state: info.state)
      }
    }
  }
}

/// Conto alla rovescia compatto con barra, +15s e salta.
private struct RestRow: View {
  let range: ClosedRange<Date>
  let accent: Color
  let state: RestActivityAttributes.ContentState

  var body: some View {
    HStack(alignment: .center, spacing: 10) {
      Text(timerInterval: range, countsDown: true)
        .font(.system(size: 34, weight: .bold, design: .rounded))
        .monospacedDigit()
        .foregroundStyle(.white)
        .lineLimit(1)
        .frame(minWidth: 84, alignment: .leading)
      ProgressView(timerInterval: range, countsDown: true) {
        EmptyView()
      } currentValueLabel: {
        EmptyView()
      }
      .tint(accent)
      if #available(iOS 17.0, *) {
        Button(intent: AddRestTimeIntent()) {
          Text("+15s")
            .font(.subheadline.weight(.bold))
            .frame(minWidth: 50, minHeight: 36)
            .background(.white.opacity(0.16), in: Capsule())
        }
        Button(intent: SkipRestIntent()) {
          Image(systemName: "forward.end.fill")
            .font(.subheadline.weight(.bold))
            .frame(width: 36, height: 36)
            .background(.white.opacity(0.16), in: Circle())
        }
        .accessibilityLabel(state.label("skipRest", "Salta il recupero"))
      }
    }
    .buttonStyle(.plain)
    .foregroundStyle(.white)
  }
}

/// − carico +  e  "Fatta" (pulsanti da iOS 17; prima solo il carico).
private struct SetControls: View {
  let load: String
  let state: RestActivityAttributes.ContentState

  var body: some View {
    HStack(spacing: 8) {
      if #available(iOS 17.0, *) {
        Button(intent: AdjustWeightIntent(direction: -1)) {
          Image(systemName: "minus")
            .font(.body.weight(.bold))
            .frame(width: 40, height: 40)
            .background(.white.opacity(0.16), in: Circle())
        }
        .accessibilityLabel(state.label("less", "Meno peso"))
      }
      Text(load)
        .font(.system(size: 20, weight: .bold, design: .rounded))
        .monospacedDigit()
        .foregroundStyle(.white)
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .frame(minWidth: 70)
      if #available(iOS 17.0, *) {
        Button(intent: AdjustWeightIntent(direction: 1)) {
          Image(systemName: "plus")
            .font(.body.weight(.bold))
            .frame(width: 40, height: 40)
            .background(.white.opacity(0.16), in: Circle())
        }
        .accessibilityLabel(state.label("more", "Più peso"))
        Spacer(minLength: 4)
        Button(intent: CompleteSetIntent()) {
          Label(state.label("done", "Fatta"), systemImage: "checkmark")
            .font(.body.weight(.bold))
            .padding(.horizontal, 14)
            .frame(minHeight: 44)
            .background(doneGreen, in: Capsule())
        }
      }
    }
    .buttonStyle(.plain)
    .foregroundStyle(.white)
  }
}

extension Color {
  init(argb: Int) {
    let value = UInt32(truncatingIfNeeded: argb)
    self.init(
      .sRGB,
      red: Double((value >> 16) & 0xFF) / 255,
      green: Double((value >> 8) & 0xFF) / 255,
      blue: Double(value & 0xFF) / 255,
      opacity: 1
    )
  }
}
