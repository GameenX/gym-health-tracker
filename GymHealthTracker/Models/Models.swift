import Foundation

/// Cómo se mide cada serie de un ejercicio.
enum MeasureKind: String, Codable, Hashable {
    case reps, seconds, minutes

    /// Encabezado de la columna en la tabla de series.
    var columnLabel: String {
        switch self {
        case .reps: return "Reps"
        case .seconds: return "Seg"
        case .minutes: return "Min"
        }
    }

    var shortUnit: String {
        switch self {
        case .reps: return " reps"
        case .seconds: return " s"
        case .minutes: return " min"
        }
    }

    var longUnit: String {
        switch self {
        case .reps: return " repeticiones"
        case .seconds: return " s"
        case .minutes: return " min"
        }
    }
}

/// Tipo de movimiento para la animación de la figura.
enum MotionStyle: String, Codable, Hashable {
    case press, pull, squat, rotate, hold, cardio
    // Máquinas de pierna, con figura dibujada a mano.
    case legPress45, legExtension, legCurl, hackSquat
    // Tren superior, también dibujados a mano.
    case chestPressMachine, pecDeck, shoulderPressMachine, lateralRaiseMachine
    case latPulldown, seatedRow, barbellCurl, alternatingCurl, tricepsPushdown, ropePushdown

    /// Tiene animación propia dibujada (no un símbolo del sistema).
    var isMachine: Bool {
        switch self {
        case .press, .pull, .squat, .rotate, .hold, .cardio: return false
        default: return true
        }
    }
}

struct Exercise: Codable, Identifiable, Hashable {
    var id: String
    var name: String
    var group: String
    var kind: MeasureKind
    var sets: Int
    var target: Int
    /// Peso sugerido en kg (0 = sin peso o peso corporal).
    var weight: Double
    /// Si la tabla muestra la columna de peso.
    var usesWeight: Bool
    /// Cuánto subir o bajar el peso según la respuesta del final.
    var step: Double
    var tip: String
    var symbol: String
    var motion: MotionStyle

    /// "4 series de 8, 60 kg"
    var detail: String {
        let setsText = sets == 1 ? "1 serie" : "\(sets) series"
        var text: String
        switch kind {
        case .reps: text = "\(setsText) de \(target)"
        case .seconds: text = "\(setsText) de \(target) s"
        case .minutes: text = sets == 1 ? "\(target) min" : "\(setsText) de \(target) min"
        }
        if usesWeight && weight > 0 { text += ", \(Num.format(weight)) kg" }
        return text
    }

    /// "4 x 8, 60 kg" (para el selector)
    var shortDetail: String {
        var text: String
        switch kind {
        case .reps: text = "\(sets) x \(target)"
        case .seconds: text = "\(sets) x \(target) s"
        case .minutes: text = sets == 1 ? "\(target) min" : "\(sets) x \(target) min"
        }
        if usesWeight && weight > 0 { text += ", \(Num.format(weight)) kg" }
        return text
    }
}

/// Series, repeticiones y peso de un ejercicio dentro de una rutina.
struct ExerciseConfig: Codable, Hashable {
    var sets: Int
    var target: Int
    var weight: Double
}

struct Routine: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var name: String
    /// Días de la semana: lunes = 0 … domingo = 6.
    var days: [Int]
    var exerciseIDs: [String]
    /// Ajustes propios de esta rutina (si no hay, se usan los de la biblioteca).
    var config: [String: ExerciseConfig]? = nil

    func config(for exercise: Exercise) -> ExerciseConfig {
        config?[exercise.id] ?? ExerciseConfig(sets: exercise.sets, target: exercise.target, weight: exercise.weight)
    }

    func applying(_ exercise: Exercise) -> Exercise {
        guard let c = config?[exercise.id] else { return exercise }
        var e = exercise
        e.sets = c.sets
        e.target = c.target
        e.weight = c.weight
        if c.weight > 0 && e.kind == .reps { e.usesWeight = true }
        return e
    }
}

/// Ajustes › Apariencia.
enum Appearance: String, Codable, CaseIterable, Identifiable {
    case light, dark, system
    var id: String { rawValue }

    var title: String {
        switch self {
        case .light: return "Claro"
        case .dark: return "Oscuro"
        case .system: return "Sistema"
        }
    }

    var icon: String {
        switch self {
        case .light: return "sun.max"
        case .dark: return "moon"
        case .system: return "circle.lefthalf.filled"
        }
    }
}

enum ScheduleMode: String, Codable {
    case fixedDays, inOrder
}

