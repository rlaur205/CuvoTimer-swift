import SwiftUI
import WebKit

@MainActor
final class CapturadorDiagrama: ObservableObject {
    enum Estado {
        case cargando
        case listo
        case error
    }

    private weak var webView: WKWebView?
    private var estado: Estado = .cargando
    private var imagenCache: UIImage?
    private var esperas: [UUID: CheckedContinuation<Void, Never>] = [:]

    func reiniciar() {
        imagenCache = nil
        estado = .cargando
    }

    func registrar(laImagen: UIImage) {
        imagenCache = laImagen
        actualizarEstado(.listo)
    }

    func registrar(webView: WKWebView) {
        self.webView = webView
    }

    func actualizarEstado(_ nuevo: Estado) {
        estado = nuevo
        guard nuevo != .cargando else { return }
        let pendientes = esperas
        esperas.removeAll()
        for continuacion in pendientes.values {
            continuacion.resume()
        }
    }

    func capturarImagen(esperaMaxima: Duration = .seconds(3)) async -> UIImage? {
        if let imagenCache { return imagenCache }

        if estado == .cargando {
            let clave = UUID()
            await withCheckedContinuation { continuacion in
                esperas[clave] = continuacion
                Task { [weak self] in
                    try? await Task.sleep(for: esperaMaxima)
                    guard let self, let pendiente = self.esperas.removeValue(forKey: clave) else { return }
                    pendiente.resume()
                }
            }
        }

        guard estado == .listo,
              let webView,
              webView.bounds.width > 1,
              webView.bounds.height > 1 else {
            return nil
        }

        let config = WKSnapshotConfiguration()
        config.afterScreenUpdates = true
        config.rect = webView.bounds
        config.snapshotWidth = NSNumber(value: Double(max(webView.bounds.width * 2.0, 720.0)))

        // WebKit puede devolver una captura completamente transparente mientras compone el visor.
        for retraso in [80, 160, 300] {
            do {
                try await Task.sleep(for: .milliseconds(retraso))
            } catch {
                return nil
            }
            if let cruda = try? await webView.takeSnapshot(configuration: config),
               let recortada = cruda.recortandoTransparencia(margen: 4) {
                imagenCache = recortada
                return recortada
            }
        }
        return nil
    }
}

private extension UIImage {
    func recortandoTransparencia(margen: Int = 4) -> UIImage? {
        guard let cgImage else { return self }
        let ancho = cgImage.width
        let alto = cgImage.height
        guard ancho > 0, alto > 0 else { return self }

        let bytesPorPixel = 4
        let bytesPorFila = ancho * bytesPorPixel
        var buffer = [UInt8](repeating: 0, count: alto * bytesPorFila)

        guard let contexto = CGContext(
            data: &buffer,
            width: ancho,
            height: alto,
            bitsPerComponent: 8,
            bytesPerRow: bytesPorFila,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            return self
        }

        contexto.draw(cgImage, in: CGRect(x: 0, y: 0, width: ancho, height: alto))

        var minY = alto
        bucleArriba: for y in 0..<alto {
            let inicioFila = y * bytesPorFila
            for x in 0..<ancho where buffer[inicioFila + x * bytesPorPixel + 3] > 4 {
                minY = y
                break bucleArriba
            }
        }
        guard minY < alto else { return nil }

        var maxY = minY
        bucleAbajo: for y in stride(from: alto - 1, through: minY, by: -1) {
            let inicioFila = y * bytesPorFila
            for x in 0..<ancho where buffer[inicioFila + x * bytesPorPixel + 3] > 4 {
                maxY = y
                break bucleAbajo
            }
        }

        var minX = ancho
        bucleIzquierda: for x in 0..<ancho {
            let desplazamientoX = x * bytesPorPixel + 3
            for y in minY...maxY where buffer[y * bytesPorFila + desplazamientoX] > 4 {
                minX = x
                break bucleIzquierda
            }
        }

        var maxX = minX
        bucleDerecha: for x in stride(from: ancho - 1, through: minX, by: -1) {
            let desplazamientoX = x * bytesPorPixel + 3
            for y in minY...maxY where buffer[y * bytesPorFila + desplazamientoX] > 4 {
                maxX = x
                break bucleDerecha
            }
        }

        guard maxX >= minX, maxY >= minY else { return self }

        let margenEfectivo = max(margen, ancho / 220)
        let x0 = max(0, minX - margenEfectivo)
        let y0 = max(0, minY - margenEfectivo)
        let x1 = min(ancho - 1, maxX + margenEfectivo)
        let y1 = min(alto - 1, maxY + margenEfectivo)
        let rectRecorte = CGRect(x: x0, y: y0, width: x1 - x0 + 1, height: y1 - y0 + 1)

        guard !rectRecorte.isEmpty,
              let cgRecortada = cgImage.cropping(to: rectRecorte) else {
            return self
        }

        return UIImage(cgImage: cgRecortada, scale: scale, orientation: imageOrientation)
    }
}

