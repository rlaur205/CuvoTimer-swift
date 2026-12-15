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

struct DibujoCuboTerminal: View {
    let cubo: CuboDiagramaTerminal
    let oscura: Bool
    @Environment(\.displayScale) private var escala

    fileprivate static let posiciones = [(0, 1, 0), (4, 0, 1), (2, 1, 1), (1, 2, 1), (5, 3, 1), (3, 1, 2)]
    fileprivate static let colores = [0xFAFAFA, 0xE53935, 0x22C55E, 0xFACC15, 0xFB923C, 0x2563EB].map { hex in
        Color(red: Double((hex >> 16) & 255) / 255,
              green: Double((hex >> 8) & 255) / 255,
              blue: Double(hex & 255) / 255)
    }

    var body: some View {
        Canvas { dibujo, espacio in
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
            let borde = (oscura ? Color(red: 14 / 255, green: 14 / 255, blue: 17 / 255)
                               : Color(red: 31 / 255, green: 36 / 255, blue: 45 / 255)).opacity(0.45)
            let grosor = (cubo.n >= 6 ? 0.7 : 1.1) / escala

            for (cara, x, y) in Self.posiciones {
                for fila in 0..<cubo.n {
                    for columna in 0..<cubo.n {
                        let marco = CGRect(x: origenX + CGFloat(x) * paso + CGFloat(columna) * (celda + hueco),
                                           y: origenY + CGFloat(y) * paso + CGFloat(fila) * (celda + hueco),
                                           width: celda, height: celda)
                        let pegatina = Path(roundedRect: marco, cornerRadius: radio)
                        dibujo.fill(pegatina, with: .color(Self.colores[cubo.pegatina(cara, fila, columna)]))
                        dibujo.stroke(pegatina, with: .color(borde), lineWidth: grosor)
                    }
                }
            }
        }
    }
}

struct SkewbDiagramaTerminal {
    private(set) var caras = (0..<6).map { Array(repeating: $0, count: 5) }

    init?(scramble: String) {
        for giro in scramble.split(whereSeparator: \.isWhitespace) {
            let inverso = giro.last.map { "'’′".contains($0) } ?? false
            let letra = inverso ? giro.dropLast() : giro
            guard letra.count == 1 else { return nil }
            for _ in 0..<(inverso ? 2 : 1) {
                switch letra {
                case "U":
                    ciclar(0, 0, 5, 0, 4, 0)
                    ciclar(0, 1, 5, 2, 4, 1)
                    ciclar(0, 2, 5, 3, 4, 4)
                    ciclar(0, 4, 5, 1, 4, 2)
                    ciclar(2, 1, 1, 2, 3, 4)
                case "R":
                    ciclar(1, 0, 3, 0, 5, 0)
                    ciclar(1, 3, 3, 3, 5, 4)
                    ciclar(1, 2, 3, 4, 5, 1)
                    ciclar(1, 4, 3, 2, 5, 3)
                    ciclar(0, 2, 2, 3, 4, 4)
                case "L":
                    ciclar(4, 0, 2, 0, 3, 0)
                    ciclar(4, 3, 2, 4, 3, 1)
                    ciclar(4, 2, 2, 3, 3, 4)
                    ciclar(4, 4, 2, 1, 3, 2)
                    ciclar(0, 4, 1, 4, 5, 3)
                case "B":
                    ciclar(5, 0, 3, 0, 4, 0)
                    ciclar(5, 3, 3, 4, 4, 4)
                    ciclar(5, 2, 3, 3, 4, 1)
                    ciclar(5, 4, 3, 1, 4, 3)
                    ciclar(0, 1, 1, 3, 2, 4)
                default: return nil
                }
            }
        }
    }

    private mutating func ciclar(_ a: Int, _ i: Int, _ b: Int, _ j: Int, _ c: Int, _ k: Int) {
        let anterior = caras[a][i]
        caras[a][i] = caras[c][k]
        caras[c][k] = caras[b][j]
        caras[b][j] = anterior
    }
}

struct FTODiagramaTerminal {
    private(set) var pegatinas = (0..<72).map { $0 / 9 }