/// Una serie anotada durante la rutina.
struct SetLog: Codable, Hashable {
    var weight: String
    var value: String
    var done: Bool
}

/// Respuesta a "¿Cuántas repeticiones más te salían?".
enum Effort: String, Codable, CaseIterable, Identifiable {
    case failure, none, oneOrTwo, threePlus
    var id: String { rawValue }

    var label: String {
        switch self {
        case .failure: return "Llegué al fallo"
        case .none: return "Ninguna más"
        case .oneOrTwo: return "Una o dos"
        case .threePlus: return "Tres o más"
        }
    }
}

/// Ajuste propuesto para la próxima vez.
struct Adjustment: Codable, Hashable {
    enum Direction: String, Codable { case down, keep, up }
    var direction: Direction
    var text: String
    var newWeight: Double
    var newTarget: Int

    /// Regla del diseño: fallo baja, tres o más sube, el resto sigue igual.
    static func make(for exercise: Exercise, lastSet: SetLog?, effort: Effort, increment: Double) -> Adjustment {
        let kg = Num.parse(lastSet?.weight ?? "")
        let reps = Int(lastSet?.value ?? "") ?? exercise.target
        let byKg = exercise.usesWeight && kg > 0
        let step = increment > 0 ? increment : exercise.step
        let unit = exercise.kind.shortUnit
        switch effort {
        case .failure:
            if byKg {
                let w = max(0, kg - step)
                return Adjustment(direction: .down, text: "Baja a \(Num.format(w)) kg", newWeight: w, newTarget: exercise.target)
            }
            let t = max(1, reps - (exercise.kind == .seconds ? 5 : 1))
            return Adjustment(direction: .down, text: "Baja a \(t)\(unit)", newWeight: exercise.weight, newTarget: t)
        case .threePlus:
            if byKg {
                let w = kg + step
                return Adjustment(direction: .up, text: "Sube a \(Num.format(w)) kg", newWeight: w, newTarget: exercise.target)
            }
            let t = reps + (exercise.kind == .seconds ? 10 : 2)
            return Adjustment(direction: .up, text: "Sube a \(t)\(unit)", newWeight: exercise.weight, newTarget: t)
        case .none, .oneOrTwo:
            return Adjustment(direction: .keep,
                              text: byKg ? "Sigue en \(Num.format(kg)) kg" : "Sigue igual",
                              newWeight: byKg ? kg : exercise.weight,
                              newTarget: exercise.target)
        }
    }
}

/// Registro de una rutina hecha (historial local).
struct CompletedWorkout: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var routineID: UUID
    var routineName: String
    var start: Date
    var end: Date
    var exercisesDone: Int
    var exercisesTotal: Int
    var kilocalories: Double
    var averageHeartRate: Double?
    var savedToHealth: Bool
    /// Mejor serie hecha de cada ejercicio (para el progreso del historial).
    var results: [ExerciseResult]? = nil
}

struct ExerciseResult: Codable, Hashable {
    var exerciseID: String
    var name: String
    var kind: MeasureKind
    var weight: Double
    var value: Int
}

enum ExerciseLibrary {
    static let groups = ["Todos", "Pecho", "Espalda", "Piernas", "Hombros", "Brazos", "Core", "Cardio"]

