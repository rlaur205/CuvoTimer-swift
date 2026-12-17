import SwiftUI

/// Estado de stickers con el orden de caras que usa el visor de Android.
struct CuboDiagramaTerminal {
    let n: Int
    private var caras: [[Int]]

    init?(categoria: String, scramble: String) {
        guard let lado = categoria.first?.wholeNumberValue, (2...7).contains(lado),
              categoria.hasPrefix("\(lado)x\(lado)") else { return nil }
        n = lado
        caras = (0..<6).map { Array(repeating: $0, count: lado * lado) }
        let giros = scramble
            .replacingOccurrences(of: "’", with: "'")
            .replacingOccurrences(of: "′", with: "'")
            .split(whereSeparator: \.isWhitespace)
        let patron = /([1-9][0-9]*)?([URFDLBurfdlbxyzXYZ])(w?)(2'?|'?)/
        for giro in giros {
            guard let coincidencia = giro.wholeMatch(of: patron) else { return nil }
            let (_, prefijo, cara, ancho, sufijo) = coincidencia.output
            guard aplicar(prefijo: prefijo, cara: cara, ancho: ancho, sufijo: sufijo) else { return nil }
        }
    }

    func pegatina(_ cara: Int, _ fila: Int, _ columna: Int) -> Int {
        caras[cara][fila * n + columna]
    }

    private mutating func poner(_ cara: Int, _ fila: Int, _ columna: Int, _ color: Int) {
        caras[cara][fila * n + columna] = color
    }

    private mutating func aplicar(prefijo: Substring?, cara: Substring, ancho: Substring, sufijo: Substring) -> Bool {
        let profundidad: Int
        if let prefijo {
            guard let numero = Int(prefijo), (2...n).contains(numero),
                  ancho == "w", "URFDLB".contains(cara) else { return false }
            profundidad = numero
        } else if ancho == "w" {
            guard "URFDLB".contains(cara) else { return false }
            profundidad = 2
        } else {
            profundidad = "urfdlb".contains(cara) ? 2 : 1
        }
        guard profundidad <= n else { return false }
        let cuartos = sufijo.hasPrefix("2") ? 2 : sufijo == "'" ? 3 : 1
        for _ in 0..<cuartos {
            switch cara.uppercased() {
            case "U": turnU(profundidad)
            case "D": turnD(profundidad)
            case "R": turnR(profundidad)
            case "L": turnL(profundidad)
            case "F": turnF(profundidad)
            case "B": turnB(profundidad)
            case "X": turnR(n)
            case "Y": turnU(n)
            case "Z": turnF(n)
            default: return false
            }
        }
        return true
    }

    private mutating func rotateFaceCW(_ cara: Int) {
        let src = caras[cara]
        for r in 0..<n {
            for c in 0..<n {
                caras[cara][c * n + (n - 1 - r)] = src[r * n + c]
            }
        }
    }

    private mutating func rotateFaceCCW(_ cara: Int) {
        for _ in 0..<3 { rotateFaceCW(cara) }
    }

    private mutating func turnU(_ depth: Int) {
        rotateFaceCW(0)
        if depth == n { rotateFaceCCW(3) }
        for k in 0..<depth {
            for c in 0..<n {
                let tmp = pegatina(2, k, c)
                poner(2, k, c, pegatina(1, k, c))
                poner(1, k, c, pegatina(5, k, c))
                poner(5, k, c, pegatina(4, k, c))
                poner(4, k, c, tmp)
            }
        }
    }

    private mutating func turnD(_ depth: Int) {
        rotateFaceCW(3)
        if depth == n { rotateFaceCCW(0) }
        for k in 0..<depth {
            let r = n - 1 - k
            for c in 0..<n {
                let tmp = pegatina(2, r, c)
                poner(2, r, c, pegatina(4, r, c))
                poner(4, r, c, pegatina(5, r, c))
                poner(5, r, c, pegatina(1, r, c))
                poner(1, r, c, tmp)
            }
        }
    }

    private mutating func turnR(_ depth: Int) {
        rotateFaceCW(1)
        if depth == n { rotateFaceCCW(4) }
        for k in 0..<depth {
            let c = n - 1 - k
            for i in 0..<n {
                let tmp = pegatina(2, i, c)
                poner(2, i, c, pegatina(3, i, c))
                poner(3, i, c, pegatina(5, n - 1 - i, k))
                poner(5, n - 1 - i, k, pegatina(0, i, c))
                poner(0, i, c, tmp)
            }
        }
    }

