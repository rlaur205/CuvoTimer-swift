import SwiftUI

struct ArcadeEstadisticas: View {
    @ObservedObject var vm: RubikViewModel
    @Environment(\.temaApp) private var tema
    private var tiempos: [Tiempo] { vm.sesionActual.tiempos }

    var body: some View {
        let paleta = tema.paletaArcade
        VStack(spacing: 0) {
            CabeceraArcade(titulo: "Estadísticas", subtitulo: Text(vm.sesionActual.nombre)) {
                EtiquetaArcade(titulo: Text(vm.sesionActual.categoria), tinta: .amarillo)
            }
            ScrollView {
                if tiempos.isEmpty {
                    Text("Aún no hay estadísticas")
                        .font(FuenteArcade.pixel(16))
                        .frame(maxWidth: .infinity, minHeight: 140)
                        .marcoArcade(paleta, fondo: paleta.profunda, doble: true)
                        .padding(16)
                } else {
                    LazyVStack(spacing: 18) {
                        resumen.modifier(EntradaDiario(indice: 0))
                        VStack(spacing: 12) {
                            SelloArcade(titulo: "Promedios actuales", tinta: .cian)
                            TiemposActualesView(actual: tiempos, categoria: vm.sesionActual.categoria)
                                .padding(8)
                                .marcoArcade(paleta, fondo: paleta.profunda, paso: 6, doble: true, sombra: CGSize(width: 2, height: 4))
                        }
                        .modifier(EntradaDiario(indice: 1))
                        VStack(spacing: 12) {
                            SelloArcade(titulo: "Récords personales", tinta: .amarillo)
                            TiemposPBView(actual: tiempos, categoria: vm.sesionActual.categoria)
                                .padding(8)
                                .marcoArcade(paleta, fondo: paleta.profunda, borde: paleta.tinta(.amarillo),
                                             paso: 6, doble: true, sombra: CGSize(width: 2, height: 4))
                        }
                        .modifier(EntradaDiario(indice: 2))
                        VStack(spacing: 12) {
                            SelloArcade(titulo: "Progreso", tinta: .rojo)
                            GraficoArcade(tiempos: tiempos)
                        }
                        .modifier(EntradaDiario(indice: 3))
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 7)
                    .padding(.bottom, 78)
                }
            }
            .scrollIndicators(.hidden)
        }
    }

    private var resumen: some View {
        let paleta = tema.paletaArcade
        return Grid(horizontalSpacing: 0, verticalSpacing: 0) {
            GridRow {
                celda("Solves", valor: String(tiempos.count), tinta: .amarillo)
                celda("Media", valor: EstiloVisual.promedio(mediaTotal(tiempos: tiempos), formato: .compacto), tinta: .cian)
            }
            GridRow {
                celda("Mejor", valor: mejorTiempo(tiempos: tiempos)?.texto(largo: false, formato: .compacto) ?? "—", tinta: .verde)
                celda("Peor", valor: peorTiempo(tiempos: tiempos)?.texto(largo: true) ?? "—", tinta: .rojo)
            }
        }
        .padding(14)
        .overlay {
            HStack { Spacer(); paleta.borde.opacity(0.6).frame(width: 1); Spacer() }.padding(15)
            VStack { Spacer(); paleta.borde.opacity(0.6).frame(height: 1); Spacer() }.padding(15)
            paleta.tinta(.amarillo).frame(width: 5, height: 5)
        }
        .marcoArcade(paleta, fondo: paleta.profunda, paso: 6, doble: true, sombra: CGSize(width: 2, height: 4))
    }

    private func celda(_ titulo: LocalizedStringKey, valor: String, tinta: PaletaArcade.Tinta) -> some View {
        let paleta = tema.paletaArcade
        return VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 5) {
                paleta.tinta(tinta).frame(width: 5, height: 5)
                Text(titulo).textCase(.uppercase).font(TerminalFuente.negrita.font(12))
                    .foregroundStyle(paleta.tinta(tinta))
            }
            Text(valor).font(TerminalFuente.negrita.font(33))
                .foregroundStyle(tinta == .amarillo ? paleta.texto : paleta.tinta(tinta))
                .lineLimit(1).minimumScaleFactor(0.52)
        }
        .frame(maxWidth: .infinity, minHeight: 84, alignment: .leading)
        .padding(.horizontal, 6)
    }
}

