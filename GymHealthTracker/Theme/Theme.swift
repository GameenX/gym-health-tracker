import SwiftUI

/// Colores y tipografías tomados del diseño ("Rutina de hoy, app iOS").
enum Theme {
    static let background = Color(hex: 0xE4E9F2)
    static let card = Color.white
    static let ink = Color(hex: 0x15202B)
    static let body = Color(hex: 0x3B4752)
    /// Texto secundario sobre vidrio (más oscuro que en el diseño original para mantener el contraste).
    static let muted = Color(hex: 0x33404B)
    static let mutedLight = Color(hex: 0x56636F)
    static let line = Color(hex: 0xD5DBE0)
    static let divider = Color(hex: 0xE3E7EB)
    static let idle = Color(hex: 0xC3CBD2)
    static let field = Color(hex: 0xF7F9FA)
    static let chip = Color(hex: 0xEEF1F4)
    static let track = Color(hex: 0xD9DFE4)
    static let soft = Color(hex: 0xF2F4F6)
    static let checkBorder = Color(hex: 0x9AA5AF)
    static let accent = Color(hex: 0x2B4EFF)
    static let accentSoft = Color(hex: 0xEEF1FF)
    static let red = Color(hex: 0xB3261E)
    static let green = Color(hex: 0x1E6B35)
    static let greenSoft = Color(hex: 0xE6F4EA)
    static let pulseBg = Color(hex: 0xFCE8EB)
    static let pulseFg = Color(hex: 0xA3182D)
    static let heart = Color(hex: 0xD12A42)
    static let darkSub = Color(hex: 0xB9C3CC)
    static let darkBody = Color(hex: 0xD7DEE4)
    static let scrim = Color(hex: 0x15202B).opacity(0.38)
    static let amber = Color(hex: 0x8A4B00)
    static let switchOn = Color(hex: 0x2E9E5B)
    static let hairline = Color(hex: 0x15202B).opacity(0.08)
    static let sheet = Color(hex: 0xF6F8FB)
}

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: 1
        )
    }
}

extension Font {
    /// Barlow para el texto corrido.
    static func barlow(_ size: CGFloat, _ weight: Font.Weight = .regular, relativeTo style: Font.TextStyle = .body) -> Font {
        let name: String
        switch weight {
        case .medium: name = "Barlow-Medium"
        case .semibold, .bold, .heavy, .black: name = "Barlow-SemiBold"
        default: name = "Barlow-Regular"
        }
        return .custom(name, size: size, relativeTo: style)
    }

    /// Barlow Condensed para títulos y números.
    static func condensed(_ size: CGFloat, _ weight: Font.Weight = .bold, relativeTo style: Font.TextStyle = .title) -> Font {
        let name = weight == .semibold ? "BarlowCondensed-SemiBold" : "BarlowCondensed-Bold"
        return .custom(name, size: size, relativeTo: style)
    }
}

/// Botón principal grande (58 pt, esquinas de 18).
struct PrimaryButtonStyle: ButtonStyle {
    var background: Color = Theme.accent
    var height: CGFloat = 58
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.barlow(18, .semibold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .background(background, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(LinearGradient(colors: [.white.opacity(0.45), .clear], startPoint: .top, endPoint: .center), lineWidth: 1)
            )
            .shadow(color: background.opacity(0.32), radius: 8, y: 6)
            .opacity(configuration.isPressed ? 0.85 : 1)
    }
}

/// Botón de texto (fondo transparente).
struct PlainTextButtonStyle: ButtonStyle {
    var color: Color = Theme.ink
    var size: CGFloat = 17
    var weight: Font.Weight = .semibold
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.barlow(size, weight))
            .foregroundStyle(color)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

/// Tirador de las hojas inferiores.
struct SheetGrabber: View {
    var body: some View {
        Capsule()
            .fill(Theme.idle)
            .frame(width: 40, height: 5)
            .frame(maxWidth: .infinity)
            .accessibilityHidden(true)
    }
}

/// Formatea números con coma decimal ("12,5").
enum Num {
    static func format(_ value: Double) -> String {
        let rounded = (value * 10).rounded() / 10
        if rounded == rounded.rounded() { return String(Int(rounded)) }
        return String(rounded).replacingOccurrences(of: ".", with: ",")
    }

    static func parse(_ text: String) -> Double {
        Double(text.replacingOccurrences(of: ",", with: ".").trimmingCharacters(in: .whitespaces)) ?? 0
    }
}

enum DateText {
    static let spanish = Locale(identifier: "es_AR")

    /// "Viernes 18 de diciembre"
    static func long(_ date: Date = .now) -> String {
        let f = DateFormatter()
        f.locale = spanish
        f.dateFormat = "EEEE d 'de' MMMM"
        let s = f.string(from: date)
        return s.prefix(1).uppercased() + s.dropFirst()
    }

    /// Lunes = 0 … Domingo = 6
    static func weekdayIndex(_ date: Date = .now) -> Int {
        let w = Calendar.current.component(.weekday, from: date) // 1 = domingo
        return (w + 5) % 7
    }

    static let dayLetters = ["L", "M", "X", "J", "V", "S", "D"]
    static let dayShort = ["Lun", "Mar", "Mié", "Jue", "Vie", "Sáb", "Dom"]
    static let dayFull = ["Lunes", "Martes", "Miércoles", "Jueves", "Viernes", "Sábado", "Domingo"]

    /// Fechas de lunes a domingo de la semana actual.
    static func currentWeek(_ date: Date = .now) -> [Date] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: date)
        let monday = cal.date(byAdding: .day, value: -weekdayIndex(date), to: today) ?? today
        return (0..<7).compactMap { cal.date(byAdding: .day, value: $0, to: monday) }
    }

    /// "hoy", "ayer", "el martes", "el 3 de diciembre"
    static func relative(_ date: Date, now: Date = .now) -> String {
        let cal = Calendar.current
        let days = cal.dateComponents([.day], from: cal.startOfDay(for: date), to: cal.startOfDay(for: now)).day ?? 0
        if days <= 0 { return "hoy" }
        if days == 1 { return "ayer" }
        if days < 7 { return "el " + dayFull[weekdayIndex(date)].lowercased() }
        let f = DateFormatter()
        f.locale = spanish
        f.dateFormat = "d 'de' MMMM"
        return "el " + f.string(from: date)
    }

    static func joinSpanish(_ items: [String]) -> String {
        guard let last = items.last else { return "" }
        if items.count == 1 { return last }
        return items.dropLast().joined(separator: ", ") + " y " + last
    }
}
