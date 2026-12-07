import SwiftUI
import UIKit

/// Lee la apariencia de la pantalla, que no hereda el tema forzado por la app.
struct AparienciaSistemaSala: UIViewRepresentable {
    @Binding var esquema: ColorScheme?

    func makeUIView(context: Context) -> LectorAparienciaSistema {
        let vista = LectorAparienciaSistema()
        vista.actualizar = { nuevoEsquema in
            if esquema != nuevoEsquema { esquema = nuevoEsquema }
        }
        return vista
    }

    func updateUIView(_ vista: LectorAparienciaSistema, context: Context) {
        vista.actualizar = { nuevoEsquema in
            if esquema != nuevoEsquema { esquema = nuevoEsquema }
        }
    }

    static func dismantleUIView(_ vista: LectorAparienciaSistema, coordinator: ()) {
        vista.detener()
    }
}

final class LectorAparienciaSistema: UIView {
    var actualizar: ((ColorScheme?) -> Void)?
    private weak var escenaObservada: UIWindowScene?
    private var registro: UITraitChangeRegistration?
    private var observador: NSObjectProtocol?

    override func didMoveToWindow() {
        super.didMoveToWindow()
        detener()
        guard let escena = window?.windowScene else { return }
        escenaObservada = escena
        leerApariencia()
        registro = escena.registerForTraitChanges([UITraitUserInterfaceStyle.self]) {
            [weak self] (escena: UIWindowScene, anterior: UITraitCollection) in
            self?.leerApariencia()
        }
        observador = NotificationCenter.default.addObserver(
            forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in self?.leerApariencia() }
        }
    }

    func detener() {
        if let registro { escenaObservada?.unregisterForTraitChanges(registro) }
        registro = nil
        escenaObservada = nil
        if let observador { NotificationCenter.default.removeObserver(observador) }
        observador = nil
    }

    private func leerApariencia() {
        guard let pantalla = window?.windowScene?.screen else { return }
        let nuevoEsquema: ColorScheme?
        switch pantalla.traitCollection.userInterfaceStyle {
        case .light: nuevoEsquema = .light
        case .dark: nuevoEsquema = .dark
        default: nuevoEsquema = nil
        }
        DispatchQueue.main.async { [weak self] in self?.actualizar?(nuevoEsquema) }
    }
}
