import SwiftUI
import WatchKit

/// Una schermata per ogni momento: serie da fare, recupero, allenamento
/// finito, nessun allenamento. Con il polso abbassato (schermo sempre
/// attivo) restano solo le informazioni, senza pulsanti.
struct ContentView: View {
  @EnvironmentObject private var model: WatchModel

  private enum Phase { case idle, set, rest, finished }

  private var phase: Phase {
    let s = model.state
    if !s.active { return .idle }
    if s.isResting() { return .rest }
    if s.finished || s.name == nil { return .finished }
    return .set
  }

  var body: some View {
    NavigationStack {
      Group {
        switch phase {
        case .idle: IdleView()
        case .set: SetView()
        case .rest: RestView()
        case .finished: FinishedView()
        }
      }
      .navigationTitle(model.state.active ? model.state.progress : "")
      .navigationBarTitleDisplayMode(.inline)
      // Durante il recupero tutto lo spazio va al conto alla rovescia.
      .toolbar(phase == .rest ? .hidden : .automatic, for: .navigationBar)
    }
    .tint(model.state.accentColor)
    .animation(.easeInOut(duration: 0.25), value: phase)
  }
}

// MARK: - Serie da fare

/// Tutto a vista senza scorrere: esercizio, peso con − / + e "Fatta",
/// grande per le dita sudate. L'avanzamento è nel titolo ("6/16 serie").
private struct SetView: View {
  @EnvironmentObject private var model: WatchModel
  @Environment(\.isLuminanceReduced) private var dimmed

  var body: some View {
    let s = model.state
    VStack(alignment: .leading, spacing: 2) {
      Text(s.info ?? "")
        .font(.footnote.weight(.semibold))
        .foregroundStyle(.tint)
        .lineLimit(1)
      Text(s.name ?? "")
        .font(.headline)
        .lineLimit(2)
        .minimumScaleFactor(0.75)
      Spacer(minLength: 4)
      HStack(spacing: 4) {
        if !dimmed {
          StepButton(systemName: "minus", label: model.label("less")) {
            model.send("weightDown")
          }
        }
        Text(s.load ?? "")
          .font(.system(.title3, design: .rounded).weight(.bold))
          .monospacedDigit()
          .lineLimit(1)
          .minimumScaleFactor(0.6)
          .frame(maxWidth: .infinity)
          .layoutPriority(1)
        if !dimmed {
          StepButton(systemName: "plus", label: model.label("more")) {
            model.send("weightUp")
          }
        }
      }
      if !dimmed {
        Button {
          model.send("done")
        } label: {
          HStack(spacing: 6) {
            if model.pending == "done" {
              ProgressView().frame(width: 18, height: 18)
            } else {
              Image(systemName: "checkmark").fontWeight(.bold)
            }
            Text(model.label("done"))
          }
          .font(.headline)
          .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .padding(.top, 4)
      }
    }
    .disabled(model.pending != nil)
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
  }
}

/// − / + peso: cerchio tenue nel colore dell'app.
private struct StepButton: View {
  let systemName: String
  let label: String
  let action: () -> Void

  var body: some View {
    Button(action: action) {
      Image(systemName: systemName)
        .font(.system(size: 15, weight: .bold))
        .foregroundStyle(.tint)
        .frame(width: 34, height: 34)
        .background(Circle().fill(.tint.opacity(0.22)))
    }
    .buttonStyle(.plain)
    .accessibilityLabel(label)
  }
}

// MARK: - Recupero

/// Conto alla rovescia grande, poi "+15s" e "Salta". L'anello si adatta
/// allo spazio di ogni modello (40 mm → 49 mm).
private struct RestView: View {
  @EnvironmentObject private var model: WatchModel
  @Environment(\.isLuminanceReduced) private var dimmed

