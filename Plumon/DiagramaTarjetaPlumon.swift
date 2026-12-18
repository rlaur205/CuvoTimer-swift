import SwiftUI
import UIKit

enum DiagramaTarjetaPlumon {
    case cubo([[Int]], lado: Int)
    case imagen(UIImage)

    init?(scramble: String, categoria: String) {
        guard !scramble.isEmpty, let cubo = CuboDiagramaTerminal(categoria: categoria, scramble: scramble) else { return nil }
        let caras = [0, 4, 2, 1, 5, 3].map { cara in
            (0..<(cubo.n * cubo.n)).map { indice in
                cubo.pegatina(cara, indice / cubo.n, indice % cubo.n)
            }
        }
        self = .cubo(caras, lado: cubo.n)
    }

    init?(_ foto: UIImage, categoria: String, nocturno: Bool) {
        guard let captura = ImagenDiagramaCompartido(foto) else { return nil }
        let partes = categoria.split(separator: " ", maxSplits: 1)
        let medidas = partes.first?.split(separator: "x") ?? []
        if medidas.count == 2, medidas[0] == medidas[1],
           let lado = Int(medidas[0]), (2...7).contains(lado),
           let caras = Self.celdas(captura, lado: lado) {
            self = .cubo(caras, lado: lado)
        } else if let imagen = captura.imagen(opacidad: nocturno ? 210 : 190) {
            self = .imagen(imagen)
        } else {
            return nil
        }
    }

    /// Localiza las caras de la red plana por sus intervalos de tinta. Solo redibuja
    /// un cubo completo si las seis muestras conservan el inventario de pegatinas.
    private static func celdas(_ captura: ImagenDiagramaCompartido, lado: Int) -> [[Int]]? {
        let franjasX = franjas(largo: captura.ancho) { captura.contieneTinta(x: $0, y: captura.alto / 2) }
        guard franjasX.count == 4 else { return nil }
        let xCentral = centro(franjasX[1], indice: 0, cantidad: 1)
        let franjasY = franjas(largo: captura.alto) { captura.contieneTinta(x: xCentral, y: $0) }
        guard franjasY.count == 3 else { return nil }
        let posiciones = [(1, 0), (0, 1), (1, 1), (2, 1), (3, 1), (1, 2)]
        let paleta = [(255, 255, 255), (255, 0, 0), (50, 205, 50), (255, 255, 0), (255, 165, 0), (34, 102, 255)]
        var cuentas = Array(repeating: 0, count: paleta.count)
        var caras: [[Int]] = []
        for (columna, fila) in posiciones {
            var cara: [Int] = []
            for r in 0..<lado {
                for c in 0..<lado {
                    let x = centro(franjasX[columna], indice: c, cantidad: lado)
                    let y = centro(franjasY[fila], indice: r, cantidad: lado)
                    guard let (rojo, verde, azul) = captura.color(x: x, y: y) else { return nil }
                    let distancias = paleta.map { referencia in
                        let dr = rojo - referencia.0
                        let dg = verde - referencia.1
                        let db = azul - referencia.2
                        return dr * dr + dg * dg + db * db
                    }
                    guard let minimo = distancias.min(), minimo < 14_400,
                          let indice = distancias.firstIndex(of: minimo) else { return nil }
                    cara.append(indice)
                    cuentas[indice] += 1
                }
            }
            caras.append(cara)
        }
        return cuentas.allSatisfy { $0 == lado * lado } ? caras : nil
    }

    private static func franjas(largo: Int, enTinta: (Int) -> Bool) -> [Range<Int>] {
        var resultado: [Range<Int>] = []
        var inicio: Int?
        for i in 0...largo {
            if i < largo, enTinta(i) {
                if inicio == nil { inicio = i }
            } else if let primero = inicio {
                if i - primero >= largo / 12 { resultado.append(primero..<i) }
                inicio = nil
            }
        }
        return resultado
    }

    private static func centro(_ franja: Range<Int>, indice: Int, cantidad: Int) -> Int {
        franja.lowerBound + franja.count * (2 * indice + 1) / (2 * cantidad)
    }
}

struct DibujoDiagramaPlumon: View {
    let diagrama: DiagramaTarjetaPlumon

    var body: some View {
        switch diagrama {
        case .imagen(let imagen):
            Image(uiImage: imagen)
                .resizable()
                .interpolation(.high)
                .scaledToFit()
                .frame(maxWidth: 294, maxHeight: 153)
        case .cubo(let caras, let lado):
            Canvas { contexto, _ in
                let posiciones = [(1, 0), (0, 1), (1, 1), (2, 1), (3, 1), (1, 2)]
                let inclinaciones: [Double] = [-1.8, -1.2, -1.1, 0.9, 1.8, 1.5]
                let colores: [Color] = [
                    .plumonExportacion(0xFFFDF4), .plumonExportacion(0xF68E90), .plumonExportacion(0x94D5AE),
                    .plumonExportacion(0xFFE688), .plumonExportacion(0xFFBB7C), .plumonExportacion(0x91BBFA),
                ]
                let tinta = Color.plumonExportacion(0x242424)
                for (indice, posicion) in posiciones.enumerated() {
                    var cara = contexto
                    cara.translateBy(x: Double(posicion.0) * 50 + 22.5, y: Double(posicion.1) * 50 + 22.5)
                    cara.rotate(by: .degrees(inclinaciones[indice]))
                    cara.translateBy(x: -22.5, y: -22.5)
                    pintarCara(cara, colores: caras[indice].map { colores[$0] }, lado: lado, semilla: indice + 100, tinta: tinta)
                }
            }
            .frame(width: 195, height: 145)
        }
    }

    private func pintarCara(_ contexto: GraphicsContext, colores: [Color], lado: Int, semilla: Int, tinta: Color) {
        let rect = CGRect(x: 0, y: 0, width: 45, height: 45)
        let marco = PlumonCajaForma(semilla: semilla, grosor: 1.25, radio: 2.5, irregularidad: 0.95)
        let paso = 45 / CGFloat(lado)
        let vertices = (0...lado).map { fila in
            (0...lado).map { columna in
                CGPoint(
                    x: CGFloat(columna) * paso + (columna == 0 || columna == lado ? 0 : sin(CGFloat(columna) * 1.7 + CGFloat(fila + semilla)) * 0.7),
                    y: CGFloat(fila) * paso + (fila == 0 || fila == lado ? 0 : sin(CGFloat(fila) * 1.6 + CGFloat(columna + semilla)) * 0.7)
                )
            }
        }
        var interior = contexto
        interior.clip(to: Path(roundedRect: rect, cornerRadius: 2.1))
        for fila in 0..<lado {
            for columna in 0..<lado {
                let celda = Path { p in
                    p.addLines([
                        vertices[fila][columna], vertices[fila][columna + 1],
                        vertices[fila + 1][columna + 1], vertices[fila + 1][columna],
                    ])
                    p.closeSubpath()
                }
                interior.fill(celda, with: .color(colores[fila * lado + columna]))
            }
        }
        for i in 1..<lado {
            let lineas = [vertices[i], vertices.map { $0[i] }]
            for puntos in lineas {
                interior.stroke(Path { $0.addLines(puntos) }, with: .color(tinta.opacity(0.64)), lineWidth: 0.85)
            }
        }
        contexto.fill(marco.path(in: rect), with: .color(tinta))
    }
}
