import SwiftUI

/// "Nueva rutina" / "Editar rutina".
struct RoutineEditorView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var draft: Routine
    let isNew: Bool

    @State private var error = ""
    @State private var pickerOpen = false
    @State private var adjusting: AdjustTarget?
    @State private var previewing: Exercise?
    @State private var confirmDelete = false
    @FocusState private var nameFocused: Bool

    struct AdjustTarget: Identifiable {
        let id: String
    }

    init(routine: Routine, isNew: Bool) {
        _draft = State(initialValue: routine)
        self.isNew = isNew
    }

    private var isOrder: Bool { store.mode == .inOrder }
    private var selected: [Exercise] { draft.exerciseIDs.compactMap(store.exercise).map(draft.applying) }
    private var nameMissing: Bool { draft.name.trimmingCharacters(in: .whitespaces).isEmpty }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Button("Cancelar") { dismiss() }
                    .buttonStyle(PlainTextButtonStyle(color: Theme.accentText, weight: .medium))
                Spacer()
                Button("Guardar", action: save)
                    .buttonStyle(PlainTextButtonStyle(color: Theme.accentText))
            }

            Text(isNew ? "Nueva rutina" : "Editar rutina")
                .font(.condensed(44))
                .foregroundStyle(Theme.ink)
                .padding(.top, 4)
                .accessibilityAddTraits(.isHeader)

            Text("Nombre")
                .font(.barlow(15, .semibold))
                .foregroundStyle(Theme.ink)
                .padding(.top, 18)
            TextField("Por ejemplo, Piernas y glúteos", text: $draft.name)
                .font(.barlow(17))
                .foregroundStyle(Theme.ink)
                .focused($nameFocused)
                .submitLabel(.done)
                .padding(.horizontal, 14)
                .frame(height: 52)
                .background(Theme.field, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(!error.isEmpty && nameMissing ? Theme.red : Theme.line, lineWidth: 2)
                )
                .padding(.top, 6)
                .accessibilityLabel("Nombre")

            if isOrder {
                Text("Estás usando el modo En orden: esta rutina entra en la rotación, después de \(store.routines.last?.name ?? "tus rutinas").")
                    .font(.barlow(15))
                    .foregroundStyle(Theme.body)
                    .padding(.vertical, 12)
                    .padding(.horizontal, 14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .glassCard(14, shadow: false)
                    .padding(.top, 16)
            } else {
                Text("Días")
                    .font(.barlow(15, .semibold))
                    .foregroundStyle(Theme.ink)
                    .padding(.top, 18)
                HStack(spacing: 4) {
                    ForEach(0..<7, id: \.self) { i in
                        dayToggle(i)
                    }
                }
                .padding(.top, 6)
            }

            HStack(alignment: .firstTextBaseline) {
                Text("Ejercicios").font(.barlow(15, .semibold)).foregroundStyle(Theme.ink)
                Spacer()
                if !selected.isEmpty {
                    Text("\(selected.count) \(selected.count == 1 ? "elegido" : "elegidos"), unos \(selected.count * 8) min")
                        .font(.barlow(14))
                        .foregroundStyle(Theme.muted)
                }
            }
            .padding(.top, 20)

            ScrollView {
                VStack(spacing: 0) {
                    if selected.isEmpty {
                        Text("Todavía no elegiste ejercicios. Agregá los que quieras hacer en esta rutina.")
                            .font(.barlow(15))
                            .foregroundStyle(Theme.muted)
                            .padding(.vertical, 20)
                            .padding(.horizontal, 18)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    ForEach(Array(selected.enumerated()), id: \.element.id) { i, ex in
                        exerciseRow(ex, index: i)
                    }
                    if !selected.isEmpty {
                        Text("Tocá un ejercicio para cambiar series, repeticiones, peso u orden.")
                            .font(.barlow(14))
                            .foregroundStyle(Theme.muted)
                            .padding(EdgeInsets(top: 10, leading: 16, bottom: 14, trailing: 16))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .overlay(alignment: .top) { Hairline() }
                    }
                }
            }
            .scrollIndicators(.hidden)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .glassCard(20)
            .padding(.top, 6)

            if !error.isEmpty {
                Text(error)
                    .font(.barlow(15, .medium))
                    .foregroundStyle(Theme.red)
                    .padding(.top, 10)
            }

            Button {
                nameFocused = false
                pickerOpen = true
            } label: {
                Label("Agregar ejercicios", systemImage: "plus")
                    .font(.barlow(17, .semibold))
                    .foregroundStyle(Theme.accentText)
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .background(Theme.control, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Theme.accent, lineWidth: 2))
            }
            .buttonStyle(.plain)
            .padding(.top, 12)

            if !isNew {
                Button("Eliminar rutina") { confirmDelete = true }
                    .buttonStyle(PlainTextButtonStyle(color: Theme.red, size: 16))
                    .frame(maxWidth: .infinity)
                    .padding(.top, 4)
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 4)
        .padding(.bottom, 8)
        .background { AppBackground() }
        .sheet(isPresented: $pickerOpen) {
            ExercisePickerSheet(selection: $draft.exerciseIDs)
                .presentationDetents([.large])
                .glassSheet()
        }
        .sheet(item: $previewing) { ex in
            ExercisePreviewSheet(exercise: ex)
                .presentationDetents([.height(560), .large])
                .glassSheet()
        }
        .sheet(item: $adjusting) { target in
            ExerciseAdjustSheet(routine: $draft, exerciseID: target.id)
                .presentationDetents([.height(480)])
                .glassSheet()
        }
        .confirmationDialog("¿Eliminar \(draft.name)?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Eliminar rutina", role: .destructive) {
                store.delete(draft.id)
                dismiss()
            }
        }
        .onChange(of: draft.name) { _, _ in error = "" }
        .onChange(of: draft.exerciseIDs) { _, _ in error = "" }
    }

    private func dayToggle(_ i: Int) -> some View {
        let on = draft.days.contains(i)
        return Button {
            if on { draft.days.removeAll { $0 == i } } else { draft.days.append(i) }
            error = ""
        } label: {
            Text(DateText.dayLetters[i])
                .font(.barlow(16, .semibold))
                .foregroundStyle(on ? Color.white : Theme.ink)
                .frame(maxWidth: .infinity)
                .frame(height: 46)
                .background(on ? Theme.accent : Theme.field, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(on ? Theme.accent : Theme.idle, lineWidth: 2))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(DateText.dayFull[i])
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private func exerciseRow(_ ex: Exercise, index i: Int) -> some View {
        HStack(spacing: 4) {
            Button { adjusting = AdjustTarget(id: ex.id) } label: {
                HStack(spacing: 10) {
                    Text("\(i + 1)")
                        .font(.condensed(20, .semibold))
                        .foregroundStyle(Theme.muted)
                        .frame(width: 20, alignment: .leading)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(ex.name).font(.barlow(16, .semibold)).foregroundStyle(Theme.ink)
                        Text(ex.shortDetail).font(.barlow(14, .medium)).foregroundStyle(Theme.accentText)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.leading, 10)
                .frame(minHeight: 56)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Ajustar \(ex.name), \(ex.shortDetail)")

            PreviewButton(exerciseName: ex.name) { previewing = ex }

            Button {
                withAnimation {
                    draft.exerciseIDs.removeAll { $0 == ex.id }
                    draft.config?[ex.id] = nil
                }
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.muted)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Quitar \(ex.name)")
        }
        .padding(.horizontal, 6)
        .frame(minHeight: 58)
        .overlay(alignment: .top) {
            if i > 0 { Hairline() }
        }
    }

    private func save() {
        var missing: [String] = []
        if nameMissing { missing.append("un nombre") }
        if !isOrder && draft.days.isEmpty { missing.append("al menos un día") }
        if draft.exerciseIDs.isEmpty { missing.append("al menos un ejercicio") }
        guard missing.isEmpty else {
            error = "Para guardar, falta " + DateText.joinSpanish(missing) + "."
            return
        }
        var clean = draft
        clean.name = draft.name.trimmingCharacters(in: .whitespaces)
        clean.days = draft.days.sorted()
        store.upsert(clean)
        dismiss()
    }
}

/// Hoja para ajustar un ejercicio dentro de la rutina: series, repeticiones, peso y orden.
struct ExerciseAdjustSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var keyboard: KeyboardObserver
    @Binding var routine: Routine
    let exerciseID: String

    private var base: Exercise? { store.exercise(exerciseID) }
    private var index: Int { routine.exerciseIDs.firstIndex(of: exerciseID) ?? 0 }

    var body: some View {
        if let base {
            let cfg = routine.config(for: base)
            VStack(alignment: .leading, spacing: 6) {
                SheetGrabber().padding(.top, 10)
                HStack(alignment: .firstTextBaseline) {
                    Text(base.name)
                        .font(.condensed(32))
                        .foregroundStyle(Theme.ink)
                        .accessibilityAddTraits(.isHeader)
                    Spacer(minLength: 8)
                    if keyboard.visible {
                        Button("Listo") { dismissKeyboard() }
                            .buttonStyle(PlainTextButtonStyle(color: Theme.accentText))
                    }
                }
                .padding(.top, 10)
                Text("Puesto \(index + 1) de \(routine.exerciseIDs.count)")
                    .font(.barlow(15))
                    .foregroundStyle(Theme.muted)
                    .padding(.bottom, 6)

                if base.kind != .minutes {
                    row(NumberStepper(label: "Series", value: Double(cfg.sets), range: 1...10,
                                      valueWidth: 86, valueSize: 28) { v in update { $0.sets = Int(v) } },
                        label: "Series")
                }
                row(NumberStepper(label: targetLabel(base.kind), value: Double(cfg.target),
                                  step: Double(targetStep(base.kind)), range: 1...999,
                                  valueWidth: 86, valueSize: 28) { v in update { $0.target = Int(v) } },
                    label: targetLabel(base.kind))
                if base.kind == .reps {
                    row(NumberStepper(label: cfg.weight > 0 ? "Peso" : "Peso extra", value: cfg.weight, unit: " kg",
                                      zeroText: "Sin peso", decimals: true, step: 2.5, range: 0...500,
                                      valueWidth: 86, valueSize: 28) { v in update { $0.weight = v } },
                        label: cfg.weight > 0 ? "Peso" : "Peso extra")
                }

                HStack(spacing: 8) {
                    Button { move(-1) } label: { Label("Antes", systemImage: "arrow.up") }
                        .buttonStyle(GlassOutlineButtonStyle(color: index > 0 ? Theme.ink : Theme.checkBorder, height: 48))
                        .disabled(index == 0)
                    Button { move(1) } label: { Label("Después", systemImage: "arrow.down") }
                        .buttonStyle(GlassOutlineButtonStyle(color: index < routine.exerciseIDs.count - 1 ? Theme.ink : Theme.checkBorder, height: 48))
                        .disabled(index >= routine.exerciseIDs.count - 1)
                }
                .padding(.top, 10)
                .overlay(alignment: .top) { Hairline() }

                Button("Listo") { dismiss() }
                    .buttonStyle(PrimaryButtonStyle(height: 56))
                    .padding(.top, 8)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 20)
        }
    }

    private func targetLabel(_ kind: MeasureKind) -> String {
        switch kind {
        case .reps: return "Repeticiones"
        case .seconds: return "Segundos por serie"
        case .minutes: return "Minutos"
        }
    }

    private func targetStep(_ kind: MeasureKind) -> Int { kind == .seconds ? 5 : 1 }

    private func update(_ change: (inout ExerciseConfig) -> Void) {
        guard let base else { return }
        var cfg = routine.config(for: base)
        change(&cfg)
        var all = routine.config ?? [:]
        all[exerciseID] = cfg
        routine.config = all
    }

    private func move(_ offset: Int) {
        let j = index + offset
        guard routine.exerciseIDs.indices.contains(j) else { return }
        withAnimation { routine.exerciseIDs.swapAt(index, j) }
    }

    private func row(_ stepper: NumberStepper, label: String) -> some View {
        HStack(spacing: 10) {
            Text(label).font(.barlow(17, .semibold)).foregroundStyle(Theme.ink)
            Spacer(minLength: 0)
            stepper
        }
        .frame(minHeight: 60)
        .overlay(alignment: .top) { Hairline() }
    }
}

/// Hoja "Elegí ejercicios" con filtros por grupo muscular.
struct ExercisePickerSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @Binding var selection: [String]
    @State private var filter = "Todos"
    @State private var previewing: Exercise?

    @State private var query = ""
    @FocusState private var searchFocused: Bool

    private var trimmedQuery: String { query.trimmingCharacters(in: .whitespaces) }

    private var items: [Exercise] {
        store.library.filter { ex in
            (filter == "Todos" || ex.group == filter) &&
            (trimmedQuery.isEmpty || ex.name.localizedStandardContains(trimmedQuery) || ex.group.localizedStandardContains(trimmedQuery))
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SheetGrabber().padding(.top, 10)
            Text("Elegí ejercicios")
                .font(.condensed(30))
                .foregroundStyle(Theme.ink)
                .padding(.horizontal, 24)
                .padding(.top, 14)
                .accessibilityAddTraits(.isHeader)

            searchField
                .padding(.horizontal, 24)
                .padding(.top, 10)

            ScrollView(.horizontal) {
                HStack(spacing: 6) {
                    ForEach(ExerciseLibrary.groups, id: \.self) { g in
                        let on = filter == g
                        Button { filter = g } label: {
                            Text(g)
                                .font(.barlow(15, .semibold))
                                .foregroundStyle(on ? Theme.selectedText : Theme.ink)
                                .padding(.horizontal, 14)
                                .frame(height: 38)
                                .background(on ? Theme.selectedFill : Theme.control, in: Capsule())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(on ? .isSelected : [])
                    }
                }
                .padding(.horizontal, 24)
            }
            .scrollIndicators(.hidden)
            .padding(.top, 10)

            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(items) { ex in
                        pickRow(ex)
                    }
                    if items.isEmpty {
                        emptyResults
                    }
                }
                .padding(.horizontal, 12)
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.immediately)
            .padding(.top, 8)

            Button(selection.isEmpty ? "Listo" : "Listo, \(selection.count) \(selection.count == 1 ? "ejercicio" : "ejercicios")") { dismiss() }
                .buttonStyle(PrimaryButtonStyle(height: 56))
                .padding(.horizontal, 24)
                .padding(.top, 8)
                .padding(.bottom, 8)
        }
        .sheet(item: $previewing) { ex in
            let on = selection.contains(ex.id)
            ExercisePreviewSheet(exercise: ex,
                                 actionTitle: on ? "Quitar de la rutina" : "Agregar a la rutina",
                                 action: { toggle(ex.id) })
                .presentationDetents([.height(560), .large])
                .glassSheet()
        }
    }

    private var searchField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Theme.muted)
                .accessibilityHidden(true)
            TextField("Buscar ejercicio", text: $query)
                .font(.barlow(17))
                .foregroundStyle(Theme.ink)
                .focused($searchFocused)
                .submitLabel(.search)
                .autocorrectionDisabled()
                .accessibilityLabel("Buscar ejercicio")
            if !query.isEmpty {
                Button { query = "" } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 17))
                        .foregroundStyle(Theme.mutedLight)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Borrar búsqueda")
            }
        }
        .padding(.leading, 14)
        .padding(.trailing, query.isEmpty ? 14 : 0)
        .frame(height: 46)
        .background(Theme.field, in: Capsule())
        .overlay(Capsule().strokeBorder(searchFocused ? Theme.accentText : Theme.line, lineWidth: 1.5))
    }

    private var emptyResults: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(trimmedQuery.isEmpty
                 ? "No hay ejercicios en \(filter)."
                 : "No hay ejercicios con «\(trimmedQuery)»\(filter == "Todos" ? "" : " en \(filter)").")
                .font(.barlow(15))
                .foregroundStyle(Theme.muted)
            if filter != "Todos" && !trimmedQuery.isEmpty {
                Button("Buscar en todos los grupos") { filter = "Todos" }
                    .buttonStyle(PlainTextButtonStyle(color: Theme.accentText, size: 16))
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func toggle(_ id: String) {
        if selection.contains(id) { selection.removeAll { $0 == id } } else { selection.append(id) }
    }

    private func pickRow(_ ex: Exercise) -> some View {
        let on = selection.contains(ex.id)
        return HStack(spacing: 2) {
            PreviewButton(exerciseName: ex.name) { previewing = ex }
            Button { toggle(ex.id) } label: {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(ex.name).font(.barlow(16, .semibold)).foregroundStyle(Theme.ink)
                        Text("\(ex.group), \(ex.shortDetail)").font(.barlow(14)).foregroundStyle(Theme.muted)
                    }
                    Spacer(minLength: 0)
                    ZStack {
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .fill(on ? Theme.accent : Theme.solid)
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .strokeBorder(on ? Theme.accent : Theme.checkBorder, lineWidth: 2)
                        if on {
                            Image(systemName: "checkmark")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(.white)
                        }
                    }
                    .frame(width: 28, height: 28)
                }
                .padding(.trailing, 12)
                .padding(.vertical, 6)
                .frame(minHeight: 58)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(ex.name)
            .accessibilityValue(on ? "Elegido" : "No elegido")
            .accessibilityAddTraits(on ? .isSelected : [])
        }
    }
}