struct ArcadeMetrica: View {
    static let tintas: [PaletaArcade.Tinta] = [.cian, .amarillo, .magenta, .verde, .naranja, .azul]
    let titulo: LocalizedStringKey
    let valor: String
    var tinta: PaletaArcade.Tinta = .cian
    var enlace = false
    var record = false
    @Environment(\.temaApp) private var tema

    var body: some View {
        let paleta = tema.paletaArcade
        let disponible = valor != "—"
        let color = disponible ? paleta.tinta(tinta) : paleta.secundario.opacity(0.76)
        HStack(spacing: 5) {
            if record && disponible { Text("★").font(.system(size: 12)).foregroundStyle(paleta.tinta(.amarillo)) }
            Text(titulo).textCase(.uppercase)
                .font(TerminalFuente.negrita.font(11))
                .lineLimit(1).minimumScaleFactor(0.6)
                .padding(.horizontal, 6).padding(.vertical, 5)
                .foregroundStyle(color)
                .marcoArcade(paleta, fondo: disponible ? paleta.suave(tinta) : .clear,
                             borde: disponible ? color : paleta.borde.opacity(0.35),
                             paso: 2.8, escalones: false, grosor: disponible ? 1.4 : 1)
            Canvas { dibujo, espacio in
                for x in stride(from: CGFloat(1), to: espacio.width - 2, by: 5.5) {
                    dibujo.fill(Path(CGRect(x: x, y: 0, width: 2, height: 2)), with: .color(color.opacity(disponible ? 0.45 : 0.32)))
                }
            }.frame(height: 2)
            Text(valor).font(TerminalFuente.negrita.font(disponible ? 23 : 18)).lineLimit(1).minimumScaleFactor(0.6)
                .foregroundStyle(disponible ? paleta.texto : color)
                .fixedSize(horizontal: true, vertical: false)
            if enlace {
                GlifoTerminal(sistema: "arrow.up.right", tamano: 9)
                    .foregroundStyle(paleta.sobre(tinta)).frame(width: 17, height: 17)
                    .background(FormaArcade(paso: 2, dobleEscalon: false).fill(color))
                    .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, 8)
        .frame(minHeight: 53)
        .overlay(alignment: .bottom) { paleta.borde.opacity(0.25).frame(height: 1) }
        .accessibilityElement(children: .combine)
    }
}

struct PulsacionMetricaArcade: ButtonStyle {
    var escala: CGFloat = 0.97
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .contentShape(Rectangle())
            .scaleEffect(configuration.isPressed && !reducirMovimiento ? escala : 1)
            .animation(reducirMovimiento ? nil : .terminalResorteRapido, value: configuration.isPressed)
    }
}

private struct GraficoArcade: View {
    let tiempos: [Tiempo]
    @Environment(\.temaApp) private var tema
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    @State private var avance = 0.0

