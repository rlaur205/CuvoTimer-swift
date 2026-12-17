import Foundation

/// Muestreo uniforme y búsqueda de dos fases del prototipo 3x3v2 de CuvoTimer.
enum Generador3x3 {
    private static let notacion = ["R", "L", "U", "D", "F", "B"].flatMap { cara in
        ["", "2", "'"].map { cara + $0 }
    }
    private static let modelo = Result { try Modelo(cargarTablas()) }

    static func generar<R: RandomNumberGenerator>(azar: inout R) throws -> String {
        try Task.checkCancellation()
        let tablas = try modelo.get()
        return try resolver(muestrear(modelo: tablas, azar: &azar), modelo: tablas, azar: &azar)
    }

    static func generarCiegas<R: RandomNumberGenerator>(azar: inout R) throws -> String {
        try Task.checkCancellation()
        let tablas = try modelo.get()
        let objetivo = muestrear(modelo: tablas, azar: &azar)
        let orientacion = Int.random(in: 0..<24, using: &azar)
        var estado = objetivo
        for giro in try GeneradorCiegas.ajuste3x3(orientacion: orientacion) {
            estado = estado.seguido(de: tablas.movimientos[giro])
        }
        let cuerpo = try resolver(estado, modelo: tablas, azar: &azar)
        guard let mezcla = try GeneradorCiegas.formatear(tamano: 3, orientacion: orientacion, cuerpo: cuerpo) else {
            throw ScrambleEngineError.generacion("No se pudo orientar la mezcla de 3×3 BLD.")
        }
        return mezcla
    }

    private static func muestrear<R: RandomNumberGenerator>(modelo: Modelo, azar: inout R) -> Estado {
        var estado: Estado
        repeat {
            estado = Estado.aleatorio(azar: &azar)
        } while modelo.faciles.contains(estado)
        return estado
    }

    private static func cargarTablas() throws -> Data {
        guard let url = Bundle.main.url(forResource: "tablas-3x3", withExtension: "bin", subdirectory: "ScrambleEngine") else {
            throw ScrambleEngineError.recursosNoEncontrados
        }
        return try Data(contentsOf: url, options: .mappedIfSafe)
    }

    private struct Estado: Hashable {
        let pc: [Int]
        let oc: [Int]
        let pa: [Int]
        let oa: [Int]

        static let resuelto = Estado(pc: Array(0..<8), oc: Array(repeating: 0, count: 8),
                                     pa: Array(0..<12), oa: Array(repeating: 0, count: 12))

        static func aleatorio<R: RandomNumberGenerator>(azar: inout R) -> Estado {
            let esquinas = (0..<8).shuffled(using: &azar)
            var aristas = (0..<12).shuffled(using: &azar)
            // El intercambio fijo empareja cada permutación válida con una de la otra paridad.
            if paridad(esquinas) != paridad(aristas) { aristas.swapAt(0, 1) }
            return Estado(pc: esquinas, oc: orientaciones(8, base: 3, azar: &azar),
                          pa: aristas, oa: orientaciones(12, base: 2, azar: &azar))
        }

        private static func paridad(_ piezas: [Int]) -> Int {
            var paridad = 0
            for i in piezas.indices {
                for j in 0..<i where piezas[j] > piezas[i] { paridad ^= 1 }
            }
            return paridad
        }

        private static func orientaciones<R: RandomNumberGenerator>(_ cantidad: Int, base: Int, azar: inout R) -> [Int] {
            var valores = (1..<cantidad).map { _ in Int.random(in: 0..<base, using: &azar) }
            valores.append((base - valores.reduce(0, +) % base) % base)
            return valores
        }

        func seguido(de siguiente: Estado) -> Estado {
            Estado(pc: siguiente.pc.map { pc[$0] },
                   oc: siguiente.pc.indices.map { (oc[siguiente.pc[$0]] + siguiente.oc[$0]) % 3 },
                   pa: siguiente.pa.map { pa[$0] },
                   oa: siguiente.pa.indices.map { (oa[siguiente.pa[$0]] + siguiente.oa[$0]) % 2 })
        }

