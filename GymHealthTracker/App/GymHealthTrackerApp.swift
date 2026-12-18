import SwiftUI
import UIKit

@main
struct GymHealthTrackerApp: App {
    @StateObject private var store = AppStore()
    @StateObject private var health = HealthManager()
    @StateObject private var heartMonitor = BluetoothHeartRateMonitor()
    @StateObject private var keyboard = KeyboardObserver()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environmentObject(health)
                .environmentObject(heartMonitor)
                .environmentObject(keyboard)
                .tint(Theme.accent)
                .modifier(AppearanceModifier(appearance: store.appearance))
                .onAppear {
                    if heartMonitor.hasSavedDevice { heartMonitor.reconnectSaved() }
                }
        }
    }
}

/// Aplica Claro u Oscuro, o deja el del sistema.
/// Se fija en la ventana (y no con preferredColorScheme) para que volver a "Sistema" funcione al instante.
struct AppearanceModifier: ViewModifier {
    let appearance: Appearance

    func body(content: Content) -> some View {
        content
            .onAppear(perform: apply)
            .onChange(of: appearance) { _, _ in apply() }
    }

    private func apply() {
        let style: UIUserInterfaceStyle
        switch appearance {
        case .light: style = .light
        case .dark: style = .dark
        case .system: style = .unspecified
        }
        for scene in UIApplication.shared.connectedScenes {
            guard let windowScene = scene as? UIWindowScene else { continue }
            for window in windowScene.windows {
                window.overrideUserInterfaceStyle = style
            }
        }
    }
}
