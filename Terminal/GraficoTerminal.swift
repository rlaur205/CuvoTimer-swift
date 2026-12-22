import SwiftUI

struct GraficoTerminal: View {
    let tiempos: [Tiempo]
    @Environment(\.temaApp) private var tema
    @Environment(\.displayScale) private var escala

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
            guard let menor = puntos.indices.min(by: { puntos[$0].value < puntos[$1].value }),
                  let mayor = puntos.indices.max(by: { puntos[$0].value < puntos[$1].value }) else { return nil }
            self.puntos = puntos
            mejor = menor
            minimo = puntos[menor].value
            maximo = puntos[mayor].value
            promedio = puntos.reduce(0) { $0 + $1.value } / Double(puntos.count)
            ao5 = puntos.count < 5 ? [] : puntos.compactMap { punto in
                let indice = punto.indice
                let ventana = Array(tiempos.prefix(indice).suffix(5))
                guard case .valor(let media) = avg(tiempos: ventana, cantidad: 5) else { return nil }
                return (indice, media)
            }
            let minValor = min(minimo, ao5.map(\.1).min() ?? minimo)
            let maxValor = max(maximo, ao5.map(\.1).max() ?? maximo)
            let margen = max(0.5, maxValor - minValor) * 0.12
            piso = max(0, minValor - margen)
            techo = maxValor + margen
        }
    }

    var body: some View {
        let paleta = tema.paletaTerminal
        if let serie = Serie(tiempos: tiempos) {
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
                    trazado(serie, paleta: paleta)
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

    private func trazado(_ serie: Serie, paleta: PaletaTerminal) -> some View {
        TrazadoGrafico(datos: DatosTrazado(tiempos: tiempos, escala: escala), preparar: { _, tamano in
            preparar(serie, tamano: tamano)
        }) { geometria in
            Canvas { dibujo, _ in
                guard let geometria else { return }
                let rect = geometria.rect

                for i in 0...4 {
                    let proporcion = CGFloat(i) / 4
                    let y = rect.minY + proporcion * rect.height
                    let x = rect.minX + proporcion * rect.width
                    dibujo.stroke(
                        Path { $0.move(to: CGPoint(x: rect.minX, y: y)); $0.addLine(to: CGPoint(x: rect.maxX, y: y)) },
                        with: .color(paleta.divisor), lineWidth: 1 / escala
                    )
                    dibujo.stroke(
                        Path { $0.move(to: CGPoint(x: x, y: rect.minY)); $0.addLine(to: CGPoint(x: x, y: rect.maxY)) },
                        with: .color(paleta.divisor.opacity(0.65)), lineWidth: 1 / escala
                    )
                }
                dibujo.stroke(Path {
                    $0.move(to: CGPoint(x: rect.minX, y: geometria.yMedia))
                    $0.addLine(to: CGPoint(x: rect.maxX, y: geometria.yMedia))
                }, with: .color(paleta.oro.opacity(0.8)), style: StrokeStyle(lineWidth: 1.5 / escala, dash: [8 / escala, 6 / escala]))

                let puntos = geometria.puntos
                if let promedios = geometria.promedios {
                    dibujo.stroke(promedios, with: .color(paleta.purpura.opacity(0.9)),
                                  style: StrokeStyle(lineWidth: 1.8 / escala, dash: [7 / escala, 5 / escala]))
                }
                if let linea = geometria.linea {
                    dibujo.stroke(linea, with: .color(paleta.azul), lineWidth: 2.2 / escala)
                }
                if puntos.count <= 50 {
                    for punto in puntos {
                        let radio = 2.5 / escala
                        let fondo = 3.5 / escala
                        dibujo.fill(Path(CGRect(x: punto.x - fondo, y: punto.y - fondo,
                                                width: fondo * 2, height: fondo * 2)), with: .color(paleta.superficie))
                        dibujo.fill(Path(CGRect(x: punto.x - radio, y: punto.y - radio,
                                                width: radio * 2, height: radio * 2)), with: .color(paleta.azul))
                    }
                }
                let mejor = puntos[serie.mejor]
                let radio = 5.5 / escala
                dibujo.stroke(Path(CGRect(x: mejor.x - radio, y: mejor.y - radio, width: 2 * radio, height: 2 * radio)),
                              with: .color(paleta.verde), lineWidth: 1.6 / escala)
            }
        }
        .accessibilityHidden(true)
    }

    private struct DatosTrazado: Equatable {
        let tiempos: [Tiempo]
        let escala: CGFloat
    }

    private struct Geometria {
        let rect: CGRect
        let yMedia: CGFloat
        let puntos: [CGPoint]
        let linea: Path?
        let promedios: Path?
    }

    private func preparar(_ serie: Serie, tamano: CGSize) -> Geometria? {
        let rect = CGRect(origin: .zero, size: tamano).insetBy(dx: 6 / escala, dy: 8 / escala)
        guard rect.width > 0, rect.height > 0 else { return nil }

        func coordenada(_ indice: Int, _ valor: Double) -> CGPoint {
            let x = serie.primero == serie.ultimo ? 0.5 : Double(indice - serie.primero) / Double(serie.ultimo - serie.primero)
            let y = min(1, max(0, (valor - serie.piso) / serie.rango))
            return CGPoint(x: rect.minX + x * rect.width, y: rect.maxY - y * rect.height)
        }

        let puntos = serie.puntos.map { coordenada($0.indice, $0.value) }
        let promedios = serie.ao5.map { coordenada($0.0, $0.1) }
        return Geometria(rect: rect, yMedia: coordenada(serie.primero, serie.promedio).y,
                         puntos: puntos, linea: puntos.count >= 2 ? linea(puntos) : nil,
                         promedios: promedios.count >= 2 ? linea(promedios) : nil)
    }

    private func linea(_ puntos: [CGPoint]) -> Path {
        Path { trazado in
            trazado.move(to: puntos[0])
            for punto in puntos.dropFirst() { trazado.addLine(to: punto) }
        }
    }
}