        func inverso() -> Estado {
            var invPC = pc, invOC = oc, invPA = pa, invOA = oa
            for i in pc.indices {
                invPC[pc[i]] = i
                invOC[pc[i]] = (3 - oc[i]) % 3
            }
            for i in pa.indices {
                invPA[pa[i]] = i
                invOA[pa[i]] = oa[i]
            }
            return Estado(pc: invPC, oc: invOC, pa: invPA, oa: invOA)
        }
    }

    private struct LectorTablas {
        let datos: Data
        var posicion = 8

        mutating func bytes(_ cantidad: Int) -> [UInt8] {
            defer { posicion += cantidad }
            return Array(datos[posicion..<(posicion + cantidad)])
        }

        mutating func palabras(_ cantidad: Int) -> [UInt16] {
            let inicio = posicion
            posicion += cantidad * 2
            return datos.withUnsafeBytes { buffer in
                (0..<cantidad).map { i in
                    UInt16(littleEndian: buffer.loadUnaligned(fromByteOffset: inicio + i * 2, as: UInt16.self))
                }
            }
        }

        mutating func estado() -> Estado {
            Estado(pc: bytes(8).map(Int.init), oc: bytes(8).map(Int.init),
                   pa: bytes(12).map(Int.init), oa: bytes(12).map(Int.init))
        }
    }

    private struct Fase {
        let giros: [Int]
        let transicionesA: [UInt16]
        let transicionesB: [UInt16]
        let transicionesC: [UInt16]
        let distanciasAC: [UInt8]
        let distanciasBC: [UInt8]
        let ancho: Int

        init(giros: [Int], a: Int, b: Int, c: Int, lector: inout LectorTablas) {
            self.giros = giros
            ancho = c
            transicionesA = lector.palabras(a * giros.count)
            transicionesB = lector.palabras(b * giros.count)
            transicionesC = lector.palabras(c * giros.count)
            distanciasAC = lector.bytes(a * c)
            distanciasBC = lector.bytes(b * c)
        }

        func distancia(_ a: Int, _ b: Int, _ c: Int) -> Int {
            Int(max(distanciasAC[a * ancho + c], distanciasBC[b * ancho + c]))
        }

        func opciones<R: RandomNumberGenerator>(azar: inout R) -> [[Int]] {
            let orden = giros.indices.shuffled(using: &azar)
            // Caras opuestas conmutan: se explora un solo orden para cada par.
            return (0..<6).map { anterior in
                orden.filter { i in
                    let cara = giros[i] / 3
                    return cara != anterior && !(cara == anterior ^ 1 && cara < anterior)
                }
            } + [orden]
        }
    }

    private struct Rotacion {
        let directa: Estado
        let inversa: Estado
        let giros: [Int]
    }

    private struct Modelo {
        let faseUno: Fase
        let faseDos: Fase
        let cortes: [UInt16]
        let movimientos: [Estado]
        let rotaciones: [Rotacion]
        let faciles: Set<Estado>

        init(_ datos: Data) throws {
            guard datos.count == 5_824_459, datos.prefix(8).elementsEqual(Array("CUVO333".utf8) + [1]) else {
                throw ScrambleEngineError.generacion("Las tablas de 3×3 tienen un formato incompatible.")
            }
            var lector = LectorTablas(datos: datos)
            faseUno = Fase(giros: Array(0..<18), a: 2187, b: 2048, c: 495, lector: &lector)
            let girosDos = (0..<18).filter { (6..<12).contains($0) || $0 % 3 == 1 }
            faseDos = Fase(giros: girosDos, a: 40_320, b: 40_320, c: 24, lector: &lector)
            cortes = lector.palabras(1 << 12)
            let movimientos = (0..<18).map { _ in lector.estado() }
            self.movimientos = movimientos
            faciles = Set(movimientos + [.resuelto])
            rotaciones = (0..<3).map { _ in
                Rotacion(directa: lector.estado(), inversa: lector.estado(), giros: lector.bytes(18).map(Int.init))
            }
        }
    }

