struct EstadoPegatinasScramble {
    private var actual: [UInt8]
    private var siguiente: [UInt8]
    private let pegatinasPorCara: Int

    init(caras: Int, pegatinasPorCara: Int) {
        self.pegatinasPorCara = pegatinasPorCara
        actual = (0..<(caras * pegatinasPorCara)).map { UInt8($0 / pegatinasPorCara) }
        siguiente = actual
    }

    mutating func aplicar<Indice: BinaryInteger>(_ mapa: [Indice]) {
        for i in mapa.indices { siguiente[i] = actual[Int(mapa[i])] }
        swap(&actual, &siguiente)
    }

    func esMezcla<Indice: BinaryInteger>(validaCon girosSimples: [[Indice]]) -> Bool {
        let caras = stride(from: 0, to: actual.count, by: pegatinasPorCara)
        func resuelto(_ color: (Int) -> UInt8) -> Bool {
            caras.allSatisfy { cara in
                let primero = color(cara)
                return (cara + 1 ..< cara + pegatinasPorCara).allSatisfy { color($0) == primero }
            }
        }
        return !resuelto { actual[$0] } && !girosSimples.contains { mapa in
            resuelto { actual[Int(mapa[$0])] }
        }
    }
}