struct ImagenScrambleView: View {
    let scramble: String
    let categoria: String
    var capturador: CapturadorDiagrama? = nil
    @Environment(\.temaApp) private var tema

    var body: some View {
        let solicitud = SolicitudDiagrama(scramble: scramble, categoria: categoria, terminal: tema.esTerminal)
        let admiteDiagramaNativo = tema.esTerminal || tema.esArcade || tema.esTicket || tema.esPlano
        if (admiteDiagramaNativo || tema.esDiario), let cubo = CuboDiagramaTerminal(categoria: categoria, scramble: scramble) {
            mostrar(DibujoCuboTerminal(cubo: cubo, oscura: tema.colorScheme == .dark), solicitud: solicitud)
        } else if admiteDiagramaNativo, categoria == "Skewb", let skewb = SkewbDiagramaTerminal(scramble: scramble) {
            mostrar(DibujoSkewbTerminal(skewb: skewb, borde: colorBordeTerminal), solicitud: solicitud)
        } else if admiteDiagramaNativo, categoria == "FTO", let fto = FTODiagramaTerminal(scramble: scramble) {
            mostrar(DibujoFTOTerminal(fto: fto, borde: colorBordeTerminal), solicitud: solicitud)
        } else if admiteDiagramaNativo, categoria == "Megaminx", let megaminx = MegaminxDiagramaTerminal(scramble: scramble) {
            mostrar(DibujoMegaminxTerminal(megaminx: megaminx, borde: colorBordeTerminal), solicitud: solicitud)
        } else {
            VisorDiagrama(solicitud: solicitud, capturador: capturador)
                .id(solicitud)
        }
    }

    private var colorBordeTerminal: Color {
        tema.colorScheme == .dark
            ? Color(red: 14 / 255, green: 14 / 255, blue: 17 / 255)
            : Color(red: 31 / 255, green: 36 / 255, blue: 45 / 255)
    }

    private func mostrar<Contenido: View>(_ contenido: Contenido, solicitud: SolicitudDiagrama) -> some View {
        contenido
            .accessibilityLabel("Diagrama del scramble")
            .accessibilityIdentifier("diagrama-scramble")
            .task(id: solicitud) {
                guard let capturador else { return }
                capturador.reiniciar()
                let renderizador = ImageRenderer(content: contenido.frame(width: 400, height: 260))
                renderizador.scale = 2
                if let imagen = renderizador.uiImage {
                    capturador.registrar(laImagen: imagen)
                } else {
                    capturador.actualizarEstado(.error)
                }
            }
    }
}

private struct SolicitudDiagrama: Hashable {
    let scramble: String
    let categoria: String
    let terminal: Bool
}

private enum EstadoDiagrama {
    case cargando
    case listo
    case error
}

private struct VisorDiagrama: View {
    let solicitud: SolicitudDiagrama
    var capturador: CapturadorDiagrama?
    @State private var estado: EstadoDiagrama = .cargando
    @State private var intento = 0

    var body: some View {
        ZStack {
            DiagramaWeb(solicitud: solicitud, capturador: capturador, cambiarEstado: { estado = $0 })
                .id(intento)
                .opacity(estado == .listo ? 1 : 0)
                .accessibilityHidden(estado != .listo)
                .accessibilityLabel("Diagrama del scramble")
                .accessibilityIdentifier("diagrama-scramble")

            switch estado {
            case .cargando:
                ProgressView("Cargando diagrama…").font(.subheadline)
            case .listo:
                EmptyView()
            case .error:
                VStack(spacing: 8) {
                    Text("No se pudo cargar el diagrama.")
                        .font(.subheadline)
                        .multilineTextAlignment(.center)
                    Button("Reintentar") {
                        capturador?.reiniciar()
                        estado = .cargando
                        intento += 1
                    }
                    .buttonStyle(.bordered)
                    .accessibilityIdentifier("reintentar-diagrama")
                }
                .padding(8)
            }
        }
        .onAppear {
            capturador?.reiniciar()
        }
    }
}

private struct DiagramaWeb: UIViewRepresentable {
    let solicitud: SolicitudDiagrama
    var capturador: CapturadorDiagrama?
    let cambiarEstado: (EstadoDiagrama) -> Void

    func makeCoordinator() -> Coordinador {
        Coordinador(solicitud: solicitud, capturador: capturador, cambiarEstado: cambiarEstado)
    }