    private struct Busqueda {
        let modelo: Modelo
        let objetivo: Estado
        let limite: Int
        let opcionesUno: [[Int]]
        let opcionesDos: [[Int]]
        let maxNodosUno: Int?
        let maxNodosDos: Int?
        var caminoUno: [Int] = []
        var caminoDos: [Int] = []
        var nodosUno = 0
        var nodosDos = 0
        var abortarUno = false

        mutating func resolver() throws -> [Int]? {
            try Task.checkCancellation()
            let a = objetivo.oc.dropLast().reduce(0) { $0 * 3 + $1 }
            let b = objetivo.oa.dropLast().reduce(0) { $0 * 2 + $1 }
            var mascara = 0
            for i in objetivo.pa.indices where objetivo.pa[i] >= 8 { mascara |= 1 << i }
            let c = Int(modelo.cortes[mascara])
            let minimo = modelo.faseUno.distancia(a, b, c)
            let maximo = min(12, limite)
            guard minimo <= maximo else { return nil }

            for profundidad in minimo...maximo {
                if buscarUno(a, b, c, restantes: profundidad, anterior: 6, profundidad: profundidad) {
                    return caminoUno + caminoDos
                }
                if abortarUno { break }
            }
            try Task.checkCancellation()
            return nil
        }

        private mutating func buscarUno(_ a: Int, _ b: Int, _ c: Int, restantes: Int, anterior: Int, profundidad: Int) -> Bool {
            let fase = modelo.faseUno
            guard fase.distancia(a, b, c) <= restantes else { return false }
            if restantes == 0 { return iniciarDos(profundidadUno: profundidad) }
            if a == 0 && b == 0 && c == 0 { return false }

            nodosUno += 1
            if nodosUno > (maxNodosUno ?? Int.max) || (nodosUno.isMultiple(of: 1024) && Task.isCancelled) {
                abortarUno = true
                return false
            }
            let filaA = a * fase.giros.count, filaB = b * fase.giros.count, filaC = c * fase.giros.count
            for i in opcionesUno[anterior] {
                let giro = fase.giros[i]
                caminoUno.append(giro)
                if buscarUno(Int(fase.transicionesA[filaA + i]), Int(fase.transicionesB[filaB + i]),
                             Int(fase.transicionesC[filaC + i]), restantes: restantes - 1,
                             anterior: giro / 3, profundidad: profundidad) { return true }
                caminoUno.removeLast()
                if abortarUno { return false }
            }
            return false
        }

        private mutating func iniciarDos(profundidadUno: Int) -> Bool {
            if Task.isCancelled {
                abortarUno = true
                return false
            }
            let estado = caminoUno.reduce(objetivo) { $0.seguido(de: modelo.movimientos[$1]) }
            let a = Generador3x3.rango(estado.pc, base: 0)
            let b = Generador3x3.rango(estado.pa.prefix(8), base: 0)
            let c = Generador3x3.rango(estado.pa.suffix(4), base: 8)
            let minimo = modelo.faseDos.distancia(a, b, c)
            let maximo = min(18, limite - profundidadUno)
            guard minimo <= maximo else { return false }

            let anterior = caminoUno.last.map { $0 / 3 } ?? 6
            nodosDos = 0
            for profundidad in minimo...maximo {
                if buscarDos(a, b, c, restantes: profundidad, anterior: anterior) { return true }
                if abortarUno || nodosDos > (maxNodosDos ?? Int.max) { return false }
            }
            return false
        }

        private mutating func buscarDos(_ a: Int, _ b: Int, _ c: Int, restantes: Int, anterior: Int) -> Bool {
            let fase = modelo.faseDos
            guard fase.distancia(a, b, c) <= restantes else { return false }
            if restantes == 0 { return true }

            nodosDos += 1
            if nodosDos.isMultiple(of: 1024) && Task.isCancelled { abortarUno = true }
            if abortarUno || nodosDos > (maxNodosDos ?? Int.max) { return false }

            let filaA = a * fase.giros.count, filaB = b * fase.giros.count, filaC = c * fase.giros.count
            for i in opcionesDos[anterior] {
                let giro = fase.giros[i]
                caminoDos.append(giro)
                if buscarDos(Int(fase.transicionesA[filaA + i]), Int(fase.transicionesB[filaB + i]),
                             Int(fase.transicionesC[filaC + i]), restantes: restantes - 1,
                             anterior: giro / 3) { return true }
                caminoDos.removeLast()
                if abortarUno { return false }
            }
            return false
        }
    }

