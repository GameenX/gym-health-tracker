import Foundation
import SwiftUI

/// Estado persistente de la app: rutinas, biblioteca de ejercicios e historial.
@MainActor
final class AppStore: ObservableObject {
    struct Snapshot: Codable {
        var routines: [Routine]
        var library: [Exercise]
        var mode: ScheduleMode
        var lastRoutineID: UUID?
        var lastRoutineDate: Date?
        var history: [CompletedWorkout]
    }

    @Published var routines: [Routine] { didSet { save() } }
    @Published var library: [Exercise] { didSet { save() } }
    @Published var mode: ScheduleMode { didSet { save() } }
    /// Última rutina hecha (o salteada) para el modo "En orden".
    @Published var lastRoutineID: UUID? { didSet { save() } }
    /// nil = la salteaste.
    @Published var lastRoutineDate: Date? { didSet { save() } }
    @Published var history: [CompletedWorkout] { didSet { save() } }

    private var loading = true
    private static let url: URL = {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("gym-health-tracker.json")
    }()

    init() {
        let decoded = (try? Data(contentsOf: Self.url)).flatMap { try? JSONDecoder().decode(Snapshot.self, from: $0) }
        let snap = decoded ?? Snapshot(
            routines: ExerciseLibrary.defaultRoutines,
            library: ExerciseLibrary.defaults,
            mode: .fixedDays,
            lastRoutineID: nil,
            lastRoutineDate: nil,
            history: []
        )
        routines = snap.routines
        // Suma a la biblioteca los ejercicios nuevos de versiones posteriores.
        var lib = snap.library
        for ex in ExerciseLibrary.defaults where !lib.contains(where: { $0.id == ex.id }) { lib.append(ex) }
        library = lib
        mode = snap.mode
        lastRoutineID = snap.lastRoutineID
        lastRoutineDate = snap.lastRoutineDate
        history = snap.history
        loading = false
    }

    private func save() {
        guard !loading else { return }
        let snap = Snapshot(routines: routines, library: library, mode: mode,
                            lastRoutineID: lastRoutineID, lastRoutineDate: lastRoutineDate, history: history)
        if let data = try? JSONEncoder().encode(snap) {
            try? data.write(to: Self.url, options: .atomic)
        }
    }

    // MARK: - Consultas

    func exercise(_ id: String) -> Exercise? { library.first { $0.id == id } }

    func exercises(of routine: Routine) -> [Exercise] { routine.exerciseIDs.compactMap(exercise) }

    func hasRoutine(onDay day: Int) -> Bool { routines.contains { $0.days.contains(day) } }

    var lastIndex: Int? { routines.firstIndex { $0.id == lastRoutineID } }

    var nextIndex: Int? {
        guard !routines.isEmpty else { return nil }
        guard let last = lastIndex else { return 0 }
        return (last + 1) % routines.count
    }

    /// La rutina que toca hoy según el modo elegido.
    var todayRoutine: Routine? {
        switch mode {
        case .fixedDays:
            let today = DateText.weekdayIndex()
            return routines.first { $0.days.contains(today) }
        case .inOrder:
            return nextIndex.map { routines[$0] }
        }
    }

    // MARK: - Acciones

    func skipToNext() {
        guard let i = nextIndex else { return }
        lastRoutineID = routines[i].id
        lastRoutineDate = nil
    }

    func upsert(_ routine: Routine) {
        if let i = routines.firstIndex(where: { $0.id == routine.id }) {
            routines[i] = routine
        } else {
            routines.append(routine)
        }
    }

    func delete(_ id: UUID) {
        routines.removeAll { $0.id == id }
        if lastRoutineID == id { lastRoutineID = nil }
    }

    func move(from source: IndexSet, to destination: Int) {
        routines.move(fromOffsets: source, toOffset: destination)
    }

    /// Aplica el ajuste de peso o repeticiones para la próxima vez.
    func apply(_ adjustment: Adjustment, to exerciseID: String) {
        guard let i = library.firstIndex(where: { $0.id == exerciseID }) else { return }
        library[i].weight = adjustment.newWeight
        library[i].target = adjustment.newTarget
    }

    func record(_ workout: CompletedWorkout) {
        if let i = history.firstIndex(where: { $0.id == workout.id }) {
            history[i] = workout
        } else {
            history.insert(workout, at: 0)
        }
        lastRoutineID = workout.routineID
        lastRoutineDate = workout.end
    }
}
