import SwiftUI

struct GraficoTerminal: View, Equatable {
    let tiempos: [Tiempo]
    let revision: Int
    let paleta: PaletaTerminal
    @Environment(\.displayScale) private var escala
    @State private var cacheSerie = CacheSerie()

    nonisolated static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.revision == rhs.revision
            && lhs.tiempos.count == rhs.tiempos.count
            && lhs.paleta == rhs.paleta
    }

    private final class CacheSerie {
        private var clave: (revision: Int, cantidad: Int)?
        private var serie: Serie?

        func obtener(tiempos: [Tiempo], revision: Int) -> Serie? {
            let nueva = (revision, tiempos.count)
            if let clave, clave == nueva {
                return serie
            }
            let calculada = Serie(tiempos: tiempos)
            clave = nueva
            serie = calculada
            return calculada
        }
    }

    private struct Serie {
        let puntos: [Item]
        let promedio: Double
        let ao5: [(Int, Double)]
        let minimo: Double
        let maximo: Double
        let piso: Double
        let techo: Double
        let mejor: Int

        var primero: Int { puntos[0].indice }
        var ultimo: Int { puntos[puntos.count - 1].indice }
        var rango: Double { max(techo - piso, 0.5) }

        init?(tiempos: [Tiempo]) {
            let puntos = grafica(tiempos: tiempos)
            guard !puntos.isEmpty else { return nil }
            self.puntos = puntos

            var mejorIndice = 0
            var minP = puntos[0].value
            var maxP = puntos[0].value
            var sumaTotal = 0.0
            for i in puntos.indices {
                let valor = puntos[i].value
                sumaTotal += valor
                if valor < minP {
                    minP = valor
                    mejorIndice = i
                }
                if valor > maxP {
                    maxP = valor
                }
            }
            mejor = mejorIndice
            minimo = minP
            maximo = maxP
            promedio = sumaTotal / Double(puntos.count)

            var calculadoAo5: [(Int, Double)] = []
            var minValor = minP
            var maxValor = maxP
            if puntos.count >= 5 {
                calculadoAo5.reserveCapacity(puntos.count)
                for punto in puntos {
                    let indice = punto.indice
                    guard indice >= 5 else { continue }
                    var suma = 0.0
                    var minimoVentana = Double.infinity
                    var maximoVentana = -Double.infinity
                    var cantidadDNF = 0
                    for j in (indice - 5)..<indice {
                        if let segundos = tiempos[j].segundosValidos {
                            suma += segundos
                            if segundos < minimoVentana { minimoVentana = segundos }
                            if segundos > maximoVentana { maximoVentana = segundos }
                        } else {
                            cantidadDNF += 1
                            if cantidadDNF >= 2 { break }
                        }
                    }
                    guard cantidadDNF < 2 else { continue }
                    let sumaRecortada = cantidadDNF == 1 ? (suma - minimoVentana) : (suma - minimoVentana - maximoVentana)
                    let media = sumaRecortada / 3.0
                    calculadoAo5.append((indice, media))
                    if media < minValor { minValor = media }
                    if media > maxValor { maxValor = media }
                }
            }
            ao5 = calculadoAo5
            let margen = max(0.5, maxValor - minValor) * 0.12
            piso = max(0, minValor - margen)
            techo = maxValor + margen
        }
    }

    var body: some View {
        if let serie = cacheSerie.obtener(tiempos: tiempos, revision: revision) {
            VStack(spacing: 8) {
                HStack(spacing: 10) {
                    Text("\(unDecimal(serie.minimo))s – \(unDecimal(serie.maximo))s")
                        .font(TerminalFuente.media.font(10, relativa: .caption2))
                        .foregroundStyle(paleta.secundario)
                    Spacer()
                    Text("─").foregroundStyle(paleta.azul)
                    Text("AVG").foregroundStyle(paleta.oro)
                    if serie.ao5.count >= 2 { Text("Ao5").foregroundStyle(paleta.purpura) }
                }
                .font(TerminalFuente.negrita.font(10, relativa: .caption2))

                HStack(spacing: 8) {
                    VStack(alignment: .trailing) {
                        Text("\(unDecimal(serie.techo))s")
                        Spacer()
                        Text("\(unDecimal(serie.piso + serie.rango / 2))s")
                        Spacer()
                        Text("\(unDecimal(serie.piso))s")
                    }
                    .font(TerminalFuente.seminegrita.font(9.5, relativa: .caption2))
                    .foregroundStyle(paleta.terciario)
                    trazado(serie)
                }
                .frame(height: 172)

                HStack {
                    Text(verbatim: "#\(serie.primero)")
                    Spacer()
                    if serie.ultimo - serie.primero >= 2 {
                        Text(verbatim: "#\((serie.primero + serie.ultimo) / 2)")
                        Spacer()
                    }
                    if serie.ultimo != serie.primero { Text(verbatim: "#\(serie.ultimo)") }
                }
                .font(TerminalFuente.media.font(9.5, relativa: .caption2))
                .foregroundStyle(paleta.terciario)
                .padding(.leading, 34)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .accessibilityLabel("Progreso de los tiempos de la sesión")
        } else {
            Text("Sin tiempos válidos para mostrar")
                .font(TerminalFuente.media.font(12))
                .foregroundStyle(paleta.secundario)
                .frame(maxWidth: .infinity, minHeight: 160)
        }
    }

    private func unDecimal(_ segundos: Double) -> String {
        segundos.formatted(.number.precision(.fractionLength(1)))
    }

    private func trazado(_ serie: Serie) -> some View {
        LienzoGraficoTerminal(
            serie: serie,
            revision: revision,
            cantidad: tiempos.count,
            escala: escala,
            paleta: paleta
        )
        .equatable()
        .accessibilityHidden(true)
    }

    private struct LienzoGraficoTerminal: View, Equatable {
        let serie: Serie
        let revision: Int
        let cantidad: Int
        let escala: CGFloat
        let paleta: PaletaTerminal
        @State private var cache = CacheGeometria()

        nonisolated static func == (lhs: Self, rhs: Self) -> Bool {
            lhs.revision == rhs.revision
                && lhs.cantidad == rhs.cantidad
                && lhs.escala == rhs.escala
                && lhs.paleta == rhs.paleta
        }

        var body: some View {
            Canvas { dibujo, tamano in
                guard let geometria = cache.obtener(
                    revision: revision,
                    cantidad: cantidad,
                    escala: escala,
                    tamano: tamano,
                    serie: serie
                ) else { return }
                dibujo.stroke(geometria.rejillaHorizontal, with: .color(paleta.divisor), lineWidth: 1 / escala)
                dibujo.stroke(geometria.rejillaVertical, with: .color(paleta.divisor.opacity(0.65)), lineWidth: 1 / escala)
                dibujo.stroke(
                    geometria.lineaMedia,
                    with: .color(paleta.oro.opacity(0.8)),
                    style: StrokeStyle(lineWidth: 1.5 / escala, dash: [8 / escala, 6 / escala])
                )
                if let promedios = geometria.promedios {
                    dibujo.stroke(
                        promedios,
                        with: .color(paleta.purpura.opacity(0.9)),
                        style: StrokeStyle(lineWidth: 1.8 / escala, dash: [7 / escala, 5 / escala])
                    )
                }
                if let linea = geometria.linea {
                    dibujo.stroke(linea, with: .color(paleta.azul), lineWidth: 2.2 / escala)
                }
                if !geometria.puntosCortos.isEmpty {
                    let radio = 2.5 / escala
                    let fondo = 3.5 / escala
                    for punto in geometria.puntosCortos {
                        dibujo.fill(Path(CGRect(x: punto.x - fondo, y: punto.y - fondo,
                                                width: fondo * 2, height: fondo * 2)), with: .color(paleta.superficie))
                        dibujo.fill(Path(CGRect(x: punto.x - radio, y: punto.y - radio,
                                                width: radio * 2, height: radio * 2)), with: .color(paleta.azul))
                    }
                }
                dibujo.stroke(geometria.marcoMejor, with: .color(paleta.verde), lineWidth: 1.6 / escala)
            }
        }
    }

    private final class CacheGeometria {
        private var clave: (revision: Int, cantidad: Int, escala: CGFloat, tamano: CGSize)?
        private var geometria: Geometria?

        func obtener(revision: Int, cantidad: Int, escala: CGFloat, tamano: CGSize, serie: Serie) -> Geometria? {
            guard tamano.width > 0, tamano.height > 0 else { return nil }
            let nueva = (revision, cantidad, escala, tamano)
            if let clave, clave == nueva {
                return geometria
            }
            let calculada = GraficoTerminal.preparar(serie, escala: escala, tamano: tamano)
            clave = nueva
            geometria = calculada
            return calculada
        }
    }

    private struct Geometria {
        let rejillaHorizontal: Path
        let rejillaVertical: Path
        let lineaMedia: Path
        let linea: Path?
        let promedios: Path?
        let puntosCortos: [CGPoint]
        let marcoMejor: Path
    }

    private static func preparar(_ serie: Serie, escala: CGFloat, tamano: CGSize) -> Geometria? {
        let rect = CGRect(origin: .zero, size: tamano).insetBy(dx: 6 / escala, dy: 8 / escala)
        guard rect.width > 0, rect.height > 0 else { return nil }

        let primero = serie.primero
        let ultimo = serie.ultimo
        let piso = serie.piso
        let rango = serie.rango

        func coordenada(_ indice: Int, _ valor: Double) -> CGPoint {
            let x = primero == ultimo ? 0.5 : Double(indice - primero) / Double(ultimo - primero)
            let y = min(1, max(0, (valor - piso) / rango))
            return CGPoint(x: rect.minX + x * rect.width, y: rect.maxY - y * rect.height)
        }

        let rejillaHorizontal = Path { trazado in
            for i in 0...4 {
                let y = rect.minY + (CGFloat(i) / 4) * rect.height
                trazado.move(to: CGPoint(x: rect.minX, y: y))
                trazado.addLine(to: CGPoint(x: rect.maxX, y: y))
            }
        }
        let rejillaVertical = Path { trazado in
            for i in 0...4 {
                let x = rect.minX + (CGFloat(i) / 4) * rect.width
                trazado.move(to: CGPoint(x: x, y: rect.minY))
                trazado.addLine(to: CGPoint(x: x, y: rect.maxY))
            }
        }
        let yMedia = coordenada(primero, serie.promedio).y
        let lineaMedia = Path { trazado in
            trazado.move(to: CGPoint(x: rect.minX, y: yMedia))
            trazado.addLine(to: CGPoint(x: rect.maxX, y: yMedia))
        }

        let puntos = serie.puntos.map { coordenada($0.indice, $0.value) }
        let promedios = serie.ao5.map { coordenada($0.0, $0.1) }

        let mejor = puntos[serie.mejor]
        let radioMejor = 5.5 / escala
        let marcoMejor = Path(CGRect(x: mejor.x - radioMejor, y: mejor.y - radioMejor, width: 2 * radioMejor, height: 2 * radioMejor))

        return Geometria(
            rejillaHorizontal: rejillaHorizontal,
            rejillaVertical: rejillaVertical,
            lineaMedia: lineaMedia,
            linea: puntos.count >= 2 ? linea(puntos) : nil,
            promedios: promedios.count >= 2 ? linea(promedios) : nil,
            puntosCortos: puntos.count <= 50 ? puntos : [],
            marcoMejor: marcoMejor
        )
    }

    private static func linea(_ puntos: [CGPoint]) -> Path {
        Path { trazado in
            trazado.move(to: puntos[0])
            for punto in puntos.dropFirst() { trazado.addLine(to: punto) }
        }
    }
}
