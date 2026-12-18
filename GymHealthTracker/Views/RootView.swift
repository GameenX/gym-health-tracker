import SwiftUI

/// Pantalla principal: Rutinas, Historial y Ajustes con la barra de pestañas flotante de vidrio.
struct RootView: View {
    enum Tab: String, CaseIterable, Identifiable {
        case routines, history, settings
        var id: String { rawValue }

        var title: String {
            switch self {
            case .routines: return "Rutinas"
            case .history: return "Historial"
            case .settings: return "Ajustes"
            }
        }

        var icon: String {
            switch self {
            case .routines: return "dumbbell"
            case .history: return "chart.bar"
            case .settings: return "slider.horizontal.3"
            }
        }
    }

    @State private var tab: Tab = .routines

    var body: some View {
        ZStack {
            AppBackground()
            Group {
                switch tab {
                case .routines: HomeView()
                case .history: HistoryView()
                case .settings: SettingsView()
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                tabBar
                    .padding(.horizontal, 24)
                    .padding(.bottom, 4)
                    .padding(.top, 8)
            }
        }
    }

    private var tabBar: some View {
        HStack(spacing: 4) {
            ForEach(Tab.allCases) { t in
                let selected = t == tab
                Button {
                    withAnimation(.snappy(duration: 0.25)) { tab = t }
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: t.icon)
                            .font(.system(size: 19, weight: .medium))
                        Text(t.title)
                            .font(.barlow(12, .semibold))
                    }
                    .foregroundStyle(selected ? Theme.accent : Theme.muted)
                    .frame(maxWidth: .infinity)
                    .frame(height: 54)
                    .background {
                        if selected {
                            Capsule()
                                .fill(.white.opacity(0.85))
                                .shadow(color: Theme.ink.opacity(0.10), radius: 4, y: 2)
                        }
                    }
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .padding(5)
        .glassControl(Capsule())
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Secciones")
    }
}