    private mutating func turnL(_ depth: Int) {
        rotateFaceCW(4)
        if depth == n { rotateFaceCCW(1) }
        for k in 0..<depth {
            let bCol = n - 1 - k
            for i in 0..<n {
                let tmp = pegatina(2, i, k)
                poner(2, i, k, pegatina(0, i, k))
                poner(0, i, k, pegatina(5, n - 1 - i, bCol))
                poner(5, n - 1 - i, bCol, pegatina(3, i, k))
                poner(3, i, k, tmp)
            }
        }
    }

    private mutating func turnF(_ depth: Int) {
        rotateFaceCW(2)
        if depth == n { rotateFaceCCW(5) }
        for k in 0..<depth {
            let uRow = n - 1 - k
            let lCol = n - 1 - k
            for i in 0..<n {
                let tmp = pegatina(0, uRow, i)
                poner(0, uRow, i, pegatina(4, n - 1 - i, lCol))
                poner(4, n - 1 - i, lCol, pegatina(3, k, n - 1 - i))
                poner(3, k, n - 1 - i, pegatina(1, i, k))
                poner(1, i, k, tmp)
            }
        }
    }

    private mutating func turnB(_ depth: Int) {
        rotateFaceCW(5)
        if depth == n { rotateFaceCCW(2) }
        for k in 0..<depth {
            let dRow = n - 1 - k
            let rCol = n - 1 - k
            for i in 0..<n {
                let tmp = pegatina(0, k, i)
                poner(0, k, i, pegatina(1, i, rCol))
                poner(1, i, rCol, pegatina(3, dRow, n - 1 - i))
                poner(3, dRow, n - 1 - i, pegatina(4, n - 1 - i, k))
                poner(4, n - 1 - i, k, tmp)
            }
        }
    }
}

struct DibujoCuboTerminal {
    let cubo: CuboDiagramaTerminal
    let borde: Color

    fileprivate static let posiciones = [(0, 1, 0), (4, 0, 1), (2, 1, 1), (1, 2, 1), (5, 3, 1), (3, 1, 2)]
    fileprivate static let colores = paletaDiagrama([
        0xFAFAFA, 0xE53935, 0x2CD35B, 0xFFF20A, 0xFF9D24, 0x288DC9,
    ])

    func dibujar(_ dibujo: GraphicsContext, _ espacio: CGSize, escala: CGFloat) {
        let separacion = 6 / escala
        let lado = min((espacio.width - 3 * separacion) / 4, (espacio.height - 2 * separacion) / 3)
        guard lado > 0 else { return }
        let paso = lado + separacion
        let origenX = (espacio.width - (4 * lado + 3 * separacion)) / 2
        let origenY = (espacio.height - (3 * lado + 2 * separacion)) / 2
        let n = CGFloat(cubo.n)
        let hueco = min(3.2 / escala, max(0.8 / escala, lado / n * 0.10))
        let celda = (lado - hueco * (n - 1)) / n
        let radio = min(5 / escala, max(1 / escala, celda * 0.16))
        let grosor = (cubo.n >= 6 ? 0.7 : 1.1) / escala

        for (cara, x, y) in Self.posiciones {
            for fila in 0..<cubo.n {
                for columna in 0..<cubo.n {
                    let marco = CGRect(x: origenX + CGFloat(x) * paso + CGFloat(columna) * (celda + hueco),
                                       y: origenY + CGFloat(y) * paso + CGFloat(fila) * (celda + hueco),
                                       width: celda, height: celda)
                    let pegatina = Path(roundedRect: marco, cornerRadius: radio)
                    pintarPegatina(pegatina, color: Self.colores[cubo.pegatina(cara, fila, columna)],
                                   borde: borde.opacity(0.45), grosor: grosor, en: dibujo)
                }
            }
        }
    }
}

struct SkewbDiagramaTerminal {
    static let coloresResueltos = (0..<30).map { $0 / 5 }

    // Cada ciclo corresponde a una rotación de 120° alrededor de un vértice.
    private static let giros: [Substring: [CicloPegatinas]] = [
        "U": [(0, 25, 20), (1, 27, 21), (2, 28, 22), (4, 26, 24), (7, 19, 11)],
        "R": [(2, 13, 24), (5, 15, 25), (7, 17, 28), (8, 18, 29), (9, 19, 26)],
        "L": [(4, 28, 9), (10, 20, 15), (11, 24, 17), (13, 22, 19), (14, 23, 16)],
        "B": [(1, 8, 14), (15, 20, 25), (16, 21, 29), (18, 23, 27), (19, 24, 28)],
    ]

    let pegatinas: [Int]

