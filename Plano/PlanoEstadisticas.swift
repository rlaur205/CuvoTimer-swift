import SwiftUI

struct PlanoEstadisticas: View {
    @ObservedObject var vm: RubikViewModel
    @Environment(\.temaApp) private var tema
    private var p: PaletaPlano { tema.paletaPlano }
    private var tiempos: [Tiempo] { vm.sesionActual.tiempos }
    private var categoria: String { vm.sesionActual.categoria }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Estadísticas").font(FuentePlano.titulo(32)).accessibilityAddTraits(.isHeader)
                    Text(vm.sesionActual.nombre).font(TerminalFuente.seminegrita.font(14.5)).foregroundStyle(p.secundario)
                }
                .lineLimit(1)
                Spacer()
                EtiquetaPlano(titulo: categoria, color: p.cian)
            }
            .padding(.horizontal, 16).padding(.top, 12).padding(.bottom, 8)
            if tiempos.isEmpty {
                VStack(spacing: 8) {
                    Text("Aún no hay estadísticas").font(FuentePlano.titulo(22))
                    Text("Registra tu primer tiempo en el cronómetro para ver estadísticas.")
                        .font(FuentePlano.cuerpo(13.5)).foregroundStyle(p.secundario)
                }
                .multilineTextAlignment(.center).frame(maxWidth: .infinity)
                .padding(.horizontal, 24).padding(.vertical, 32).marcoPlano(p)
                .padding(.horizontal, 24).frame(maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 18) {
                        resumen.modifier(EntradaPlano(indice: 0))
                        VStack(spacing: 10) {
                            CotaPlano(titulo: "Promedios actuales")
                            TiemposActualesView(actual: tiempos, categoria: categoria)
                                .placaPlano(p, corte: 11, grosor: 1.6).clipShape(ChaflanPlano(corte: 11))
                                .overlay { ChaflanPlano(corte: 8).strokeBorder(p.bordeSuave).padding(3).allowsHitTesting(false) }
                        }
                        .modifier(EntradaPlano(indice: 1))
                        VStack(spacing: 10) {
                            CotaPlano(titulo: "Récords personales", color: p.amarillo)
                            TiemposPBView(actual: tiempos, categoria: categoria)
                        }
                        .modifier(EntradaPlano(indice: 2))
                        VStack(spacing: 10) {
                            CotaPlano(titulo: "Progreso", color: p.esmeralda)
                            GraficoPlano(tiempos: tiempos)
                        }
                        .modifier(EntradaPlano(indice: 3))
                    }
                    .padding(.horizontal, 16).padding(.top, 6).padding(.bottom, 94)
                }
                .scrollIndicators(.hidden)
            }
        }
    }

    private var resumen: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                MetricaPlano(titulo: "Mejor", valor: mejorTiempo(tiempos: tiempos)?.texto(largo: false, formato: .compacto) ?? "—",
                             color: p.esmeralda, grande: true)
                    .background {
                        Canvas { dibujo, s in
                            for x in stride(from: -s.height, to: s.width, by: 7) {
                                dibujo.lineaPlano(p.esmeralda.opacity(0.16), 1, .init(x: x, y: s.height), .init(x: x + s.height, y: 0))
                            }
                        }
                        .background(p.suave(p.esmeralda)).clipped()
                    }
                MetricaPlano(titulo: "Media", valor: EstiloVisual.promedio(mediaTotal(tiempos: tiempos), formato: .compacto), color: p.cian, grande: true)
            }
            HStack(spacing: 0) {
                MetricaPlano(titulo: "Solves", valor: String(tiempos.count), color: p.amarillo, grande: true)
                MetricaPlano(titulo: "Peor", valor: peorTiempo(tiempos: tiempos)?.texto(largo: true) ?? "—", color: p.coral, grande: true)
            }
        }
        .overlay {
            Rectangle().fill(p.bordeSuave).frame(height: 1)
            Rectangle().fill(p.bordeSuave).frame(width: 1)
            Circle().fill(p.superficie).strokeBorderPlano(p.cian)
        }
        .marcoPlano(p)
    }
}

private extension View {
    func strokeBorderPlano(_ color: Color) -> some View {
        frame(width: 11, height: 11)
            .overlay { Circle().strokeBorder(color, lineWidth: 1.5) }
            .overlay { Circle().fill(color).frame(width: 4, height: 4) }
            .allowsHitTesting(false)
    }
}

struct MetricaPlano: View {
    let titulo: LocalizedStringKey
    let valor: String
    var color: Color? = nil
    var grande = false
    var record = false
    var enlace = false
    @Environment(\.temaApp) private var tema

