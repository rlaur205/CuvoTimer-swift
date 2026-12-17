enum GeneradorCiegas {
    static func ajuste3x3(orientacion: Int) throws -> [Int] {
        var giros = [Int32](repeating: 0, count: 2)
        let cantidad = giros.withUnsafeMutableBufferPointer {
            cuvo_bld_ajuste3(Int32(orientacion), $0.baseAddress)
        }
        guard cantidad >= 0 else {
            throw ScrambleEngineError.generacion("No se pudo calcular la orientación de 3×3 BLD.")
        }
        return giros.prefix(Int(cantidad)).map(Int.init)
    }

    static func formatear(tamano: Int, orientacion: Int, cuerpo: String) throws -> String? {
        try Task.checkCancellation()
        var salida = [CChar](repeating: 0, count: 1024)
        let estado = cuerpo.withCString { entrada in
            salida.withUnsafeMutableBufferPointer { buffer in
                cuvo_bld_formatear(Int32(tamano), Int32(orientacion), entrada, buffer.baseAddress, buffer.count)
            }
        }
        try Task.checkCancellation()
        if estado == 2 { return nil }
        guard estado == 1 else {
            throw ScrambleEngineError.generacion("No se pudo formar la mezcla de \(tamano)×\(tamano) BLD.")
        }
        return String(decoding: salida.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }, as: UTF8.self)
    }

    static func generar5x5<R: RandomNumberGenerator>(azar: inout R) throws -> String {
        let orientacion = Int.random(in: 0..<24, using: &azar)
        while true {
            let cuerpo = try Generadores5x5Megaminx.generar5x5(azar: &azar)
            if let mezcla = try formatear(tamano: 5, orientacion: orientacion, cuerpo: cuerpo) {
                return mezcla
            }
        }
    }
}