    static let defaults: [Exercise] = [
        Exercise(id: "banca", name: "Press de banca", group: "Pecho", kind: .reps, sets: 4, target: 8, weight: 60, usesWeight: true, step: 2.5,
                 tip: "Descansá 90 s entre series. Bajá la barra hasta el pecho.", symbol: "figure.strengthtraining.traditional", motion: .press),
        Exercise(id: "aperturas", name: "Aperturas en polea", group: "Pecho", kind: .reps, sets: 3, target: 12, weight: 12, usesWeight: true, step: 2.5,
                 tip: "Descansá 60 s entre series. Movimiento lento al volver.", symbol: "figure.arms.open", motion: .rotate),
        Exercise(id: "pechomaquina", name: "Press de pecho en máquina", group: "Pecho", kind: .reps, sets: 3, target: 10, weight: 40, usesWeight: true, step: 5,
                 tip: "Descansá 75 s entre series. Agarres a la altura del pecho; empujá sin trabar los codos.", symbol: "figure.strengthtraining.traditional", motion: .chestPressMachine),
        Exercise(id: "aperturamaquina", name: "Apertura en máquina", group: "Pecho", kind: .reps, sets: 3, target: 12, weight: 30, usesWeight: true, step: 2.5,
                 tip: "Descansá 60 s entre series. Codos a la altura de los hombros; cerrá apretando el pecho y abrí despacio.", symbol: "figure.arms.open", motion: .pecDeck),
        Exercise(id: "flexiones", name: "Flexiones", group: "Pecho", kind: .reps, sets: 3, target: 15, weight: 0, usesWeight: false, step: 0,
                 tip: "Descansá 60 s entre series. Cuerpo recto de cabeza a talones.", symbol: "figure.core.training", motion: .press),
        Exercise(id: "dominadas", name: "Dominadas", group: "Espalda", kind: .reps, sets: 4, target: 6, weight: 0, usesWeight: true, step: 2.5,
                 tip: "Descansá 90 s entre series. Subí hasta pasar el mentón de la barra.", symbol: "figure.climbing", motion: .pull),
        Exercise(id: "remobarra", name: "Remo con barra", group: "Espalda", kind: .reps, sets: 4, target: 10, weight: 40, usesWeight: true, step: 2.5,
                 tip: "Descansá 75 s entre series. Espalda neutra, tirá con los codos.", symbol: "figure.strengthtraining.traditional", motion: .pull),
        Exercise(id: "jalon", name: "Jalón al pecho", group: "Espalda", kind: .reps, sets: 3, target: 12, weight: 45, usesWeight: true, step: 2.5,
                 tip: "Descansá 60 s entre series. Rodillas trabadas bajo la almohadilla; llevá la barra a la parte alta del pecho con los codos hacia abajo.", symbol: "figure.strengthtraining.functional", motion: .latPulldown),
        Exercise(id: "remosentado", name: "Remo sentado en dorsalera", group: "Espalda", kind: .reps, sets: 3, target: 12, weight: 40, usesWeight: true, step: 2.5,
                 tip: "Descansá 60 s entre series. Pecho afuera, tirá el agarre hacia el ombligo y juntá los omóplatos.", symbol: "figure.rower", motion: .seatedRow),
        Exercise(id: "sentadilla", name: "Sentadilla", group: "Piernas", kind: .reps, sets: 4, target: 8, weight: 70, usesWeight: true, step: 5,
                 tip: "Descansá 2 min entre series. Rodillas en la línea de los pies.", symbol: "figure.strengthtraining.functional", motion: .squat),
        Exercise(id: "rumano", name: "Peso muerto rumano", group: "Piernas", kind: .reps, sets: 3, target: 10, weight: 50, usesWeight: true, step: 5,
                 tip: "Descansá 90 s entre series. Cadera atrás, barra pegada a las piernas.", symbol: "figure.strengthtraining.traditional", motion: .squat),
        Exercise(id: "zancadas", name: "Zancadas", group: "Piernas", kind: .reps, sets: 3, target: 12, weight: 12, usesWeight: true, step: 2,
                 tip: "Descansá 60 s entre series. Paso largo y torso erguido.", symbol: "figure.walk", motion: .squat),
        Exercise(id: "prensa", name: "Prensa", group: "Piernas", kind: .reps, sets: 3, target: 12, weight: 120, usesWeight: true, step: 10,
                 tip: "Descansá 90 s entre series. No bloquees las rodillas arriba.", symbol: "figure.strengthtraining.functional", motion: .squat),
        Exercise(id: "prensa45", name: "Prensa 45°", group: "Piernas", kind: .reps, sets: 4, target: 10, weight: 140, usesWeight: true, step: 10,
                 tip: "Descansá 90 s entre series. Bajá hasta que las rodillas formen 90 grados, sin despegar la cadera del asiento.", symbol: "figure.strengthtraining.functional", motion: .legPress45),
        Exercise(id: "extcuadriceps", name: "Extensión de cuádriceps en sillón", group: "Piernas", kind: .reps, sets: 3, target: 12, weight: 35, usesWeight: true, step: 2.5,
                 tip: "Descansá 60 s entre series. Extendé por completo, sostené un segundo y bajá lento.", symbol: "figure.strengthtraining.functional", motion: .legExtension),
        Exercise(id: "curlfemoral", name: "Curl femoral sentado en sillón", group: "Piernas", kind: .reps, sets: 3, target: 12, weight: 30, usesWeight: true, step: 2.5,
                 tip: "Descansá 60 s entre series. Llevá los talones bien atrás y volvé despacio, sin que el peso golpee.", symbol: "figure.strengthtraining.functional", motion: .legCurl),
        Exercise(id: "hack", name: "Sentadilla hack en máquina", group: "Piernas", kind: .reps, sets: 4, target: 10, weight: 60, usesWeight: true, step: 5,
                 tip: "Descansá 90 s entre series. Espalda apoyada en el respaldo y rodillas en la línea de los pies.", symbol: "figure.strengthtraining.functional", motion: .hackSquat),
        Exercise(id: "militar", name: "Press militar con mancuernas", group: "Hombros", kind: .reps, sets: 3, target: 10, weight: 14, usesWeight: true, step: 2,
                 tip: "Descansá 75 s entre series. Codos apenas adelante.", symbol: "figure.strengthtraining.traditional", motion: .press),
        Exercise(id: "laterales", name: "Elevaciones laterales", group: "Hombros", kind: .reps, sets: 3, target: 15, weight: 6, usesWeight: true, step: 1,
                 tip: "Descansá 45 s entre series. Subí hasta la altura de los hombros.", symbol: "figure.arms.open", motion: .rotate),
        Exercise(id: "hombrosmaquina", name: "Press de hombros en máquina", group: "Hombros", kind: .reps, sets: 3, target: 10, weight: 30, usesWeight: true, step: 2.5,
                 tip: "Descansá 75 s entre series. Espalda apoyada; subí sin trabar los codos y bajá hasta la altura de las orejas.", symbol: "figure.strengthtraining.traditional", motion: .shoulderPressMachine),
        Exercise(id: "lateralesmaquina", name: "Vuelos laterales en máquina", group: "Hombros", kind: .reps, sets: 3, target: 15, weight: 20, usesWeight: true, step: 2.5,
                 tip: "Descansá 45 s entre series. Empujá con los codos hasta la altura de los hombros, sin encoger el cuello.", symbol: "figure.arms.open", motion: .lateralRaiseMachine),
        Exercise(id: "triceps", name: "Tríceps en polea con barra", group: "Brazos", kind: .reps, sets: 3, target: 15, weight: 20, usesWeight: true, step: 2.5,
                 tip: "Descansá 45 s entre series. Codos pegados al cuerpo; solo se mueven los antebrazos.", symbol: "figure.strengthtraining.functional", motion: .tricepsPushdown),
        Exercise(id: "tricepssoga", name: "Tríceps en polea con soga", group: "Brazos", kind: .reps, sets: 3, target: 15, weight: 15, usesWeight: true, step: 2.5,
                 tip: "Descansá 45 s entre series. Codos pegados; abrí la soga al final del recorrido.", symbol: "figure.strengthtraining.functional", motion: .ropePushdown),
        Exercise(id: "curl", name: "Curl de bíceps con barra", group: "Brazos", kind: .reps, sets: 3, target: 12, weight: 20, usesWeight: true, step: 2.5,
                 tip: "Descansá 45 s entre series. Codos quietos al costado del cuerpo, sin balancearte.", symbol: "dumbbell.fill", motion: .barbellCurl),
        Exercise(id: "curlalternado", name: "Curl de bíceps alternado con mancuernas", group: "Brazos", kind: .reps, sets: 3, target: 12, weight: 10, usesWeight: true, step: 1,
                 tip: "Descansá 45 s entre series. Un brazo por vez, girando la muñeca al subir.", symbol: "dumbbell.fill", motion: .alternatingCurl),
        Exercise(id: "fondos", name: "Fondos en paralelas", group: "Brazos", kind: .reps, sets: 3, target: 12, weight: 0, usesWeight: true, step: 2.5,
                 tip: "Descansá 60 s entre series. Bajá hasta 90 grados.", symbol: "figure.strengthtraining.functional", motion: .squat),
        Exercise(id: "plancha", name: "Plancha", group: "Core", kind: .seconds, sets: 3, target: 45, weight: 0, usesWeight: false, step: 0,
                 tip: "Descansá 30 s entre series. Cadera alineada con los hombros.", symbol: "figure.core.training", motion: .hold),
        Exercise(id: "remo", name: "Remo en máquina", group: "Cardio", kind: .minutes, sets: 1, target: 5, weight: 0, usesWeight: false, step: 0,
                 tip: "Entrá en calor sin apurarte. Respirá por la nariz.", symbol: "figure.rower", motion: .cardio)
    ]

    static let defaultRoutines: [Routine] = [
        Routine(name: "Empuje", days: [0, 2, 4], exerciseIDs: ["remo", "banca", "militar", "fondos", "aperturas", "triceps", "plancha"]),
        Routine(name: "Tirón", days: [1, 3], exerciseIDs: ["dominadas", "remobarra", "jalon", "curl", "plancha"]),
        Routine(name: "Piernas", days: [5], exerciseIDs: ["sentadilla", "rumano", "zancadas", "prensa"])
    ]
}
