import SwiftUI
import Charts
import Accessibility

// MARK: - Serie y anclas de dominio para gráficos de progreso (Clásico y Horizonte)

struct SerieProgresoGrafico {
    struct IntervaloAccesible: Identifiable, Equatable {
        let id: Int
        let etiqueta: String
        let valor: String
        let fraccionInicio: CGFloat
        let fraccionAncho: CGFloat
    }

    let puntos: [Item]
    let anclas: [Item]
    let xMin: Int
    let xMax: Int
    let yMin: Double
    let yMax: Double
    let intervalosAccesibles: [IntervaloAccesible]

    init?(tiempos: [Tiempo]) {
        let puntos = grafica(tiempos: tiempos)
        guard let primero = puntos.first, let ultimo = puntos.last else { return nil }
        var minItem = primero
        var maxItem = primero
        for item in puntos.dropFirst() {
            if item.value < minItem.value { minItem = item }
            if item.value > maxItem.value { maxItem = item }
        }
        var anclas: [Item] = []
        anclas.reserveCapacity(4)
        for candidato in [primero, ultimo, minItem, maxItem] {
            if !anclas.contains(where: { $0.indice == candidato.indice }) {
                anclas.append(candidato)
            }
        }
        anclas.sort { $0.indice < $1.indice }
        self.puntos = puntos
        self.anclas = anclas
        self.xMin = primero.indice
        self.xMax = ultimo.indice
        self.yMin = minItem.value
        self.yMax = maxItem.value
        self.intervalosAccesibles = Self.construirIntervalos(puntos: puntos)
    }

    private static func construirIntervalos(puntos: [Item]) -> [IntervaloAccesible] {
        let n = puntos.count
        guard n > 0 else { return [] }
        let grupos = min(10, n)
        var resultado: [IntervaloAccesible] = []
        resultado.reserveCapacity(grupos)
        let ancho = 1.0 / CGFloat(grupos)
        for g in 0..<grupos {
            let lo = (g * n) / grupos
            let hi = ((g + 1) * n) / grupos
            guard lo < hi else { continue }
            var minV = Double.infinity
            var maxV = -Double.infinity
            for i in lo..<hi {
                let v = puntos[i].value
                if v < minV { minV = v }
                if v > maxV { maxV = v }
            }
            let x0 = puntos[lo].indice
            let x1 = puntos[hi - 1].indice
            let etiqueta = x0 == x1
                ? String(localized: "Resolución \(x0)")
                : String(localized: "De \(x0) a \(x1)")
            let valor: String
            let minTxt = minV.formatted(.number.precision(.fractionLength(2)))
            let maxTxt = maxV.formatted(.number.precision(.fractionLength(2)))
            if abs(maxV - minV) < 0.005 {
                valor = String(localized: "\(minTxt) s")
            } else {
                valor = String(localized: "varía entre \(minTxt) y \(maxTxt) s")
            }
            resultado.append(IntervaloAccesible(
                id: g,
                etiqueta: etiqueta,
                valor: valor,
                fraccionInicio: CGFloat(g) * ancho,
                fraccionAncho: ancho
            ))
        }
        return resultado
    }
}

// MARK: - Accesibilidad (Audio Graphs bajo demanda para VoiceOver)

struct DescriptorGraficoProgreso: AXChartDescriptorRepresentable {
    let titulo: String
    let puntos: [Item]
    let xMin: Int
    let xMax: Int
    let yMin: Double
    let yMax: Double
    let incluirCeroEnY: Bool

    func makeChartDescriptor() -> AXChartDescriptor {
        let rangoX = Double(xMin)...Double(max(xMax, xMin + 1))
        let pisoY = incluirCeroEnY ? min(0.0, yMin) : yMin
        let techoY = max(yMax, pisoY + 0.01)
        let ejeX = AXNumericDataAxisDescriptor(
            title: String(localized: "Resolución"),
            range: rangoX,
            gridlinePositions: []
        ) { "\(Int($0.rounded()))" }
        let ejeY = AXNumericDataAxisDescriptor(
            title: String(localized: "Segundos"),
            range: pisoY...techoY,
            gridlinePositions: []
        ) { String(format: "%.2f s", $0) }
        let datos = puntos.map { AXDataPoint(x: Double($0.indice), y: $0.value) }
        let serie = AXDataSeriesDescriptor(name: titulo, isContinuous: true, dataPoints: datos)
        return AXChartDescriptor(
            title: titulo,
            summary: nil,
            xAxis: ejeX,
            yAxis: ejeY,
            additionalAxes: [],
            series: [serie]
        )
    }
}

// MARK: - Capa gráfica exacta en .chartOverlay (Equatable + caché acotada 1 entrada)

struct CapaGraficoProgreso: View, Equatable {
    struct Clave: Equatable {
        let revision: Int
        let cantidad: Int
        let plotFrame: CGRect
        let posMin: CGPoint
        let posMax: CGPoint
        let desdeBasePlot: Bool
        let mostrarArea: Bool
        let tamanoPunto: CGFloat
    }

    struct Geometria {
        let tamano: CGSize
        let area: Path
        let linea: Path
        let posiciones: [CGPoint]
        let diametro: CGFloat
        let minY: CGFloat
        let baseAreaY: CGFloat
    }

