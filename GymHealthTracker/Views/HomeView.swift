import SwiftUI

/// "Mis rutinas": la rutina que toca (por día o en orden, según Ajustes) y todas tus rutinas.
struct HomeView: View {
    @EnvironmentObject private var store: AppStore

    struct EditorTarget: Identifiable {
        let id = UUID()
        var routine: Routine
        var isNew: Bool
    }

    @State private var editor: EditorTarget?
    @State private var session: WorkoutSession?

    private var isOrder: Bool { store.mode == .inOrder }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text(DateText.long())
                    .font(.barlow(15, .medium))
                    .foregroundStyle(Theme.muted)
                HStack(alignment: .bottom, spacing: 12) {
                    Text("Mis rutinas")
                        .font(.condensed(56))
                        .foregroundStyle(Theme.ink)
                        .accessibilityAddTraits(.isHeader)
                    Spacer(minLength: 0)
                    Button {
                        editor = EditorTarget(routine: Routine(name: "", days: [], exerciseIDs: []), isNew: true)
                    } label: {
                        Label("Nueva", systemImage: "plus")
                            .font(.barlow(16, .semibold))
                            .foregroundStyle(.white)
                            .padding(.leading, 12)
                            .padding(.trailing, 16)
                            .frame(height: 44)
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .glassControl(Capsule(), style: .dark)
                    .accessibilityLabel("Nueva rutina")
                    .padding(.bottom, 6)
                }
                .padding(.top, 2)

                if !isOrder { week.padding(.top, 16) }

                todayCard.padding(.top, 16)

                Text("Todas")
                    .font(.barlow(20, .semibold))
                    .foregroundStyle(Theme.ink)
                    .padding(.top, 24)
                    .padding(.leading, 4)
                    .padding(.bottom, 8)
                    .accessibilityAddTraits(.isHeader)

                VStack(spacing: 8) {
                    ForEach(Array(store.routines.enumerated()), id: \.element.id) { i, r in
                        routineRow(r, at: i)
                    }
                }

                if isOrder {
                    Text("Las rutinas se hacen en este orden y vuelven a empezar. El orden se cambia en Ajustes.")
                        .font(.barlow(15))
                        .foregroundStyle(Theme.muted)
                        .padding(.horizontal, 4)
                        .padding(.top, 10)
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 8)
            .padding(.bottom, 16)
        }
        .scrollIndicators(.hidden)
        .fullScreenCover(item: $editor) { target in
            RoutineEditorView(routine: target.routine, isNew: target.isNew)
        }
        .fullScreenCover(item: $session) { s in
            WorkoutView(session: s)
        }
    }

    // MARK: - Partes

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
                .glassCard(18, style: isToday ? .dark : .light, shadow: false)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(DateText.dayFull[i]) \(Calendar.current.component(.day, from: dates[i]))\(store.hasRoutine(onDay: i) ? ", con rutina" : "")\(isToday ? ", hoy" : "")")
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Esta semana")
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
                    session = WorkoutSession(routine: r, exercises: store.exercises(of: r), increment: store.weightIncrement)
                } label: {
                    Text("Empezar")
                        .font(.barlow(17, .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 20)
                        .frame(height: 48)
                        .background(Theme.accent, in: Capsule())
                        .overlay(Capsule().strokeBorder(LinearGradient(colors: [.white.opacity(0.45), .clear], startPoint: .top, endPoint: .center), lineWidth: 1))
                        .shadow(color: Theme.accent.opacity(0.32), radius: 8, y: 6)
                }
                .buttonStyle(.plain)
                .disabled(count == 0)
                .opacity(count == 0 ? 0.5 : 1)
            }
            .padding(EdgeInsets(top: 18, leading: 20, bottom: 18, trailing: 18))
            .glassCard(28, style: .dark)
        } else {
            VStack(alignment: .leading, spacing: 2) {
                Text(store.routines.isEmpty ? "Sin rutinas" : "Hoy descansás")
                    .font(.condensed(32))
                    .foregroundStyle(Theme.ink)
                Text(store.routines.isEmpty
                     ? "Creá tu primera rutina con el botón Nueva."
                     : "Ninguna rutina tiene el \(DateText.dayFull[DateText.weekdayIndex()].lowercased()). Podés sumarlo desde cualquier rutina.")
                    .font(.barlow(15))
                    .foregroundStyle(Theme.muted)
            }
            .padding(.vertical, 18)
            .padding(.horizontal, 20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassCard(24)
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

    private func routineRow(_ r: Routine, at i: Int) -> some View {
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
                Image(systemName: "chevron.right")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Theme.mutedLight)
                    .accessibilityHidden(true)
            }
            .padding(EdgeInsets(top: 12, leading: 18, bottom: 12, trailing: 14))
            .frame(minHeight: 76)
            .glassCard(20)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Editar \(r.name)")
        .accessibilityHint(meta(for: r, at: i))
    }
}
