enum Generador4x4 {
    static func generar<R: RandomNumberGenerator>(ciegas: Bool, azar: inout R) throws -> String {
        try Task.checkCancellation()
        var salida = [CChar](repeating: 0, count: 1024)
        let semilla = azar.next()
        let estado = salida.withUnsafeMutableBufferPointer { buffer in
            cuvo_444_generar(semilla, ciegas, { _ in Task.isCancelled }, nil,
                             buffer.baseAddress, buffer.count)
        }
        try Task.checkCancellation()
        guard estado == 1 else {
            throw ScrambleEngineError.generacion("No se pudo producir una mezcla de 4×4.")
        }
        return String(decoding: salida.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }, as: UTF8.self)
    }
}
