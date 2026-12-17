enum GeneradorFTO {
    static func generar<R: RandomNumberGenerator>(azar: inout R) throws -> String {
        try Task.checkCancellation()
        let entropia = [azar.next(), azar.next(), azar.next(), azar.next()]
        var salida = [CChar](repeating: 0, count: 256)
        let estado = entropia.withUnsafeBufferPointer { semilla in
            salida.withUnsafeMutableBufferPointer { buffer in
                cuvo_fto_generar(semilla.baseAddress, { _ in Task.isCancelled }, nil,
                                 buffer.baseAddress, buffer.count)
            }
        }
        try Task.checkCancellation()
        guard estado == 1 else {
            throw ScrambleEngineError.generacion("No se pudo producir una mezcla de FTO.")
        }
        return String(decoding: salida.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }, as: UTF8.self)
    }
}
