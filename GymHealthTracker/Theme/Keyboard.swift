import SwiftUI
import UIKit

/// Avisa si el teclado está a la vista, para mostrar un botón "Listo".
/// El teclado numérico de iOS no tiene tecla para cerrarse.
@MainActor
final class KeyboardObserver: ObservableObject {
    @Published private(set) var visible = false
    private var tokens: [NSObjectProtocol] = []

    init() {
        let center = NotificationCenter.default
        tokens.append(center.addObserver(forName: UIResponder.keyboardWillShowNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.visible = true }
        })
        tokens.append(center.addObserver(forName: UIResponder.keyboardWillHideNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.visible = false }
        })
    }
}

/// Cierra el teclado, esté donde esté el foco.
@MainActor
func dismissKeyboard() {
    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
}
