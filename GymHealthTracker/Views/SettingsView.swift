import SwiftUI
import PhotosUI

/// "Ajustes": cómo elegir la rutina, orden de la rotación, Salud, incremento de peso y fondo.
struct SettingsView: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var health: HealthManager
    @State private var photoItem: PhotosPickerItem?
    @State private var loadingPhoto = false

    private let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("Ajustes")
                    .font(.condensed(56))
                    .foregroundStyle(Theme.ink)
                    .accessibilityAddTraits(.isHeader)

                sectionTitle("Cómo elegir la rutina")
                VStack(spacing: 0) {
                    modeRow(.fixedDays, title: "Días fijos", desc: "Cada rutina tiene sus días de la semana.")
                    Hairline()
                    modeRow(.inOrder, title: "En orden", desc: "Hacés la que sigue, el día que puedas.")
                }
                .glassCard(20)

                if store.mode == .inOrder && !store.routines.isEmpty {
                    sectionTitle("Orden de la rotación")
                    VStack(spacing: 0) {
                        ForEach(Array(store.routines.enumerated()), id: \.element.id) { i, r in
                            if i > 0 { Hairline() }
                            orderRow(r, index: i)
                        }
                    }
                    .glassCard(20)
                }

                sectionTitle("Entrenamiento")
                VStack(spacing: 0) {
                    Toggle(isOn: $store.healthEnabled) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Guardar en Salud").font(.barlow(17, .semibold)).foregroundStyle(Theme.ink)
                            Text(health.isAvailable ? "Registra cada entrenamiento y lee tu pulso." : "Salud no está disponible en este dispositivo.")
                                .font(.barlow(15)).foregroundStyle(Theme.muted)
                            if store.healthEnabled, !health.isConnected, let error = health.lastError {
                                Text(error).font(.barlow(14, .medium)).foregroundStyle(Theme.red)
                            }
                        }
                    }
                    .tint(Theme.switchOn)
                    .disabled(!health.isAvailable)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .frame(minHeight: 64)

                    Hairline()

                    HStack(spacing: 8) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Cuánto sube el peso").font(.barlow(17, .semibold)).foregroundStyle(Theme.ink)
                            Text("Cuando te sobran 3 o más repeticiones.").font(.barlow(15)).foregroundStyle(Theme.muted)
                        }
                        Spacer(minLength: 0)
                        NumberStepper(label: "Cuánto sube el peso", value: store.weightIncrement, unit: " kg",
                                      decimals: true, step: 0.5, range: 0.5...10) { store.weightIncrement = $0 }
                    }
                    .padding(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 8))
                    .frame(minHeight: 64)
                }
                .glassCard(20)

                sectionTitle("Apariencia")
                appearancePicker

                sectionTitle("Fondo")
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(AppBackgroundPreset.all) { preset in
                        backgroundTile(name: preset.name, selected: store.backgroundID == preset.id) {
                            PresetBackgroundView(preset: preset)
                        } action: {
                            withAnimation(.easeInOut(duration: 0.3)) { store.backgroundID = preset.id }
                        }
                    }
                    photoTile
                }
                Text("Cada fondo tiene una versión clara y una oscura, según la apariencia. La foto se ve desenfocada y con un velo para que el texto se siga leyendo.")
                    .font(.barlow(14))
                    .foregroundStyle(Theme.muted)
                    .padding(.horizontal, 4)
                    .padding(.top, 10)
            }
            .padding(.horizontal, 24)
            .padding(.top, 8)
            .padding(.bottom, 16)
        }
        .scrollIndicators(.hidden)
        .onChange(of: store.healthEnabled) { _, on in
            if on { Task { await health.connect() } }
        }
        .onChange(of: photoItem) { _, item in
            guard let item else { return }
            loadingPhoto = true
            Task {
                if let data = try? await item.loadTransferable(type: Data.self) {
                    withAnimation(.easeInOut(duration: 0.3)) { store.setBackgroundPhoto(data) }
                }
                loadingPhoto = false
                photoItem = nil
            }
        }
    }

    // MARK: - Partes

    private func sectionTitle(_ text: String) -> some View {
        Text(text)
            .font(.barlow(20, .semibold))
            .foregroundStyle(Theme.ink)
            .padding(.top, 22)
            .padding(.leading, 4)
            .padding(.bottom, 8)
            .accessibilityAddTraits(.isHeader)
    }

    private var appearancePicker: some View {
        HStack(spacing: 4) {
            ForEach(Appearance.allCases) { option in
                let on = store.appearance == option
                Button {
                    withAnimation(.easeInOut(duration: 0.25)) { store.appearance = option }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: option.icon)
                            .font(.system(size: 18, weight: .medium))
                        Text(option.title)
                            .font(.barlow(15, .semibold))
                    }
                    .foregroundStyle(on ? Theme.accentText : Theme.ink)
                    .frame(maxWidth: .infinity)
                    .frame(height: 62)
                    .background {
                        if on {
                            RoundedRectangle(cornerRadius: 15, style: .continuous)
                                .fill(Theme.pill)
                                .shadow(color: Theme.shadow, radius: 4, y: 2)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Apariencia \(option.title)")
                .accessibilityAddTraits(on ? [.isSelected] : [])
            }
        }
        .padding(5)
        .glassCard(20)
    }

    private func modeRow(_ mode: ScheduleMode, title: String, desc: String) -> some View {
        let on = store.mode == mode
        return Button {
            withAnimation(.easeInOut(duration: 0.2)) { store.mode = mode }
        } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.barlow(17, .semibold)).foregroundStyle(Theme.ink)
                    Text(desc).font(.barlow(15)).foregroundStyle(Theme.muted)
                }
                Spacer(minLength: 0)
                ZStack {
                    Circle().strokeBorder(on ? Theme.accent : Theme.checkBorder, lineWidth: 2)
                    Circle().fill(on ? Theme.accent : .clear).frame(width: 12, height: 12)
                }
                .frame(width: 26, height: 26)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .frame(minHeight: 72)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? [.isSelected] : [])
    }

    private func orderRow(_ r: Routine, index i: Int) -> some View {
        let last = store.routines.count - 1
        return HStack(spacing: 6) {
            Text("\(i + 1)")
                .font(.condensed(22, .semibold))
                .foregroundStyle(Theme.muted)
                .frame(width: 22, alignment: .leading)
            Text(r.name).font(.barlow(17, .semibold)).foregroundStyle(Theme.ink)
            Spacer(minLength: 0)
            arrowButton("arrow.up", label: "Mover \(r.name) antes", enabled: i > 0) {
                withAnimation { store.shift(r.id, by: -1) }
            }
            arrowButton("arrow.down", label: "Mover \(r.name) después", enabled: i < last) {
                withAnimation { store.shift(r.id, by: 1) }
            }
        }
        .padding(.leading, 16)
        .padding(.trailing, 8)
        .frame(minHeight: 58)
    }

    private func arrowButton(_ icon: String, label: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(enabled ? Theme.ink : Theme.idle)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .accessibilityLabel(label)
    }

    private func backgroundTile<Preview: View>(name: String, selected: Bool,
                                               @ViewBuilder preview: () -> Preview,
                                               action: @escaping () -> Void) -> some View {
        Button(action: action) {
            tileBody(name: name, selected: selected, preview: preview())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Fondo \(name)")
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }

    private func tileBody<Preview: View>(name: String, selected: Bool, preview: Preview) -> some View {
        VStack(spacing: 6) {
            preview
                .aspectRatio(390 / 640, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(selected ? Theme.accent : Theme.glassHighlight, lineWidth: selected ? 3 : 1)
                }
                .overlay(alignment: .topTrailing) {
                    if selected {
                        Image(systemName: "checkmark")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 22, height: 22)
                            .background(Theme.accent, in: Circle())
                            .padding(6)
                    }
                }
                .shadow(color: Theme.shadow, radius: 8, y: 4)
            Text(name)
                .font(.barlow(14, selected ? .semibold : .medium))
                .foregroundStyle(selected ? Theme.accentText : Theme.ink)
        }
    }

    private var photoTile: some View {
        let selected = store.backgroundID == AppBackgroundPreset.photoID
        return PhotosPicker(selection: $photoItem, matching: .images) {
            tileBody(name: "Tu foto", selected: selected, preview: photoPreview)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(store.backgroundImage == nil ? "Elegir una foto de fondo" : "Cambiar la foto de fondo")
        .accessibilityAddTraits(selected ? [.isSelected] : [])
        .contextMenu {
            if store.backgroundImage != nil && !selected {
                Button("Usar la foto guardada") { store.backgroundID = AppBackgroundPreset.photoID }
            }
        }
    }

    @ViewBuilder
    private var photoPreview: some View {
        if loadingPhoto {
            ZStack {
                Theme.glassFill
                ProgressView()
            }
        } else if let image = store.backgroundImage {
            PhotoBackgroundView(image: image)
        } else {
            ZStack {
                Rectangle().fill(.ultraThinMaterial)
                Theme.glassFill
                VStack(spacing: 6) {
                    Image(systemName: "photo.badge.plus")
                        .font(.system(size: 26, weight: .regular))
                        .foregroundStyle(Theme.accentText)
                    Text("Elegir")
                        .font(.barlow(13, .semibold))
                        .foregroundStyle(Theme.muted)
                }
            }
        }
    }
}

