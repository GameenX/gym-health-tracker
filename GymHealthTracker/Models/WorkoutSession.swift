import Foundation
import SwiftUI

/// Estado de la rutina en curso, igual que en el diseño:
/// un ejercicio por pantalla, series tildables, pregunta al final y resumen.
@MainActor
final class WorkoutSession: ObservableObject, Identifiable {
    let id = UUID()
    let routine: Routine
    let exercises: [Exercise]
    let start = Date()

    @Published var logs: [[SetLog]]
    @Published var done: Set<Int> = []
    @Published var current = 0
    @Published var feedback: [Int: Effort] = [:]
    @Published var adjustments: [Int: Adjustment] = [:]
    @Published var askOpen = false
    /// "¿Hiciste las N series?" cuando tocás Completado sin tildar todas.
    @Published var setsAskOpen = false
    /// "¿Terminar el entrenamiento?"
    @Published var quitOpen = false
    @Published var listOpen = false
    /// Revisando ejercicios después de terminar.
    @Published var reviewing = false
    @Published var endedEarly = false
    @Published var playing = true

    @Published private(set) var end: Date?
    @Published var savedToHealth = false
    @Published var saving = false
    @Published var saveError: String?

    /// Pulsos medidos por esta app (banda Bluetooth o cámara): se guardan en Salud.
    @Published private(set) var ownHeartSamples: [HealthManager.HeartSample] = []
    /// Pulsos de otros dispositivos leídos desde Salud (solo para el promedio).
    @Published var healthHeartValues: [Double] = []
    @Published var bodyMassKg: Double = 70

    let completionID = UUID()
    /// Cuánto sube o baja el peso (Ajustes).
    let increment: Double

    init(routine: Routine, exercises: [Exercise], increment: Double = 2.5) {
        self.routine = routine
        self.exercises = exercises
        self.increment = increment
        self.logs = exercises.map { ex in
            (0..<max(1, ex.sets)).map { _ in
                SetLog(weight: ex.usesWeight ? Num.format(ex.weight) : "", value: String(ex.target), done: false)
            }
        }
    }

    // MARK: - Derivados

    var count: Int { done.count }
    var total: Int { exercises.count }
    var allDone: Bool { total > 0 && done.count == total }
    var showFinal: Bool { (allDone || endedEarly) && !reviewing }
    var currentExercise: Exercise? { exercises.indices.contains(current) ? exercises[current] : nil }
    var currentDone: Bool { done.contains(current) }

    func nextPending(from index: Int, in set: Set<Int>? = nil) -> Int? {
        let d = set ?? done
        guard total > 0 else { return nil }
        for k in 1...total {
            let j = (index + k) % total
            if !d.contains(j) { return j }
        }
        return nil
    }

    var primaryLabel: String {
        if currentDone { return nextPending(from: current) == nil || endedEarly ? "Volver al resumen" : "Ir al siguiente" }
        return "Completado"
    }

    var lastSetText: String {
        guard let ex = currentExercise, let last = logs[current].last(where: \.done) ?? logs[current].last else { return "" }
        if ex.usesWeight && Num.parse(last.weight) > 0 { return "\(last.weight) kg x \(last.value)" }
        return last.value + ex.kind.longUnit
    }

    func advice(_ effort: Effort, for index: Int) -> Adjustment {
        let last = logs[index].last(where: \.done) ?? logs[index].last
        return Adjustment.make(for: exercises[index], lastSet: last, effort: effort, increment: increment)
    }

    var elapsedMinutes: Int {
        let e = (end ?? .now).timeIntervalSince(start)
        return max(1, Int((e / 60).rounded()))
    }

    /// Estimación: entrenamiento de fuerza ≈ 5 MET.
    var kilocalories: Double {
        let hours = (end ?? .now).timeIntervalSince(start) / 3600
        return max(0, 5.0 * bodyMassKg * hours)
    }

    var averageHeartRate: Double? {
        let values = ownHeartSamples.map(\.bpm) + healthHeartValues
        guard !values.isEmpty else { return nil }
        return values.reduce(0, +) / Double(values.count)
    }

    // MARK: - Acciones

