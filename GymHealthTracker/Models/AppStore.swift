import Foundation
import SwiftUI
import UIKit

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
        // Agregados en la versión con Liquid Glass (opcionales para leer datos viejos).
        var backgroundID: String?
        var healthEnabled: Bool?
        var weightIncrement: Double?
        var appearance: Appearance?
    }

    @Published var routines: [Routine] { didSet { save() } }
    @Published var library: [Exercise] { didSet { save() } }
    @Published var mode: ScheduleMode { didSet { save() } }
    /// Última rutina hecha (o salteada) para el modo "En orden".
    @Published var lastRoutineID: UUID? { didSet { save() } }
    /// nil = la salteaste.
    @Published var lastRoutineDate: Date? { didSet { save() } }
    @Published var history: [CompletedWorkout] { didSet { save() } }
    /// Fondo elegido en Ajustes (uno prediseñado o "foto").
    @Published var backgroundID: String { didSet { save() } }
    @Published private(set) var backgroundImage: UIImage?
    /// Guardar los entrenamientos en Salud y leer el pulso desde ahí.
    @Published var healthEnabled: Bool { didSet { save() } }
    /// Cuánto sube (o baja) el peso según la respuesta del final, en kg.
    @Published var weightIncrement: Double { didSet { save() } }
    /// Claro, oscuro o el del sistema.
    @Published var appearance: Appearance { didSet { save() } }

    private var loading = true
    private static let url: URL = {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("gym-health-tracker.json")
    }()

    private static let photoURL: URL = url.deletingLastPathComponent().appendingPathComponent("fondo.jpg")

    init() {
        let decoded = (try? Data(contentsOf: Self.url)).flatMap { try? JSONDecoder().decode(Snapshot.self, from: $0) }
        let snap = decoded ?? Snapshot(
            routines: ExerciseLibrary.defaultRoutines,
            library: ExerciseLibrary.defaults,
            mode: .fixedDays,
            lastRoutineID: nil,
            lastRoutineDate: nil,
            history: [],
            backgroundID: nil,
            healthEnabled: nil,
            weightIncrement: nil,
            appearance: nil
        )
        routines = snap.routines
        // Suma a la biblioteca los ejercicios nuevos de versiones posteriores.
        var lib = snap.library
        // y actualiza nombre, grupo, consejo y animación de los que ya estaban,
        // conservando las series, repeticiones y peso de cada uno.
        for ex in ExerciseLibrary.defaults {
            if let i = lib.firstIndex(where: { $0.id == ex.id }) {
                lib[i].name = ex.name
                lib[i].group = ex.group
                lib[i].tip = ex.tip
                lib[i].symbol = ex.symbol
                lib[i].motion = ex.motion
            } else {
                lib.append(ex)
            }
        }
        library = lib
        mode = snap.mode
        lastRoutineID = snap.lastRoutineID
        lastRoutineDate = snap.lastRoutineDate
        history = snap.history
        backgroundID = snap.backgroundID ?? AppBackgroundPreset.default.id
        healthEnabled = snap.healthEnabled ?? true
        weightIncrement = snap.weightIncrement ?? 2.5
        appearance = snap.appearance ?? .system
        backgroundImage = (try? Data(contentsOf: Self.photoURL)).flatMap(UIImage.init(data:))
        if backgroundID == AppBackgroundPreset.photoID && backgroundImage == nil {
            backgroundID = AppBackgroundPreset.default.id
        }
        loading = false
    }

    private func save() {
        guard !loading else { return }
        let snap = Snapshot(routines: routines, library: library, mode: mode,
                            lastRoutineID: lastRoutineID, lastRoutineDate: lastRoutineDate, history: history,
                            backgroundID: backgroundID, healthEnabled: healthEnabled, weightIncrement: weightIncrement,
                            appearance: appearance)
        if let data = try? JSONEncoder().encode(snap) {
            try? data.write(to: Self.url, options: .atomic)
        }
    }

    // MARK: - Consultas

    func exercise(_ id: String) -> Exercise? { library.first { $0.id == id } }

    /// Ejercicios de una rutina con sus series, repeticiones y peso propios.
    func exercises(of routine: Routine) -> [Exercise] {
        routine.exerciseIDs.compactMap(exercise).map(routine.applying)
    }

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

    /// Aplica el ajuste de peso o repeticiones para la próxima vez, en la rutina y en la biblioteca.
    func apply(_ adjustment: Adjustment, to exerciseID: String, in routineID: UUID) {
        if let r = routines.firstIndex(where: { $0.id == routineID }), let ex = exercise(exerciseID) {
            var cfg = routines[r].config(for: ex)
            cfg.weight = adjustment.newWeight
            cfg.target = adjustment.newTarget
            var all = routines[r].config ?? [:]
            all[exerciseID] = cfg
            routines[r].config = all
        }
        if let i = library.firstIndex(where: { $0.id == exerciseID }) {
            library[i].weight = adjustment.newWeight
            library[i].target = adjustment.newTarget
        }
    }

    /// Intercambia una rutina con la anterior (-1) o la siguiente (+1) en la rotación.
    func shift(_ id: UUID, by offset: Int) {
        guard let i = routines.firstIndex(where: { $0.id == id }) else { return }
        let j = i + offset
        guard routines.indices.contains(j) else { return }
        routines.swapAt(i, j)
    }

    // MARK: - Fondo

    func setBackgroundPhoto(_ data: Data) {
        guard let image = UIImage(data: data) else { return }
        // Se guarda reducida para no ocupar de más.
        let maxSide: CGFloat = 1600
        let scale = min(1, maxSide / max(image.size.width, image.size.height))
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let resized = UIGraphicsImageRenderer(size: size).image { _ in image.draw(in: CGRect(origin: .zero, size: size)) }
        if let jpeg = resized.jpegData(compressionQuality: 0.85) {
            try? jpeg.write(to: Self.photoURL, options: .atomic)
        }
        backgroundImage = resized
        backgroundID = AppBackgroundPreset.photoID
    }

    // MARK: - Historial

    struct ProgressLine: Identifiable {
        var id: String
        var name: String
        var values: [Double]
        var unit: String
        var change: String
        var improved: Bool
        var now: String
    }

    /// Entrenamientos y minutos de esta semana (de lunes a hoy).
    var thisWeek: (count: Int, minutes: Int) {
        let monday = DateText.currentWeek().first ?? .now
        let items = history.filter { $0.start >= monday }
        let minutes = items.reduce(0) { $0 + Int(($1.end.timeIntervalSince($1.start) / 60).rounded()) }
        return (items.count, minutes)
    }

    /// Los ejercicios con más registros y cómo cambió su mejor serie.
    func progressLines(limit: Int = 3) -> [ProgressLine] {
        var byExercise: [String: [(Date, ExerciseResult)]] = [:]
        for w in history {
            for r in w.results ?? [] { byExercise[r.exerciseID, default: []].append((w.start, r)) }
        }
        let lines: [ProgressLine] = byExercise.compactMap { (id, entries) -> ProgressLine? in
            let sorted = entries.sorted { $0.0 < $1.0 }.suffix(8)
            guard sorted.count >= 2, let first = sorted.first, let last = sorted.last else { return nil }
            let byWeight = sorted.contains { $0.1.weight > 0 }
            let values = sorted.map { byWeight ? $0.1.weight : Double($0.1.value) }
            let delta = (values.last ?? 0) - (values.first ?? 0)
            let weeks = max(1, Int((last.0.timeIntervalSince(first.0) / (7 * 86400)).rounded()))
            let span = weeks == 1 ? "en 1 semana" : "en \(weeks) semanas"
            let unitWord: String
            switch last.1.kind {
            case .reps: unitWord = byWeight ? " kg" : (abs(delta) == 1 ? " repetición" : " repeticiones")
            case .seconds: unitWord = " s"
            case .minutes: unitWord = " min"
            }
            let change = delta == 0 ? "Sin cambios " + span : (delta > 0 ? "+" : "−") + Num.format(abs(delta)) + unitWord + " " + span
            let now = byWeight ? Num.format(values.last ?? 0) + " kg" : Num.format(values.last ?? 0) + (last.1.kind == .seconds ? " s" : "")
            return ProgressLine(id: id, name: last.1.name, values: values, unit: unitWord, change: change, improved: delta > 0, now: now)
        }
        return Array(lines.sorted { $0.values.count > $1.values.count || ($0.values.count == $1.values.count && $0.name < $1.name) }.prefix(limit))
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
