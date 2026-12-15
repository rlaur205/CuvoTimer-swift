import Foundation

/// Generadores random-state adaptados de los modelos de 2×2 y Skewb de CuvoTimer.
enum GeneradoresNativos {
    private struct Punto: Hashable {
        let x: Int
        let y: Int
        let z: Int

        init(_ x: Int, _ y: Int, _ z: Int) {
            self.x = x
            self.y = y
            self.z = z
        }

        var opuesto: Punto { Punto(-x, -y, -z) }
        var coordenadas: [Int] { [x, y, z] }

        func producto(_ otro: Punto) -> Int { x * otro.x + y * otro.y + z * otro.z }
    }

    private struct MapaEsquinas {
        let origenes: [Int]
        let torsiones: [Int]

        func aplicarTorsion(_ estado: [Int]) -> [Int] {
            zip(origenes, torsiones).map { (estado[$0.0] + $0.1) % 3 }
        }
    }

    private struct EstadoEsquinas: Hashable {
        let piezas: [Int]
        let torsiones: [Int]
    }

    private struct Modelo {
        let giros: [String]
        let tablaA: [[Int]]
        let tablaB: [[Int]]
        let distanciasA: [Int]
        let distanciasB: [Int]
        let faciles: Set<Int>

        init(giros: [String], tablaA: [[Int]], tablaB: [[Int]], minimo: Int) {
            self.giros = giros
            self.tablaA = tablaA
            self.tablaB = tablaB
            distanciasA = GeneradoresNativos.distanciasACero(tablaA)
            distanciasB = GeneradoresNativos.distanciasACero(tablaB)

            let ancho = tablaB.count
            var visitados: Set<Int> = [0]
            var frontera = [0]
            for _ in 1..<minimo {
                var siguiente: [Int] = []
                for estado in frontera {
                    let a = estado / ancho
                    let b = estado % ancho
                    for giro in giros.indices {
                        let destino = tablaA[a][giro] * ancho + tablaB[b][giro]
                        if visitados.insert(destino).inserted { siguiente.append(destino) }
                    }
                }
                frontera = siguiente
            }
            faciles = visitados
        }

        func buscarMezcla<R: RandomNumberGenerator>(azar: inout R) throws -> [String] {
            let ancho = tablaB.count
            var estado: Int
            repeat {
                estado = Int.random(in: 0..<(tablaA.count * ancho), using: &azar)
            } while faciles.contains(estado)

            let orden = giros.indices.shuffled(using: &azar)
            let ejes = giros.map { $0.first! }
            var camino = Array(repeating: 0, count: 11)

            func resolver(_ a: Int, _ b: Int, restantes: Int, ultimoEje: Character?, profundidad: Int) -> Bool {
                guard distanciasA[a] <= restantes, distanciasB[b] <= restantes else { return false }
                if restantes == 0 { return a == 0 && b == 0 }

                for giro in orden where ejes[giro] != ultimoEje {
                    camino[profundidad] = giro
                    if resolver(tablaA[a][giro], tablaB[b][giro], restantes: restantes - 1,
                                ultimoEje: ejes[giro], profundidad: profundidad + 1) {
                        return true
                    }
                }
                return false
            }

            // Los tres límites de búsqueda conservan el mismo estado elegido al azar.
            for longitud in 9...11 {
                try Task.checkCancellation()
                if resolver(estado / ancho, estado % ancho, restantes: longitud, ultimoEje: nil, profundidad: 0) {
                    return camino.prefix(longitud).reversed().map { invertir(giros[$0]) }
                }
            }
            throw ScrambleEngineError.generacion("No se encontró una secuencia de entre 9 y 11 giros.")
        }
    }

    private static let esquinas = [-1, 1].flatMap { x in
        [-1, 1].flatMap { y in [-1, 1].map { z in Punto(x, y, z) } }
    }
    private static let ejesSkewb: [(Character, Punto)] = [
        ("U", Punto(1, 1, -1)), ("R", Punto(1, -1, 1)),
        ("L", Punto(-1, -1, -1)), ("B", Punto(1, -1, -1))
    ]
    private static let ejePorCara = Dictionary(uniqueKeysWithValues: ejesSkewb)
    private static let caraPorEje = Dictionary(uniqueKeysWithValues: ejesSkewb.map { ($0.1, $0.0) })
    private static let modelo2x2 = construirModelo2x2()
    private static let modeloSkewb = construirModeloSkewb()

    static func generar2x2<R: RandomNumberGenerator>(azar: inout R) throws -> String {
        try modelo2x2.buscarMezcla(azar: &azar).joined(separator: " ")
    }

    static func generarSkewb<R: RandomNumberGenerator>(azar: inout R) throws -> String {
        let giros = try modeloSkewb.buscarMezcla(azar: &azar)
        let ejeB = ejePorCara["B"]!
        var fase = 0
        return giros.map { giro in
            let cara = giro.first!
            if cara == "B" {
                // Se acumula la rotación del cubo que cambia los nombres de U, R y L.
                fase = (fase + (giro.hasSuffix("'") ? 2 : 1)) % 3
                return giro
            }
            let renombrada = caraPorEje[rotarDiagonal(ejePorCara[cara]!, eje: ejeB, tercios: fase)]!
            return String(renombrada) + giro.dropFirst()
        }.joined(separator: " ")
    }

    private static func normales(_ punto: Punto) -> [Punto] {
        let vertical = Punto(0, punto.y, 0)
        let lateral = Punto(punto.x, 0, 0)
        let frontal = Punto(0, 0, punto.z)
        return punto.x * punto.y * punto.z == 1 ? [vertical, lateral, frontal] : [vertical, frontal, lateral]
    }

