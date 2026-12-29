import SwiftUI
import UIKit

/// La rutina en curso: ejercicio actual, series, pregunta final y resumen.
struct WorkoutView: View {
    @ObservedObject var session: WorkoutSession
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var health: HealthManager
    @EnvironmentObject private var heartMonitor: BluetoothHeartRateMonitor
    @Environment(\.dismiss) private var dismiss

    @State private var heartSheet = false
    @State private var recorded = false
    @FocusState private var focused: FieldID?

    struct FieldID: Hashable {
        var exercise: Int
        var set: Int
        var isWeight: Bool
    }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 0) {
                header
                progress.padding(.top, 16)
                if session.showFinal {
                    finalContent
                } else {
                    exerciseContent.id(session.current)
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 8)
            .background { AppBackground() }
            .toolbar(.hidden, for: .navigationBar)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Listo") { focused = nil }.font(.barlow(17, .semibold))
                }
            }
        }
        .sheet(isPresented: $session.listOpen) {
            ExerciseListSheet(session: session)
                .presentationDetents([.large])
                .glassSheet()
        }
        .background {
            Color.clear
                .sheet(isPresented: $session.askOpen, onDismiss: {
                    // Deslizar para cerrar equivale a "Omitir".
                    if !session.currentDone && session.logs[session.current].allSatisfy(\.done) {
                        session.finish(nil, store: store)
                    }
                }) {
                    EffortSheet(session: session)
                        .presentationDetents([.height(500)])
                        .glassSheet()
                }
        }
        .background {
            Color.clear
                .sheet(isPresented: $heartSheet) {
                    HeartRateSheet(session: session)
                        .presentationDetents([.large])
                        .glassSheet()
                }
        }
        .background {
            Color.clear
                .sheet(isPresented: $session.setsAskOpen) {
                    SetsConfirmSheet(session: session)
                        .presentationDetents([.height(340)])
                        .glassSheet()
                }
        }
        .background {
            Color.clear
                .sheet(isPresented: $session.quitOpen) {
                    QuitSheet(session: session) { dismiss() }
                        .presentationDetents([.height(360)])
                        .glassSheet()
                }
        }
        .onAppear(perform: begin)
        .onDisappear(perform: stop)
        .onChange(of: session.showFinal) { _, isFinal in
            if isFinal { finished() }
        }
    }

    // MARK: - Ciclo de vida

    private func begin() {
        UIApplication.shared.isIdleTimerDisabled = true
        health.refreshStatus()
        if store.healthEnabled { health.startObservingHeartRate(since: session.start) }
        heartMonitor.onReading = { [weak session = self.session] bpm, date in
            session?.addOwnHeartRate(Double(bpm), at: date)
        }
        Task {
            if store.healthEnabled, let kg = await health.latestBodyMass() { session.bodyMassKg = kg }
        }
    }

    private func stop() {
        UIApplication.shared.isIdleTimerDisabled = false
        health.stopObservingHeartRate()
        heartMonitor.onReading = nil
    }

    private func finished() {
        session.markEnded()
        Task {
            if store.healthEnabled {
                session.healthHeartValues = await health.heartRates(from: session.start, to: session.end ?? .now)
            }
            if !recorded {
                session.record(into: store)
                recorded = true
            }
        }
    }

    private func close() {
        if session.showFinal || session.count == 0 {
            dismiss()
        } else {
            session.quitOpen = true
        }
    }

    // MARK: - Pulso

    /// Pulso actual: banda Bluetooth > Salud (otro dispositivo) > última medición con la cámara.
    private var currentBPM: Int? {
        if let b = heartMonitor.bpm, heartMonitor.isConnected { return b }
        if let h = health.latestHealthHeartRate, let d = health.latestHealthHeartRateDate, Date.now.timeIntervalSince(d) < 600 {
            return Int(h.rounded())
        }
        if let own = session.ownHeartSamples.last, Date.now.timeIntervalSince(own.date) < 600 {
            return Int(own.bpm.rounded())
        }
        return nil
    }

    @ViewBuilder
    private var pulseBadge: some View {
        if store.healthEnabled && health.isAvailable && !health.isConnected && !heartMonitor.isConnected {
            Button {
                Task {
                    // Si Salud no se puede conectar, muestra el motivo y las otras fuentes de pulso.
                    if await !health.connect() { heartSheet = true }
                }
            } label: {
                Text("Conectar Salud")
                    .font(.barlow(14, .semibold))
                    .foregroundStyle(Theme.pulseFg)
                    .padding(.horizontal, 12)
                    .frame(height: 40)
                    .background(Theme.pulseBg, in: Capsule())
            }
            .buttonStyle(.plain)
            .padding(8)
        } else {
            Button { heartSheet = true } label: {
                HStack(spacing: 6) {
                    Image(systemName: "heart.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.heart)
                    Text(currentBPM.map { "\($0) lpm" } ?? "Medir pulso")
                        .font(.barlow(14, .semibold))
                        .foregroundStyle(Theme.pulseFg)
                        .monospacedDigit()
                }
                .padding(.horizontal, 10)
                .frame(height: 32)
                .background(Theme.pulseBg, in: Capsule())
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(currentBPM.map { "Pulso \($0) latidos por minuto. Ver fuentes de pulso" } ?? "Medir pulso")
            .padding(.top, 6)
            .padding(.trailing, 12)
        }
    }

    // MARK: - Encabezado y progreso

    private var header: some View {
        HStack(spacing: 10) {
            GlassIconButton(systemName: session.showFinal ? "chevron.left" : "xmark",
                            label: session.showFinal ? "Volver al inicio" : "Terminar entrenamiento",
                            action: close)

            VStack(alignment: .leading, spacing: 0) {
                Text(session.routine.name).font(.barlow(15, .semibold)).foregroundStyle(Theme.ink)
                Text(DateText.long()).font(.barlow(14)).foregroundStyle(Theme.muted)
            }
            Spacer(minLength: 0)
            Button { session.listOpen = true } label: {
                HStack(spacing: 8) {
                    Image(systemName: "list.bullet").font(.system(size: 16, weight: .semibold))
                    Text("\(session.count) de \(session.total)").font(.barlow(15, .semibold)).monospacedDigit()
                }
                .foregroundStyle(Theme.ink)
                .padding(.leading, 12)
                .padding(.trailing, 14)
                .frame(height: 44)
                .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .glassControl(Capsule())
            .accessibilityLabel("Ver todos los ejercicios, \(session.count) de \(session.total) hechos")
        }
    }

    private var progress: some View {
        HStack(spacing: 4) {
            ForEach(session.exercises.indices, id: \.self) { i in
                Capsule()
                    .fill(session.done.contains(i) ? Theme.accent
                          : (i == session.current && !session.allDone ? Theme.ink : Theme.idle))
                    .frame(height: 6)
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Progreso de la rutina")
        .accessibilityValue("\(session.count) de \(session.total)")
    }

    // MARK: - Ejercicio actual

    @ViewBuilder
    private var exerciseContent: some View {
        if let ex = session.currentExercise {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    ZStack {
                        Color.clear.glassCard(24)
                        ExerciseFigure(exercise: ex, playing: session.playing)
                        VStack {
                            HStack { Spacer(); pulseBadge }
                            Spacer()
                            HStack {
                                Spacer()
                                Button { session.playing.toggle() } label: {
                                    Image(systemName: session.playing ? "pause.fill" : "play.fill")
                                        .font(.system(size: 16))
                                        .foregroundStyle(Theme.ink)
                                        .frame(width: 44, height: 44)
                                        .background(Theme.glassSubtle, in: Circle())
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel(session.playing ? "Pausar animación" : "Reproducir animación")
                                .padding(8)
                            }
                        }
                    }
                    .frame(height: 178)
                    .padding(.top, 16)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Ejercicio \(session.current + 1) de \(session.total)\(session.currentDone ? ", ya hecho" : "")")
                            .font(.barlow(15, .semibold))
                            .foregroundStyle(Theme.accentText)
                        Text(ex.name)
                            .font(.condensed(40))
                            .foregroundStyle(Theme.ink)
                            .lineSpacing(-4)
                            .accessibilityAddTraits(.isHeader)
                        Text(ex.tip)
                            .font(.barlow(15))
                            .foregroundStyle(Theme.body)
                            .padding(.top, 4)
                    }
                    .padding(.top, 14)

                    setsCard(ex).padding(.top, 12)
                }
                .padding(.bottom, 12)
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 6) {
                    Button { withAnimation { session.primaryAction() } } label: {
                        Label(session.primaryLabel, systemImage: "checkmark")
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    Button("Elegir otro ejercicio") { session.listOpen = true }
                        .buttonStyle(PlainTextButtonStyle())
                        .frame(maxWidth: .infinity)
                }
                .padding(.top, 12)
                .padding(.bottom, 4)
                .background { BottomFade() }
            }
        }
    }

    private func binding(_ ex: Int, _ k: Int, weight: Bool) -> Binding<String> {
        Binding(
            get: {
                guard session.logs.indices.contains(ex), session.logs[ex].indices.contains(k) else { return "" }
                return weight ? session.logs[ex][k].weight : session.logs[ex][k].value
            },
            set: { v in
                guard session.logs.indices.contains(ex), session.logs[ex].indices.contains(k) else { return }
                if weight { session.logs[ex][k].weight = v } else { session.logs[ex][k].value = v }
            }
        )
    }

    private func setsCard(_ ex: Exercise) -> some View {
        let i = session.current
        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Text("Serie").frame(width: 44, alignment: .leading)
                if ex.usesWeight { Text("Peso (kg)").frame(width: 84, alignment: .leading) }
                Text(ex.kind.columnLabel).frame(width: 64, alignment: .leading)
            }
            .font(.barlow(13, .semibold))
            .foregroundStyle(Theme.muted)
            .frame(height: 26)
            .accessibilityHidden(true)

            ForEach(session.logs[i].indices, id: \.self) { k in
                let row = session.logs[i][k]
                HStack(spacing: 8) {
                    Text("\(k + 1)")
                        .font(.condensed(22, .semibold))
                        .foregroundStyle(row.done ? Theme.accent : Theme.muted)
                        .frame(width: 44, alignment: .leading)
                    if ex.usesWeight {
                        numberField(binding(i, k, weight: true), width: 84, decimal: true,
                                    label: "Peso de la serie \(k + 1), en kilos",
                                    id: FieldID(exercise: i, set: k, isWeight: true))
                    }
                    numberField(binding(i, k, weight: false), width: 64, decimal: false,
                                label: "\(ex.kind.columnLabel) de la serie \(k + 1)",
                                id: FieldID(exercise: i, set: k, isWeight: false))
                    Spacer(minLength: 0)
                    Button {
                        withAnimation(.easeOut(duration: 0.15)) { session.toggleSet(k) }
                    } label: {
                        ZStack {
                            Circle().fill(row.done ? Theme.accent : Theme.solid)
                            Circle().stroke(row.done ? Theme.accent : Theme.checkBorder, lineWidth: 2)
                            Image(systemName: "checkmark")
                                .font(.system(size: 17, weight: .bold))
                                .foregroundStyle(row.done ? Color.white : Color.clear)
                        }
                        .frame(width: 44, height: 44)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel((row.done ? "Desmarcar serie " : "Marcar serie ") + "\(k + 1)")
                    .accessibilityAddTraits(row.done ? .isSelected : [])
                }
                .padding(.leading, 6)
                .frame(height: 48)
                .background(row.done ? Theme.accentSoft : Color.clear, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .padding(.leading, -6)
            }
        }
        .padding(EdgeInsets(top: 8, leading: 14, bottom: 6, trailing: 8))
        .glassCard(20)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Series")
    }

    private func numberField(_ text: Binding<String>, width: CGFloat, decimal: Bool, label: String, id: FieldID) -> some View {
        TextField("", text: text)
            .keyboardType(decimal ? .decimalPad : .numberPad)
            .focused($focused, equals: id)
            .font(.barlow(17, .semibold))
            .foregroundStyle(Theme.ink)
            .padding(.horizontal, 10)
            .frame(width: width, height: 40)
            .background(Theme.field, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(focused == id ? Theme.accentText : Theme.line, lineWidth: 1.5))
            .accessibilityLabel(label)
    }

    // MARK: - Resumen final

    private var finalContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ZStack {
                    Color.clear.glassCard(24)
                    Circle().fill(Theme.accent).frame(width: 92, height: 92)
                    Image(systemName: "checkmark")
                        .font(.system(size: 44, weight: .bold))
                        .foregroundStyle(.white)
                }
                .frame(height: 150)
                .padding(.top, 16)
                .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 8) {
                    Text("\(session.count) de \(session.total) ejercicios")
                        .font(.barlow(16, .semibold))
                        .foregroundStyle(Theme.accentText)
                    Text(session.allDone ? "Rutina completa" : "Entrenamiento terminado")
                        .font(.condensed(54))
                        .foregroundStyle(Theme.ink)
                        .accessibilityAddTraits(.isHeader)
                    Text(finalText)
                        .font(.barlow(16))
                        .foregroundStyle(Theme.body)
                        .padding(.top, 4)
                }
                .padding(.top, 18)

                HStack(spacing: 8) {
                    stat("\(Int(session.kilocalories.rounded()))", "kcal activas")
                    stat("\(session.elapsedMinutes)", "minutos")
                    stat(session.averageHeartRate.map { "\(Int($0.rounded()))" } ?? "–", "lpm promedio")
                }
                .padding(.top, 24)

                if !session.nextTimeList.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Para la próxima").font(.barlow(16, .semibold)).foregroundStyle(Theme.ink)
                        ForEach(session.nextTimeList, id: \.name) { item in
                            HStack(alignment: .firstTextBaseline, spacing: 12) {
                                Text(item.name).foregroundStyle(Theme.body)
                                Spacer(minLength: 0)
                                Text(item.adjustment.text)
                                    .font(.barlow(15, .semibold))
                                    .foregroundStyle(item.adjustment.direction == .up ? Theme.green : Theme.red)
                                    .fixedSize()
                            }
                            .font(.barlow(15))
                        }
                    }
                    .padding(.vertical, 12)
                    .padding(.horizontal, 16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .glassCard(18)
                    .padding(.top, 8)
                }
            }
            .padding(.bottom, 12)
        }
        .scrollIndicators(.hidden)
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 8) {
                if let err = session.saveError {
                    Text(err)
                        .font(.barlow(14, .medium))
                        .foregroundStyle(Theme.red)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                if session.savedToHealth {
                    Label("Guardado en Salud", systemImage: "checkmark")
                        .font(.barlow(18, .semibold))
                        .foregroundStyle(Theme.green)
                        .frame(maxWidth: .infinity)
                        .frame(height: 58)
                        .background(Theme.greenSoft, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .accessibilityAddTraits(.updatesFrequently)
                } else if !store.healthEnabled {
                    Text("Guardar en Salud está apagado en Ajustes. El entrenamiento quedó en tu historial.")
                        .font(.barlow(15))
                        .foregroundStyle(Theme.muted)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 58)
                } else if !health.isAvailable {
                    Text("Salud no está disponible en este dispositivo.")
                        .font(.barlow(15))
                        .foregroundStyle(Theme.muted)
                        .frame(maxWidth: .infinity)
                        .frame(height: 58)
                } else {
                    Button {
                        Task { await session.saveToHealth(health, store: store) }
                    } label: {
                        if session.saving {
                            ProgressView().tint(.white)
                        } else {
                            Text(health.isConnected ? "Guardar en Salud" : "Conectar y guardar en Salud")
                        }
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(session.saving)
                }
                HStack {
                    Button("Revisar ejercicios") { session.listOpen = true }
                        .buttonStyle(PlainTextButtonStyle())
                        .frame(maxWidth: .infinity)
                    Button("Cerrar") { dismiss() }
                        .buttonStyle(PlainTextButtonStyle(color: Theme.muted))
                        .frame(maxWidth: .infinity)
                }
                .frame(height: 50)
            }
            .padding(.top, 12)
            .background { BottomFade() }
        }
    }

    private var finalText: String {
        let left = session.total - session.count
        if left <= 0 { return "Guardala en Salud para que cuente en tus anillos y en tu historial." }
        return "Quedaron \(left) \(left == 1 ? "ejercicio" : "ejercicios") sin hacer. Guardá lo que hiciste en Salud."
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value)
                .font(.condensed(40))
                .foregroundStyle(Theme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .monospacedDigit()
            Text(label)
                .font(.barlow(14))
                .foregroundStyle(Theme.muted)
                .lineLimit(2)
        }
        .padding(.vertical, 14)
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(18)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Hojas