    var body: some View {
        let p = tema.paletaPlano
        let tinta = valor == "—" ? p.terciario : color ?? p.cian
        HStack(spacing: 8) {
            if !grande && !record { Rectangle().fill(valor == "—" ? p.bordeSuave : tinta).frame(width: 4, height: 36) }
            VStack(alignment: .leading, spacing: grande ? 8 : record ? 9 : 2) {
                HStack(spacing: 5) {
                    if grande { Rectangle().fill(tinta).frame(width: 3, height: 13) }
                    Text(titulo).textCase(.uppercase).font(FuentePlano.titulo(record ? 12.5 : 13)).tracking(0.7)
                    Spacer(minLength: 1)
                    if enlace { Image(systemName: "arrow.up.right").font(.system(size: 9, weight: .bold)) }
                }
                .foregroundStyle(valor == "—" ? p.secundario : tinta)
                Text(valor).font(TerminalFuente.negrita.font(grande ? 33 : 25.5))
                    .foregroundStyle(valor == "—" ? p.terciario : p.texto)
                    .lineLimit(1).minimumScaleFactor(0.50)
            }
        }
        .padding(.horizontal, 13)
        .frame(maxWidth: .infinity, minHeight: grande ? 102 : record ? 84 : 74, alignment: .leading)
        .background {
            if record {
                let sinMarca = valor == "—"
                ChaflanPlano(corte: 10).fill(sinMarca ? p.profunda.opacity(0.65) : p.superficie)
                    .overlay {
                        ChaflanPlano(corte: 10).strokeBorder(
                            sinMarca ? p.bordeSuave : tinta,
                            style: StrokeStyle(lineWidth: sinMarca ? 1.25 : 1.7, dash: sinMarca ? [4, 3] : []))
                    }
            }
        }
        .overlay(alignment: .bottom) {
            if !grande && !record { p.bordeSuave.frame(height: 0.8) }
        }
        .overlay(alignment: .trailing) {
            if !grande && !record { p.bordeSuave.frame(width: 0.8) }
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

private struct GraficoPlano: View {
    let tiempos: [Tiempo]
    @Environment(\.temaApp) private var tema
    @Environment(\.accessibilityReduceMotion) private var reducir
    @State private var avance: CGFloat = 0

    var body: some View {
        let p = tema.paletaPlano
        let puntos = grafica(tiempos: tiempos)
        Group {
            if let primero = puntos.first, let ultimo = puntos.last {
                let valores = puntos.map(\.value)
                let minimo = valores.min() ?? 0
                let maximo = valores.max() ?? 0
                let margen = max(maximo - minimo, 0.5) * 0.1
                let inferior = max(minimo - margen, 0)
                let superior = maximo + margen
                let rango = max(superior - inferior, 0.5)
                let media = valores.reduce(0, +) / Double(valores.count)
                HStack(spacing: 8) {
                    VStack(alignment: .trailing) {
                        Text(verbatim: String(format: "%.1fs", superior))
                        Spacer()
                        Text(verbatim: String(format: "%.1fs", (superior + inferior) / 2))
                        Spacer()
                        Text(verbatim: String(format: "%.1fs", inferior)).foregroundStyle(p.esmeralda)
                    }
                    .font(TerminalFuente.seminegrita.font(11.5)).foregroundStyle(p.secundario)
                    ZStack {
                        Canvas { dibujo, s in
                            func y(_ valor: Double) -> CGFloat { min(s.height, max(0, s.height * (1 - (valor - inferior) / rango))) }
                            for i in 0...4 {
                                let altura = s.height * CGFloat(i) / 4
                                dibujo.lineaPlano(p.borde.opacity(0.20), 0.8, .init(x: 0, y: altura), .init(x: s.width, y: altura))
                            }
                            for i in 0...5 {
                                let x = s.width * CGFloat(i) / 5
                                dibujo.lineaPlano(p.borde.opacity(0.20), 0.8, .init(x: x, y: 0), .init(x: x, y: s.height))
                            }
                            for (valor, color) in [(media, p.amarillo.opacity(0.75)), (minimo, p.esmeralda.opacity(0.65))] {
                                dibujo.stroke(Path { $0.addLines([.init(x: 0, y: y(valor)), .init(x: s.width, y: y(valor))]) },
                                              with: .color(color), style: StrokeStyle(lineWidth: 1, dash: [5, 4]))
                            }
                        }
                        Canvas { grafico, s in
                            func y(_ valor: Double) -> CGFloat { min(s.height, max(0, s.height * (1 - (valor - inferior) / rango))) }
                            let coordenadas = puntos.map { punto in
                                let x = puntos.count == 1 ? s.width / 2 : s.width * CGFloat(punto.indice - primero.indice) / CGFloat(max(1, ultimo.indice - primero.indice))
                                return CGPoint(x: x, y: y(punto.value))
                            }
                            grafico.stroke(Path { $0.addLines(coordenadas) }, with: .color(p.cian), style: StrokeStyle(lineWidth: 2.5, lineCap: .square))
                            if coordenadas.count <= 35 {
                                for (i, pos) in coordenadas.enumerated() {
                                    let valor = valores[i]
                                    let color = valor == minimo ? p.esmeralda : valor == maximo ? p.coral : p.cian
                                    let r: CGFloat = valor == minimo || valor == maximo ? 4.5 : 3.5
                                    grafico.fill(Path {
                                        $0.addLines([.init(x: pos.x, y: pos.y-r), .init(x: pos.x+r, y: pos.y),
                                                     .init(x: pos.x, y: pos.y+r), .init(x: pos.x-r, y: pos.y)])
                                        $0.closeSubpath()
                                    }, with: .color(color))
                                }
                            }
                        }
                        .mask(alignment: .leading) { ReveladoPlano(progreso: reducir ? 1 : avance) }
                    }
                    .padding(.vertical, 4)
                    .accessibilityLabel("Gráfica de progreso")
                }
                .frame(height: 150)
            } else {
                Text("Sin tiempos válidos para mostrar").font(TerminalFuente.media.font(13))
                    .foregroundStyle(p.secundario).frame(maxWidth: .infinity, minHeight: 120)
            }
        }
        .animation(reducir ? nil : .terminalFundido(0.52), value: avance)
        .padding(14).marcoPlano(p, fondo: p.profunda)
        .task(id: puntos.map { [$0.value, Double($0.indice)] }) {
            withTransaction(Transaction(animation: nil)) { avance = 0 }
            await Task.yield()
            guard !Task.isCancelled else { return }
            avance = 1
        }
    }
}


private struct ReveladoPlano: Shape {
    var progreso: CGFloat

    var animatableData: CGFloat {
        get { progreso }
        set { progreso = newValue }
    }

    func path(in rect: CGRect) -> Path {
        Path(CGRect(x: rect.minX, y: rect.minY, width: rect.width * min(1, max(0, progreso)), height: rect.height))
    }
}