    /// Índice lexicográfico, con el mismo orden que itertools.permutations en 3x3v2.
    private static func rango(_ piezas: some Collection<Int>, base: Int) -> Int {
        var libres = (1 << piezas.count) - 1
        var rango = 0
        var peso = piezas.count
        for pieza in piezas {
            let bit = 1 << (pieza - base)
            rango = rango * peso + (libres & (bit - 1)).nonzeroBitCount
            libres ^= bit
            peso -= 1
        }
        return rango
    }

    private static func resolver<R: RandomNumberGenerator>(_ estado: Estado, modelo: Modelo, azar: inout R) throws -> String {
        let desdeInverso = Bool.random(using: &azar)
        let objetivo = desdeInverso ? estado.inverso() : estado
        let ejes = modelo.rotaciones.shuffled(using: &azar)

        for eje in ejes {
            if let solucion = try buscar(objetivo, en: eje, modelo: modelo, limite: 21, acotada: true, azar: &azar) {
                return formatear(solucion, desdeInverso: desdeInverso)
            }
        }
        // El respaldo aumenta la longitud permitida y conserva el estado muestreado.
        for limite in [22, 23, 24, 26, 30] {
            if let solucion = try buscar(objetivo, en: ejes[0], modelo: modelo, limite: limite, acotada: false, azar: &azar) {
                return formatear(solucion, desdeInverso: desdeInverso)
            }
        }
        throw ScrambleEngineError.generacion("No se encontró una secuencia para el estado de 3×3.")
    }

    private static func buscar<R: RandomNumberGenerator>(
        _ objetivo: Estado, en eje: Rotacion, modelo: Modelo, limite: Int, acotada: Bool, azar: inout R
    ) throws -> [Int]? {
        let rotado = eje.inversa.seguido(de: objetivo).seguido(de: eje.directa)
        var busqueda = Busqueda(modelo: modelo, objetivo: rotado, limite: limite,
                                opcionesUno: modelo.faseUno.opciones(azar: &azar),
                                opcionesDos: modelo.faseDos.opciones(azar: &azar),
                                maxNodosUno: acotada ? 35_000 : nil, maxNodosDos: acotada ? 20_000 : nil)
        return try busqueda.resolver()?.map { eje.giros[$0] }
    }

    private static func formatear(_ solucion: [Int], desdeInverso: Bool) -> String {
        let secuencia = desdeInverso ? solucion : solucion.reversed().map { $0 / 3 * 3 + 2 - $0 % 3 }
        // Acumula ambos lados de un eje módulo 4, incluso cuando se cancela un bloque entero.
        var bloques: [(eje: Int, lado0: Int, lado1: Int)] = []
        for giro in secuencia {
            let eje = giro / 6
            var bloque = bloques.last?.eje == eje ? bloques.removeLast() : (eje: eje, lado0: 0, lado1: 0)
            let cuartos = giro % 3 + 1
            if giro % 6 < 3 {
                bloque.lado0 = (bloque.lado0 + cuartos) % 4
            } else {
                bloque.lado1 = (bloque.lado1 + cuartos) % 4
            }
            if bloque.lado0 != 0 || bloque.lado1 != 0 { bloques.append(bloque) }
        }
        var giros: [String] = []
        for bloque in bloques {
            if bloque.lado0 != 0 { giros.append(notacion[bloque.eje * 6 + bloque.lado0 - 1]) }
            if bloque.lado1 != 0 { giros.append(notacion[bloque.eje * 6 + 3 + bloque.lado1 - 1]) }
        }
        return giros.joined(separator: " ")
    }
}