    var body: some View {
        let paleta = tema.paletaArcade
        let puntos = grafica(tiempos: tiempos)
        Group {
            if let minimo = puntos.map(\.value).min(), let maximo = puntos.map(\.value).max() {
                let span = max(maximo - minimo, 0.5)
                let inferior = max(0, minimo - span * 0.1)
                let superior = maximo + span * 0.1
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 6) {
                        VStack(alignment: .trailing) {
                            eje(superior)
                            Spacer()
                            eje((superior + inferior) / 2)
                            Spacer()
                            eje(inferior)
                        }
                        .frame(width: 37)
                        TrazoArcade(puntos: puntos, media: tiempos.filter { $0.penalizacion != .dnf }.reduce(0) { $0 + $1.tiempo } / Double(puntos.count),
                                    inferior: inferior, superior: superior, avance: reducirMovimiento ? 1 : avance, paleta: paleta)
                    }.frame(height: 175)
                    HStack(spacing: 8) {
                        leyenda("Mejor: \(minimo.formatted(.number.precision(.fractionLength(1))))s", tinta: .verde)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        leyenda("Ao5: \(EstiloVisual.promedio(avg(tiempos: tiempos, cantidad: 5), formato: .compacto))", tinta: .amarillo)
                    }
                }
                .padding(14)
                .task(id: puntos.map { [$0.value, Double($0.indice)] }) {
                    avance = 0
                    if !reducirMovimiento { withAnimation(.terminalFundido(0.55)) { avance = 1 } }
                }
            } else {
                Text("Sin tiempos válidos para mostrar").font(FuenteArcade.pixel(12))
                    .foregroundStyle(paleta.secundario).frame(maxWidth: .infinity, minHeight: 180)
            }
        }
        .marcoArcade(paleta, fondo: paleta.profunda, paso: 6, doble: true, sombra: CGSize(width: 2, height: 4))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Progreso de los tiempos de la sesión")
    }

    private func eje(_ valor: Double) -> some View {
        Text(verbatim: "\(valor.formatted(.number.precision(.fractionLength(1))))s")
            .font(TerminalFuente.negrita.font(11))
            .foregroundStyle(tema.paletaArcade.secundario)
            .lineLimit(1).minimumScaleFactor(0.55)
    }

    private func leyenda(_ texto: LocalizedStringKey, tinta: PaletaArcade.Tinta) -> some View {
        let color = tema.paletaArcade.tinta(tinta)
        return HStack(spacing: 6) {
            color.frame(width: 8, height: 8)
            Text(texto).font(TerminalFuente.negrita.font(12)).lineLimit(1)
        }
        .foregroundStyle(color)
    }
}

private struct TrazoArcade: View, Animatable {
    let puntos: [Item]
    let media: Double
    let inferior: Double
    let superior: Double
    nonisolated var avance: Double
    let paleta: PaletaArcade
    nonisolated var animatableData: Double {
        get { avance }
        set { avance = newValue }
    }

    var body: some View {
        Canvas { dibujo, size in
            guard let primero = puntos.first, let ultimo = puntos.last else { return }
            let rango = max(superior - inferior, 0.5)
            func altura(_ valor: Double) -> CGFloat { size.height - (valor - inferior) / rango * size.height }
            func horizontal(_ y: CGFloat) -> Path {
                Path { ruta in
                    ruta.move(to: CGPoint(x: 0, y: y))
                    ruta.addLine(to: CGPoint(x: size.width, y: y))
                }
            }
            for i in 0...4 {
                dibujo.stroke(horizontal(size.height * CGFloat(i) / 4), with: .color(paleta.borde.opacity(0.28)),
                              style: StrokeStyle(lineWidth: 1, dash: [2, 2]))
            }
            dibujo.stroke(horizontal(min(size.height, max(0, altura(media)))), with: .color(paleta.tinta(.amarillo).opacity(0.8)),
                          style: StrokeStyle(lineWidth: 1.5, dash: [3, 2.2]))
            let coords = puntos.map { item in
                CGPoint(x: puntos.count == 1 ? size.width / 2 : size.width * CGFloat(item.indice - primero.indice) / CGFloat(max(ultimo.indice - primero.indice, 1)),
                        y: min(size.height - 4, max(4, altura(item.value))))
            }
            let camino = Path { $0.addLines(coords) }
            let cian = paleta.tinta(.cian)
            let revelado = size.width * min(1, max(0, avance))
            var trazo = dibujo
            trazo.clip(to: Path(CGRect(x: 0, y: 0, width: revelado, height: size.height)))
            trazo.stroke(camino, with: .color(cian.opacity(0.22)), style: StrokeStyle(lineWidth: 7, lineCap: .square))
            trazo.stroke(camino, with: .color(cian), style: StrokeStyle(lineWidth: 2.6, lineCap: .square))
            guard coords.count <= 40 else { return }
            let minimo = puntos.map(\.value).min() ?? 0
            for (item, posicion) in zip(puntos, coords) where posicion.x <= revelado + 0.75 {
                let mejor = item.value <= minimo + 0.000001
                let lado: CGFloat = mejor ? 7.5 : 5.5
                let cuadro = CGRect(x: posicion.x - lado/2, y: posicion.y - lado/2, width: lado, height: lado)
                dibujo.fill(Path(cuadro.insetBy(dx: -1, dy: -1)), with: .color(paleta.sombra))
                dibujo.fill(Path(cuadro), with: .color(paleta.tinta(mejor ? .verde : .amarillo)))
            }
        }
    }
}
