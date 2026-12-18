import SwiftUI
import UIKit

/// Fondos que vienen con la app. Se dibujan con código, así que no ocupan espacio.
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
        var colors: [UInt32]
    }

    let id: String
    let name: String
    let style: Style
    let base: UInt32
    let spots: [Spot]

    static let all: [AppBackgroundPreset] = [
        AppBackgroundPreset(id: "discos", name: "Discos", style: .discs, base: 0xE4E9F2, spots: [
            Spot(x: 395 / 390, y: 300 / 844, radii: [34, 120, 170], colors: [0x96A8FF, 0xB3C0FF, 0xC7D1FF]),
            Spot(x: -10 / 390, y: 560 / 844, radii: [28, 96, 136], colors: [0xFFB59E, 0xFFC8B7, 0xFFD8CC]),
            Spot(x: 370 / 390, y: 830 / 844, radii: [30, 110, 156], colors: [0x8FDCC4, 0xAEE6D4, 0xC6EEE1])
        ]),
        AppBackgroundPreset(id: "atardecer", name: "Atardecer", style: .discs, base: 0xF3EAE6, spots: [
            Spot(x: 360 / 390, y: 240 / 844, radii: [30, 110, 165], colors: [0xFF9F80, 0xFFBCA3, 0xFFD3C2]),
            Spot(x: 20 / 390, y: 600 / 844, radii: [26, 92, 140], colors: [0xF59BC0, 0xF8B9D3, 0xFBD3E3]),
            Spot(x: 330 / 390, y: 850 / 844, radii: [32, 112, 160], colors: [0xFFC96B, 0xFFD994, 0xFFE7BA])
        ]),
        AppBackgroundPreset(id: "menta", name: "Menta", style: .discs, base: 0xE5EFEC, spots: [
            Spot(x: 380 / 390, y: 330 / 844, radii: [32, 116, 168], colors: [0x7FD4B8, 0xA4E2CD, 0xC2ECDD]),
            Spot(x: -20 / 390, y: 520 / 844, radii: [30, 100, 140], colors: [0xB5DE84, 0xCBE8A8, 0xDDF0C6]),
            Spot(x: 360 / 390, y: 840 / 844, radii: [28, 104, 150], colors: [0x86C9E8, 0xA9D8EE, 0xC7E6F4])
        ]),
        AppBackgroundPreset(id: "aurora", name: "Aurora", style: .blobs, base: 0xE3E8F4, spots: [
            Spot(x: 0.95, y: 0.28, radii: [190], colors: [0x8EA2FF]),
            Spot(x: 0.05, y: 0.62, radii: [170], colors: [0x7FDCCB]),
            Spot(x: 0.80, y: 0.98, radii: [200], colors: [0xC4A6FF])
        ]),
        AppBackgroundPreset(id: "lavanda", name: "Lavanda", style: .blobs, base: 0xEEE9F5, spots: [
            Spot(x: 0.90, y: 0.22, radii: [180], colors: [0xD5B3FF]),
            Spot(x: 0.08, y: 0.55, radii: [160], colors: [0xFFB8D6]),
            Spot(x: 0.85, y: 0.95, radii: [190], colors: [0xA8C2FF])
        ]),
        AppBackgroundPreset(id: "neutro", name: "Neutro", style: .plain, base: 0xE8ECEF, spots: [])
    ]

    static let `default` = all[0]
    static let photoID = "foto"

    static func preset(_ id: String) -> AppBackgroundPreset {
        all.first { $0.id == id } ?? .default
    }
}

/// Dibuja un fondo prediseñado.
struct PresetBackgroundView: View {
    let preset: AppBackgroundPreset

    var body: some View {
        GeometryReader { geo in
            let scale = geo.size.width / 390
            ZStack {
                Color(hex: preset.base)
                ForEach(Array(preset.spots.enumerated()), id: \.offset) { _, spot in
                    let center = CGPoint(x: spot.x * geo.size.width, y: spot.y * geo.size.height)
                    switch preset.style {
                    case .discs:
                        // Del anillo exterior al interior.
                        ForEach(Array(zip(spot.radii, spot.colors).reversed().enumerated()), id: \.offset) { _, ring in
                            Circle()
                                .fill(Color(hex: ring.1))
                                .frame(width: ring.0 * 2 * scale, height: ring.0 * 2 * scale)
                                .position(center)
                        }
                    case .blobs:
                        let r = (spot.radii.first ?? 150) * scale
                        Circle()
                            .fill(Color(hex: spot.colors.first ?? 0xFFFFFF).opacity(0.85))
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

/// Foto propia con un velo claro para que el texto se siga leyendo.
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
                .overlay(Color.white.opacity(0.45))
        }
    }
}