  var body: some View {
    let s = model.state
    if let start = s.restStart, let end = s.restEnd {
      GeometryReader { geo in
        let buttons: CGFloat = dimmed ? 0 : 48
        let ring = max(60, min(geo.size.width * 0.62, geo.size.height - buttons - 26))
        VStack(spacing: 4) {
          ZStack {
            RestRing(start: start, end: end)
            VStack(spacing: 0) {
              Text(timerInterval: start...end, countsDown: true, showsHours: false)
                .font(.system(size: ring * 0.3, weight: .bold, design: .rounded))
                .monospacedDigit()
                .minimumScaleFactor(0.7)
                .lineLimit(1)
                .padding(.horizontal, 10)
              Text(model.label("rest"))
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .padding(.horizontal, 4)
            }
          }
          .frame(width: ring, height: ring)
          if let name = s.name {
            Text(model.label("then").replacingOccurrences(of: "%@", with: name))
              .font(.caption2)
              .foregroundStyle(.secondary)
              .lineLimit(1)
          }
          Spacer(minLength: 0)
          if !dimmed {
            HStack(spacing: 6) {
              Button("+15s") { model.send("add15") }
                .buttonStyle(.bordered)
              Button {
                model.send("skip")
              } label: {
                Label(model.label("skip"), systemImage: "forward.end.fill")
                  .labelStyle(.titleAndIcon)
              }
              .buttonStyle(.borderedProminent)
            }
            .font(.footnote.weight(.semibold))
            .disabled(model.pending != nil)
          }
        }
        .frame(width: geo.size.width, height: geo.size.height)
      }
    }
  }
}

/// Anello del recupero: si svuota mentre il tempo passa (come nell'app).
private struct RestRing: View {
  let start: Date
  let end: Date

  var body: some View {
    TimelineView(.periodic(from: .now, by: 1)) { context in
      let total = end.timeIntervalSince(start)
      let left = max(0, end.timeIntervalSince(context.date))
      let fraction = total > 0 ? left / total : 0
      ZStack {
        Circle()
          .stroke(.white.opacity(0.15), lineWidth: 8)
        Circle()
          .trim(from: 0, to: fraction)
          .stroke(.tint, style: StrokeStyle(lineWidth: 8, lineCap: .round))
          .rotationEffect(.degrees(-90))
          .animation(.linear(duration: 1), value: fraction)
      }
    }
    .accessibilityHidden(true)
  }
}

// MARK: - Fine e attesa

private struct FinishedView: View {
  @EnvironmentObject private var model: WatchModel

  var body: some View {
    VStack(spacing: 6) {
      Image(systemName: "trophy.fill")
        .font(.system(size: 38))
        .foregroundStyle(.tint)
        .padding(.bottom, 2)
      Text(model.label("finished"))
        .font(.headline)
        .multilineTextAlignment(.center)
        .lineLimit(2)
        .minimumScaleFactor(0.85)
        .fixedSize(horizontal: false, vertical: true)
      Text(model.label("greatJob"))
        .font(.footnote)
        .foregroundStyle(.secondary)
      if !model.state.day.isEmpty {
        Text(model.state.day)
          .font(.caption2)
          .foregroundStyle(.secondary)
          .lineLimit(1)
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
  }
}

private struct IdleView: View {
  @EnvironmentObject private var model: WatchModel

  var body: some View {
    ScrollView {
      VStack(spacing: 8) {
        ZStack {
          Circle().fill(.tint.opacity(0.2))
          Image(systemName: "dumbbell.fill")
            .font(.system(size: 24, weight: .semibold))
            .foregroundStyle(.tint)
        }
        .frame(width: 48, height: 48)
        Text(model.label("idleTitle"))
          .font(.headline)
          .multilineTextAlignment(.center)
        Text(model.label("idleHint"))
          .font(.footnote)
          .foregroundStyle(.secondary)
          .multilineTextAlignment(.center)
      }
      .frame(maxWidth: .infinity)
    }
  }
}
