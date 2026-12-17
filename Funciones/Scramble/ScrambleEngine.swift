import Foundation

enum ScrambleEngineError: LocalizedError {
    case recursosNoEncontrados
    case generacion(String)

    var errorDescription: String? {
        switch self {
        case .recursosNoEncontrados:
            return "No se encontró el bundle ScrambleEngine en la app."
        case .generacion(let detalle):
            return "El motor no pudo generar el scramble: \(detalle)"
        }
    }
}

/// Genera las mezclas locales de todas las categorías.
@MainActor
final class ScrambleEngine {

    static let shared = ScrambleEngine()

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
}