    init?(scramble: String) {
        guard let colores = aplicarGirosTernarios(scramble, resuelto: Self.coloresResueltos,
                                                  giros: { Self.giros[$0] }) else { return nil }
        pegatinas = colores
    }
}

struct FTODiagramaTerminal {
    private(set) var pegatinas = (0..<72).map { $0 / 9 }

    // Ciclos del modelo geométrico FTO v3 en el orden de la plantilla 2D.
    private static let giros: [Substring: [CicloPegatinas]] = [
        "U": [(0, 4, 8), (1, 6, 3), (2, 5, 7), (9, 22, 35), (49, 63, 62), (50, 65, 61), (51, 64, 57), (52, 68, 56), (53, 67, 54)],
        "F": [(0, 31, 26), (9, 13, 17), (10, 15, 12), (11, 14, 16), (40, 54, 71), (41, 56, 70), (42, 55, 66), (43, 59, 65), (44, 58, 63)],
        "BR": [(4, 17, 27), (18, 22, 26), (19, 24, 21), (20, 23, 25), (36, 53, 58), (37, 48, 60), (38, 52, 59), (40, 45, 62), (41, 47, 61)],
        "BL": [(8, 18, 13), (27, 31, 35), (28, 33, 30), (29, 32, 34), (36, 71, 49), (38, 70, 50), (39, 69, 46), (43, 68, 47), (44, 67, 45)],
        "D": [(13, 27, 26), (14, 29, 25), (15, 28, 21), (16, 32, 20), (17, 31, 18), (36, 40, 44), (37, 42, 39), (38, 41, 43), (45, 58, 71)],
        "B": [(4, 18, 35), (5, 20, 34), (6, 19, 30), (7, 23, 29), (8, 22, 27), (36, 67, 62), (45, 49, 53), (46, 51, 48), (47, 50, 52)],
        "R": [(0, 17, 22), (1, 12, 24), (2, 16, 23), (4, 9, 26), (5, 11, 25), (40, 53, 63), (54, 58, 62), (55, 60, 57), (56, 59, 61)],
        "L": [(0, 35, 13), (2, 34, 14), (3, 33, 10), (7, 32, 11), (8, 31, 9), (44, 54, 49), (63, 67, 71), (64, 69, 66), (65, 68, 70)],
    ]

    init?(scramble: String) {
        guard let colores = aplicarGirosTernarios(scramble, resuelto: pegatinas, admiteDoble: true,
                                                  giros: { Self.giros[$0] }) else { return nil }
        pegatinas = colores
    }
}

struct DibujoSkewbTerminal {
    let skewb: SkewbDiagramaTerminal
    let borde: Color

    func dibujar(_ dibujo: GraphicsContext, _ espacio: CGSize, escala: CGFloat) {
        let separacion = 6 / escala
        let lado = min((espacio.width - 3 * separacion) / 4, (espacio.height - 2 * separacion) / 3)
        guard lado > 0 else { return }
        let paso = separacion + lado
        let origenX = (espacio.width - (4 * lado + 3 * separacion)) / 2
        let origenY = (espacio.height - (3 * lado + 2 * separacion)) / 2
        for (cara, columna, fila) in DibujoCuboTerminal.posiciones {
            let x0 = origenX + CGFloat(columna) * paso
            let y0 = origenY + CGFloat(fila) * paso
            let x1 = x0 + lado
            let y1 = y0 + lado
            let mx = x0 + lado / 2
            let my = y0 + lado / 2
            let arriba = CGPoint(x: mx, y: y0)
            let derecha = CGPoint(x: x1, y: my)
            let abajo = CGPoint(x: mx, y: y1)
            let izquierda = CGPoint(x: x0, y: my)
            let contornos = [
                [arriba, derecha, abajo, izquierda],
                [CGPoint(x: x0, y: y0), arriba, izquierda],
                [arriba, CGPoint(x: x1, y: y0), derecha],
                [derecha, CGPoint(x: x1, y: y1), abajo],
                [izquierda, abajo, CGPoint(x: x0, y: y1)],
            ]
            for (indice, vertices) in contornos.enumerated() {
                let color = DibujoCuboTerminal.colores[skewb.pegatinas[cara * 5 + indice]]
                let pegatina = poligonoDiagrama(vertices)
                pintarPegatina(pegatina, color: color, borde: borde.opacity(0.65), grosor: 1.2 / escala, en: dibujo)
            }
        }
    }
}

struct DibujoFTOTerminal {
    let fto: FTODiagramaTerminal
    let borde: Color

    private static let colores = [0xFAFAFA, 0x22C55E, 0x94A3B8, 0xFB923C,
                                  0xFACC15, 0x2563EB, 0xE53935, 0xA855F7].map { hex in
        Color(red: Double((hex >> 16) & 255) / 255,
              green: Double((hex >> 8) & 255) / 255,
              blue: Double(hex & 255) / 255)
    }