/// − valor + con botones de vidrio de 44 pt. Tocando el número se escribe con el teclado.
struct NumberStepper: View {
    let label: String
    let value: Double
    var unit = ""
    /// Texto cuando el valor es 0 (por ejemplo, "Sin peso").
    var zeroText: String? = nil
    var decimals = false
    var step: Double = 1
    var range: ClosedRange<Double> = 0...999
    var valueWidth: CGFloat = 64
    var valueSize: CGFloat = 24
    let onChange: (Double) -> Void

    @State private var text = ""
    @FocusState private var focused: Bool

    private var display: String {
        if value == 0, let zeroText { return zeroText }
        return Num.format(value) + unit
    }

    var body: some View {
        HStack(spacing: 6) {
            GlassIconButton(systemName: "minus", label: "Menos " + label.lowercased(), style: .subtle,
                            enabled: value > range.lowerBound) {
                focused = false
                set(value - step)
            }
            ZStack {
                TextField("", text: $text)
                    .keyboardType(decimals ? .decimalPad : .numberPad)
                    .focused($focused)
                    .multilineTextAlignment(.center)
                    .font(.condensed(valueSize))
                    .foregroundStyle(Theme.ink)
                    .monospacedDigit()
                    // Sin foco queda casi invisible pero se puede tocar para escribir.
                    .opacity(focused ? 1 : 0.02)
                    .accessibilityLabel(label)
                    .accessibilityValue(display)
                    .accessibilityHint("Tocá dos veces para escribir el valor")
                if !focused {
                    Text(display)
                        .font(.condensed(valueSize))
                        .foregroundStyle(Theme.ink)
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
            .frame(width: valueWidth, height: 44)
            .background {
                if focused {
                    RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Theme.field)
                    RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Theme.accentText, lineWidth: 1.5)
                }
            }
            GlassIconButton(systemName: "plus", label: "Más " + label.lowercased(), style: .subtle,
                            enabled: value < range.upperBound) {
                focused = false
                set(value + step)
            }
        }
        .onChange(of: focused) { _, isFocused in
            if isFocused { text = value == 0 && zeroText != nil ? "" : Num.format(value) }
        }
        .onChange(of: text) { _, newText in
            // Se guarda mientras escribís; fuera de rango se ajusta al límite.
            guard focused else { return }
            let cleaned = newText.trimmingCharacters(in: .whitespaces)
            if cleaned.isEmpty { return }
            set(Num.parse(cleaned))
        }
    }

    private func set(_ v: Double) {
        let rounded = decimals ? (v * 100).rounded() / 100 : v.rounded()
        onChange(min(range.upperBound, max(range.lowerBound, rounded)))
    }
}
