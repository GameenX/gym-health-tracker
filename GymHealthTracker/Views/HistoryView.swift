import SwiftUI

/// "Historial": resumen de la semana, progreso de los ejercicios y entrenamientos hechos.
struct HistoryView: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("Historial")
                    .font(.condensed(56))
                    .foregroundStyle(Theme.ink)
                    .accessibilityAddTraits(.isHeader)
                Text(weekSummary)
                    .font(.barlow(16))
                    .foregroundStyle(Theme.body)
                    .padding(.top, 6)

                if store.history.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Todavía no hay entrenamientos")
                            .font(.condensed(28))
                            .foregroundStyle(Theme.ink)
                        Text("Cuando termines una rutina, aparece acá con su duración y cómo vas progresando.")
                            .font(.barlow(15))
                            .foregroundStyle(Theme.muted)
                    }
                    .padding(18)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .glassCard(20)
                    .padding(.top, 22)
                } else {
                    let lines = store.progressLines()
                    if !lines.isEmpty {
                        sectionTitle("Progreso")
                        VStack(spacing: 0) {
                            ForEach(Array(lines.enumerated()), id: \.element.id) { i, line in
                                if i > 0 { Hairline() }
                                progressRow(line)
                            }
                        }
                        .glassCard(20)
                    }

                    sectionTitle("Entrenamientos")
                    VStack(spacing: 8) {
                        ForEach(store.history.prefix(60)) { w in
                            workoutRow(w)
                        }
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 8)
            .padding(.bottom, 16)
        }
        .scrollIndicators(.hidden)
    }

    private var weekSummary: String {
        let w = store.thisWeek
        if w.count == 0 { return "Esta semana todavía no entrenaste." }
        return "Esta semana: \(w.count) \(w.count == 1 ? "entrenamiento" : "entrenamientos"), \(w.minutes) minutos."
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text)
            .font(.barlow(20, .semibold))
            .foregroundStyle(Theme.ink)
            .padding(.top, 22)
            .padding(.leading, 4)
            .padding(.bottom, 8)
            .accessibilityAddTraits(.isHeader)
    }

    private func progressRow(_ line: AppStore.ProgressLine) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(line.name).font(.barlow(16, .semibold)).foregroundStyle(Theme.ink)
                Text(line.change)
                    .font(.barlow(14, .medium))
                    .foregroundStyle(line.improved ? Theme.green : Theme.muted)
            }
            Spacer(minLength: 0)
            Sparkline(values: line.values)
                .stroke(Theme.accentText, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                .frame(width: 76, height: 32)
                .accessibilityHidden(true)
            Text(line.now)
                .font(.condensed(24))
                .foregroundStyle(Theme.ink)
                .frame(width: 72, alignment: .trailing)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .frame(minHeight: 72)
        .accessibilityElement(children: .combine)
    }

    private func workoutRow(_ w: CompletedWorkout) -> some View {
        let minutes = max(1, Int((w.end.timeIntervalSince(w.start) / 60).rounded()))
        let early = w.exercisesDone < w.exercisesTotal
        return HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 1) {
                Text(DateText.long(w.start)).font(.barlow(14)).foregroundStyle(Theme.muted)
                Text(w.routineName).font(.condensed(24)).foregroundStyle(Theme.ink)
            }
            Spacer(minLength: 0)
            VStack(alignment: .trailing, spacing: 1) {
                Text("\(minutes) min").font(.barlow(15, .semibold)).foregroundStyle(Theme.ink)
                Text("\(w.exercisesDone) de \(w.exercisesTotal)\(early ? ", terminado antes" : "")")
                    .font(.barlow(14))
                    .foregroundStyle(early ? Theme.amber : Theme.muted)
                if w.savedToHealth {
                    Label("En Salud", systemImage: "heart.fill")
                        .font(.barlow(13, .medium))
                        .foregroundStyle(Theme.pulseFg)
                        .labelStyle(.titleAndIcon)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .glassCard(18)
        .accessibilityElement(children: .combine)
    }
}

/// Línea de tendencia mínima.
struct Sparkline: Shape {
    var values: [Double]

    func path(in rect: CGRect) -> Path {
        var p = Path()
        guard values.count > 1, let lo = values.min(), let hi = values.max() else { return p }
        let inset: CGFloat = 4
        let w = rect.width - inset * 2, h = rect.height - inset * 2
        for (i, v) in values.enumerated() {
            let x = rect.minX + inset + CGFloat(i) / CGFloat(values.count - 1) * w
            let y = rect.minY + inset + (hi == lo ? h / 2 : (1 - CGFloat((v - lo) / (hi - lo))) * h)
            if i == 0 { p.move(to: CGPoint(x: x, y: y)) } else { p.addLine(to: CGPoint(x: x, y: y)) }
        }
        return p
    }
}
