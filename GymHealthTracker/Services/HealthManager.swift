import Foundation
import HealthKit

/// Todo lo que habla con la app Salud.
@MainActor
final class HealthManager: ObservableObject {
    let store = HKHealthStore()

    @Published private(set) var isAvailable = HKHealthStore.isHealthDataAvailable()
    /// Hay permiso para escribir entrenamientos.
    @Published private(set) var isConnected = false
    /// Último pulso que llegó a Salud desde otro dispositivo (Garmin, Fitbit, Mi Band, etc.).
    @Published private(set) var latestHealthHeartRate: Double?
    @Published private(set) var latestHealthHeartRateDate: Date?
    @Published var lastError: String?

    private var heartQuery: HKAnchoredObjectQuery?

    private let workoutType = HKObjectType.workoutType()
    private let heartRateType = HKQuantityType(.heartRate)
    private let energyType = HKQuantityType(.activeEnergyBurned)
    private let bodyMassType = HKQuantityType(.bodyMass)
    nonisolated static var bpmUnit: HKUnit { HKUnit.count().unitDivided(by: .minute()) }

    init() {
        refreshStatus()
    }

    func refreshStatus() {
        guard isAvailable else { isConnected = false; return }
        isConnected = store.authorizationStatus(for: workoutType) == .sharingAuthorized
    }

    /// Pide permiso a Salud. Devuelve true si se puede guardar.
    @discardableResult
    func connect() async -> Bool {
        guard isAvailable else {
            lastError = "Salud no está disponible en este dispositivo."
            return false
        }
        let share: Set<HKSampleType> = [workoutType, energyType, heartRateType]
        let read: Set<HKObjectType> = [workoutType, heartRateType, bodyMassType, energyType]
        lastError = nil
        do {
            try await store.requestAuthorization(toShare: share, read: read)
            refreshStatus()
            if !isConnected {
                lastError = "No hay permiso para guardar en Salud. Activalo en la app Salud: tu foto de perfil › Apps › Gym Health."
            }
        } catch {
            refreshStatus()
            lastError = Self.explain(error)
        }
        return isConnected
    }

    /// Si la app se firmó sin el permiso de HealthKit, iOS ni siquiera muestra el pedido
    /// y Gym Health no aparece en la lista de Apps de Salud.
    private static func explain(_ error: Error) -> String {
        let detail = error.localizedDescription
        if detail.localizedCaseInsensitiveContains("entitlement") {
            return "Esta instalación se firmó sin el permiso de Salud, así que iOS no deja conectarla. No es un ajuste tuyo: hay que instalar la app firmada con HealthKit (ver el README). Tu entrenamiento queda en Historial."
        }
        return "Salud no respondió: " + detail
    }

    // MARK: - Pulso desde Salud

    /// Escucha los pulsos nuevos que entran a Salud desde `start` (por ejemplo, de un reloj o una pulsera que no sea Apple Watch).
    func startObservingHeartRate(since start: Date) {
        stopObservingHeartRate()
        guard isAvailable else { return }
        let predicate = HKQuery.predicateForSamples(withStart: start.addingTimeInterval(-120), end: nil, options: [])
        let handler = Self.makeHeartHandler { [weak self] bpm, date in
            Task { @MainActor [weak self] in
                guard let self else { return }
                if let current = self.latestHealthHeartRateDate, current >= date { return }
                self.latestHealthHeartRate = bpm
                self.latestHealthHeartRateDate = date
            }
        }
        let query = HKAnchoredObjectQuery(type: heartRateType, predicate: predicate, anchor: nil, limit: HKObjectQueryNoLimit, resultsHandler: handler)
        query.updateHandler = handler
        heartQuery = query
        store.execute(query)
    }

    /// Se arma fuera del actor principal porque HealthKit la llama desde un hilo propio.
    nonisolated private static func makeHeartHandler(
        _ onUpdate: @escaping @Sendable (Double, Date) -> Void
    ) -> (HKAnchoredObjectQuery, [HKSample]?, [HKDeletedObject]?, HKQueryAnchor?, Error?) -> Void {
        return { _, samples, _, _, _ in
            guard let latest = (samples as? [HKQuantitySample])?.max(by: { $0.endDate < $1.endDate }) else { return }
            onUpdate(latest.quantity.doubleValue(for: HKUnit.count().unitDivided(by: .minute())), latest.endDate)
        }
    }

