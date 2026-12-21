import SwiftUI

struct DiarioEstadisticas: View {
    @ObservedObject var vm: RubikViewModel
    @Environment(\.temaApp) private var tema

    private var tiempos: [Tiempo] { vm.sesionActual.tiempos }
    private var paleta: PaletaDiario { tema.paletaDiario }

    var body: some View {
        VStack(spacing: 0) {
            CabeceraDiario(titulo: "Estadísticas", subtitulo: Text(vm.sesionActual.nombre), gruesa: true) {
                Text(vm.sesionActual.categoria.uppercased())
                    .font(TerminalFuente.negrita.font(12))
                    .tracking(0.8)
                    .foregroundStyle(paleta.sobre(.bermellon))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(paleta.acento(.bermellon), in: RoundedRectangle(cornerRadius: 6))
                    .background {
                        TramaDiario(color: paleta.acento(.cobalto).opacity(0.5))
                            .clipShape(RoundedRectangle(cornerRadius: 6))
                            .offset(x: 2.5, y: 2.5)
                    }
            }
            if tiempos.isEmpty {
                VStack(spacing: 8) {
                    Text("Aún no hay estadísticas").font(FuenteDiario.negrita.font(21))
                    Text("Registra tu primer tiempo en el cronómetro para ver tu progreso.")
                        .font(FuenteDiario.cursiva.font(14))
                        .foregroundStyle(paleta.secundario)
                }
                .multilineTextAlignment(.center)
                .padding(24)
                .frame(maxWidth: .infinity)
                .recorteDiario(paleta, doble: true)
                .padding(16)
                .frame(maxHeight: .infinity)
                .padding(.bottom, 76)
            } else {
                ScrollView {
                    LazyVStack(spacing: 20) {
                        resumen.modifier(EntradaDiario(indice: 0))
                        VStack(spacing: 12) {
                            EncabezadoSeccionDiario(titulo: "Promedios actuales", tinta: .cobalto)
                            TiemposActualesView(actual: tiempos, categoria: vm.sesionActual.categoria)
                        }
                        .modifier(EntradaDiario(indice: 1))
                        VStack(spacing: 12) {
                            EncabezadoSeccionDiario(titulo: "Récords personales", tinta: .ocre)
                            TiemposPBView(actual: tiempos, categoria: vm.sesionActual.categoria, vmDiario: vm)
                        }
                        .modifier(EntradaDiario(indice: 2))
                        VStack(spacing: 12) {
                            EncabezadoSeccionDiario(titulo: "Progreso", tinta: .bermellon)
                            GraficoProgresoDiario(tiempos: tiempos)
                        }
                        .modifier(EntradaDiario(indice: 3))
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                    .padding(.bottom, 78)
                }
                .scrollIndicators(.hidden)
            }
        }
    }

    private var resumen: some View {
        Grid(horizontalSpacing: 12, verticalSpacing: 12) {
            GridRow {
                DiarioMetrica(titulo: "Solves", valor: String(tiempos.count), tinta: .ocre, resumen: true)
                DiarioMetrica(titulo: "Media", valor: EstiloVisual.promedio(mediaTotal(tiempos: tiempos), formato: .compacto), tinta: .cobalto, resumen: true)
            }
            GridRow {
                DiarioMetrica(titulo: "Mejor", valor: mejorTiempo(tiempos: tiempos)?.texto(largo: false, formato: .compacto) ?? "—", tinta: .esmeralda, resumen: true)
                DiarioMetrica(titulo: "Peor", valor: peorTiempo(tiempos: tiempos)?.texto(largo: true) ?? "—", tinta: .bermellon, resumen: true)
            }
        }
    }
}

struct DiarioMetrica: View {
    let titulo: LocalizedStringKey
    let valor: String
    let tinta: PaletaDiario.Tinta
    var resumen = false
    var enlace = false
    @Environment(\.temaApp) private var tema