    let serie: SerieProgresoGrafico
    let clave: Clave
    let coloresArea: [Color]
    let colorLinea: Color
    let estiloLinea: StrokeStyle
    let colorPunto: Color
    let esquema: ColorScheme

    nonisolated static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.clave == rhs.clave
            && lhs.coloresArea == rhs.coloresArea
            && lhs.colorLinea == rhs.colorLinea
            && lhs.estiloLinea == rhs.estiloLinea
            && lhs.colorPunto == rhs.colorPunto
            && lhs.esquema == rhs.esquema
    }

    private func preparar(_ clave: Clave, _ tamano: CGSize) -> Geometria {
        let items = serie.puntos
        let dxDominio = Double(serie.xMax - serie.xMin)
        let dyDominio = serie.yMax - serie.yMin
        let escalaX = dxDominio != 0 ? Double(clave.posMax.x - clave.posMin.x) / dxDominio : 0
        let escalaY = dyDominio != 0 ? Double(clave.posMax.y - clave.posMin.y) / dyDominio : 0
        let baseX = Double(clave.plotFrame.origin.x + clave.posMin.x)
        let baseY = Double(clave.plotFrame.origin.y + clave.posMin.y)
        let baseAreaY = clave.desdeBasePlot ? clave.plotFrame.maxY : CGFloat(baseY)

        let diametro = 2.0 * sqrt(clave.tamanoPunto / .pi)
        let cantidad = items.count

        var area = Path()
        var linea = Path()
        var posiciones: [CGPoint] = []
        posiciones.reserveCapacity(cantidad)
        var minY = CGFloat.greatestFiniteMagnitude

        for (indice, item) in items.enumerated() {
            let p = CGPoint(
                x: baseX + Double(item.indice - serie.xMin) * escalaX,
                y: baseY + (item.value - serie.yMin) * escalaY
            )
            if p.y < minY { minY = p.y }

            if cantidad >= 2 {
                if indice == 0 {
                    if clave.mostrarArea {
                        area.move(to: CGPoint(x: p.x, y: baseAreaY))
                        area.addLine(to: p)
                    }
                    linea.move(to: p)
                } else {
                    if clave.mostrarArea {
                        area.addLine(to: p)
                    }
                    linea.addLine(to: p)
                }
                if indice == cantidad - 1, clave.mostrarArea {
                    area.addLine(to: CGPoint(x: p.x, y: baseAreaY))
                    area.closeSubpath()
                }
            }

            posiciones.append(p)
        }

        if minY == .greatestFiniteMagnitude {
            minY = baseAreaY
        }

        return Geometria(
            tamano: tamano,
            area: area,
            linea: linea,
            posiciones: posiciones,
            diametro: diametro,
            minY: minY,
            baseAreaY: baseAreaY
        )
    }

    var body: some View {
        let margen: CGFloat = 12
        TrazadoGrafico(datos: clave, preparar: preparar) { geom in
            ZStack(alignment: .topLeading) {
                Canvas { ctx, _ in
                    ctx.translateBy(x: margen, y: margen)
                    if !geom.area.isEmpty {
                        ctx.fill(
                            geom.area,
                            with: .linearGradient(
                                Gradient(colors: coloresArea),
                                startPoint: CGPoint(x: 0, y: geom.minY),
                                endPoint: CGPoint(x: 0, y: max(geom.minY + 1e-4, geom.baseAreaY))
                            )
                        )
                    }
                    if !geom.linea.isEmpty {
                        ctx.stroke(geom.linea, with: .color(colorLinea), style: estiloLinea)
                    }
                    if !geom.posiciones.isEmpty {
                        let d = geom.diametro
                        let r = d * 0.5
                        let circulo = Path(ellipseIn: CGRect(x: -r, y: -r, width: d, height: d))
                        let estilo = GraphicsContext.Shading.color(colorPunto)
                        for p in geom.posiciones {
                            var c = ctx
                            c.translateBy(x: p.x, y: p.y)
                            c.fill(circulo, with: estilo)
                        }
                    }
                }
                .frame(width: geom.tamano.width + margen * 2, height: geom.tamano.height + margen * 2, alignment: .topLeading)
                .drawingGroup()
                .offset(x: -margen, y: -margen)
                .frame(width: geom.tamano.width, height: geom.tamano.height, alignment: .topLeading)
                .allowsHitTesting(false)
                .accessibilityHidden(true)

                let plot = clave.plotFrame
                if plot.width > 0, plot.height > 0 {
                    ZStack(alignment: .topLeading) {
                        ForEach(serie.intervalosAccesibles) { intervalo in
                            Color.clear
                                .frame(width: plot.width * intervalo.fraccionAncho, height: plot.height)
                                .offset(x: plot.minX + plot.width * intervalo.fraccionInicio, y: plot.minY)
                                .accessibilityElement()
                                .accessibilityLabel(intervalo.etiqueta)
                                .accessibilityValue(intervalo.valor)
                        }
                    }
                    .frame(width: geom.tamano.width, height: geom.tamano.height, alignment: .topLeading)
                    .allowsHitTesting(false)
                }
            }
            .frame(width: geom.tamano.width, height: geom.tamano.height, alignment: .topLeading)
        }
    }
}