    func stopObservingHeartRate() {
        if let heartQuery { store.stop(heartQuery) }
        heartQuery = nil
        latestHealthHeartRate = nil
        latestHealthHeartRateDate = nil
    }

    /// Pulsos guardados en Salud por otros dispositivos durante el entrenamiento.
    func heartRates(from start: Date, to end: Date) async -> [Double] {
        guard isAvailable else { return [] }
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: [])
        return await withCheckedContinuation { cont in
            let q = HKSampleQuery(sampleType: heartRateType, predicate: predicate, limit: HKObjectQueryNoLimit, sortDescriptors: nil) { _, samples, _ in
                let values = (samples as? [HKQuantitySample])?.map { $0.quantity.doubleValue(for: HealthManager.bpmUnit) } ?? []
                cont.resume(returning: values)
            }
            store.execute(q)
        }
    }

    /// Peso corporal más reciente (kg) para estimar calorías.
    func latestBodyMass() async -> Double? {
        guard isAvailable else { return nil }
        return await withCheckedContinuation { cont in
            let sort = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)
            let q = HKSampleQuery(sampleType: bodyMassType, predicate: nil, limit: 1, sortDescriptors: [sort]) { _, samples, _ in
                let kg = (samples?.first as? HKQuantitySample)?.quantity.doubleValue(for: .gramUnit(with: .kilo))
                cont.resume(returning: kg)
            }
            store.execute(q)
        }
    }

    // MARK: - Guardar el entrenamiento

    struct HeartSample {
        var date: Date
        var bpm: Double
    }

    /// Guarda el entrenamiento de fuerza con sus calorías y los pulsos medidos por esta app
    /// (banda Bluetooth o cámara). Los pulsos de otros dispositivos ya están en Salud.
    func saveWorkout(routineName: String, start: Date, end: Date, kilocalories: Double, heartSamples: [HeartSample]) async throws {
        if !isConnected {
            guard await connect() else {
                throw NSError(domain: "GymHealthTracker", code: 1, userInfo: [NSLocalizedDescriptionKey: lastError ?? "No se pudo conectar con Salud."])
            }
        }

        let config = HKWorkoutConfiguration()
        config.activityType = .traditionalStrengthTraining
        config.locationType = .indoor
        let builder = HKWorkoutBuilder(healthStore: store, configuration: config, device: .local())

        try await call { builder.beginCollection(withStart: start, completion: $0) }

        var samples: [HKSample] = []
        if kilocalories > 0 {
            samples.append(HKQuantitySample(type: energyType,
                                            quantity: HKQuantity(unit: .kilocalorie(), doubleValue: kilocalories),
                                            start: start, end: end))
        }
        for s in heartSamples where s.date >= start && s.date <= end {
            samples.append(HKQuantitySample(type: heartRateType,
                                            quantity: HKQuantity(unit: HealthManager.bpmUnit, doubleValue: s.bpm),
                                            start: s.date, end: s.date))
        }
        if !samples.isEmpty {
            try await call { builder.add(samples, completion: $0) }
        }
        try await call { builder.addMetadata([HKMetadataKeyIndoorWorkout: true, "Rutina": routineName], completion: $0) }
        try await call { builder.endCollection(withEnd: end, completion: $0) }
        let _: HKWorkout? = try await withCheckedThrowingContinuation { cont in
            builder.finishWorkout { workout, error in
                if let error { cont.resume(throwing: error) } else { cont.resume(returning: workout) }
            }
        }
    }

    private func call(_ body: (@escaping (Bool, Error?) -> Void) -> Void) async throws {
        try await withCheckedThrowingContinuation { (cont: CheckedContinuation<Void, Error>) in
            body { ok, error in
                if let error { cont.resume(throwing: error) }
                else if !ok { cont.resume(throwing: NSError(domain: "GymHealthTracker", code: 2, userInfo: [NSLocalizedDescriptionKey: "Salud rechazó la operación."])) }
                else { cont.resume() }
            }
        }
    }
}