    // Numeración de facelets del solver MIT de Chen Shuang, como en CuvoTimer para Android.
    private static let ciclos: [String: [Int]] = [
        "U": [0, 4, 8, 1, 6, 3, 2, 5, 7, 9, 22, 35, 49, 63, 62, 50, 65, 61, 51, 64, 57, 52, 68, 56, 53, 67, 54],
        "F": [0, 31, 26, 9, 13, 17, 10, 15, 12, 11, 14, 16, 40, 54, 71, 41, 56, 70, 42, 55, 66, 43, 59, 65, 44, 58, 63],
        "BR": [4, 17, 27, 18, 22, 26, 19, 24, 21, 20, 23, 25, 36, 53, 58, 37, 48, 60, 38, 52, 59, 40, 45, 62, 41, 47, 61],
        "BL": [8, 18, 13, 27, 31, 35, 28, 33, 30, 29, 32, 34, 36, 71, 49, 38, 70, 50, 39, 69, 46, 43, 68, 47, 44, 67, 45],
        "D": [13, 27, 26, 14, 29, 25, 15, 28, 21, 16, 32, 20, 17, 31, 18, 36, 40, 44, 37, 42, 39, 38, 41, 43, 45, 58, 71],
        "B": [4, 18, 35, 5, 20, 34, 6, 19, 30, 7, 23, 29, 8, 22, 27, 36, 67, 62, 45, 49, 53, 46, 51, 48, 47, 50, 52],
        "R": [0, 17, 22, 1, 12, 24, 2, 16, 23, 4, 9, 26, 5, 11, 25, 40, 53, 63, 54, 58, 62, 55, 60, 57, 56, 59, 61],
        "L": [0, 35, 13, 2, 34, 14, 3, 33, 10, 7, 32, 11, 8, 31, 9, 44, 54, 49, 63, 67, 71, 64, 69, 66, 65, 68, 70],

    ]

    init?(scramble: String) {
        for giro in scramble.split(whereSeparator: \.isWhitespace) {
            let inverso = giro.last.map { "'’′2".contains($0) } ?? false
            let movimiento = String(inverso ? giro.dropLast() : giro)
            guard let ciclos = Self.ciclos[movimiento] else { return nil }
            for _ in 0..<(inverso ? 2 : 1) {
                for i in stride(from: 0, to: ciclos.count, by: 3) {
                    let (a, b, c) = (ciclos[i], ciclos[i + 1], ciclos[i + 2])
                    let anterior = pegatinas[a]
                    pegatinas[a] = pegatinas[b]
                    pegatinas[b] = pegatinas[c]
                    pegatinas[c] = anterior
                }
            }
        }
    }
}

struct DibujoSkewbTerminal: View {
    let skewb: SkewbDiagramaTerminal
    let borde: Color
    @Environment(\.displayScale) private var escala

    var body: some View {
        Canvas { dibujo, espacio in
            let separacion = 6 / escala
            let lado = max(16 / escala, min((espacio.width - 3 * separacion) / 4,
                                          (espacio.height - 2 * separacion) / 3))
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
                    let color = DibujoCuboTerminal.colores[skewb.caras[cara][indice]]
                    let pegatina = poligonoDiagrama(vertices)
                    dibujo.fill(pegatina, with: .color(color))
                    dibujo.stroke(pegatina, with: .color(borde.opacity(0.65)), lineWidth: 1.2 / escala)
                }
            }
        }
    }
}

struct DibujoFTOTerminal: View {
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

