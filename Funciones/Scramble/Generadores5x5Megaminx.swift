import Foundation

/// Generadores 5x5v2 y Pochmann de CuvoTimer con los modelos de pegatinas originales.
enum Generadores5x5Megaminx {
    private static let nombres5x5 = ["R", "L", "U", "D", "F", "B"].flatMap { cara in
        ["", "w"].flatMap { ancho in ["", "2", "'"].map { cara + ancho + $0 } }
    }
    private static let nombresMegaminx = ["R++", "R--", "D++", "D--", "U", "U'"]
    private static let modelo = Result {
        guard let url = Bundle.main.url(forResource: "tablas-5x5-megaminx", withExtension: "bin",
                                       subdirectory: "ScrambleEngine") else {
            throw ScrambleEngineError.recursosNoEncontrados
        }
        return try Modelo(Data(contentsOf: url))
    }

    static func generar5x5<R: RandomNumberGenerator>(azar: inout R) throws -> String {
        let modelo = try modelo.get()
        while true {
            try Task.checkCancellation()
            var estado = EstadoPegatinasScramble(caras: 6, pegatinasPorCara: 25)
            var eje = -1, capa = -1, sentido = 1, firma = 0
            var giros: [String] = []
            var opciones: [(giro: Int, firma: Int)] = []
            opciones.reserveCapacity(36)
            for _ in 0..<60 {
                opciones.removeAll(keepingCapacity: true)
                for giro in nombres5x5.indices {
                    let paso = modelo.firmas[giro]
                    if giro / 12 != eje {
                        opciones.append((giro, paso))
                    } else {
                        let capaNueva = capa5x5(giro)
                        guard (capaNueva - capa) * sentido > 0 else { continue }
                        let siguiente = sumar(firma, paso)
                        if modelo.distancias[siguiente] == modelo.distancias[firma] + 1 {
                            opciones.append((giro, siguiente))
                        }
                    }
                }
                let opcion = opciones[Int.random(in: opciones.indices, using: &azar)]
                let giro = opcion.giro
                if giro / 12 != eje { sentido = Bool.random(using: &azar) ? 1 : -1 }
                eje = giro / 12
                capa = capa5x5(giro)
                firma = opcion.firma
                giros.append(nombres5x5[giro])
                estado.aplicar(modelo.giros5x5[giro])
            }
            if estado.esMezcla(validaCon: modelo.giros5x5) { return giros.joined(separator: " ") }
        }
    }

    static func generarMegaminx<R: RandomNumberGenerator>(azar: inout R) throws -> String {
        let modelo = try modelo.get()
        while true {
            try Task.checkCancellation()
            var estado = EstadoPegatinasScramble(caras: 12, pegatinasPorCara: 11)
            var filas: [String] = []
            for _ in 0..<7 {
                var giros: [String] = []
                var giroD = 2
                for _ in 0..<5 {
                    let giroR = Int.random(in: 0..<2, using: &azar)
                    giroD = Int.random(in: 2..<4, using: &azar)
                    estado.aplicar(modelo.girosMegaminx[giroR])
                    estado.aplicar(modelo.girosMegaminx[giroD])
                    giros.append(nombresMegaminx[giroR])
                    giros.append(nombresMegaminx[giroD])
                }
                // En Pochmann, U sigue el sentido del último D de la fila.
                let cierre = giroD + 2
                estado.aplicar(modelo.girosMegaminx[cierre])
                giros.append(nombresMegaminx[cierre])
                filas.append(giros.joined(separator: " "))
            }
            if estado.esMezcla(validaCon: modelo.girosSimplesMegaminx) { return filas.joined(separator: "\n") }
        }
    }

    static func filasMegaminx(_ texto: String) -> String {
        let giros = texto.split(whereSeparator: \.isWhitespace)
        guard giros.count == 77 else { return texto }
        return stride(from: 0, to: giros.count, by: 11).map {
            giros[$0..<($0 + 11)].joined(separator: " ")
        }.joined(separator: "\n")
    }

    static func pegatinasMegaminx(scramble: String) throws -> [Int]? {
        let modelo = try modelo.get()
        var estado = EstadoPegatinasScramble(caras: 12, pegatinasPorCara: 11)
        let texto = scramble.replacingOccurrences(of: "’", with: "'")
            .replacingOccurrences(of: "′", with: "'")
        for giro in texto.split(whereSeparator: \.isWhitespace) {
            guard let indice = nombresMegaminx.firstIndex(of: String(giro)) else { return nil }
            estado.aplicar(modelo.girosMegaminx[indice])
        }
        return estado.colores.map(Int.init)
    }

    private static func capa5x5(_ giro: Int) -> Int {
        let tramo = giro % 12 / 3
        return tramo < 2 ? tramo : 5 - tramo
    }

    /// Suma módulo 4 en cuatro campos independientes de dos bits.
    private static func sumar(_ a: Int, _ b: Int) -> Int {
        ((a & 0x55) + (b & 0x55)) ^ ((a ^ b) & 0xaa)
    }

    private struct Modelo {
        let firmas: [Int]
        let distancias: [UInt8]
        let giros5x5: [[UInt8]]
        let girosMegaminx: [[UInt8]]
        let girosSimplesMegaminx: [[UInt8]]

        init(_ datos: Data) throws {
            guard datos.count == 12_828, datos.prefix(8).elementsEqual(Array("CUVO5MX".utf8) + [1]) else {
                throw ScrambleEngineError.generacion("Las tablas de 5×5 y Megaminx tienen un formato incompatible.")
            }
            var posicion = 8
            func extraer(_ cantidad: Int) -> [UInt8] {
                defer { posicion += cantidad }
                return Array(datos[posicion..<(posicion + cantidad)])
            }
            firmas = extraer(36).map(Int.init)
            distancias = extraer(256)
            giros5x5 = (0..<36).map { _ in extraer(150) }
            girosMegaminx = (0..<6).map { _ in extraer(132) }
            girosSimplesMegaminx = (0..<48).map { _ in extraer(132) }
        }
    }
}
