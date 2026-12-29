import SwiftUI

/// Formas de tener el pulso sin Apple Watch.
struct HeartRateSheet: View {
    @ObservedObject var session: WorkoutSession
    @EnvironmentObject private var health: HealthManager
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var monitor: BluetoothHeartRateMonitor
    @Environment(\.dismiss) private var dismiss
    @StateObject private var camera = CameraPulseMeter()

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SheetGrabber().padding(.top, 10)
            HStack {
                Text("Ritmo cardíaco")
                    .font(.condensed(30))
                    .foregroundStyle(Theme.ink)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Button("Cerrar") { dismiss() }
                    .buttonStyle(PlainTextButtonStyle(color: Theme.accentText))
            }
            .padding(.top, 12)

            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("No hace falta un Apple Watch. Elegí una de estas opciones; lo que mida esta app se guarda en Salud junto con el entrenamiento.")
                        .font(.barlow(15))
                        .foregroundStyle(Theme.body)

                    bluetoothCard
                    cameraCard
                    healthCard
                }
                .padding(.vertical, 8)
            }
            .scrollIndicators(.hidden)
        }
        .padding(.horizontal, 20)
        .onDisappear {
            monitor.stopScan()
            camera.stop()
        }
    }

    // MARK: - Bluetooth

    private var bluetoothCard: some View {
        card(icon: "dot.radiowaves.left.and.right", title: "Banda o sensor Bluetooth",
             subtitle: "Pulso en vivo durante toda la rutina. Funciona con bandas de pecho (Polar, Garmin, Wahoo, Coospo…) y relojes que transmiten el pulso por Bluetooth.") {
            switch monitor.status {
            case .connected(let name):
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(name).font(.barlow(16, .semibold)).foregroundStyle(Theme.ink)
                        Text(monitor.bpm.map { "\($0) lpm" } ?? "Esperando lectura…")
                            .font(.barlow(15))
                            .foregroundStyle(Theme.pulseFg)
                            .monospacedDigit()
                    }
                    Spacer()
                    Button("Desconectar") { monitor.disconnect(forget: true) }
                        .buttonStyle(PlainTextButtonStyle(color: Theme.red, size: 15))
                }
            case .connecting(let name):
                HStack(spacing: 10) {
                    ProgressView()
                    Text("Conectando con \(name)…").font(.barlow(15)).foregroundStyle(Theme.body)
                }
                .frame(minHeight: 44)
            case .scanning:
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 10) {
                        ProgressView()
                        Text("Buscando sensores. Ponete la banda y mojá los electrodos.")
                            .font(.barlow(14))
                            .foregroundStyle(Theme.muted)
                    }
                    ForEach(monitor.devices) { d in
                        Button { monitor.connect(d) } label: {
                            HStack {
                                Image(systemName: "heart.circle.fill").foregroundStyle(Theme.heart)
                                Text(d.name).font(.barlow(16, .semibold)).foregroundStyle(Theme.ink)
                                Spacer()
                                Text("Conectar").font(.barlow(15, .semibold)).foregroundStyle(Theme.accentText)
                            }
                            .frame(minHeight: 48)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                    Button("Dejar de buscar") { monitor.stopScan() }
                        .buttonStyle(PlainTextButtonStyle(color: Theme.muted, size: 15))
                }
            case .unavailable(let message):
                VStack(alignment: .leading, spacing: 6) {
                    Text(message).font(.barlow(14, .medium)).foregroundStyle(Theme.red)
                    Button("Buscar de nuevo") { monitor.startScan() }
                        .buttonStyle(PrimaryButtonStyle(height: 48))
                }
            case .idle:
                Button("Buscar sensores") { monitor.startScan() }
                    .buttonStyle(PrimaryButtonStyle(height: 48))
            }
        }
    }

    // MARK: - Cámara

    private var cameraCard: some View {
        card(icon: "camera.fill", title: "Con la cámara del iPhone",
             subtitle: "Medición puntual en reposo, por ejemplo entre series. Tapá la cámara trasera y el flash con la yema del dedo, sin apretar, y quedate quieto 20 segundos.") {
            switch camera.phase {
            case .idle:
                Button("Medir ahora") { camera.start() }
                    .buttonStyle(PrimaryButtonStyle(height: 48))
            case .denied:
                Text("Sin permiso para usar la cámara. Activalo en Ajustes › Gym Health › Cámara.")
                    .font(.barlow(14, .medium))
                    .foregroundStyle(Theme.red)
            case .waitingForFinger:
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 10) {
                        Image(systemName: "hand.point.up.left.fill").foregroundStyle(Theme.heart)
                        Text("Apoyá el dedo sobre la cámara y el flash…")
                            .font(.barlow(15, .semibold))
                            .foregroundStyle(Theme.ink)
                    }
                    .frame(minHeight: 44)
                    Button("Cancelar") { camera.stop() }
                        .buttonStyle(PlainTextButtonStyle(color: Theme.muted, size: 15))
                }
            case .measuring(let progress):
                VStack(alignment: .leading, spacing: 8) {
                    PulseWave(values: camera.wave)
                        .stroke(Theme.heart, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                        .frame(height: 60)
                        .accessibilityHidden(true)
                    ProgressView(value: progress).tint(Theme.heart)
                    Text("Midiendo… \(Int((1 - progress) * CameraPulseMeter.duration)) s")
                        .font(.barlow(14))
                        .foregroundStyle(Theme.muted)
                        .monospacedDigit()
                }
            case .done(let bpm):
                HStack(alignment: .center) {
                    Text("\(bpm)")
                        .font(.condensed(48))
                        .foregroundStyle(Theme.ink)
                    Text("lpm").font(.barlow(16, .semibold)).foregroundStyle(Theme.muted)
                    Spacer()
                    VStack(spacing: 4) {
                        Button("Usar") {
                            session.addOwnHeartRate(Double(bpm))
                            camera.stop()
                            dismiss()
                        }
                        .buttonStyle(PrimaryButtonStyle(height: 44))
                        .frame(width: 120)
                        Button("Repetir") { camera.start() }
                            .buttonStyle(PlainTextButtonStyle(color: Theme.accentText, size: 15))
                    }
                }
            case .failed(let message):
                VStack(alignment: .leading, spacing: 6) {
                    Text(message).font(.barlow(14, .medium)).foregroundStyle(Theme.red)
                    Button("Probar de nuevo") { camera.start() }
                        .buttonStyle(PrimaryButtonStyle(height: 48))
                }
            }
        }
    }

    // MARK: - Salud

    private var healthCard: some View {
        card(icon: "heart.text.square.fill", title: "Desde Salud",
             subtitle: "Si usás otro reloj o pulsera (Garmin, Fitbit, Xiaomi, Samsung, Amazfit…) y su app sincroniza el pulso con Salud, aparece acá solo y cuenta en el promedio.") {
            if !store.healthEnabled {
                Text("Está apagado en Ajustes › Guardar en Salud.")
                    .font(.barlow(14)).foregroundStyle(Theme.muted)
            } else if !health.isAvailable {
                Text("Salud no está disponible en este dispositivo.")
                    .font(.barlow(14)).foregroundStyle(Theme.muted)
            } else if !health.isConnected {
                if let error = health.lastError {
                    Text(error).font(.barlow(14, .medium)).foregroundStyle(Theme.red)
                }
                Button("Conectar Salud") { Task { await health.connect() } }
                    .buttonStyle(PrimaryButtonStyle(height: 48))
            } else if let bpm = health.latestHealthHeartRate, let date = health.latestHealthHeartRateDate {
                Text("Último: \(Int(bpm.rounded())) lpm, \(date.formatted(date: .omitted, time: .shortened))")
                    .font(.barlow(15, .semibold))
                    .foregroundStyle(Theme.pulseFg)
            } else {
                Text("Conectado. Todavía no llegó ningún pulso desde que empezaste.")
                    .font(.barlow(14))
                    .foregroundStyle(Theme.muted)
            }
        }
    }

    // MARK: - Utilidades

    private func card<Content: View>(icon: String, title: String, subtitle: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Theme.heart)
                    .frame(width: 36, height: 36)
                    .background(Theme.pulseBg, in: Circle())
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.barlow(17, .semibold)).foregroundStyle(Theme.ink)
                    Text(subtitle).font(.barlow(14)).foregroundStyle(Theme.muted)
                }
            }
            content()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(20)
    }
}

/// Dibuja la señal del pulso medida con la cámara.
struct PulseWave: Shape {
    var values: [Double]

    func path(in rect: CGRect) -> Path {
        var path = Path()
        guard values.count > 1 else {
            path.move(to: CGPoint(x: rect.minX, y: rect.midY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
            return path
        }
        let step = rect.width / CGFloat(values.count - 1)
        for (i, v) in values.enumerated() {
            // Invertido: el latido sube.
            let point = CGPoint(x: rect.minX + CGFloat(i) * step, y: rect.minY + CGFloat(v) * rect.height)
            if i == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        return path
    }
}
