import Foundation

/// Pyraminx v1 de CuvoTimer. Muestrea un estado legal y devuelve una secuencia óptima.
enum GeneradorPyraminx {
    private static let nEstados = 933_120
    private static let nVertices = 81
    private static let distanciaMinima = 6
    private static let nombres = ["U", "L", "R", "B"]
    private static let giros = nombres.flatMap { [$0, $0 + "'"] }
    private static let modelo = Result {
        guard let url = Bundle.main.url(forResource: "tablas-pyraminx", withExtension: "bin",
                                       subdirectory: "ScrambleEngine") else {
            throw ScrambleEngineError.recursosNoEncontrados
        }
        return try Modelo(Data(contentsOf: url))
    }

    static func generar<R: RandomNumberGenerator>(azar: inout R) throws -> String {
        try Task.checkCancellation()
        let modelo = try modelo.get()
        var estado: Int
        var puntas: [Int]
        repeat {
            estado = Int.random(in: 0..<nEstados, using: &azar)
            puntas = nombres.indices.map { _ in Int.random(in: 0..<3, using: &azar) }
            // Cada punta desalineada requiere un giro independiente del cuerpo.
        } while modelo.distancia(estado) + puntas.filter({ $0 != 0 }).count < distanciaMinima

        var cuerpo: [String] = []
        var vecinos: [(giro: Int, estado: Int)] = []
        vecinos.reserveCapacity(8)
        while estado != 0 {
            let distanciaAnterior = modelo.distancia(estado) - 1
            let filaAristas = estado / nVertices * giros.count
            let filaVertices = estado % nVertices * giros.count
            vecinos.removeAll(keepingCapacity: true)
            for giro in giros.indices {
                let vecino = Int(modelo.aristas[filaAristas + giro]) * nVertices
                    + Int(modelo.vertices[filaVertices + giro])
                if modelo.distancia(vecino) == distanciaAnterior { vecinos.append((giro, vecino)) }
            }
            guard let paso = vecinos.randomElement(using: &azar) else {
                throw ScrambleEngineError.generacion("Las tablas de Pyraminx no contienen un giro óptimo.")
            }
            cuerpo.append(giros[paso.giro ^ 1])
            estado = paso.estado
        }
        // Invertir el recorrido desde el estado objetivo reconstruye la mezcla desde resuelto.
        cuerpo.reverse()
        for (i, punta) in puntas.enumerated() where punta != 0 {
            cuerpo.append(nombres[i].lowercased() + (punta == 2 ? "'" : ""))
        }
        return cuerpo.joined(separator: " ")
    }

    private struct Modelo {
        let aristas: [UInt16]
        let vertices: [UInt8]
        let distancias: [UInt8]

        init(_ datos: Data) throws {
            let cantidadAristas = 11_520 * giros.count
            let finAristas = 8 + cantidadAristas * 2
            let finVertices = finAristas + nVertices * giros.count
            guard datos.count == finVertices + nEstados / 2,
                  datos.prefix(8).elementsEqual(Array("CUVOPYR".utf8) + [1]) else {
                throw ScrambleEngineError.generacion("Las tablas de Pyraminx tienen un formato incompatible.")
            }
            aristas = datos.withUnsafeBytes { bytes in
                (0..<cantidadAristas).map { i in
                    UInt16(littleEndian: bytes.loadUnaligned(fromByteOffset: 8 + 2 * i, as: UInt16.self))
                }
            }
            vertices = Array(datos[finAristas..<finVertices])
            distancias = Array(datos[finVertices...])
        }

        func distancia(_ estado: Int) -> Int {
            Int((distancias[estado / 2] >> (estado % 2 * 4)) & 0x0f)
        }
    }
}
