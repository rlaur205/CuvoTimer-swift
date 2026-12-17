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

/// Genera mezclas offline y sirve el visor desde loopback.
@MainActor
final class ScrambleEngine {

    static let shared = ScrambleEngine()

    private var server: ScrambleHTTPServer?
    private var puerto: UInt16?
    private var preparacion: Task<UInt16, Error>?

    private init() {}

    // MARK: - Scrambles

    enum Puzzle: Equatable, Sendable {
        case dosPorDos
        case tresPorTres
        case tresPorTresCiegas
        case cuatroPorCuatro
        case cuatroPorCuatroCiegas
        case cincoPorCinco
        case cincoPorCincoCiegas
        case seisPorSeis
        case sietePorSiete
        case megaminx
        case pyraminx
        case squareOne
        case skewb
        case fto

        init?(categoria: String) {
            switch categoria {
            case "2x2": self = .dosPorDos
            case "Skewb": self = .skewb
            case "3x3", "3x3 OH": self = .tresPorTres
            case "3x3 BLD": self = .tresPorTresCiegas
            case "4x4": self = .cuatroPorCuatro
            case "4x4 BLD": self = .cuatroPorCuatroCiegas
            case "5x5": self = .cincoPorCinco
            case "5x5 BLD": self = .cincoPorCincoCiegas
            case "6x6": self = .seisPorSeis
            case "7x7": self = .sietePorSiete
            case "Pyraminx": self = .pyraminx
            case "Megaminx": self = .megaminx
            case "Square 1": self = .squareOne
            case "FTO": self = .fto
            default: return nil
            }
        }
    }

    func scramble(puzzle: Puzzle) async throws -> String {
        let generar: @Sendable (inout SystemRandomNumberGenerator) throws -> String
        switch puzzle {
        case .dosPorDos: generar = { try GeneradoresNativos.generar2x2(azar: &$0) }
        case .tresPorTres: generar = { try Generador3x3.generar(azar: &$0) }
        case .tresPorTresCiegas: generar = { try Generador3x3.generarCiegas(azar: &$0) }
        case .cuatroPorCuatro: generar = { try Generador4x4.generar(ciegas: false, azar: &$0) }
        case .cuatroPorCuatroCiegas: generar = { try Generador4x4.generar(ciegas: true, azar: &$0) }
        case .cincoPorCinco: generar = { try Generadores5x5Megaminx.generar5x5(azar: &$0) }
        case .cincoPorCincoCiegas: generar = { try GeneradorCiegas.generar5x5(azar: &$0) }
        case .seisPorSeis: generar = { try Generadores6x6y7x7.generar(.seis, azar: &$0) }
        case .sietePorSiete: generar = { try Generadores6x6y7x7.generar(.siete, azar: &$0) }
        case .megaminx: generar = { try Generadores5x5Megaminx.generarMegaminx(azar: &$0) }
        case .pyraminx: generar = { try GeneradorPyraminx.generar(azar: &$0) }
        case .squareOne: generar = { try GeneradorSquareOne.generar(azar: &$0) }
        case .skewb: generar = { try GeneradoresNativos.generarSkewb(azar: &$0) }
        case .fto: generar = { try GeneradorFTO.generar(azar: &$0) }
        }
        let tarea = Task.detached(priority: .userInitiated) {
            try Task.checkCancellation()
            var azar = SystemRandomNumberGenerator()
            return try generar(&azar)
        }
        return try await withTaskCancellationHandler {
            try await tarea.value
        } onCancel: {
            tarea.cancel()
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