    func makeUIView(context: Context) -> WKWebView {
        let configuracion = WKWebViewConfiguration()
        configuracion.websiteDataStore = .nonPersistent()

        let vista = WKWebView(frame: .zero, configuration: configuracion)
        vista.isOpaque = false
        vista.backgroundColor = .clear
        vista.underPageBackgroundColor = .clear
        vista.isUserInteractionEnabled = false
        vista.scrollView.isScrollEnabled = false
        vista.scrollView.backgroundColor = .clear
        vista.scrollView.contentInsetAdjustmentBehavior = .never
        vista.navigationDelegate = context.coordinator
        context.coordinator.registrar(vista)
        context.coordinator.cargar(en: vista)
        return vista
    }

    func updateUIView(_ webView: WKWebView, context: Context) {}

    static func dismantleUIView(_ webView: WKWebView, coordinator: Coordinador) {
        coordinator.cancelar()
        webView.navigationDelegate = nil
        webView.stopLoading()
    }

    @MainActor
    final class Coordinador: NSObject, WKNavigationDelegate {
        private let solicitud: SolicitudDiagrama
        private weak var capturador: CapturadorDiagrama?
        private let cambiarEstado: (EstadoDiagrama) -> Void
        private var tarea: Task<Void, Never>?
        private var limite: Task<Void, Never>?
        private var navegacion: WKNavigation?
        private var url: URL?

        init(solicitud: SolicitudDiagrama, capturador: CapturadorDiagrama?, cambiarEstado: @escaping (EstadoDiagrama) -> Void) {
            self.solicitud = solicitud
            self.capturador = capturador
            self.cambiarEstado = cambiarEstado
        }

        func registrar(_ vista: WKWebView) {
            capturador?.registrar(webView: vista)
        }

        func cargar(en vista: WKWebView) {
            limite = Task { [weak self, weak vista] in
                do { try await Task.sleep(for: .seconds(12)) } catch { return }
                guard let self, let vista else { return }
                if navegacion != nil, let url { ScrambleEngine.shared.invalidarServidorVisor(en: url) }
                finalizar(.error)
                vista.stopLoading()
            }

            tarea = Task { [weak self, weak vista] in
                do {
                    let url = try await ScrambleEngine.shared.viewerURL()
                    guard !Task.isCancelled, let self, let vista else { return }
                    self.url = url
                    navegacion = vista.load(URLRequest(url: url))
                    if navegacion == nil { finalizar(.error) }
                } catch {
                    if !Task.isCancelled { self?.finalizar(.error) }
                }
            }
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            guard let navegacion, navegacion === navigation else { return }
            self.navegacion = nil
            guard let puzzle = Self.puzzle(para: solicitud.categoria) else {
                finalizar(.error)
                return
            }

            let alg = solicitud.scramble
            let terminal = solicitud.terminal
            tarea = Task { [weak self, weak webView] in
                guard let webView else { return }
                do {
                    let resultado = try await webView.callAsyncJavaScript(
                        "return await window.__setScramble(puzzle, alg, terminal);",
                        arguments: ["puzzle": puzzle, "alg": alg, "terminal": terminal],
                        in: nil,
                        contentWorld: .page
                    )
                    if !Task.isCancelled {
                        self?.finalizar((resultado as? Bool) == true ? .listo : .error)
                    }
                } catch {
                    if !Task.isCancelled { self?.finalizar(.error) }
                }
            }
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            falloNavegacion(navigation)
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            falloNavegacion(navigation)
        }

        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
            finalizar(.error)
        }

        private func falloNavegacion(_ navigation: WKNavigation?) {
            guard let navegacion, navegacion === navigation else { return }
            if let url { ScrambleEngine.shared.invalidarServidorVisor(en: url) }
            finalizar(.error)
        }

        private func finalizar(_ estado: EstadoDiagrama) {
            cancelar()
            cambiarEstado(estado)
            capturador?.actualizarEstado(estado == .listo ? .listo : .error)
        }

        func cancelar() {
            tarea?.cancel()
            limite?.cancel()
            tarea = nil
            limite = nil
            navegacion = nil
        }

        /// Identificador de puzzle que entiende cubing.js.
        static func puzzle(para categoria: String) -> String? {
            switch categoria {
            case "2x2": return "2x2x2"
            case "3x3", "3x3 OH", "3x3 BLD": return "3x3x3"
            case "4x4", "4x4 BLD": return "4x4x4"
            case "5x5", "5x5 BLD": return "5x5x5"
            case "6x6": return "6x6x6"
            case "7x7": return "7x7x7"
            case "Pyraminx": return "pyraminx"
            case "Megaminx": return "megaminx"
            case "Skewb": return "skewb"
            case "Square 1": return "square1"
            case "FTO": return "fto"
            default: return nil
            }
        }
    }
}