    private static let vertices: [[CGPoint]] = [
        [(608, 568), (1088, 88), (128, 88)], [(608, 648), (128, 1128), (1088, 1128)],
        [(1720, 608), (1240, 128), (1240, 1088)], [(1800, 608), (2280, 1088), (2280, 128)],
        [(1760, 648), (1280, 1128), (2240, 1128)], [(1760, 568), (2240, 88), (1280, 88)],
        [(648, 608), (1128, 1088), (1128, 128)], [(568, 608), (88, 128), (88, 1088)],
    ].map { $0.map { CGPoint(x: $0.0, y: $0.1) } }

    func dibujar(_ dibujo: GraphicsContext, _ espacio: CGSize) {
        let escala = min(espacio.width / 2368, espacio.height / 1216)
        let x = (espacio.width - 2368 * escala) / 2
        let y = (espacio.height - 1216 * escala) / 2
        for (cara, puntos) in Self.vertices.enumerated() {
            let (punta, izq, der) = (puntos[0], puntos[1], puntos[2])
            func punto(_ fila: Int, _ columna: Int) -> CGPoint {
                let izquierda = CGFloat(fila - columna) / 3
                let derecha = CGFloat(columna) / 3
                return CGPoint(
                    x: x + (punta.x + (izq.x - punta.x) * izquierda + (der.x - punta.x) * derecha) * escala,
                    y: y + (punta.y + (izq.y - punta.y) * izquierda + (der.y - punta.y) * derecha) * escala
                )
            }
            func dibujar(_ vertices: [CGPoint], indice: Int) {
                let pegatina = poligonoDiagrama(vertices)
                pintarPegatina(pegatina, color: Self.colores[fto.pegatinas[indice]],
                               borde: borde, grosor: 8 * escala, en: dibujo)
            }
            for fila in 0...2 {
                for columna in 0...fila {
                    let indice = cara * 9 + fila * fila + columna * 2
                    let a = punto(fila, columna)
                    let c = punto(fila + 1, columna + 1)
                    dibujar([a, punto(fila + 1, columna), c], indice: indice)
                    if columna < fila {
                        dibujar([a, punto(fila, columna + 1), c], indice: indice + 1)
                    }
                }
            }
        }
    }
}

private func poligonoDiagrama(_ puntos: [CGPoint]) -> Path {
    Path { trayecto in
        trayecto.addLines(puntos)
        trayecto.closeSubpath()
    }
}

struct MegaminxDiagramaTerminal {
    let pegatinas: [Int]

    init?(scramble: String) {
        guard let colores = try? Generadores5x5Megaminx.pegatinasMegaminx(scramble: scramble) else { return nil }
        pegatinas = colores
    }
}

struct DibujoMegaminxTerminal {
    let megaminx: MegaminxDiagramaTerminal
    let borde: Color

    private static let colores = paletaDiagrama([
        0xFAFAFA, 0xFF66CC, 0x8800DD, 0x888888, 0x008800, 0xF4F400,
        0xE8D0A0, 0x99EF00, 0xFF2626, 0x3399FF, 0x253BF2, 0xFF8000,
    ])

    // Índices locales del modelo del generador, en sentido horario.
    // El primer lado de cada cara exterior es el que comparte con la cara central.
    private struct Cara {
        let centro: Int
        let lados: [Int]
        let esquinas: [Int]
    }

    private static let caras: [Cara] = [
        .init(centro: 0, lados: [4, 1, 6, 10, 8], esquinas: [5, 2, 3, 7, 9]),
        .init(centro: 0, lados: [1, 4, 8, 10, 6], esquinas: [3, 2, 5, 9, 7]),
        .init(centro: 3, lados: [0, 4, 8, 10, 6], esquinas: [2, 1, 5, 9, 7]),
        .init(centro: 3, lados: [6, 10, 8, 4, 0], esquinas: [2, 7, 9, 5, 1]),
        .init(centro: 5, lados: [1, 9, 6, 10, 3], esquinas: [0, 2, 7, 8, 4]),
        .init(centro: 5, lados: [1, 3, 10, 6, 9], esquinas: [2, 0, 4, 8, 7]),
        .init(centro: 8, lados: [3, 10, 5, 9, 1], esquinas: [0, 4, 7, 6, 2]),
        .init(centro: 8, lados: [3, 1, 9, 5, 10], esquinas: [4, 0, 2, 6, 7]),
        .init(centro: 9, lados: [1, 10, 4, 8, 7], esquinas: [0, 2, 5, 3, 6]),
        .init(centro: 9, lados: [4, 10, 1, 7, 8], esquinas: [3, 5, 2, 0, 6]),
        .init(centro: 10, lados: [2, 7, 8, 5, 9], esquinas: [1, 0, 6, 3, 4]),
        .init(centro: 10, lados: [5, 8, 7, 2, 9], esquinas: [4, 3, 6, 0, 1]),
    ]

