import SwiftUI
import UIKit

/// Fondos que vienen con la app. Se dibujan con código, así que no ocupan espacio.
/// Cada uno tiene una versión clara y una oscura, según Ajustes › Apariencia.
struct AppBackgroundPreset: Identifiable, Hashable {
    enum Style: Hashable {
        /// Discos concéntricos de bordes nítidos, como en el diseño.
        case discs
        /// Manchas de color difuminadas.
        case blobs
        /// Color liso.
        case plain
    }

    struct Spot: Hashable {
        /// Centro en proporción de la pantalla (390 × 844 en el diseño).
        var x: CGFloat
        var y: CGFloat
        /// Radios de los anillos, en puntos sobre 390 de ancho.
        var radii: [CGFloat]
        var light: [UInt32]
        var dark: [UInt32]
    }

    let id: String
    let name: String
    let style: Style
    let base: UInt32
    let darkBase: UInt32
    let spots: [Spot]

    static let all: [AppBackgroundPreset] = [
        AppBackgroundPreset(id: "discos", name: "Discos", style: .discs, base: 0xE4E9F2, darkBase: 0x0F141D, spots: [
            Spot(x: 395 / 390, y: 300 / 844, radii: [34, 120, 170],
                 light: [0x96A8FF, 0xB3C0FF, 0xC7D1FF], dark: [0x3A4DBF, 0x2C3A8F, 0x212C69]),
            Spot(x: -10 / 390, y: 560 / 844, radii: [28, 96, 136],
                 light: [0xFFB59E, 0xFFC8B7, 0xFFD8CC], dark: [0x9A503D, 0x773F31, 0x593026]),
            Spot(x: 370 / 390, y: 830 / 844, radii: [30, 110, 156],
                 light: [0x8FDCC4, 0xAEE6D4, 0xC6EEE1], dark: [0x2E8A70, 0x236A57, 0x1A5043])
        ]),
        AppBackgroundPreset(id: "atardecer", name: "Atardecer", style: .discs, base: 0xF3EAE6, darkBase: 0x1A1214, spots: [
            Spot(x: 360 / 390, y: 240 / 844, radii: [30, 110, 165],
                 light: [0xFF9F80, 0xFFBCA3, 0xFFD3C2], dark: [0xA4502F, 0x803F26, 0x60301E]),
            Spot(x: 20 / 390, y: 600 / 844, radii: [26, 92, 140],
                 light: [0xF59BC0, 0xF8B9D3, 0xFBD3E3], dark: [0x983E68, 0x763152, 0x58263E]),
            Spot(x: 330 / 390, y: 850 / 844, radii: [32, 112, 160],
                 light: [0xFFC96B, 0xFFD994, 0xFFE7BA], dark: [0x9A7424, 0x785B1D, 0x594416])
        ]),
        AppBackgroundPreset(id: "menta", name: "Menta", style: .discs, base: 0xE5EFEC, darkBase: 0x0E1916, spots: [
            Spot(x: 380 / 390, y: 330 / 844, radii: [32, 116, 168],
                 light: [0x7FD4B8, 0xA4E2CD, 0xC2ECDD], dark: [0x2B8468, 0x216751, 0x194D3D]),
            Spot(x: -20 / 390, y: 520 / 844, radii: [30, 100, 140],
                 light: [0xB5DE84, 0xCBE8A8, 0xDDF0C6], dark: [0x55842F, 0x426826, 0x324E1D]),
            Spot(x: 360 / 390, y: 840 / 844, radii: [28, 104, 150],
                 light: [0x86C9E8, 0xA9D8EE, 0xC7E6F4], dark: [0x2D6E8E, 0x235670, 0x1A4054])
        ]),
        AppBackgroundPreset(id: "aurora", name: "Aurora", style: .blobs, base: 0xE3E8F4, darkBase: 0x0C1020, spots: [
            Spot(x: 0.95, y: 0.28, radii: [190], light: [0x8EA2FF], dark: [0x3B4FD9]),
            Spot(x: 0.05, y: 0.62, radii: [170], light: [0x7FDCCB], dark: [0x1F9C8A]),
            Spot(x: 0.80, y: 0.98, radii: [200], light: [0xC4A6FF], dark: [0x7A4FE0])
        ]),
        AppBackgroundPreset(id: "lavanda", name: "Lavanda", style: .blobs, base: 0xEEE9F5, darkBase: 0x150F21, spots: [
            Spot(x: 0.90, y: 0.22, radii: [180], light: [0xD5B3FF], dark: [0x7A4FBF]),
            Spot(x: 0.08, y: 0.55, radii: [160], light: [0xFFB8D6], dark: [0xA8457A]),
            Spot(x: 0.85, y: 0.95, radii: [190], light: [0xA8C2FF], dark: [0x3F5FBF])
        ]),
        AppBackgroundPreset(id: "neutro", name: "Neutro", style: .plain, base: 0xE8ECEF, darkBase: 0x121519, spots: [])
    ]

    static let `default` = all[0]
    static let photoID = "foto"

    static func preset(_ id: String) -> AppBackgroundPreset {
        all.first { $0.id == id } ?? .default
    }
}

/// Dibuja un fondo prediseñado en su versión clara u oscura.
struct PresetBackgroundView: View {
    let preset: AppBackgroundPreset
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let dark = scheme == .dark
        GeometryReader { geo in
            let scale = geo.size.width / 390
            ZStack {
                Color(hex: dark ? preset.darkBase : preset.base)
                ForEach(Array(preset.spots.enumerated()), id: \.offset) { _, spot in
                    let center = CGPoint(x: spot.x * geo.size.width, y: spot.y * geo.size.height)
                    let colors = dark ? spot.dark : spot.light
                    switch preset.style {
                    case .discs:
                        // Del anillo exterior al interior.
                        ForEach(Array(zip(spot.radii, colors).reversed().enumerated()), id: \.offset) { _, ring in
                            Circle()
                                .fill(Color(hex: ring.1))
                                .frame(width: ring.0 * 2 * scale, height: ring.0 * 2 * scale)
                                .position(center)
                        }
                    case .blobs:
                        let r = (spot.radii.first ?? 150) * scale
                        Circle()
                            .fill(Color(hex: colors.first ?? 0xFFFFFF).opacity(dark ? 0.7 : 0.85))
                            .frame(width: r * 2, height: r * 2)
                            .position(center)
                            .blur(radius: 60 * scale)
                    case .plain:
                        EmptyView()
                    }
                }
            }
        }
    }
}

/// Fondo actual de la app (prediseñado o foto propia), a pantalla completa.
struct AppBackground: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        Group {
            if store.backgroundID == AppBackgroundPreset.photoID, let image = store.backgroundImage {
                PhotoBackgroundView(image: image)
            } else {
                PresetBackgroundView(preset: .preset(store.backgroundID))
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

/// Foto propia con un velo (claro u oscuro) para que el texto se siga leyendo.
struct PhotoBackgroundView: View {
    let image: UIImage

    var body: some View {
        GeometryReader { geo in
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: geo.size.width, height: geo.size.height)
                .clipped()
                .blur(radius: 6)
                .overlay(Theme.photoVeil)
        }
    }
}
