import SwiftUI

/// Sistema "Liquid Glass" del diseño.
///
/// - Las tarjetas de contenido usan vidrio esmerilado (material + blanco al 50 %, borde claro y sombra suave),
///   igual en todas las versiones de iOS.
/// - Los controles (botones flotantes, barra de pestañas) usan el Liquid Glass nativo en iOS 26
///   y la misma receta esmerilada en versiones anteriores.
enum GlassStyle {
    /// Vidrio claro: tarjetas, filas y controles.
    case light
    /// Vidrio oscuro: la tarjeta de "Hoy toca" y el botón "Nueva".
    case dark
    /// Botón claro dentro de otra tarjeta u hoja (menos opaco).
    case subtle
}

struct GlassBackground<S: InsettableShape>: ViewModifier {
    var shape: S
    var style: GlassStyle = .light
    var shadow = true

    func body(content: Content) -> some View {
        content
            .background {
                ZStack {
                    shape.fill(.ultraThinMaterial)
                    shape.fill(fill)
                }
            }
            .overlay {
                shape.strokeBorder(
                    LinearGradient(colors: [highlight, edge], startPoint: .top, endPoint: .bottom),
                    lineWidth: 1
                )
            }
            .shadow(color: shadow ? Theme.ink.opacity(style == .dark ? 0.22 : 0.10) : .clear,
                    radius: style == .dark ? 17 : 15, y: style == .dark ? 14 : 10)
    }

    private var fill: Color {
        switch style {
        case .light: return .white.opacity(0.5)
        case .dark: return Theme.ink.opacity(0.72)
        case .subtle: return .white.opacity(0.6)
        }
    }

    private var highlight: Color {
        style == .dark ? .white.opacity(0.35) : .white.opacity(0.95)
    }

    private var edge: Color {
        switch style {
        case .light: return .white.opacity(0.7)
        case .dark: return .white.opacity(0.22)
        case .subtle: return .white.opacity(0.5)
        }
    }
}

extension View {
    /// Tarjeta de vidrio esmerilado.
    func glassCard(_ radius: CGFloat = 20, style: GlassStyle = .light, shadow: Bool = true) -> some View {
        modifier(GlassBackground(shape: RoundedRectangle(cornerRadius: radius, style: .continuous), style: style, shadow: shadow))
    }

    /// Control de vidrio con forma libre: Liquid Glass nativo en iOS 26.
    @ViewBuilder
    func glassControl<S: InsettableShape>(_ shape: S, style: GlassStyle = .light) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            switch style {
            case .dark:
                self.glassEffect(.regular.tint(Theme.ink.opacity(0.72)).interactive(), in: shape)
            case .light, .subtle:
                self.glassEffect(.regular.interactive(), in: shape)
            }
        } else {
            self.modifier(GlassBackground(shape: shape, style: style))
        }
        #else
        self.modifier(GlassBackground(shape: shape, style: style))
        #endif
    }

    /// Fondo translúcido de las hojas inferiores.
    @ViewBuilder
    func glassSheet() -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            // iOS 26 ya dibuja las hojas con Liquid Glass.
            self.presentationCornerRadius(28)
        } else {
            self.presentationBackground {
                ZStack {
                    Rectangle().fill(.ultraThinMaterial)
                    Theme.sheet.opacity(0.78)
                }
            }
            .presentationCornerRadius(28)
        }
        #else
        self.presentationBackground {
            ZStack {
                Rectangle().fill(.ultraThinMaterial)
                Theme.sheet.opacity(0.78)
            }
        }
        .presentationCornerRadius(28)
        #endif
    }
}

/// Botón redondo de vidrio de 44 pt (cerrar, volver, más, menos…).
struct GlassIconButton: View {
    let systemName: String
    let label: String
    var size: CGFloat = 44
    var style: GlassStyle = .light
    var enabled = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(enabled ? Theme.ink : Theme.idle)
                .frame(width: size, height: size)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .glassControl(Circle(), style: style)
        .disabled(!enabled)
        .accessibilityLabel(label)
    }
}

/// Botón secundario de vidrio con borde (Seguir entrenando, Antes, Después…).
struct GlassOutlineButtonStyle: ButtonStyle {
    var color: Color = Theme.ink
    var height: CGFloat = 52
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.barlow(17, .semibold))
            .foregroundStyle(color)
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .background(.white.opacity(0.55), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Theme.line, lineWidth: 1.5))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

/// Separador fino dentro de las tarjetas.
struct Hairline: View {
    var body: some View {
        Rectangle().fill(Theme.hairline).frame(height: 1)
    }
}