    func dibujar(_ dibujo: GraphicsContext, _ espacio: CGSize, escala: CGFloat) {
        let radio = min(espacio.width / 11.1, espacio.height / 5.5)
        let distancia = radio * 1.66
        let grupos = [(0, [4, 2, 10, 5, 8]), (3, [7, 11, 6, 9, 1])]
        for (grupo, (cara, vecinas)) in grupos.enumerated() {
            let sentido = grupo == 0 ? -1.0 : 1.0
            let centro = CGPoint(x: espacio.width / 2 + radio * 2.66 * sentido, y: espacio.height / 2)
            let angulo = -CGFloat.pi / 2 * sentido
            dibujarCara(cara, centro: centro, radio: radio, angulo: angulo, dibujo: dibujo, escala: escala)
            for (indice, vecina) in vecinas.enumerated() {
                let direccion = angulo + CGFloat(indice) * 2 * .pi / 5
                let origen = CGPoint(x: centro.x + distancia * cos(direccion),
                                      y: centro.y + distancia * sin(direccion))
                dibujarCara(vecina, centro: origen, radio: radio, angulo: direccion + .pi,
                            dibujo: dibujo, escala: escala)
            }
        }
    }

    private func dibujarCara(_ indice: Int, centro: CGPoint, radio: CGFloat, angulo: CGFloat,
                             dibujo: GraphicsContext, escala: CGFloat) {
        let cara = Self.caras[indice]
        func vertices(_ radio: CGFloat) -> [CGPoint] {
            (0..<5).map { i in
                let direccion = angulo + CGFloat(2 * i - 1) * .pi / 5
                return CGPoint(x: centro.x + radio * cos(direccion), y: centro.y + radio * sin(direccion))
            }
        }
        func pintar(_ puntos: [CGPoint], pegatina: Int) {
            let color = Self.colores[megaminx.pegatinas[indice * 11 + pegatina]]
            pintarPegatina(poligonoDiagrama(puntos), color: color, borde: borde.opacity(0.65),
                          grosor: 1.1 / escala, en: dibujo)
        }
        func corte(_ a: CGPoint, _ b: CGPoint) -> CGPoint {
            CGPoint(x: a.x + (b.x - a.x) * 0.31, y: a.y + (b.y - a.y) * 0.31)
        }

        let fuera = vertices(radio)
        let dentro = vertices(radio * 0.45)
        pintar(dentro, pegatina: cara.centro)
        for i in 0..<5 {
            let siguiente = (i + 1) % 5
            let anterior = (i + 4) % 5
            let a = corte(fuera[i], fuera[siguiente])
            let b = corte(fuera[siguiente], fuera[i])
            pintar([dentro[i], corte(fuera[i], fuera[anterior]), fuera[i], a], pegatina: cara.esquinas[i])
            pintar([dentro[i], a, b, dentro[siguiente]], pegatina: cara.lados[i])
        }
    }
}

/// Presentación plana de las caras para la tarjeta Terminal.
struct DibujoCuboTarjetaTerminal: View {
    let cubo: CuboDiagramaTerminal
    let oscura: Bool

    private static let colores = paletaDiagrama([
        0xFAFAFA, 0xFF211F, 0x2CD35B, 0xFFF20A, 0xFF9D24, 0x288DC9,
    ])

    var body: some View {
        Canvas { dibujo, espacio in
            let escala = espacio.height / 185
            let cara = 57.8 * escala
            let paso = 61.5 * escala
            let lado = cara / CGFloat(cubo.n)
            let izquierda = (espacio.width - (paso * 3 + cara)) / 2
            for (indice, x, y) in DibujoCuboTerminal.posiciones {
                for fila in 0..<cubo.n {
                    for columna in 0..<cubo.n {
                        let pegatina = Path(CGRect(x: izquierda + CGFloat(x) * paso + CGFloat(columna) * lado,
                                                  y: 1.7 * escala + CGFloat(y) * paso + CGFloat(fila) * lado,
                                                  width: lado, height: lado))
                        let color = Self.colores[cubo.pegatina(indice, fila, columna)]
                        dibujo.fill(pegatina, with: .color(color.opacity(oscura ? 0.90 : 0.78)))
                        dibujo.stroke(pegatina, with: .color(.black.opacity(0.28)), lineWidth: 0.75 * escala)
                    }
                }
            }
        }
    }
}