/// "¿Cuántas repeticiones más te salían?"
struct EffortSheet: View {
    @ObservedObject var session: WorkoutSession
    @EnvironmentObject private var store: AppStore

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SheetGrabber().padding(.top, 10)
            Text(session.currentExercise?.kind == .reps ? "¿Cuántas repeticiones más te salían?" : "¿Cuánto más aguantabas?")
                .font(.condensed(32))
                .foregroundStyle(Theme.ink)
                .padding(.top, 10)
                .accessibilityAddTraits(.isHeader)
            Text("En la última serie de \(session.currentExercise?.name ?? ""), \(session.lastSetText).")
                .font(.barlow(15))
                .foregroundStyle(Theme.muted)
                .padding(.bottom, 6)
            ForEach(Effort.allCases) { effort in
                let adv = session.advice(effort, for: session.current)
                Button {
                    session.finish(effort, store: store)
                } label: {
                    HStack(spacing: 12) {
                        Text(effort.label)
                            .font(.barlow(17, .semibold))
                            .foregroundStyle(Theme.ink)
                        Spacer(minLength: 0)
                        Text(adv.text)
                            .font(.barlow(14, .medium))
                            .foregroundStyle(adv.direction == .up ? Theme.green : (adv.direction == .down ? Theme.red : Theme.body))
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .frame(minHeight: 60)
                    .background(Theme.control, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Theme.line, lineWidth: 1.5))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            Button("Omitir") { session.finish(nil, store: store) }
                .buttonStyle(PlainTextButtonStyle(color: Theme.muted, size: 16))
                .frame(maxWidth: .infinity)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20)
    }
}

