import SwiftUI

@MainActor
final class CapturadorDiagrama: ObservableObject {
    enum Estado {
        case cargando
        case listo
        case error
    }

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

        return imagenCache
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
        let solicitud = SolicitudDiagrama(scramble: scramble, categoria: categoria)
        DiagramaSegunSolicitud(solicitud: solicitud, borde: colorBordeDiagrama, capturador: capturador)
            .equatable()
    }

    private var colorBordeDiagrama: Color {
        tema.colorScheme == .dark
            ? Color(red: 14 / 255, green: 14 / 255, blue: 17 / 255)
            : Color(red: 31 / 255, green: 36 / 255, blue: 45 / 255)
    }
}

private struct DiagramaSegunSolicitud: View, Equatable {
    let solicitud: SolicitudDiagrama
    let borde: Color
    let capturador: CapturadorDiagrama?

    nonisolated static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.solicitud == rhs.solicitud && lhs.borde == rhs.borde && lhs.capturador === rhs.capturador
    }

    var body: some View {
        let estado = EstadoDiagramaNativo(categoria: solicitud.categoria, scramble: solicitud.scramble)
        Group {
            if let estado {
                DibujoScramble(estado: estado, borde: borde)
                    .accessibilityLabel("Diagrama del scramble")
                    .accessibilityIdentifier("diagrama-scramble")
            } else {
                Text("No se pudo cargar el diagrama.")
                    .font(.subheadline)
                    .multilineTextAlignment(.center)
                    .padding(8)
            }
        }
        .task(id: self) {
            guard let capturador else { return }
            capturador.reiniciar()
            guard let estado else {
                capturador.actualizarEstado(.error)
                return
            }
            let contenido = DibujoScramble(estado: estado, borde: borde)
                .environment(\.displayScale, 2)
                .frame(width: 400, height: 260)
            let renderizador = ImageRenderer(content: contenido)
            renderizador.scale = 2
            if let imagen = renderizador.uiImage?.recortandoTransparencia() {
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
}
