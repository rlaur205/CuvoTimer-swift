import Foundation

enum ScrambleEngineError: LocalizedError {
    case recursosNoEncontrados
    case motorNoDisponible
    case generacion(String)

    var errorDescription: String? {
        switch self {
        case .recursosNoEncontrados:
            return "No se encontró el bundle ScrambleEngine en la app."
        case .motorNoDisponible:
            return "El motor de scrambles no está disponible."
        case .generacion(let detalle):
            return "El motor no pudo generar el scramble: \(detalle)"
        }
    }
}

/// Genera mezclas offline y sirve al motor web y al visor desde loopback.
@MainActor
final class ScrambleEngine {

    static let shared = ScrambleEngine()

    private let motorWeb = MotorMezclasWeb()
    private var server: ScrambleHTTPServer?
    private var puerto: UInt16?
    private var preparacion: Task<UInt16, Error>?

    private init() {}

    // MARK: - Scrambles

    enum Puzzle: Equatable, Sendable {
        case dosPorDos
        case skewb
        case cubing(String)

        init?(categoria: String) {
            switch categoria {
            case "2x2": self = .dosPorDos
            case "Skewb": self = .skewb
            case "3x3", "3x3 OH": self = .cubing("333")
            case "3x3 BLD": self = .cubing("333bf")
            case "4x4": self = .cubing("444")
            case "4x4 BLD": self = .cubing("444bf")
            case "5x5": self = .cubing("555")
            case "5x5 BLD": self = .cubing("555bf")
            case "6x6": self = .cubing("666")
            case "7x7": self = .cubing("777")
            case "Pyraminx": self = .cubing("pyram")
            case "Megaminx": self = .cubing("minx")
            case "Square 1": self = .cubing("sq1")
            case "FTO": self = .cubing("fto")
            default: return nil
            }
        }
    }

    func scramble(puzzle: Puzzle) async throws -> String {
        switch puzzle {
        case .cubing(let evento):
            let pagina = try await urlLocal("motor.html")
            return try await motorWeb.generar(evento: evento, pagina: pagina)
        case .dosPorDos, .skewb:
            let tarea = Task.detached(priority: .userInitiated) {
                try Task.checkCancellation()
                var azar = SystemRandomNumberGenerator()
                if puzzle == .dosPorDos { return try GeneradoresNativos.generar2x2(azar: &azar) }
                return try GeneradoresNativos.generarSkewb(azar: &azar)
            }
            return try await withTaskCancellationHandler {
                try await tarea.value
            } onCancel: {
                tarea.cancel()
            }
        }
    }

    // MARK: - Diagrama 2D

    /// URL del visor que dibuja el diagrama 2D del scramble. Arranca el servidor de
    /// recursos locales si todavía no estaba en marcha.
    func viewerURL() async throws -> URL {
        try await urlLocal("viewer.html")
    }

    private func urlLocal(_ recurso: String) async throws -> URL {
        let puerto = try await servidorLocal()
        guard let url = URL(string: "http://127.0.0.1:\(puerto)/\(recurso)") else {
            throw ScrambleEngineError.recursosNoEncontrados
        }

        return url
    }

    func invalidarServidorVisor(en url: URL) {
        guard let puerto, url.port == Int(puerto) else { return }
        motorWeb.invalidar()
        server?.cancel()
        server = nil
        self.puerto = nil
    }

    private func servidorLocal() async throws -> UInt16 {
        if let puerto {
            return puerto
        }

        if let preparacion {
            return try await preparacion.value
        }

        let tarea = Task<UInt16, Error> { [weak self] in
            guard let self else {
                throw ScrambleEngineError.motorNoDisponible
            }

            guard
                let raiz = Bundle.main.url(forResource: "ScrambleEngine", withExtension: nil),
                FileManager.default.fileExists(atPath: raiz.appendingPathComponent("viewer.html").path)
            else {
                throw ScrambleEngineError.recursosNoEncontrados
            }

            let servidor = ScrambleHTTPServer(root: raiz)
            let puertoAsignado = try await servidor.start()
            self.server = servidor
            self.puerto = puertoAsignado
            return puertoAsignado
        }
        preparacion = tarea

        do {
            let puerto = try await tarea.value
            preparacion = nil
            return puerto
        } catch {
            preparacion = nil
            server?.cancel()
            server = nil
            puerto = nil
            throw error
        }
    }
}