    func toggleSet(_ k: Int) {
        logs[current][k].done.toggle()
        if !currentDone && logs[current].allSatisfy(\.done) { askOpen = true }
    }

    var tickedCount: Int { logs[current].filter(\.done).count }

    /// Completado: si tildaste todas, pregunta el esfuerzo; si no, confirma cuántas series hiciste.
    func complete() {
        if tickedCount == logs[current].count {
            askOpen = true
        } else {
            setsAskOpen = true
        }
    }

    /// "Sí, hice las N"
    func confirmAllSets() {
        for k in logs[current].indices { logs[current][k].done = true }
        setsAskOpen = false
        askOpen = true
    }

    /// "Solo hice N": se guardan solo las tildadas.
    func confirmTickedSets() {
        setsAskOpen = false
        askOpen = true
    }

    func primaryAction() {
        if currentDone {
            if !endedEarly, let n = nextPending(from: current) { current = n } else { reviewing = false }
        } else {
            complete()
        }
    }

    /// Responde la pregunta (o la omite) y pasa al siguiente ejercicio pendiente.
    func finish(_ effort: Effort?, store: AppStore) {
        var d = done
        d.insert(current)
        if let effort {
            feedback[current] = effort
            let adj = advice(effort, for: current)
            adjustments[current] = adj
            store.apply(adj, to: exercises[current].id, in: routine.id)
        }
        askOpen = false
        let next = nextPending(from: current, in: d)
        withAnimation(.easeInOut(duration: 0.25)) {
            done = d
            if let next { current = next }
        }
        if allDone { markEnded() }
    }

    func go(to index: Int) {
        current = index
        listOpen = false
        reviewing = allDone || endedEarly
    }

    func endEarly() {
        quitOpen = false
        listOpen = false
        endedEarly = true
        reviewing = false
        markEnded()
    }

    func markEnded() {
        if end == nil { end = .now }
    }

    func addOwnHeartRate(_ bpm: Double, at date: Date = .now) {
        // Una muestra cada 5 s como máximo.
        if let last = ownHeartSamples.last, date.timeIntervalSince(last.date) < 5 { return }
        ownHeartSamples.append(.init(date: date, bpm: bpm))
    }

    /// Ajustes "para la próxima": solo los que cambian algo.
    struct NextTimeItem: Hashable {
        var name: String
        var adjustment: Adjustment
    }

    var nextTimeList: [NextTimeItem] {
        adjustments.keys.sorted().compactMap { i in
            guard let a = adjustments[i], a.direction != .keep else { return nil }
            return NextTimeItem(name: exercises[i].name, adjustment: a)
        }
    }

    /// Mejor serie tildada de cada ejercicio hecho.
    var results: [ExerciseResult] {
        done.sorted().compactMap { i in
            let ex = exercises[i]
            let sets = logs[i].filter(\.done)
            let best = sets.max { a, b in
                let wa = Num.parse(a.weight), wb = Num.parse(b.weight)
                return wa == wb ? (Int(a.value) ?? 0) < (Int(b.value) ?? 0) : wa < wb
            }
            guard let best else { return nil }
            return ExerciseResult(exerciseID: ex.id, name: ex.name, kind: ex.kind,
                                  weight: ex.usesWeight ? Num.parse(best.weight) : 0,
                                  value: Int(best.value) ?? 0)
        }
    }

    func record(into store: AppStore) {
        guard count > 0 else { return }
        store.record(CompletedWorkout(
            id: completionID,
            routineID: routine.id,
            routineName: routine.name,
            start: start,
            end: end ?? .now,
            exercisesDone: count,
            exercisesTotal: total,
            kilocalories: kilocalories,
            averageHeartRate: averageHeartRate,
            savedToHealth: savedToHealth,
            results: results
        ))
    }

    func saveToHealth(_ health: HealthManager, store: AppStore) async {
        markEnded()
        saving = true
        saveError = nil
        defer { saving = false }
        do {
            try await health.saveWorkout(
                routineName: routine.name,
                start: start,
                end: end ?? .now,
                kilocalories: kilocalories,
                heartSamples: ownHeartSamples
            )
            savedToHealth = true
            record(into: store)
        } catch {
            saveError = error.localizedDescription
        }
    }
}
