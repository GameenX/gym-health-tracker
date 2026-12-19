import SwiftUI

/// Figura animada del ejercicio, con pausa y respeto por "Reducir movimiento".
struct ExerciseFigure: View {
    let exercise: Exercise
    let playing: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: !playing || reduceMotion)) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            let animating = playing && !reduceMotion
            let p = animating ? sin(t * 2 * .pi / period) : 0
            if exercise.motion.isMachine {
                // 0 → 1 → 0 con aceleración suave. En pausa queda donde estaba;
                // con "Reducir movimiento" muestra la mitad del recorrido.
                let cycle = reduceMotion ? 0.25 : (t / period).truncatingRemainder(dividingBy: 1)
                let phase = 0.5 - 0.5 * cos(cycle * 2 * .pi)
                MachineFigure(motion: exercise.motion, phase: phase, cycle: cycle)
                    .frame(maxWidth: 300, maxHeight: 170)
                    .padding(.horizontal, 8)
            } else {
            VStack(spacing: 6) {
                figure(phase: p)
                Capsule()
                    .fill(Theme.idle)
                    .frame(width: 180, height: 6)
                    .overlay {
                        if exercise.motion == .hold {
                            Capsule()
                                .fill(Theme.accent)
                                .frame(width: 120, height: 4)
                                .opacity(0.25 + 0.75 * (p + 1) / 2)
                        }
                    }
            }
            }
        }
        .accessibilityElement()
        .accessibilityLabel("\(exercise.name), animación")
    }

    private var period: Double {
        switch exercise.motion {
        case .cardio: return 1.6
        case .hold: return 2.0
        case .alternatingCurl: return 4.4
        default: return exercise.motion.isMachine ? 2.8 : 2.4
        }
    }

    @ViewBuilder
    private func figure(phase p: Double) -> some View {
        let base = Image(systemName: exercise.symbol)
            .font(.system(size: 92, weight: .regular))
            .symbolRenderingMode(.palette)
            .foregroundStyle(Theme.ink, Theme.accent)
            .frame(height: 112)
        switch exercise.motion {
        case .press:
            base.offset(y: -8 * p).scaleEffect(x: 1, y: 1 + 0.03 * p, anchor: .bottom)
        case .pull:
            base.offset(y: 8 * p)
        case .squat:
            base.scaleEffect(x: 1 + 0.03 * (p + 1) / 2, y: 1 - 0.12 * (p + 1) / 2, anchor: .bottom)
        case .rotate:
            base.rotationEffect(.degrees(7 * p))
        case .hold:
            base.scaleEffect(1 + 0.015 * p)
        case .cardio:
            base.offset(x: 12 * p).rotationEffect(.degrees(-4 * p))
        default:
            base
        }
    }
}
