struct EstadoPegatinasScramble {
    private(set) var colores: [UInt8]
    private var siguiente: [UInt8]
    private let pegatinasPorCara: Int

    init(caras: Int, pegatinasPorCara: Int) {
        self.pegatinasPorCara = pegatinasPorCara
        colores = (0..<(caras * pegatinasPorCara)).map { UInt8($0 / pegatinasPorCara) }
        siguiente = colores
    }

    mutating func aplicar<Indice: BinaryInteger>(_ mapa: [Indice]) {
        for i in mapa.indices { siguiente[i] = colores[Int(mapa[i])] }
        swap(&colores, &siguiente)
    }

    func esMezcla<Indice: BinaryInteger>(validaCon girosSimples: [[Indice]]) -> Bool {
        let caras = stride(from: 0, to: colores.count, by: pegatinasPorCara)
        func resuelto(_ color: (Int) -> UInt8) -> Bool {
            caras.allSatisfy { cara in
                let primero = color(cara)
                return (cara + 1 ..< cara + pegatinasPorCara).allSatisfy { color($0) == primero }
            }
        }
        return !resuelto { colores[$0] } && !girosSimples.contains { mapa in
            resuelto { colores[Int(mapa[$0])] }
        }
    }
}