    var body: some View {
        Canvas { dibujo, espacio in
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
                    dibujo.fill(pegatina, with: .color(Self.colores[fto.pegatinas[indice]]))
                    dibujo.stroke(pegatina, with: .color(borde), lineWidth: 8 * escala)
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
}

private func poligonoDiagrama(_ puntos: [CGPoint]) -> Path {
    Path { trayecto in
        trayecto.addLines(puntos)
        trayecto.closeSubpath()
    }
}

struct MegaminxDiagramaTerminal {
    private(set) var caras = (0..<12).map { Array(repeating: $0, count: 11) }

    init?(scramble: String) {
        for giro in scramble.split(whereSeparator: \.isWhitespace) {
            switch giro {
            case "U", "U'", "U′", "U’":
                let pasos = giro == "U" ? 1 : 4
                rotar(0, pasos: pasos)
                for _ in 0..<pasos {
                    desplazar(caras: [1, 2, 3, 4, 5], indices: [1, 6, 2])
                }
            case "R++", "R--":
                for _ in 0..<(giro == "R++" ? 2 : 3) {
                    desplazar(caras: [0, 2, 7, 11, 8, 3], indices: [2, 3, 7, 8])
                    rotar(2, pasos: 1)
                    rotar(7, pasos: 1)
                }
            case "D++", "D--":
                for _ in 0..<(giro == "D++" ? 2 : 3) {
                    rotar(11, pasos: 1)
                    desplazar(caras: [6, 7, 8, 9, 10], indices: Array(0..<11))
                    desplazar(caras: [1, 2, 3, 4, 5], indices: [3, 4, 8, 9])
                }
            default:
                return nil
            }
        }
    }

    private mutating func rotar(_ cara: Int, pasos: Int) {
        let original = caras[cara]
        for indice in 0..<5 {
            let destino = (indice + pasos) % 5
            caras[cara][1 + destino] = original[1 + indice]
            caras[cara][6 + destino] = original[6 + indice]
        }
    }

    private mutating func desplazar(caras anillo: [Int], indices: [Int]) {
        let ultima = caras[anillo[anillo.count - 1]]
        for i in stride(from: anillo.count - 1, to: 0, by: -1) {
            let anterior = caras[anillo[i - 1]]
            for indice in indices {
                caras[anillo[i]][indice] = anterior[indice]
            }
        }
        for indice in indices {
            caras[anillo[0]][indice] = ultima[indice]
        }
    }
}

struct DibujoMegaminxTerminal: View {
    let megaminx: MegaminxDiagramaTerminal
    let borde: Color
    @Environment(\.displayScale) private var escala

    private static let colores = [0xFAFAFA, 0x22C55E, 0xE53935, 0x2563EB, 0xFACC15, 0xA855F7,
                                  0x94A3B8, 0xF472B6, 0xFB923C, 0x38BDF8, 0x84CC16, 0xFEF08A].map { hex in
        Color(red: Double((hex >> 16) & 255) / 255,
              green: Double((hex >> 8) & 255) / 255,
              blue: Double(hex & 255) / 255)
    }

    var body: some View {
        Canvas { dibujo, espacio in
            let radio = min(espacio.width / 7.8, espacio.height / 4.4)
            let distancia = radio * 1.72
            for (cara, sentido) in [(0, -1.0), (11, 1.0)] {
                let x = espacio.width / 2 + radio * 1.95 * sentido
                let y = espacio.height / 2
                let inicio = Double.pi / 2 * sentido
                dibujarCara(cara, x: x, y: y, radio: radio, angulo: inicio, dibujo: dibujo)
                for indice in 0..<5 {
                    let angulo = inicio + Double(indice) * (2 * .pi / 5) + .pi / 5
                    dibujarCara((cara == 0 ? 1 : 6) + indice,
                                x: x + distancia * cos(angulo), y: y + distancia * sin(angulo),
                                radio: radio * 0.92, angulo: angulo + .pi, dibujo: dibujo)
                }
            }
        }
    }

    private func dibujarCara(_ cara: Int, x: CGFloat, y: CGFloat, radio: CGFloat,
                             angulo: Double, dibujo: GraphicsContext) {
        func vertices(_ radio: CGFloat) -> [CGPoint] {
            (0..<5).map { indice in
                let direccion = angulo + Double(indice) * (2 * .pi / 5)
                return CGPoint(x: x + radio * cos(direccion), y: y + radio * sin(direccion))
            }
        }
        func dibujar(_ puntos: [CGPoint], indice: Int, grosor: CGFloat) {
            let pegatina = poligonoDiagrama(puntos)
            dibujo.fill(pegatina, with: .color(Self.colores[megaminx.caras[cara][indice]]))
            dibujo.stroke(pegatina, with: .color(borde.opacity(0.6)), lineWidth: grosor / escala)
        }
        func medio(_ a: CGPoint, _ b: CGPoint) -> CGPoint {
            CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)
        }

        let fuera = vertices(radio)
        let dentro = vertices(radio * 0.45)
        dibujar(dentro, indice: 0, grosor: 0.9)
        for i in 0..<5 {
            let siguiente = (i + 1) % 5
            let anterior = (i + 4) % 5
            let centroLado = medio(fuera[i], fuera[siguiente])
            dibujar([dentro[i], medio(fuera[anterior], fuera[i]), fuera[i], centroLado], indice: 1 + i, grosor: 0.8)
            dibujar([dentro[i], centroLado, dentro[siguiente]], indice: 6 + i, grosor: 0.8)
        }
    }
}

/// La tarjeta de Android usa las caras desplegadas, aunque el visor use un SVG.
struct DibujoCuboTarjetaTerminal: View {
    let cubo: CuboDiagramaTerminal
    let oscura: Bool