/// "Elegí un ejercicio"
struct ExerciseListSheet: View {
    @ObservedObject var session: WorkoutSession
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SheetGrabber().padding(.top, 10)
            HStack {
                Text("Elegí un ejercicio")
                    .font(.condensed(30))
                    .foregroundStyle(Theme.ink)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Button("Cerrar") { dismiss() }
                    .buttonStyle(PlainTextButtonStyle(color: Theme.accentText))
            }
            .padding(EdgeInsets(top: 12, leading: 8, bottom: 8, trailing: 4))

            ScrollView {
                VStack(spacing: 0) {
                    ForEach(session.exercises.indices, id: \.self) { i in
                        let ex = session.exercises[i]
                        let isDone = session.done.contains(i)
                        let isCurrent = !session.allDone && i == session.current
                        Button { session.go(to: i) } label: {
                            HStack(spacing: 12) {
                                Text("\(i + 1)")
                                    .font(.condensed(22, .semibold))
                                    .foregroundStyle(Theme.muted)
                                    .frame(width: 22, alignment: .leading)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(ex.name)
                                        .font(.barlow(16, .semibold))
                                        .foregroundStyle(isDone ? Theme.muted : Theme.ink)
                                        .strikethrough(isDone)
                                    Text(ex.detail)
                                        .font(.barlow(14))
                                        .foregroundStyle(Theme.muted)
                                }
                                Spacer(minLength: 0)
                                if isDone {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 13, weight: .bold))
                                        .foregroundStyle(.white)
                                        .frame(width: 30, height: 30)
                                        .background(Theme.accent, in: Circle())
                                } else if isCurrent {
                                    Text("Ahora").font(.barlow(14, .semibold)).foregroundStyle(Theme.accentText)
                                }
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .frame(minHeight: 62)
                            .background(isCurrent ? Theme.accentSoft : Color.clear, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Ir a \(ex.name)\(isDone ? ", hecho" : "")")
                    }
                }
            }
            .scrollIndicators(.hidden)
        }
        .padding(.horizontal, 16)
    }
}

