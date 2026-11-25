// Estensione: aspetto della Live Activity su schermata di blocco e
// Dynamic Island.
//
// Due modalità:
// - serie: esercizio, "Serie 3 di 4 · 10 rip.", − peso + e "Fatta";
// - recupero: conto alla rovescia, barra, +15s e Salta, e cosa viene dopo.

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
          ActivityBody(info: info, compact: true)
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
  enum Mode { case set, rest, finished }

  let mode: Mode
  let title: String
  let subtitle: String
  let symbol: String
  let progress: String
  let accent: Color
  let restRange: ClosedRange<Date>?
  let weight: String
  let hasStep: Bool

  init(context: ActivityViewContext<RestActivityAttributes>) {
    let state = context.state
    accent = Color(argb: state.accent)
    progress = state.progress
    weight = state.stepWeight
    hasStep = state.hasStep
    // Dopo la fine del recupero l'attività diventa "stale" (vedi staleDate)
    // e si torna a mostrare la serie da fare.
    let resting = state.restRange != nil && !context.isStale
    restRange = resting ? state.restRange : nil
    if state.finished || !state.hasStep {
      mode = .finished
      title = state.finished ? "Allenamento completato" : context.attributes.dayName
      subtitle = state.finished ? context.attributes.dayName : ""
      symbol = state.finished ? "trophy.fill" : "dumbbell.fill"
    } else if resting {
      mode = .rest
      title = "Recupero"
      subtitle = "Poi: \(state.stepName) · \(state.stepInfo) · \(state.stepWeight)"
      symbol = "timer"
    } else {
      mode = .set
      title = state.stepName
      let restOver = state.restRange != nil
      subtitle = (restOver ? "Recupero finito · " : "") + state.stepInfo
      symbol = restOver ? "bolt.fill" : "dumbbell.fill"
    }
  }
}

private struct LockScreenView: View {
  let info: Info

  var body: some View {
    VStack(alignment: .leading, spacing: 10) {
      HStack(spacing: 8) {
        Image(systemName: info.symbol)
          .font(.subheadline.weight(.bold))
          .foregroundStyle(info.accent)
        Text(info.title)
          .font(.headline)
          .foregroundStyle(.white)
          .lineLimit(1)
        Spacer(minLength: 8)
        Text(info.progress)
          .font(.subheadline.weight(.semibold))
          .foregroundStyle(.white.opacity(0.7))
      }
      ActivityBody(info: info, compact: false)
    }
    .padding(16)
  }
}

/// Contenuto principale, uguale su schermata di blocco e Dynamic Island.
private struct ActivityBody: View {
  let info: Info
  let compact: Bool

  var body: some View {
    VStack(alignment: .leading, spacing: compact ? 6 : 10) {
      switch info.mode {
      case .rest:
        if let range = info.restRange {
          HStack(alignment: .center, spacing: 12) {
            Text(timerInterval: range, countsDown: true)
              .font(.system(size: compact ? 38 : 46, weight: .bold, design: .rounded))
              .monospacedDigit()
              .foregroundStyle(.white)
              .lineLimit(1)
            Spacer(minLength: 8)
            RestButtons(accent: info.accent)
          }
          ProgressView(timerInterval: range, countsDown: true) {
            EmptyView()
          } currentValueLabel: {
            EmptyView()
          }
          .tint(info.accent)
        }
        subtitle
      case .set:
        subtitle
        SetControls(weight: info.weight, accent: info.accent)
      case .finished:
        subtitle
      }
    }
  }

  @ViewBuilder private var subtitle: some View {
    if !info.subtitle.isEmpty {
      Text(info.subtitle)
        .font(.subheadline.weight(.medium))
        .foregroundStyle(.white.opacity(0.85))
        .lineLimit(1)
    }
  }
}

/// − peso +  e  "Fatta" (da iOS 17; prima solo il peso).
private struct SetControls: View {
  let weight: String
  let accent: Color

  var body: some View {
    HStack(spacing: 10) {
      if #available(iOS 17.0, *) {
        Button(intent: AdjustWeightIntent(direction: -1)) {
          Image(systemName: "minus")
            .font(.body.weight(.bold))
            .frame(width: 40, height: 40)
            .background(.white.opacity(0.16), in: Circle())
        }
      }
      Text(weight)
        .font(.system(size: 22, weight: .bold, design: .rounded))
        .monospacedDigit()
        .foregroundStyle(.white)
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .frame(minWidth: 86)
      if #available(iOS 17.0, *) {
        Button(intent: AdjustWeightIntent(direction: 1)) {
          Image(systemName: "plus")
            .font(.body.weight(.bold))
            .frame(width: 40, height: 40)
            .background(.white.opacity(0.16), in: Circle())
        }
        Spacer(minLength: 6)
        Button(intent: CompleteSetIntent()) {
          Label("Fatta", systemImage: "checkmark")
            .font(.body.weight(.bold))
            .padding(.horizontal, 16)
            .frame(minHeight: 44)
            .background(doneGreen, in: Capsule())
        }
      }
    }
    .buttonStyle(.plain)
    .foregroundStyle(.white)
  }
}

/// +15s e Salta (da iOS 17).
private struct RestButtons: View {
  let accent: Color

  var body: some View {
    if #available(iOS 17.0, *) {
      HStack(spacing: 8) {
        Button(intent: AddRestTimeIntent()) {
          Text("+15s")
            .font(.subheadline.weight(.bold))
            .frame(minWidth: 52, minHeight: 40)
            .background(.white.opacity(0.16), in: Capsule())
        }
        Button(intent: SkipRestIntent()) {
          Label("Salta", systemImage: "forward.end.fill")
            .font(.subheadline.weight(.bold))
            .padding(.horizontal, 12)
            .frame(minHeight: 40)
            .background(accent, in: Capsule())
        }
      }
      .buttonStyle(.plain)
      .foregroundStyle(.white)
    }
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