    private static let colores = [0xFAFAFA, 0xFF211F, 0x50CE54, 0xF9FA23, 0xFFB73C, 0x426EED].map { hex in
        Color(red: Double((hex >> 16) & 255) / 255,
              green: Double((hex >> 8) & 255) / 255,
              blue: Double(hex & 255) / 255)
    }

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

struct DibujoPyraminxTarjetaTerminal: View {
    private let caras: [[Int]]
    let borde: Color

    init?(scramble: String, borde: Color) {
        self.borde = borde
        var caras = [2, 1, 5, 3].map { Array(repeating: $0, count: 9) }
        let giros: [Character: [(Int, Int, Int, Int, Int, Int)]] = [
            "u": [(0, 0, 1, 0, 2, 0), (0, 1, 1, 1, 2, 1), (0, 2, 1, 2, 2, 2), (0, 3, 1, 3, 2, 3)],
            "l": [(0, 4, 3, 4, 1, 8), (0, 1, 3, 6, 1, 7), (0, 5, 3, 5, 1, 6), (0, 6, 3, 1, 1, 3)],
            "r": [(0, 8, 2, 4, 3, 8), (0, 3, 2, 6, 3, 7), (0, 7, 2, 5, 3, 6), (0, 6, 2, 1, 3, 3)],
            "b": [(1, 4, 3, 0, 2, 8), (1, 1, 3, 3, 2, 7), (1, 5, 3, 2, 2, 6), (1, 6, 3, 1, 2, 3)],
        ]
        for movimiento in scramble.split(whereSeparator: \.isWhitespace) {
            guard let letra = movimiento.first, let clave = letra.lowercased().first,
                  let ciclos = giros[clave] else { return nil }
            let inverso = movimiento.count == 2 && movimiento.last.map { "'’′".contains($0) } == true
            guard movimiento.count == 1 || inverso else { return nil }
            for _ in 0..<(inverso ? 2 : 1) {
                for (a, i, b, j, c, k) in ciclos.prefix(letra.isUppercase ? 4 : 1) {
                    let primero = caras[a][i]
                    caras[a][i] = caras[c][k]
                    caras[c][k] = caras[b][j]
                    caras[b][j] = primero
                }
            }
        }
        self.caras = caras
    }

    var body: some View {
        Canvas { dibujo, espacio in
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
                func punto(_ u: Int, _ v: Int) -> CGPoint {
                    let t = CGFloat(u) / 3
                    let s = CGFloat(v) / 3
                    return CGPoint(x: a.x + (b.x - a.x) * t + (c.x - a.x) * s,
                                   y: a.y + (b.y - a.y) * t + (c.y - a.y) * s)
                }
                var indice = 0
                for fila in 0..<3 {
                    for v in 0...fila {
                        let u = fila - v
                        let triangulo = poligonoDiagrama([punto(u, v), punto(u + 1, v), punto(u, v + 1)])
                        dibujo.fill(triangulo, with: .color(DibujoCuboTerminal.colores[caras[cara][indice]]))
                        dibujo.stroke(triangulo, with: .color(borde.opacity(0.65)), lineWidth: 1.2)
                        indice += 1
                        if v < fila {
                            let invertido = poligonoDiagrama([punto(u, v), punto(u, v + 1), punto(u - 1, v + 1)])
                            dibujo.fill(invertido, with: .color(DibujoCuboTerminal.colores[caras[cara][indice]]))
                            dibujo.stroke(invertido, with: .color(borde.opacity(0.65)), lineWidth: 1.2)
                            indice += 1
                        }
                    }
                }
            }
        }
    }
}

struct DibujoSquare1TarjetaTerminal: View {
    private let capas: [[Int]]
    let borde: Color