struct PyraminxDiagrama {
    private static let giros: [Substring: [CicloPegatinas]] = [
        "U": [(0, 22, 17), (1, 19, 15), (2, 23, 16), (3, 24, 12)],
        "L": [(4, 9, 35), (1, 10, 33), (5, 11, 34), (6, 12, 30)],
        "R": [(8, 31, 18), (3, 33, 21), (6, 28, 19), (7, 32, 20)],
        "B": [(13, 26, 27), (10, 24, 28), (14, 25, 29), (15, 21, 30)],
    ]

    let pegatinas: [Int]

    init?(scramble: String) {
        let resuelto = [2, 1, 5, 3].flatMap { Array(repeating: $0, count: 9) }
        guard let colores = aplicarGirosTernarios(scramble, resuelto: resuelto, giros: { letra in
            guard let ciclos = Self.giros[Substring(letra.uppercased())] else { return nil }
            // Una minúscula gira solo la punta, el primer ciclo de cada vértice.
            return letra.first?.isLowercase == true ? Array(ciclos.prefix(1)) : ciclos
        }) else { return nil }
        pegatinas = colores
    }
}

struct DibujoPyraminx {
    let pyraminx: PyraminxDiagrama
    let borde: Color

    func dibujar(_ dibujo: GraphicsContext, _ espacio: CGSize, escala: CGFloat) {
        let proporcion = sqrt(3.0) / 2
        let lado = min(espacio.width / 2.25, espacio.height / (2 * proporcion + 0.15))
        let alto = lado * proporcion
        let x = espacio.width / 2
        let y = (espacio.height - 2 * alto) / 2
        let centro = CGPoint(x: x, y: y)
        let izq = CGPoint(x: x - lado / 2, y: y + alto)
        let der = CGPoint(x: x + lado / 2, y: y + alto)
        let vertices: [(CGPoint, CGPoint, CGPoint)] = [
            (centro, izq, der),
            (izq, CGPoint(x: x - lado, y: y), centro),
            (der, centro, CGPoint(x: x + lado, y: y)),
            (CGPoint(x: x, y: y + 2 * alto), der, izq),
        ]
        for (cara, (a, b, c)) in vertices.enumerated() {
            let centroCara = CGPoint(x: (a.x + b.x + c.x) / 3, y: (a.y + b.y + c.y) / 3)
            func punto(_ u: Int, _ v: Int) -> CGPoint {
                let t = CGFloat(u) / 3
                let s = CGFloat(v) / 3
                let x = a.x + (b.x - a.x) * t + (c.x - a.x) * s
                let y = a.y + (b.y - a.y) * t + (c.y - a.y) * s
                // Contraer alrededor del centro de cada cara abre las juntas del desplegado.
                return CGPoint(x: centroCara.x + (x - centroCara.x) * 0.93,
                               y: centroCara.y + (y - centroCara.y) * 0.93)
            }
            var indice = 0
            for fila in 0..<3 {
                for v in 0...fila {
                    let u = fila - v
                    let triangulo = poligonoDiagrama([punto(u, v), punto(u + 1, v), punto(u, v + 1)])
                    pintarPegatina(triangulo, color: DibujoCuboTerminal.colores[pyraminx.pegatinas[cara * 9 + indice]],
                                   borde: borde.opacity(0.65), grosor: 1.2 / escala, en: dibujo)
                    indice += 1
                    if v < fila {
                        let invertido = poligonoDiagrama([punto(u, v), punto(u, v + 1), punto(u - 1, v + 1)])
                        pintarPegatina(invertido, color: DibujoCuboTerminal.colores[pyraminx.pegatinas[cara * 9 + indice]],
                                       borde: borde.opacity(0.65), grosor: 1.2 / escala, en: dibujo)
                        indice += 1
                    }
                }
            }
        }
    }
}

struct Square1Diagrama {
    let sectores: [Int]
    let ecuadorInvertido: Bool

    // Un canto ocupa 30° y una esquina ocupa dos sectores. Conservamos el color
    // lateral de cada mitad para dibujar ambas caras de una esquina tras el corte.
    private static let laterales = [
        1, 5, 5, 5, 4, 4, 4, 2, 2, 2, 1, 1,
        1, 1, 2, 2, 2, 4, 4, 4, 5, 5, 5, 1,
    ]