/// "¿Hiciste las N series?" al tocar Completado sin tildarlas todas.
struct SetsConfirmSheet: View {
    @ObservedObject var session: WorkoutSession

    var body: some View {
        let total = session.logs[session.current].count
        let ticked = session.tickedCount
        VStack(alignment: .leading, spacing: 8) {
            SheetGrabber().padding(.top, 10)
            Text("¿Hiciste las \(total) series?")
                .font(.condensed(32))
                .foregroundStyle(Theme.ink)
                .padding(.top, 10)
                .accessibilityAddTraits(.isHeader)
            Text(ticked > 0
                 ? "Tildaste \(ticked) de \(total). Se guardan solo las series que hiciste."
                 : "No tildaste ninguna serie de este ejercicio.")
                .font(.barlow(15))
                .foregroundStyle(Theme.muted)
                .padding(.bottom, 8)
            Button("Sí, hice las \(total)") { session.confirmAllSets() }
                .buttonStyle(PrimaryButtonStyle(height: 56))
            if ticked > 0 {
                Button("Solo hice \(ticked)") { session.confirmTickedSets() }
                    .buttonStyle(GlassOutlineButtonStyle())
            }
            Button("Todavía no, sigo") { session.setsAskOpen = false }
                .buttonStyle(PlainTextButtonStyle(color: Theme.muted, size: 16))
                .frame(maxWidth: .infinity)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20)
    }
}

