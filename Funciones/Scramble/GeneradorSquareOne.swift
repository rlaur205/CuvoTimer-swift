import Foundation

enum GeneradorSquareOne {
    private static let tablas = Result {
        guard let url = Bundle.main.url(forResource: "tablas-square1", withExtension: "bin",
                                       subdirectory: "ScrambleEngine") else {
            throw ScrambleEngineError.recursosNoEncontrados
        }
        let datos = try Data(contentsOf: url, options: .mappedIfSafe)
        let cargado = datos.withUnsafeBytes { bytes in
            cuvo_sq1_cargar(bytes.bindMemory(to: UInt8.self).baseAddress, bytes.count)
        }
        guard cargado else {
            throw ScrambleEngineError.generacion("Las tablas de Square-1 tienen un formato incompatible.")
        }
    }

    static func generar<R: RandomNumberGenerator>(azar: inout R) throws -> String {
        try Task.checkCancellation()
        try tablas.get()
        var salida = [CChar](repeating: 0, count: 1024)
        let semilla = azar.next()
        let estado = salida.withUnsafeMutableBufferPointer { buffer in
            cuvo_sq1_generar(semilla, { _ in Task.isCancelled }, nil, buffer.baseAddress, buffer.count)
        }
        try Task.checkCancellation()
        guard estado == 1 else {
            throw ScrambleEngineError.generacion("El solucionador de Square-1 no produjo una mezcla.")
        }
        return String(decoding: salida.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }, as: UTF8.self)
    }
}
