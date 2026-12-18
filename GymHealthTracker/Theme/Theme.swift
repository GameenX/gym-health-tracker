import SwiftUI
import UIKit

/// Colores y tipografías tomados del diseño ("Rutina de hoy, app iOS").
enum Theme {
    // Cada color tiene su versión clara y oscura (se elige en Ajustes › Apariencia).
    static let background = Color.adaptive(0xE4E9F2, 0x0F141D)
    static let card = Color.adaptive(0xFFFFFF, 0x1C222C)
    static let ink = Color.adaptive(0x15202B, 0xECF0F4)
    static let body = Color.adaptive(0x3B4752, 0xC9D1D9)
    /// Texto secundario sobre vidrio.
    static let muted = Color.adaptive(0x33404B, 0xAEB8C2)
    static let mutedLight = Color.adaptive(0x56636F, 0x8D98A3)
    static let line = Color.adaptive(Color(hex: 0xD5DBE0), .white.opacity(0.16))
    static let divider = Color.adaptive(0xE3E7EB, 0x2A313B)
    static let idle = Color.adaptive(0xC3CBD2, 0x4A5562)
    static let track = Color.adaptive(0xD9DFE4, 0x2A313B)
    static let checkBorder = Color.adaptive(0x9AA5AF, 0x6E7A86)
    /// Azul para rellenos (botones, tildes). Con texto blanco encima.
    static let accent = Color(hex: 0x2B4EFF)
    /// Azul para texto y enlaces: más claro en oscuro para que se lea.
    static let accentText = Color.adaptive(0x2B4EFF, 0x8EA2FF)
    static let accentSoft = Color.adaptive(Color(hex: 0xEEF1FF), Color(hex: 0x2B4EFF).opacity(0.24))
    static let red = Color.adaptive(0xB3261E, 0xFF7A6E)
    static let green = Color.adaptive(0x1E6B35, 0x6FD08E)
    static let greenSoft = Color.adaptive(Color(hex: 0xE6F4EA), Color(hex: 0x1E6B35).opacity(0.35))
    static let pulseBg = Color.adaptive(Color(hex: 0xFCE8EB), Color(hex: 0xD12A42).opacity(0.24))
    static let pulseFg = Color.adaptive(0xA3182D, 0xFF8C9C)
    static let heart = Color(hex: 0xD12A42)
    static let darkSub = Color(hex: 0xB9C3CC)
    static let darkBody = Color(hex: 0xD7DEE4)
    static let scrim = Color(hex: 0x15202B).opacity(0.38)
    static let amber = Color.adaptive(0x8A4B00, 0xF2A953)
    static let switchOn = Color(hex: 0x2E9E5B)
    static let hairline = Color.adaptive(Color(hex: 0x15202B).opacity(0.08), .white.opacity(0.10))
    static let sheet = Color.adaptive(0xF6F8FB, 0x161B22)

    // Rellenos que antes eran el color de texto (chips elegidos, etc.).
    static let selectedFill = Color.adaptive(0x15202B, 0xECF0F4)
    static let selectedText = Color.adaptive(0xFFFFFF, 0x15202B)

    // Vidrio
    static let glassFill = Color.adaptive(Color.white.opacity(0.5), Color(hex: 0x1C222C).opacity(0.55))
    static let glassSubtle = Color.adaptive(Color.white.opacity(0.6), Color.white.opacity(0.10))
    static let glassHighlight = Color.adaptive(Color.white.opacity(0.95), Color.white.opacity(0.22))
    static let glassEdge = Color.adaptive(Color.white.opacity(0.7), Color.white.opacity(0.08))
    /// Vidrio oscuro de la tarjeta "Hoy toca" y el botón "Nueva".
    static let darkGlass = Color.adaptive(Color(hex: 0x15202B).opacity(0.72), Color(hex: 0x05080C).opacity(0.62))
    static let field = Color.adaptive(Color.white.opacity(0.7), Color.white.opacity(0.08))
    static let control = Color.adaptive(Color.white.opacity(0.55), Color.white.opacity(0.08))
    static let solid = Color.adaptive(0xFFFFFF, 0x222A35)
    static let pill = Color.adaptive(Color.white.opacity(0.85), Color.white.opacity(0.16))
    static let shadow = Color.adaptive(Color(hex: 0x15202B).opacity(0.10), Color.black.opacity(0.35))
    static let shadowStrong = Color.adaptive(Color(hex: 0x15202B).opacity(0.22), Color.black.opacity(0.5))
    static let photoVeil = Color.adaptive(Color.white.opacity(0.45), Color.black.opacity(0.5))
}

extension Color {
    /// Color que cambia según el modo claro u oscuro.
    static func adaptive(_ light: Color, _ dark: Color) -> Color {
        let l = UIColor(light), d = UIColor(dark)
        return Color(UIColor { $0.userInterfaceStyle == .dark ? d : l })
    }

    static func adaptive(_ light: UInt32, _ dark: UInt32) -> Color {
        adaptive(Color(hex: light), Color(hex: dark))
    }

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