    private static func mapa(
        de posiciones: [Punto], rotar: (Punto) -> Punto, mover: (Punto) -> Bool
    ) -> MapaEsquinas {
        let indices = Dictionary(uniqueKeysWithValues: posiciones.enumerated().map { ($0.element, $0.offset) })
        var origenes = Array(posiciones.indices)
        var torsiones = Array(repeating: 0, count: posiciones.count)
        for (origen, punto) in posiciones.enumerated() where mover(punto) {
            let posicion = rotar(punto)
            let destino = indices[posicion]!
            origenes[destino] = origen
            torsiones[destino] = normales(posicion).firstIndex(of: rotar(normales(punto)[0]))!
        }
        return MapaEsquinas(origenes: origenes, torsiones: torsiones)
    }

    private static func construirModelo2x2() -> Modelo {
        // La esquina DLB fija la orientación global.
        let posiciones = Array(esquinas.dropFirst())
        let sufijos = ["", "2", "'"]
        var giros: [String] = []
        var mapas: [MapaEsquinas] = []
        for (eje, cara) in "RUF".enumerated() {
            for (indice, sufijo) in sufijos.enumerated() {
                giros.append(String(cara) + sufijo)
                mapas.append(mapa(de: posiciones, rotar: { punto in
                    var coords = punto.coordenadas
                    let b = (eje + 1) % 3
                    let c = (eje + 2) % 3
                    for _ in 0...indice {
                        let anterior = coords[b]
                        coords[b] = coords[c]
                        coords[c] = -anterior
                    }
                    return Punto(coords[0], coords[1], coords[2])
                }, mover: { $0.coordenadas[eje] > 0 }))
            }
        }
        let tablaPermutacion = tablaAlcanzable(Array(0..<7)) { estado in
            mapas.map { $0.origenes.map { estado[$0] } }
        }
        let tablaOrientacion = tablaAlcanzable(Array(repeating: 0, count: 7)) { estado in
            mapas.map { $0.aplicarTorsion(estado) }
        }
        return Modelo(giros: giros, tablaA: tablaPermutacion, tablaB: tablaOrientacion, minimo: 4)
    }

    private static func construirModeloSkewb() -> Modelo {
        let centros = [
            Punto(1, 0, 0), Punto(-1, 0, 0), Punto(0, 1, 0),
            Punto(0, -1, 0), Punto(0, 0, 1), Punto(0, 0, -1)
        ]
        let indicesCentros = Dictionary(uniqueKeysWithValues: centros.enumerated().map { ($0.element, $0.offset) })
        var giros: [String] = []
        var mapasCentros: [[Int]] = []
        var mapasEsquinas: [MapaEsquinas] = []
        for (cara, ejeWCA) in ejesSkewb {
            let eje = cara == "B" ? ejeWCA.opuesto : ejeWCA
            for tercios in 1...2 {
                giros.append(String(cara) + (tercios == 1 ? "" : "'"))
                let rotar = { (punto: Punto) in rotarDiagonal(punto, eje: eje, tercios: tercios) }
                let mover = { (punto: Punto) in punto.producto(eje) > 0 }
                var origenes = Array(centros.indices)
                for (origen, punto) in centros.enumerated() where mover(punto) {
                    origenes[indicesCentros[rotar(punto)]!] = origen
                }
                mapasCentros.append(origenes)
                mapasEsquinas.append(mapa(de: esquinas, rotar: rotar, mover: mover))
            }
        }
        let tablaCentros = tablaAlcanzable(Array(centros.indices)) { estado in
            mapasCentros.map { $0.map { estado[$0] } }
        }
        let resuelto = EstadoEsquinas(piezas: Array(esquinas.indices), torsiones: Array(repeating: 0, count: esquinas.count))
        let tablaEsquinas = tablaAlcanzable(resuelto) { estado in
            mapasEsquinas.map {
                EstadoEsquinas(piezas: $0.origenes.map { estado.piezas[$0] }, torsiones: $0.aplicarTorsion(estado.torsiones))
            }
        }
        return Modelo(giros: giros, tablaA: tablaCentros, tablaB: tablaEsquinas, minimo: 7)
    }

    private static func rotarDiagonal(_ punto: Punto, eje: Punto, tercios: Int) -> Punto {
        var x = punto.x * eje.x
        var y = punto.y * eje.y
        var z = punto.z * eje.z
        let sentido = ((tercios * eje.x * eje.y * eje.z) % 3 + 3) % 3
        for _ in 0..<sentido {
            (x, y, z) = (y, z, x)
        }
        return Punto(eje.x * x, eje.y * y, eje.z * z)
    }

    private static func tablaAlcanzable<Estado: Hashable>(
        _ resuelto: Estado, sucesores: (Estado) -> [Estado]
    ) -> [[Int]] {
        var estados = [resuelto]
        var indices = [resuelto: 0]
        var tabla: [[Int]] = []
        while tabla.count < estados.count {
            let destinos = sucesores(estados[tabla.count])
            tabla.append(destinos.map { destino in
                if let indice = indices[destino] { return indice }
                let indice = estados.count
                estados.append(destino)
                indices[destino] = indice
                return indice
            })
        }
        return tabla
    }

    private static func distanciasACero(_ tabla: [[Int]]) -> [Int] {
        var distancias = Array(repeating: -1, count: tabla.count)
        var cola = [0]
        var siguiente = 0
        distancias[0] = 0
        while siguiente < cola.count {
            let origen = cola[siguiente]
            siguiente += 1
            for destino in tabla[origen] where distancias[destino] == -1 {
                distancias[destino] = distancias[origen] + 1
                cola.append(destino)
            }
        }
        return distancias
    }

    private static func invertir(_ giro: String) -> String {
        if giro.hasSuffix("'") { return String(giro.dropLast()) }
        return giro.hasSuffix("2") ? giro : giro + "'"
    }
}
