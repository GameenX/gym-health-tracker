import SwiftUI

@main
struct GymHealthTrackerApp: App {
    @StateObject private var store = AppStore()
    @StateObject private var health = HealthManager()
    @StateObject private var heartMonitor = BluetoothHeartRateMonitor()

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environmentObject(store)
                .environmentObject(health)
                .environmentObject(heartMonitor)
                .tint(Theme.accent)
                .preferredColorScheme(.light)
                .onAppear {
                    if heartMonitor.hasSavedDevice { heartMonitor.reconnectSaved() }
                }
        }
    }
}
