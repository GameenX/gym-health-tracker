import SwiftUI

/// Vista previa de un ejercicio: animación, series y consejo.
/// Se abre desde "Elegí ejercicios" y desde la lista de la rutina.
struct ExercisePreviewSheet: View {
    let exercise: Exercise
    /// Botón principal opcional (por ejemplo, "Agregar a la rutina").
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    @Environment(\.dismiss) private var dismiss
    @State private var playing = true

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SheetGrabber().padding(.top, 10)

            ZStack {
                Color.clear.glassCard(24)
                ExerciseFigure(exercise: exercise, playing: playing)
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        Button { playing.toggle() } label: {
                            Image(systemName: playing ? "pause.fill" : "play.fill")
                                .font(.system(size: 16))
                                .foregroundStyle(Theme.ink)
                                .frame(width: 44, height: 44)
                                .background(Theme.glassSubtle, in: Circle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(playing ? "Pausar animación" : "Reproducir animación")
                        .padding(8)
                    }
                }
            }
            .frame(height: 200)
            .padding(.top, 14)

            Text("\(exercise.group), \(exercise.shortDetail)")
                .font(.barlow(15, .semibold))
                .foregroundStyle(Theme.accentText)
                .padding(.top, 16)
            Text(exercise.name)
                .font(.condensed(34))
                .foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Text(exercise.tip)
                .font(.barlow(16))
                .foregroundStyle(Theme.body)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 6)

            Spacer(minLength: 12)

            if let actionTitle, let action {
                Button(actionTitle) {
                    action()
                    dismiss()
                }
                .buttonStyle(PrimaryButtonStyle(height: 56))
            }
            Button("Cerrar") { dismiss() }
                .buttonStyle(PlainTextButtonStyle(color: Theme.muted, size: 16))
                .frame(maxWidth: .infinity)
                .padding(.bottom, 4)
        }
        .padding(.horizontal, 20)
    }
}

/// Botón redondo para abrir la vista previa desde una fila.
struct PreviewButton: View {
    let exerciseName: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "play.circle")
                .font(.system(size: 22, weight: .regular))
                .foregroundStyle(Theme.accentText)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Ver cómo se hace \(exerciseName)")
    }
}