    var body: some View {
        let paleta = tema.paletaDiario
        let disponible = valor != "—"
        let banda = paleta.acento(tinta)
        VStack(spacing: resumen ? 0 : 5) {
            Text(titulo)
                .textCase(.uppercase)
                .font(TerminalFuente.negrita.font(12))
                .tracking(0.8)
                .foregroundStyle(resumen ? paleta.sobre(tinta) : disponible ? banda : paleta.secundario)
                .frame(maxWidth: .infinity, minHeight: resumen ? 37 : 0)
                .background {
                    if resumen {
                        banda.overlay(alignment: .bottom) {
                            TramaDiario(color: paleta.sobre(tinta).opacity(0.23)).frame(height: 13)
                        }
                    }
                }
            Text(valor)
                .font(FuenteDiario.negrita.font(resumen ? 38 : 30, relativa: .title))
                .monospacedDigit()
                .minimumScaleFactor(0.55)
                .lineLimit(1)
                .foregroundStyle(!disponible ? paleta.secundario : resumen && (tinta == .esmeralda || tinta == .bermellon) ? banda : paleta.texto)
                .padding(.horizontal, 4)
                .frame(maxWidth: .infinity, minHeight: resumen ? 73 : 33)
        }
        .padding(.vertical, resumen ? 0 : 12)
        .background(disponible || resumen ? paleta.suave(tinta) : paleta.superficie.opacity(0.55), in: RoundedRectangle(cornerRadius: 6))
        .clipShape(RoundedRectangle(cornerRadius: 6))
        .overlay {
            if disponible || resumen {
                RoundedRectangle(cornerRadius: 6).strokeBorder(banda.opacity(0.8))
            } else {
                RoundedRectangle(cornerRadius: 6).strokeBorder(paleta.regla, style: StrokeStyle(lineWidth: 0.7, dash: [2, 3]))
            }
        }
        .overlay(alignment: .top) {
            if !resumen && disponible { banda.frame(height: 5).clipShape(RoundedRectangle(cornerRadius: 6)) }
        }
        .overlay(alignment: .topTrailing) {
            if enlace {
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(paleta.sobre(tinta))
                    .frame(width: 20, height: 20)
                    .background(banda, in: RoundedRectangle(cornerRadius: 4))
                    .padding(7)
                    .accessibilityHidden(true)
            }
        }
        .background {
            if disponible || resumen {
                TramaDiario(color: banda.opacity(0.40))
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                    .offset(x: 2.5, y: 2.5)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

struct EntradaDiario: ViewModifier {
    let indice: Int
    @State private var visible = false
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    @Environment(\.displayScale) private var escala

    func body(content: Content) -> some View {
        content
            .opacity(visible || reducirMovimiento ? 1 : 0)
            .offset(y: visible || reducirMovimiento ? 0 : 18 / escala)
            .task {
                guard !visible && !reducirMovimiento else { return }
                do { try await Task.sleep(for: .milliseconds(min(240, indice * 35))) }
                catch { return }
                withAnimation(.interpolatingSpring(stiffness: 420, damping: 2 * 0.82 * sqrt(420))) { visible = true }
            }
    }
}

private struct GraficoProgresoDiario: View {
    let tiempos: [Tiempo]
    @Environment(\.temaApp) private var tema
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    @Environment(\.displayScale) private var escala
    @State private var avance = 0.0
    @State private var datos: DatosGraficoDiario?

    private struct DatosGraficoDiario {
        let tiempos: [Tiempo]
        let puntos: [Item]
        let promedios: [(Int, Double)]
    }

    var body: some View {
        let paleta = tema.paletaDiario
        let puntos = datos?.tiempos == tiempos ? (datos?.puntos ?? []) : []
        let promedios = datos?.tiempos == tiempos ? (datos?.promedios ?? []) : []
        VStack(spacing: 0) {
            paleta.acento(.bermellon)
                .overlay { TramaDiario(color: paleta.sobre(.bermellon).opacity(0.16), paso: 2.6) }
                .frame(height: 6)

            if let menor = puntos.min(by: { $0.value < $1.value }),
               let mayor = puntos.max(by: { $0.value < $1.value }) {
                let piso = max(0, menor.value - 0.5)
                let techo = max(mayor.value + 0.5, piso + 1)
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 8) {
                        leyenda("SOLVE", tinta: .bermellon)
                        leyenda("AVG", tinta: .cobalto)
                        if !promedios.isEmpty { leyenda("AO5", tinta: .esmeralda) }
                        leyenda("PB", tinta: .ocre)
                    }
                    .fixedSize(horizontal: true, vertical: false)
                    HStack(spacing: 0) {
                        VStack(alignment: .trailing) {
                            etiquetaEje(techo)
                            Spacer()
                            etiquetaEje((piso + techo) / 2)
                            Spacer()
                            etiquetaEje(piso)
                        }
                        .frame(width: 34, alignment: .trailing)
                        .padding(.trailing, 6)
                        TrazadoProgresoDiario(puntos: puntos.map(\.value), promedios: promedios,
                                             piso: piso, techo: techo,
                                             avance: reducirMovimiento ? 1 : avance,
                                             paleta: paleta, escala: escala)
                            .padding(.trailing, 4)
                    }
                    .frame(height: 176)
                }
                .padding(14)
                .task(id: puntos.map(\.value)) {
                    avance = 0
                    guard !reducirMovimiento else { return }
                    withAnimation(.terminalFundido(0.52)) { avance = 1 }
                }
            } else {
                Text("Sin tiempos válidos para mostrar")
                    .font(FuenteDiario.regular.font(13))
                    .foregroundStyle(paleta.secundario)
                    .frame(maxWidth: .infinity, minHeight: 130)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .recorteDiario(paleta, radio: 8)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Progreso de los tiempos de la sesión")
        .task(id: tiempos) {
            let puntos = grafica(tiempos: tiempos)
            let promedios = puntos.enumerated().compactMap { posicion, punto -> (Int, Double)? in
                guard punto.indice >= 5 else { return nil }
                let ventana = Array(tiempos[(punto.indice - 5)..<punto.indice])
                guard case .valor(let valor) = avg(tiempos: ventana, cantidad: 5) else { return nil }
                return (posicion, valor)
            }
            datos = DatosGraficoDiario(tiempos: tiempos, puntos: puntos, promedios: promedios)
        }
    }

    private func leyenda(_ texto: String, tinta: PaletaDiario.Tinta) -> some View {
        let paleta = tema.paletaDiario
        let color = paleta.acento(tinta)
        return HStack(spacing: 5) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text(verbatim: texto).font(TerminalFuente.negrita.font(10)).tracking(0.6)
        }
        .foregroundStyle(color)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(paleta.suave(tinta), in: RoundedRectangle(cornerRadius: 4))
        .overlay { RoundedRectangle(cornerRadius: 4).strokeBorder(color.opacity(0.4), lineWidth: 0.9) }
    }

    private func etiquetaEje(_ valor: Double) -> some View {
        Text(String(format: "%.1f", locale: Locale(identifier: "en_US_POSIX"), valor))
            .font(TerminalFuente.media.font(10))
            .foregroundStyle(tema.paletaDiario.secundario)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
    }
}

private struct TrazadoProgresoDiario: View, Animatable {
    let puntos: [Double]
    let promedios: [(Int, Double)]
    let piso: Double
    let techo: Double
    nonisolated var avance: Double
    let paleta: PaletaDiario
    let escala: CGFloat
    @State private var tamano: CGSize = .zero
    @State private var coordenadas: [CGPoint] = []
    @State private var curvaTiempos = Path()
    @State private var curvaPromedios = Path()

    nonisolated var animatableData: Double {
        get { avance }
        set { avance = newValue }
    }

    var body: some View {
        Canvas { dibujo, espacio in
            guard espacio.height > 8, let mejorValor = puntos.min(),
                  let mejor = puntos.firstIndex(of: mejorValor) else { return }
            let ancho = espacio.width
            let alto = espacio.height
            let borde = 4 / escala

            func altura(_ valor: Double) -> CGFloat {
                min(alto - borde, max(borde, alto - (valor - piso) / (techo - piso) * alto))
            }
            func horizontal(_ y: CGFloat) -> Path {
                Path { ruta in
                    ruta.move(to: CGPoint(x: 0, y: y))
                    ruta.addLine(to: CGPoint(x: ancho, y: y))
                }
            }

            for y in [borde, alto / 2, alto - borde] {
                dibujo.stroke(horizontal(y), with: .color(paleta.regla),
                            style: StrokeStyle(lineWidth: 1, dash: [5 / escala, 7 / escala]))
            }
            let media = puntos.reduce(0, +) / Double(puntos.count)
            dibujo.stroke(horizontal(altura(media)), with: .color(paleta.acento(.cobalto).opacity(0.85)),
                        style: StrokeStyle(lineWidth: 1.6, dash: [10 / escala, 6 / escala]))

            let coords = coordenadas
            let color = paleta.acento(.bermellon)
            let resto = dibujo
            dibujo.clip(to: Path(CGRect(x: 0, y: 0, width: ancho * min(1, max(0, avance)), height: alto)))
            if coords.count >= 2 {
                dibujo.stroke(curvaTiempos, with: .color(color),
                            style: StrokeStyle(lineWidth: 2.6, lineCap: .round, lineJoin: .round))
                if coords.count <= 25 {
                    for posicion in coords {
                        dibujo.fill(circulo(posicion, radio: 4.2), with: .color(paleta.superficie))
                        dibujo.fill(circulo(posicion, radio: 2.5), with: .color(color))
                    }
                }
            }
            if promedios.count >= 2 {
                dibujo.stroke(curvaPromedios, with: .color(paleta.acento(.esmeralda)),
                            style: StrokeStyle(lineWidth: 1.9, lineCap: .round, dash: [8 / escala, 5 / escala]))
            }
            if coords.indices.contains(mejor) && (puntos.count == 1 || avance >= Double(mejor) / Double(puntos.count - 1)) {
                let posicion = coords[mejor]
                resto.fill(circulo(posicion, radio: 7), with: .color(paleta.acento(.ocre)))
                resto.fill(circulo(posicion, radio: 4), with: .color(paleta.superficie))
                resto.fill(circulo(posicion, radio: 2.2), with: .color(color))
            }
        }
        .onGeometryChange(for: CGSize.self) { $0.size } action: { nuevoTamano in
            tamano = nuevoTamano
            prepararCurvas()
        }
        .onChange(of: puntos) { _, _ in prepararCurvas() }
        .onChange(of: promedios.map { [Double($0.0), $0.1] }) { _, _ in prepararCurvas() }
        .onChange(of: escala) { _, _ in prepararCurvas() }
    }

    private func prepararCurvas() {
        let ancho = tamano.width
        let alto = tamano.height
        let borde = 4 / escala
        func punto(_ indice: Int, _ valor: Double) -> CGPoint {
            let x = puntos.count == 1 ? ancho / 2 : ancho * CGFloat(indice) / CGFloat(puntos.count - 1)
            let y = min(alto - borde, max(borde, alto - (valor - piso) / (techo - piso) * alto))
            return CGPoint(x: x, y: y)
        }
        let nuevasCoordenadas = puntos.enumerated().map { punto($0.offset, $0.element) }
        coordenadas = nuevasCoordenadas
        curvaTiempos = curva(nuevasCoordenadas)
        curvaPromedios = curva(promedios.map { punto($0.0, $0.1) })
    }

    private func circulo(_ centro: CGPoint, radio: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: centro.x - radio, y: centro.y - radio,
                               width: radio * 2, height: radio * 2))
    }

    private func curva(_ puntos: [CGPoint]) -> Path {
        Path { ruta in
            guard let origen = puntos.first else { return }
            ruta.move(to: origen)
            for (a, b) in zip(puntos, puntos.dropFirst()) {
                let medio = (a.x + b.x) / 2
                ruta.addCurve(to: b, control1: CGPoint(x: medio, y: a.y), control2: CGPoint(x: medio, y: b.y))
            }
        }
    }
}