/// "¿Terminar el entrenamiento?"
struct QuitSheet: View {
    @ObservedObject var session: WorkoutSession
    let exitWithoutSaving: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SheetGrabber().padding(.top, 10)
            Text("¿Terminar el entrenamiento?")
                .font(.condensed(32))
                .foregroundStyle(Theme.ink)
                .padding(.top, 10)
                .accessibilityAddTraits(.isHeader)
            Text("Hiciste \(session.count) de \(session.total) ejercicios. Si terminás ahora, se guarda lo que tildaste y ves el resumen.")
                .font(.barlow(15))
                .foregroundStyle(Theme.muted)
                .padding(.bottom, 8)
            Button("Terminar y ver resumen") { withAnimation { session.endEarly() } }
                .buttonStyle(PrimaryButtonStyle(height: 56))
            Button("Seguir entrenando") { session.quitOpen = false }
                .buttonStyle(GlassOutlineButtonStyle())
            Button("Salir sin guardar") {
                session.quitOpen = false
                // Espera a que se cierre la hoja antes de cerrar el entrenamiento.
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { exitWithoutSaving() }
            }
            .buttonStyle(PlainTextButtonStyle(color: Theme.red, size: 16))
            .frame(maxWidth: .infinity)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20)
    }
}

/// Base esmerilada bajo los botones fijos, para que el contenido que pasa por detrás no tape el texto.
struct BottomFade: View {
    var body: some View {
        Rectangle()
            .fill(.ultraThinMaterial)
            .mask(LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.35)],
                                 startPoint: .top, endPoint: .bottom))
            .padding(.horizontal, -24)
            .ignoresSafeArea(edges: .bottom)
    }
}
