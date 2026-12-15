import Foundation
import WebKit

/// Mantiene un solo motor local para reutilizar sus tablas entre mezclas.
@MainActor
final class MotorMezclasWeb: NSObject, WKNavigationDelegate {
    private struct Peticion {
        let id: UUID
        let evento: String
        var continuacion: CheckedContinuation<String, Error>?
    }

    private var vista: WKWebView?
    private var pagina: URL?
    private var listo = false
    private var pendientes: [Peticion] = []
    private var enCurso: Peticion?
    private var limite: Task<Void, Never>?

    func generar(evento: String, pagina: URL) async throws -> String {
        let id = UUID()
        return try await withTaskCancellationHandler {
            try Task.checkCancellation()
            return try await withCheckedThrowingContinuation { continuacion in
                if self.pagina != pagina { invalidar() }
                pendientes.append(Peticion(id: id, evento: evento, continuacion: continuacion))
                if vista == nil { cargar(pagina) }
                procesarSiguiente()
            }
        } onCancel: {
            Task { @MainActor in self.cancelar(id) }
        }
    }

    func invalidar() {
        reiniciar(con: ScrambleEngineError.motorNoDisponible)
    }

    private func cargar(_ url: URL) {
        let configuracion = WKWebViewConfiguration()
        configuracion.websiteDataStore = .nonPersistent()
        let nuevaVista = WKWebView(frame: .zero, configuration: configuracion)
        nuevaVista.navigationDelegate = self
        pagina = url
        vista = nuevaVista
        vigilar(durante: .seconds(20))
        if nuevaVista.load(URLRequest(url: url)) == nil { invalidar() }
    }

    func webView(
        _ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction
    ) async -> WKNavigationActionPolicy {
        webView === vista && navigationAction.request.url == pagina && navigationAction.targetFrame?.isMainFrame == true
            ? .allow : .cancel
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        guard webView === vista else { return }
        limite?.cancel()
        listo = true
        procesarSiguiente()
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        if webView === vista { reiniciar(con: error) }
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        if webView === vista { reiniciar(con: error) }
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        if webView === vista { invalidar() }
    }

    private func procesarSiguiente() {
        guard listo, let vista, enCurso == nil, !pendientes.isEmpty else { return }
        let peticion = pendientes.removeFirst()
        enCurso = peticion
        vigilar(durante: .seconds(180))

        Task { [weak self, weak vista] in
            guard let self, let vista, self.vista === vista else { return }
            do {
                let salida = try await vista.callAsyncJavaScript(
                    """
                    const modulo = await import(new URL("motor/motor.js", location.href).href);
                    return await modulo.generarMezcla(evento);
                    """,
                    arguments: ["evento": peticion.evento],
                    in: nil,
                    contentWorld: .page
                )
                guard let mezcla = salida as? String, !mezcla.isEmpty else {
                    throw ScrambleEngineError.generacion("El generador devolvió una mezcla vacía.")
                }
                finalizar(peticion.id, resultado: .success(mezcla))
            } catch {
                // Al fallar el worker también se descarta su estado interno para permitir un reintento.
                if enCurso?.id == peticion.id {
                    let detalle = (error as NSError).userInfo["WKJavaScriptExceptionMessage"] as? String
                    reiniciar(con: detalle.map(ScrambleEngineError.generacion) ?? error)
                }
            }
        }
    }

    private func cancelar(_ id: UUID) {
        if let indice = pendientes.firstIndex(where: { $0.id == id }) {
            pendientes.remove(at: indice).continuacion?.resume(throwing: CancellationError())
        } else if enCurso?.id == id {
            // El worker termina su cálculo. La siguiente petición reutiliza el mismo motor.
            let continuacion = enCurso?.continuacion
            enCurso?.continuacion = nil
            continuacion?.resume(throwing: CancellationError())
        }
    }

    private func vigilar(durante duracion: Duration) {
        limite?.cancel()
        limite = Task { [weak self] in
            do {
                try await Task.sleep(for: duracion)
            } catch {
                return
            }
            self?.reiniciar(con: URLError(.timedOut))
        }
    }

    private func finalizar(_ id: UUID, resultado: Result<String, Error>) {
        guard enCurso?.id == id else { return }
        limite?.cancel()
        limite = nil
        let continuacion = enCurso?.continuacion
        enCurso = nil
        continuacion?.resume(with: resultado)
        procesarSiguiente()
    }

    private func reiniciar(con error: Error) {
        limite?.cancel()
        limite = nil
        listo = false
        vista?.navigationDelegate = nil
        vista?.stopLoading()
        vista = nil
        pagina = nil

        let continuacion = enCurso?.continuacion
        enCurso = nil
        let cola = pendientes
        pendientes.removeAll()
        continuacion?.resume(throwing: error)
        for peticion in cola { peticion.continuacion?.resume(throwing: error) }
    }
}
