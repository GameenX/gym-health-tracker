import SwiftUI

/// "Nueva rutina" / "Editar rutina".
struct RoutineEditorView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var draft: Routine
    let isNew: Bool

    @State private var error = ""
    @State private var pickerOpen = false
    @State private var confirmDelete = false
    @FocusState private var nameFocused: Bool

    init(routine: Routine, isNew: Bool) {
        _draft = State(initialValue: routine)
        self.isNew = isNew
    }

    private var isOrder: Bool { store.mode == .inOrder }
    private var selected: [Exercise] { draft.exerciseIDs.compactMap(store.exercise) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Button("Cancelar") { dismiss() }
                    .buttonStyle(PlainTextButtonStyle(color: Theme.accent, weight: .medium))
                Spacer()
                Button("Guardar", action: save)
                    .buttonStyle(PlainTextButtonStyle(color: Theme.accent))
            }

            Text(isNew ? "Nueva rutina" : "Editar rutina")
                .font(.condensed(44))
                .foregroundStyle(Theme.ink)
                .padding(.top, 4)
                .accessibilityAddTraits(.isHeader)

            Text("Nombre")
                .font(.barlow(15, .semibold))
                .padding(.top, 18)
            TextField("Por ejemplo, Piernas y glúteos", text: $draft.name)
                .font(.barlow(17))
                .foregroundStyle(Theme.ink)
                .focused($nameFocused)
                .submitLabel(.done)
                .padding(.horizontal, 14)
                .frame(height: 52)
                .background(Color.white, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(!error.isEmpty && draft.name.trimmingCharacters(in: .whitespaces).isEmpty ? Theme.red : Theme.line, lineWidth: 2)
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
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .padding(.top, 16)
            } else {
                Text("Días")
                    .font(.barlow(15, .semibold))
                    .padding(.top, 18)
                HStack(spacing: 4) {
                    ForEach(0..<7, id: \.self) { i in
                        let on = draft.days.contains(i)
                        Button {
                            if on { draft.days.removeAll { $0 == i } } else { draft.days.append(i) }
                            error = ""
                        } label: {
                            Text(DateText.dayLetters[i])
                                .font(.barlow(16, .semibold))
                                .foregroundStyle(on ? Color.white : Theme.ink)
                                .frame(maxWidth: .infinity)
                                .frame(height: 46)
                                .background(on ? Theme.accent : Color.white, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(on ? Theme.accent : Theme.idle, lineWidth: 2))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(DateText.dayFull[i])
                        .accessibilityAddTraits(on ? .isSelected : [])
                    }
                }
                .padding(.top, 6)
            }

            HStack(alignment: .firstTextBaseline) {
                Text("Ejercicios").font(.barlow(15, .semibold))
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
                        HStack(spacing: 10) {
                            Text("\(i + 1)")
                                .font(.condensed(20, .semibold))
                                .foregroundStyle(Theme.muted)
                                .frame(width: 20, alignment: .leading)
                            VStack(alignment: .leading, spacing: 0) {
                                Text(ex.name).font(.barlow(16, .semibold)).foregroundStyle(Theme.ink)
                                Text(ex.detail).font(.barlow(14)).foregroundStyle(Theme.muted)
                            }
                            Spacer(minLength: 0)
                            Button {
                                withAnimation { draft.exerciseIDs.removeAll { $0 == ex.id } }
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
                        .padding(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 6))
                        .frame(minHeight: 58)
                        .overlay(alignment: .top) {
                            if i > 0 { Rectangle().fill(Theme.divider).frame(height: 1) }
                        }
                    }
                }
            }
            .scrollIndicators(.hidden)
            .background(Color.white, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .padding(.top, 6)

            if !error.isEmpty {
                Text(error)
                    .font(.barlow(15, .medium))
                    .foregroundStyle(Theme.red)
                    .padding(.top, 10)
                    .accessibilityAddTraits(.isStaticText)
            }

            Button {
                nameFocused = false
                pickerOpen = true
            } label: {
                Label("Agregar ejercicios", systemImage: "plus")
                    .font(.barlow(17, .semibold))
                    .foregroundStyle(Theme.accent)
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Theme.accent, lineWidth: 2))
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
        .background(Theme.background.ignoresSafeArea())
        .sheet(isPresented: $pickerOpen) {
            ExercisePickerSheet(selection: $draft.exerciseIDs)
                .presentationDetents([.large])
                .presentationCornerRadius(28)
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

    private func save() {
        var missing: [String] = []
        if draft.name.trimmingCharacters(in: .whitespaces).isEmpty { missing.append("el nombre") }
        if !isOrder && draft.days.isEmpty { missing.append("al menos un día") }
        if draft.exerciseIDs.isEmpty { missing.append("algún ejercicio") }
        guard missing.isEmpty else {
            error = "Para guardar falta " + DateText.joinSpanish(missing) + "."
            return
        }
        var clean = draft
        clean.name = draft.name.trimmingCharacters(in: .whitespaces)
        clean.days = draft.days.sorted()
        store.upsert(clean)
        dismiss()
    }
}

/// Hoja "Elegí ejercicios" con filtros por grupo muscular.
struct ExercisePickerSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @Binding var selection: [String]
    @State private var filter = "Todos"

    private var items: [Exercise] {
        filter == "Todos" ? store.library : store.library.filter { $0.group == filter }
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

            ScrollView(.horizontal) {
                HStack(spacing: 6) {
                    ForEach(ExerciseLibrary.groups, id: \.self) { g in
                        let on = filter == g
                        Button { filter = g } label: {
                            Text(g)
                                .font(.barlow(15, .semibold))
                                .foregroundStyle(on ? Color.white : Theme.ink)
                                .padding(.horizontal, 14)
                                .frame(height: 38)
                                .background(on ? Theme.ink : Theme.chip, in: Capsule())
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
                        let on = selection.contains(ex.id)
                        Button {
                            if on { selection.removeAll { $0 == ex.id } } else { selection.append(ex.id) }
                        } label: {
                            HStack(spacing: 12) {
                                VStack(alignment: .leading, spacing: 0) {
                                    Text(ex.name).font(.barlow(16, .semibold)).foregroundStyle(Theme.ink)
                                    Text("\(ex.group), \(ex.shortDetail)").font(.barlow(14)).foregroundStyle(Theme.muted)
                                }
                                Spacer(minLength: 0)
                                ZStack {
                                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                                        .fill(on ? Theme.accent : Color.white)
                                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                                        .stroke(on ? Theme.accent : Theme.checkBorder, lineWidth: 2)
                                    if on {
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 14, weight: .bold))
                                            .foregroundStyle(.white)
                                    }
                                }
                                .frame(width: 28, height: 28)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .frame(minHeight: 58)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(on ? .isSelected : [])
                    }
                }
                .padding(.horizontal, 12)
            }
            .scrollIndicators(.hidden)
            .padding(.top, 8)

            Button(selection.isEmpty ? "Listo" : "Listo, \(selection.count) \(selection.count == 1 ? "ejercicio" : "ejercicios")") { dismiss() }
                .buttonStyle(PrimaryButtonStyle(height: 56))
                .padding(.horizontal, 24)
                .padding(.top, 8)
                .padding(.bottom, 8)
        }
        .background(Color.white)
    }
}
