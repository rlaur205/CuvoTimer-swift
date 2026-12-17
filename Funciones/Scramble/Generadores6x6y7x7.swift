import Foundation

/// Giros aleatorios y orden por eje de los prototipos originales de CuvoTimer.
enum Generadores6x6y7x7 {
    enum Cubo {
        case seis
        case siete

        var longitud: Int { self == .seis ? 80 : 100 }
    }

    private static let nombres = ["R", "L", "U", "D", "F", "B"].flatMap { cara in
        [cara, cara + "w", "3" + cara + "w"].flatMap { giro in
            ["", "2", "'"].map { giro + $0 }
        }
    }

    private static let modelos = Result {
        guard let url = Bundle.main.url(forResource: "tablas-6x6-7x7", withExtension: "bin",
                                       subdirectory: "ScrambleEngine") else {
            throw ScrambleEngineError.recursosNoEncontrados
        }
        return try cargarModelos(Data(contentsOf: url))
    }

    static func generar<R: RandomNumberGenerator>(_ cubo: Cubo, azar: inout R) throws -> String {
        let tablas = try modelos.get()
        let modelo = cubo == .seis ? tablas.seis : tablas.siete
        var candidatos: [(giro: Int, firma: Int)] = []
        candidatos.reserveCapacity(modelo.disponibles.count)
        while true {
            try Task.checkCancellation()
            var estado = EstadoPegatinasScramble(caras: 6, pegatinasPorCara: modelo.pegatinasPorCara)
            var secuencia: [Int] = []
            secuencia.reserveCapacity(cubo.longitud)
            var eje = -1, firma = 0
            for _ in 0..<cubo.longitud {
                candidatos.removeAll(keepingCapacity: true)
                for giro in modelo.disponibles {
                    let paso = modelo.firmas[giro]
                    if giro / 18 != eje {
                        candidatos.append((giro, paso))
                    } else {
                        let siguiente = sumar(firma, paso)
                        if modelo.distancias[siguiente] == modelo.distancias[firma] + 1 {
                            candidatos.append((giro, siguiente))
                        }
                    }
                }
                let opcion = candidatos[Int.random(in: candidatos.indices, using: &azar)]
                secuencia.append(opcion.giro)
                eje = opcion.giro / 18
                firma = opcion.firma
                estado.aplicar(modelo.mapas[opcion.giro])
            }
            if estado.esMezcla(validaCon: modelo.mapas) {
                return ordenar(secuencia, azar: &azar)
            }
        }
    }

    /// Suma módulo 4 en los campos de dos bits de la firma por capa.
    private static func sumar(_ a: Int, _ b: Int) -> Int {
        ((a & 0x555) + (b & 0x555)) ^ ((a ^ b) & 0xaaa)
    }

    private static func ordenar<R: RandomNumberGenerator>(_ secuencia: [Int], azar: inout R) -> String {
        func capa(_ giro: Int) -> Int {
            let tramo = giro % 18 / 3
            return tramo < 3 ? tramo : 8 - tramo
        }

        var giros: [String] = []
        giros.reserveCapacity(secuencia.count)
        var inicio = 0
        while inicio < secuencia.count {
            let eje = secuencia[inicio] / 18
            var fin = inicio + 1
            while fin < secuencia.count && secuencia[fin] / 18 == eje { fin += 1 }
            // Los giros del mismo eje conmutan. Se elige el sentido al presentar el bloque.
            let descendente = Bool.random(using: &azar)
            let bloque = secuencia[inicio..<fin].sorted {
                descendente ? capa($0) > capa($1) : capa($0) < capa($1)
            }
            giros.append(contentsOf: bloque.map { nombres[$0] })
            inicio = fin
        }
        return giros.joined(separator: " ")
    }

    private struct Modelo {
        let disponibles: [Int]
        let firmas: [Int]
        let distancias: [UInt8]
        let mapas: [[UInt16]]
        let pegatinasPorCara: Int
    }

    private static func cargarModelos(_ datos: Data) throws -> (seis: Modelo, siete: Modelo) {
        let errorFormato = ScrambleEngineError.generacion("Las tablas de 6×6 y 7×7 tienen un formato incompatible.")
        guard datos.count == 60_525, datos.prefix(8).elementsEqual(Array("CUVO67X".utf8) + [1]) else {
            throw errorFormato
        }
        var posicion = 8
        func palabras(_ cantidad: Int) -> [UInt16] {
            let inicio = posicion
            posicion += cantidad * 2
            return datos.withUnsafeBytes { bytes in
                (0..<cantidad).map { i in
                    UInt16(littleEndian: bytes.loadUnaligned(fromByteOffset: inicio + 2 * i, as: UInt16.self))
                }
            }
        }
        func bytes(_ cantidad: Int) -> [UInt8] {
            defer { posicion += cantidad }
            return Array(datos[posicion..<(posicion + cantidad)])
        }
        func modelo(_ n: Int, disponibles: Int) throws -> Modelo {
            guard Int(bytes(1)[0]) == disponibles else { throw errorFormato }
            let giros = bytes(disponibles).map(Int.init)
            let firmas = palabras(nombres.count).map(Int.init)
            let distancias = bytes(1 << (2 * (n - 1)))
            let area = n * n
            let mapas = nombres.map { _ in palabras(6 * area) }
            return Modelo(disponibles: giros, firmas: firmas, distancias: distancias,
                          mapas: mapas, pegatinasPorCara: area)
        }
        return try (modelo(6, disponibles: 45), modelo(7, disponibles: 54))
    }
}