    init?(scramble: String) {
        var superior = Array(0..<12)
        var inferior = Array(12..<24)
        var invertido = false
        let movimientos = /\(\s*([+-]?[0-9]+)\s*,\s*([+-]?[0-9]+)\s*\)|\//
        var fin = scramble.startIndex

        func girar(_ capa: [Int], _ pasos: Int) -> [Int] {
            (0..<12).map { capa[($0 - pasos % 12 + 12) % 12] }
        }

        for movimiento in scramble.matches(of: movimientos) {
            guard scramble[fin..<movimiento.range.lowerBound].allSatisfy(\.isWhitespace) else { return nil }
            if movimiento.output.0 == "/" {
                for capa in [superior, inferior] {
                    guard !Self.mismaPieza(capa[11], capa[0]), !Self.mismaPieza(capa[5], capa[6]) else { return nil }
                }
                (superior, inferior) = (Array(superior.prefix(6) + inferior.prefix(6)),
                                        Array(superior.suffix(6) + inferior.suffix(6)))
                invertido.toggle()
            } else {
                guard let u = movimiento.output.1.flatMap({ Int($0) }),
                      let d = movimiento.output.2.flatMap({ Int($0) }) else { return nil }
                superior = girar(superior, u)
                inferior = girar(inferior, d)
            }
            fin = movimiento.range.upperBound
        }
        guard scramble[fin...].allSatisfy(\.isWhitespace) else { return nil }
        sectores = superior + inferior
        ecuadorInvertido = invertido
    }

    static func mismaPieza(_ a: Int, _ b: Int) -> Bool {
        a + 1 == b && ((a < 12 && a % 3 == 0) || (a >= 12 && a % 3 == 1))
    }

    static func lateral(_ sector: Int) -> Int { laterales[sector] }

    static func tapa(_ sector: Int) -> Int { sector < 12 ? 3 : 0 }

    var coloresEcuador: [[Int]] {
        [[4, 4, 5, 5, 5, 1], ecuadorInvertido ? [4, 2, 2, 2, 1, 1] : [1, 1, 2, 2, 2, 4]]
    }
}

struct DibujoSquare1 {
    let square1: Square1Diagrama
    let borde: Color

    func dibujar(_ dibujo: GraphicsContext, _ espacio: CGSize, escala: CGFloat) {
        let radio = min(espacio.width / 6.15, espacio.height / 3.45)
        let paleta = DibujoCuboTerminal.colores
        let contorno = borde.opacity(0.7)
        for capa in 0..<2 {
            let centro = CGPoint(x: espacio.width / 2 + (capa == 0 ? -1.47 : 1.47) * radio,
                                 y: espacio.height / 2 - 0.18 * radio)
            func punto(_ angulo: CGFloat, _ distancia: CGFloat) -> CGPoint {
                CGPoint(x: centro.x + distancia * cos(angulo), y: centro.y + distancia * sin(angulo))
            }
            let sectores = Array(square1.sectores[capa * 12..<(capa + 1) * 12])
            let inicio = Square1Diagrama.mismaPieza(sectores[11], sectores[0]) ? 1 : 0
            let origen: CGFloat = (capa == 0 ? 105 : -105) * .pi / 180
            var i = inicio
            while i < inicio + 12 {
                let sector = sectores[i % 12]
                let siguiente = sectores[(i + 1) % 12]
                let esquina = Square1Diagrama.mismaPieza(sector, siguiente)
                let primero = origen + CGFloat(i) * .pi / 6
                let medio = primero + .pi / 6
                let ultimo = primero + (esquina ? .pi / 3 : .pi / 6)
                let a = punto(primero, radio)
                let b = punto(ultimo, radio)
                let punta = esquina ? [punto(medio, radio * 1.366)] : []
                let tapa = poligonoDiagrama([centro, a] + punta + [b])
                pintarPegatina(tapa, color: paleta[Square1Diagrama.tapa(sector)],
                              borde: contorno, grosor: 1.3 / escala, en: dibujo)

                func lateral(_ vertices: [CGPoint], sector: Int) {
                    pintarPegatina(poligonoDiagrama(vertices), color: paleta[Square1Diagrama.lateral(sector)],
                                  borde: contorno, grosor: 1.1 / escala, en: dibujo)
                }
                let exterior = radio * 1.10
                let c = punto(primero, exterior)
                let d = punto(ultimo, exterior)
                if let centroEsquina = punta.first {
                    let extremo = punto(medio, exterior * 1.366)
                    lateral([a, c, extremo, centroEsquina], sector: sector)
                    lateral([centroEsquina, extremo, d, b], sector: siguiente)
                } else {
                    lateral([a, c, d, b], sector: sector)
                }
                i += esquina ? 2 : 1
            }
        }

        let ancho = radio * 0.28
        let x = (espacio.width - 12 * ancho) / 2
        let y = espacio.height / 2 + 1.40 * radio
        for (tramo, colores) in square1.coloresEcuador.enumerated() {
            for (i, color) in colores.enumerated() {
                let marco = CGRect(x: x + CGFloat(6 * tramo + i) * ancho, y: y, width: ancho, height: ancho * 0.62)
                pintarPegatina(Path(marco), color: paleta[color], borde: contorno, grosor: 1 / escala, en: dibujo)
            }
        }
    }
}