    init?(scramble: String, borde: Color) {
        var superior = [0, 0, 4, 1, 1, 5, 2, 2, 6, 3, 3, 7]
        var inferior = [8, 8, 12, 9, 9, 13, 10, 10, 14, 11, 11, 15]
        let movimientos = /\(\s*(-?[0-9]+)\s*,\s*(-?[0-9]+)\s*\)|\//
        var fin = scramble.startIndex

        func girar(_ capa: [Int], _ giro: Int) -> [Int] {
            (0..<12).map { capa[($0 - giro % 12 + 12) % 12] }
        }

        for movimiento in scramble.matches(of: movimientos) {
            guard scramble[fin..<movimiento.range.lowerBound].allSatisfy(\.isWhitespace) else { return nil }
            if movimiento.output.0 == "/" {
                guard superior[0] != superior[11], superior[5] != superior[6],
                      inferior[0] != inferior[11], inferior[5] != inferior[6] else { return nil }
                for i in 0..<6 {
                    let pieza = superior[i]
                    superior[i] = inferior[5 - i]
                    inferior[5 - i] = pieza
                }
            } else {
                guard let u = movimiento.output.1.flatMap({ Int($0) }),
                      let d = movimiento.output.2.flatMap({ Int($0) }) else { return nil }
                superior = girar(superior, u)
                inferior = girar(inferior, -(d % 12))
            }
            fin = movimiento.range.upperBound
        }
        guard scramble[fin...].allSatisfy(\.isWhitespace) else { return nil }
        self.capas = [superior, inferior]
        self.borde = borde
    }

    var body: some View {
        Canvas { dibujo, espacio in
            let radio = min(espacio.width / 4.8, espacio.height / 2.5)
            let paleta = DibujoCuboTerminal.colores
            let laterales = [paleta[2], paleta[1], paleta[5], paleta[4]]
            for (numero, capa) in capas.enumerated() {
                let centro = CGPoint(x: espacio.width / 2 + (numero == 0 ? -1.25 : 1.25) * radio,
                                     y: espacio.height / 2)
                func punto(_ angulo: CGFloat, _ distancia: CGFloat) -> CGPoint {
                    let grados = angulo * .pi / 180
                    return CGPoint(x: centro.x + distancia * cos(grados),
                                   y: centro.y + distancia * sin(grados))
                }
                let inicio = capa.first == capa.last ? 1 : 0
                var i = inicio
                while i < inicio + capa.count {
                    let pieza = capa[i % 12]
                    let esquina = capa[(i + 1) % 12] == pieza
                    let primero = -75 + CGFloat(i) * 30
                    let ultimo = primero + (esquina ? 60 : 30)
                    let medio = (primero + ultimo) / 2
                    let interior = radio * 0.78
                    let a = punto(primero, interior)
                    let b = punto(ultimo, interior)
                    let punta = esquina ? [punto(medio, radio * 1.12)] : []
                    let cara = poligonoDiagrama([centro, a] + punta + [b])
                    dibujo.fill(cara, with: .color(paleta[pieza < 8 ? 0 : 3]))
                    dibujo.stroke(cara, with: .color(borde.opacity(0.7)), lineWidth: 1.2)
                    let exterior = interior * 1.12
                    let puntaExterior = esquina ? [punto(medio, radio * 1.12 * 1.12)] : []
                    let lateral = poligonoDiagrama([a, punto(primero, exterior)] + puntaExterior
                                                   + [punto(ultimo, exterior), b] + punta)
                    dibujo.fill(lateral, with: .color(laterales[pieza % laterales.count]))
                    dibujo.stroke(lateral, with: .color(borde.opacity(0.65)), lineWidth: 1)
                    i += esquina ? 2 : 1
                }
            }
        }
    }
}
