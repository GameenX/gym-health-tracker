import SwiftUI

/// "Mis rutinas": días fijos o en orden, la rutina de hoy y todas las rutinas.
struct HomeView: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var health: HealthManager

    struct EditorTarget: Identifiable {
        let id = UUID()
        var routine: Routine
        var isNew: Bool
    }

    @State private var editor: EditorTarget?
    @State private var session: WorkoutSession?

    private var isOrder: Bool { store.mode == .inOrder }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(DateText.long())
                .font(.barlow(15, .medium))
                .foregroundStyle(Theme.muted)
            Text("Mis rutinas")
                .font(.condensed(56))
                .foregroundStyle(Theme.ink)
                .padding(.top, 2)
                .accessibilityAddTraits(.isHeader)

            modePicker.padding(.top, 14)

            if isOrder { rotation.padding(.top, 12) } else { week.padding(.top, 12) }

            todayCard.padding(.top, 16)

            Text("Todas")
                .font(.barlow(20, .semibold))
                .foregroundStyle(Theme.ink)
                .padding(.top, 24)
                .padding(.leading, 4)
                .padding(.bottom, 8)
                .accessibilityAddTraits(.isHeader)

            routineList

            Button {
                editor = EditorTarget(routine: Routine(name: "", days: [], exerciseIDs: []), isNew: true)
            } label: {
                Label("Nueva rutina", systemImage: "plus")
            }
            .buttonStyle(PrimaryButtonStyle())
            .padding(.top, 12)
        }
        .padding(.horizontal, 24)
        .padding(.top, 8)
        .padding(.bottom, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Theme.background.ignoresSafeArea())
        .fullScreenCover(item: $editor) { target in
            RoutineEditorView(routine: target.routine, isNew: target.isNew)
        }
        .fullScreenCover(item: $session) { s in
            WorkoutView(session: s)
        }
    }

    // MARK: - Partes

    private var modePicker: some View {
        HStack(spacing: 4) {
            segment("Días fijos", selected: !isOrder) { store.mode = .fixedDays }
            segment("En orden", selected: isOrder) { store.mode = .inOrder }
        }
        .padding(4)
        .background(Theme.track, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Cómo elegir la rutina")
    }

    private func segment(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.2)) { action() }
        } label: {
            Text(title)
                .font(.barlow(15, .semibold))
                .foregroundStyle(Theme.ink)
                .frame(maxWidth: .infinity)
                .frame(height: 40)
                .background(selected ? Color.white : Color.clear, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var week: some View {
        let dates = DateText.currentWeek()
        let today = DateText.weekdayIndex()
        return HStack(spacing: 4) {
            ForEach(0..<7, id: \.self) { i in
                let isToday = i == today
                VStack(spacing: 2) {
                    Text(DateText.dayLetters[i]).font(.barlow(13, .semibold))
                    Text("\(Calendar.current.component(.day, from: dates[i]))")
                        .font(.condensed(22, .semibold))
                    Circle()
                        .fill(store.hasRoutine(onDay: i) ? (isToday ? Color.white : Theme.accent) : Color.clear)
                        .frame(width: 6, height: 6)
                }
                .foregroundStyle(isToday ? Color.white : Theme.ink)
                .frame(maxWidth: .infinity)
                .frame(height: 66)
                .background(isToday ? Theme.ink : Color.white, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(DateText.dayFull[i]) \(Calendar.current.component(.day, from: dates[i]))\(store.hasRoutine(onDay: i) ? ", con rutina" : "")\(isToday ? ", hoy" : "")")
            }
        }
    }

    private var rotation: some View {
        let next = store.nextIndex
        let last = store.lastIndex
        return HStack(spacing: 6) {
            ForEach(Array(store.routines.prefix(4).enumerated()), id: \.element.id) { i, r in
                let isNext = i == next
                VStack(spacing: 2) {
                    Text(isNext ? "Te toca" : (i == last ? "Última" : "\(i + 1).º"))
                        .font(.barlow(13, .semibold))
                        .foregroundStyle(isNext ? Theme.darkSub : Theme.muted)
                    Text(r.name)
                        .font(.condensed(20, .semibold))
                        .lineLimit(1)
                        .foregroundStyle(isNext ? Color.white : Theme.ink)
                }
                .padding(.horizontal, 6)
                .frame(maxWidth: .infinity)
                .frame(height: 66)
                .background(isNext ? Theme.ink : Color.white, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Orden de tus rutinas")
    }

    private var todayLabel: String {
        guard isOrder else { return "Hoy toca" }
        let lastName = store.lastIndex.map { store.routines[$0].name } ?? "ninguna"
        return "Te toca, la última fue " + lastName
    }

    @ViewBuilder
    private var todayCard: some View {
        if let r = store.todayRoutine {
            let count = store.exercises(of: r).count
            HStack(alignment: .bottom, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(todayLabel)
                        .font(.barlow(14))
                        .foregroundStyle(Theme.darkSub)
                    Text(r.name)
                        .font(.condensed(40))
                        .foregroundStyle(.white)
                        .lineLimit(2)
                        .minimumScaleFactor(0.7)
                    Text("\(count) \(count == 1 ? "ejercicio" : "ejercicios"), unos \(count * 8) min")
                        .font(.barlow(15))
                        .foregroundStyle(Theme.darkBody)
                    if isOrder && store.routines.count > 1 {
                        Button("Prefiero hacer la siguiente") { withAnimation { store.skipToNext() } }
                            .font(.barlow(15, .semibold))
                            .foregroundStyle(.white)
                            .underline()
                            .frame(minHeight: 40)
                            .padding(.bottom, -8)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Button {
                    session = WorkoutSession(routine: r, exercises: store.exercises(of: r))
                } label: {
                    Text("Empezar")
                        .font(.barlow(17, .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 20)
                        .frame(height: 48)
                        .background(Theme.accent, in: Capsule())
                }
                .buttonStyle(.plain)
                .disabled(count == 0)
                .opacity(count == 0 ? 0.5 : 1)
            }
            .padding(EdgeInsets(top: 18, leading: 20, bottom: 18, trailing: 18))
            .background(Theme.ink, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        } else {
            VStack(alignment: .leading, spacing: 2) {
                Text(store.routines.isEmpty ? "Sin rutinas" : "Hoy descansás")
                    .font(.condensed(32))
                    .foregroundStyle(Theme.ink)
                Text(store.routines.isEmpty
                     ? "Creá tu primera rutina con el botón de abajo."
                     : "Ninguna rutina tiene el \(DateText.dayFull[DateText.weekdayIndex()].lowercased()). Podés sumarlo desde cualquier rutina.")
                    .font(.barlow(15))
                    .foregroundStyle(Theme.muted)
            }
            .padding(.vertical, 18)
            .padding(.horizontal, 20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.white, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        }
    }

    private func meta(for r: Routine, at i: Int) -> String {
        let n = r.exerciseIDs.count
        let ex = "\(n) \(n == 1 ? "ejercicio" : "ejercicios")"
        if isOrder {
            let state: String
            if i == store.lastIndex {
                state = store.lastRoutineDate.map { "La hiciste " + DateText.relative($0) } ?? "La salteaste"
            } else if i == store.nextIndex {
                state = "Es la que te toca"
            } else {
                state = "En la rotación"
            }
            return state + ", " + ex
        }
        let days = r.days.sorted().map { DateText.dayShort[$0] }
        let dayText = days.isEmpty ? "Sin días" : (days.count == 7 ? "Todos los días" : DateText.joinSpanish(days))
        return dayText + ", " + ex
    }

    private func moveRoutines(from source: IndexSet, to destination: Int) {
        store.move(from: source, to: destination)
    }

    private var routineList: some View {
        List {
            ForEach(Array(store.routines.enumerated()), id: \.element.id) { i, r in
                Button {
                    editor = EditorTarget(routine: r, isNew: false)
                } label: {
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(isOrder ? "\(i + 1). \(r.name)" : r.name)
                                .font(.condensed(26))
                                .foregroundStyle(Theme.ink)
                            Text(meta(for: r, at: i))
                                .font(.barlow(15))
                                .foregroundStyle(Theme.muted)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: isOrder ? "line.3.horizontal" : "chevron.right")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Theme.idle)
                            .accessibilityHidden(true)
                    }
                    .padding(EdgeInsets(top: 12, leading: 18, bottom: 12, trailing: 14))
                    .frame(minHeight: 76)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Editar \(r.name)")
                .accessibilityHint(meta(for: r, at: i))
                .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            }
            .onMove(perform: isOrder ? moveRoutines : nil)

            if isOrder {
                Text("Las rutinas se hacen en este orden y vuelven a empezar. Para cambiarlo, mantené presionada una rutina y arrastrala.")
                    .font(.barlow(14))
                    .foregroundStyle(Theme.muted)
                    .listRowInsets(EdgeInsets(top: 2, leading: 4, bottom: 8, trailing: 4))
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .scrollIndicators(.hidden)
        .environment(\.defaultMinListRowHeight, 0)
    }
}