enum EstadoDiagramaNativo {
    case cubo(CuboDiagramaTerminal)
    case skewb(SkewbDiagramaTerminal)
    case fto(FTODiagramaTerminal)
    case megaminx(MegaminxDiagramaTerminal)
    case pyraminx(PyraminxDiagrama)
    case square1(Square1Diagrama)

    init?(categoria: String, scramble: String) {
        switch categoria {
        case "2x2", "3x3", "3x3 OH", "3x3 BLD", "4x4", "4x4 BLD", "5x5", "5x5 BLD", "6x6", "7x7":
            guard let estado = CuboDiagramaTerminal(categoria: categoria, scramble: scramble) else { return nil }
            self = .cubo(estado)
        case "Skewb":
            guard let estado = SkewbDiagramaTerminal(scramble: scramble) else { return nil }
            self = .skewb(estado)
        case "FTO":
            guard let estado = FTODiagramaTerminal(scramble: scramble) else { return nil }
            self = .fto(estado)
        case "Megaminx":
            guard let estado = MegaminxDiagramaTerminal(scramble: scramble) else { return nil }
            self = .megaminx(estado)
        case "Pyraminx":
            guard let estado = PyraminxDiagrama(scramble: scramble) else { return nil }
            self = .pyraminx(estado)
        case "Square 1":
            guard let estado = Square1Diagrama(scramble: scramble) else { return nil }
            self = .square1(estado)
        default:
            return nil
        }
    }
}

struct DibujoScramble: View {
    let estado: EstadoDiagramaNativo
    let borde: Color
    @Environment(\.displayScale) private var escala

    var body: some View {
        Canvas { dibujo, espacio in
            guard espacio.width > 0, espacio.height > 0 else { return }
            switch estado {
            case .cubo(let estado):
                DibujoCuboTerminal(cubo: estado, borde: borde).dibujar(dibujo, espacio, escala: escala)
            case .skewb(let estado):
                DibujoSkewbTerminal(skewb: estado, borde: borde).dibujar(dibujo, espacio, escala: escala)
            case .fto(let estado):
                DibujoFTOTerminal(fto: estado, borde: borde).dibujar(dibujo, espacio)
            case .megaminx(let estado):
                DibujoMegaminxTerminal(megaminx: estado, borde: borde).dibujar(dibujo, espacio, escala: escala)
            case .pyraminx(let estado):
                DibujoPyraminx(pyraminx: estado, borde: borde).dibujar(dibujo, espacio, escala: escala)
            case .square1(let estado):
                DibujoSquare1(square1: estado, borde: borde).dibujar(dibujo, espacio, escala: escala)
            }
        }
    }
}

private typealias CicloPegatinas = (Int, Int, Int)

private func aplicarGirosTernarios(
    _ scramble: String, resuelto: [Int], admiteDoble: Bool = false,
    giros: (Substring) -> [CicloPegatinas]?
) -> [Int]? {
    var colores = resuelto
    for token in scramble.split(whereSeparator: \.isWhitespace) {
        let inverso = token.last.map { "'’′".contains($0) || (admiteDoble && $0 == "2") } == true
        guard let ciclos = giros(inverso ? token.dropLast() : token) else { return nil }
        for (a, b, c) in ciclos {
            if inverso {
                (colores[a], colores[b], colores[c]) = (colores[c], colores[a], colores[b])
            } else {
                (colores[a], colores[b], colores[c]) = (colores[b], colores[c], colores[a])
            }
        }
    }
    return colores
}

private func paletaDiagrama(_ valores: [Int]) -> [Color] {
    valores.map { hex in
        Color(red: Double((hex >> 16) & 255) / 255,
              green: Double((hex >> 8) & 255) / 255,
              blue: Double(hex & 255) / 255)
    }
}

private func pintarPegatina(_ forma: Path, color: Color, borde: Color, grosor: CGFloat,
                            en dibujo: GraphicsContext) {
    dibujo.fill(forma, with: .color(color))
    dibujo.stroke(forma, with: .color(borde), lineWidth: grosor)
}
