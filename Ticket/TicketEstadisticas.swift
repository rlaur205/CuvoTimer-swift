import SwiftUI

struct TicketEstadisticas<Fuente: FuenteEstadisticasTematicas>: View {
    @ObservedObject var vm: Fuente
    var antesDeProgreso: AnyView? = nil
    @Environment(\.temaApp) private var tema
    @State private var alturaHeroPase: CGFloat = 93
    private var paleta: PaletaTicket { tema.paletaTicket }
    private var tiempos: [Tiempo] { vm.sesionActual.tiempos }

    var body: some View {
        PantallaConCabeceraDesplazable(centrarContenido: tiempos.isEmpty) {
            CabeceraTicket(titulo: "Estadísticas", subtitulo: Text(vm.sesionActual.nombre), margenSuperior: 13) {
                SelloGomaTicket(texto: vm.sesionActual.categoria, tinta: .coral)
            }
        } contenido: {
            if tiempos.isEmpty {
                TarjetaEstadoVacio(diseno: .ticket, contenido: .estadisticas)
                    .padding(.bottom, 72)
            } else {
                LazyVStack(spacing: 16) {
                    pase
                    CorteSeccionTicket(titulo: "Promedios actuales")
                    TiemposActualesView(actual: tiempos, resumen: vm.resumenEstadistico, categoria: vm.sesionActual.categoria)
                        .padding(.horizontal, 6).padding(.top, 12).padding(.bottom, 10)
                        .marcoTicket(paleta, corte: .recibo(doble: true), mordida: 4.5,
                                     franjas: [(.superior(8), paleta.tinta(.indigo))])
                    CorteSeccionTicket(titulo: "Récords personales", tinta: .oro)
                    TiemposPBView(records: vm.recordsEstadisticos, desviacion: vm.resumenEstadistico.desviacion, categoria: vm.sesionActual.categoria)
                    antesDeProgreso
                    CorteSeccionTicket(titulo: "Progreso", tinta: .coral)
                    GraficoTicket(tiempos: tiempos, revision: vm.revisionEstadisticas, paleta: paleta).equatable()
                }
                .padding(.horizontal, 16)
                .padding(.top, 9)
                .padding(.bottom, 78)
            }
        }
        .scrollIndicators(.hidden)
        .animarMovimiento(.estructura, valor: tiempos.isEmpty)
        .task(id: vm.revisionEstadisticas) {
            await vm.cargarRecordsEstadisticos()
        }
    }

    private var pase: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                celda("Solves", String(tiempos.count), Color(red: 0.58, green: 0.77, blue: 0.99), .white)
                Color.white.opacity(0.22).frame(width: 1, height: 58)
                celda("Media", EstiloVisual.promedio(vm.resumenEstadistico.media), .yellow, .white)
            }
            .padding(12)
            .frame(minHeight: 93)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { alturaHeroPase = $0 }
            PerforacionTicket(color: paleta.borde.opacity(0.5))
            HStack(spacing: 0) {
                celda("Mejor", vm.resumenEstadistico.mejor?.texto(largo: true) ?? "—", paleta.tinta(.teal), paleta.tinta(.teal))
                paleta.borde.opacity(0.34).frame(width: 1, height: 56)
                celda("Peor", vm.resumenEstadistico.peor?.texto(largo: true) ?? "—", paleta.acento, paleta.acento)
                PerforacionTicket(color: paleta.borde.opacity(0.5), vertical: true).frame(height: 54)
                CodigoBarrasTicket(color: paleta.texto.opacity(0.75))
                    .frame(width: 58, height: 13).rotationEffect(.degrees(90)).frame(width: 27, height: 58)
            }
            .padding(12)
            .frame(minHeight: 86)
        }
        .marcoTicket(paleta, corte: .lateral(0.52), radio: 14, mordida: 7,
                     franjas: [(.superior(alturaHeroPase), paleta.hero)])
    }

    private func celda(_ titulo: LocalizedStringKey, _ valor: String, _ colorTitulo: Color, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(titulo).textCase(.uppercase).tracking(1).font(FuenteTicket.titulo(14)).foregroundStyle(colorTitulo)
            Text(valor).font(TerminalFuente.negrita.font(31)).foregroundStyle(color).lineLimit(1).minimumScaleFactor(0.46)
                .sustituirContenido(alCambiar: valor)
        }
        .padding(.horizontal, 7)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct SelloGomaTicket: View {
    let texto: String
    let tinta: PaletaTicket.Tinta
    @Environment(\.temaApp) private var tema

    var body: some View {
        let color = tema.paletaTicket.tinta(tinta)
        VStack(spacing: 1) {
            Text(verbatim: "•").font(.system(size: 9))
            Text(texto.uppercased()).font(FuenteTicket.titulo(14)).lineLimit(1).minimumScaleFactor(0.55)
            Text(verbatim: "•").font(.system(size: 9))
        }
        .foregroundStyle(color)
        .padding(4)
        .frame(width: 54, height: 54)
        .overlay { Circle().strokeBorder(color, lineWidth: 1.6) }
        .overlay { Circle().strokeBorder(color.opacity(0.65), lineWidth: 0.8).padding(3) }
        .rotationEffect(.degrees(-12))
    }
}

struct MetricaTicket: View {
    let titulo: LocalizedStringKey
    let valor: String
    var tinta: PaletaTicket.Tinta = .teal
    var record = false
    var enlace = false
    var indiceRecibo = 0
    @Environment(\.temaApp) private var tema

    var body: some View {
        let paleta = tema.paletaTicket
        let disponible = valor != "—"
        let tono = disponible ? paleta.tinta(tinta) : paleta.terciario
        let colorTalon = disponible ? paleta.tinta(tinta) : paleta.talon
        let colorCodigo = disponible ? paleta.sobre(tinta) : paleta.terciario

        Group {
            if record {
                HStack(spacing: 0) {
                    CodigoBarrasTicket(color: colorCodigo.opacity(0.8), barras: 24)
                        .frame(width: 12, height: 30)
                        .frame(width: 28)
                    contenido(paleta, tono: tono, disponible: disponible)
                        .padding(.horizontal, 9)
                }
                .padding(.vertical, 7)
                .background {
                    GeometryReader { geo in
                        let forma = FormaBoleto(radio: 11, mordida: 4.5, corte: .talon(28 / max(geo.size.width, 1)))
                        forma.fill(paleta.sombra).offset(x: 1, y: 2.5)
                        forma.fill(paleta.superficie)
                        FormaBoletoFranja(forma: forma, region: .izquierda(28)).fill(colorTalon)
                        forma.stroke(paleta.borde.opacity(disponible ? 1 : 0.55), lineWidth: 1.1)
                        PerforacionTicket(color: paleta.borde.opacity(0.7), vertical: true)
                            .padding(.vertical, 6.5).offset(x: 27.5)
                    }
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                }
            } else {
                HStack(spacing: 7) {
                    RoundedRectangle(cornerRadius: 2).fill(tono.opacity(disponible ? 1 : 0.35))
                        .frame(width: 4, height: 37)
                        .accessibilityHidden(true)
                    contenido(paleta, tono: tono, disponible: disponible)
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 7)
                .background(indiceRecibo / 2 % 2 == 1 ? paleta.talon.opacity(0.72) : .clear)
                .overlay(alignment: .top) {
                    if indiceRecibo >= 2 { PerforacionTicket(color: paleta.borde.opacity(0.30)) }
                }
                .overlay(alignment: .trailing) {
                    if indiceRecibo.isMultiple(of: 2) {
                        paleta.borde.opacity(0.28).frame(width: 1).padding(.vertical, 6)
                            .allowsHitTesting(false)
                    }
                }
            }
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private func contenido(_ paleta: PaletaTicket, tono: Color, disponible: Bool) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 6) {
                Text(titulo).textCase(.uppercase).font(FuenteTicket.titulo(15))
                    .tracking(0.4)
                    .lineLimit(1).minimumScaleFactor(0.65)
                    .foregroundStyle(disponible ? paleta.texto : paleta.terciario)
                PerforacionTicket(color: tono.opacity(0.42))
                if enlace {
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(tono).frame(width: 19, height: 19)
                        .background(tono.opacity(0.16), in: Circle())
                        .accessibilityHidden(true)
                }
            }
            .frame(minHeight: 20)

            Text(valor)
                .font(TerminalFuente.negrita.font(disponible ? 29 : 23))
                .lineLimit(1).minimumScaleFactor(0.4)
                .foregroundStyle(disponible ? paleta.texto : paleta.terciario)
                .sustituirContenido(alCambiar: valor)
                .frame(maxWidth: .infinity, minHeight: 36, alignment: .leading)
        }
    }
}

private struct GraficoTicket: View, Equatable {
    let tiempos: [Tiempo]
    let revision: Int
    let paleta: PaletaTicket

    nonisolated static func == (lhs: GraficoTicket, rhs: GraficoTicket) -> Bool {
        lhs.revision == rhs.revision && lhs.tiempos.count == rhs.tiempos.count && lhs.paleta.oscura == rhs.paleta.oscura
    }

    var body: some View {
        let hayValidos = tiempos.contains { $0.segundosValidos != nil }
        VStack(alignment: .leading, spacing: 10) {
            if hayValidos {
                TrazoTicket(tiempos: tiempos, revision: revision, paleta: paleta).frame(height: 170)
                CodigoBarrasTicket(color: paleta.texto.opacity(0.65))
                    .frame(width: 245, height: 18)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 4)
            } else {
                Text("Sin tiempos válidos para mostrar").font(FuenteTicket.titulo(18))
                    .frame(maxWidth: .infinity, minHeight: 120)
            }
        }
        .padding(14)
        .marcoTicket(paleta, corte: .recibo(doble: false), radio: 14)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Progreso de los tiempos de la sesión")
    }
}

private struct TrazoTicket: View {
    let tiempos: [Tiempo]
    let revision: Int
    let paleta: PaletaTicket

    private struct ClaveDatos: Equatable {
        let revision: Int
        let cantidad: Int
    }

    private struct Geometria {
        let inferior: Double
        let superior: Double
        let bajo: Double
        let media: Double
        let posiciones: [CGPoint]
        let valores: [Double]
        let linea: Path
    }

    private func preparar(_ clave: ClaveDatos, _ tamano: CGSize) -> Geometria? {
        guard tamano.width > 40, tamano.height > 8 else { return nil }
        var valores: [Double] = []
        var indices: [Int] = []
        valores.reserveCapacity(tiempos.count)
        indices.reserveCapacity(tiempos.count)
        var bajo = Double.infinity
        var alto = -Double.infinity
        var sumaMedia = 0.0
        for (indice, tiempo) in tiempos.enumerated() {
            guard let segundos = tiempo.segundosValidos else { continue }
            valores.append(segundos)
            indices.append(indice + 1)
            if segundos < bajo { bajo = segundos }
            if segundos > alto { alto = segundos }
            sumaMedia += tiempo.tiempo
        }
        guard let primero = indices.first, let ultimo = indices.last else { return nil }
        let media = sumaMedia / Double(valores.count)
        let amplitud = max(0.5, alto - bajo)
        let inferior = max(0, bajo - amplitud * 0.1)
        let superior = alto + amplitud * 0.1
        let rango = max(0.5, superior - inferior)
        let w = tamano.width - 40
        let h = tamano.height - 8
        let divisor = CGFloat(max(1, ultimo - primero))
        var posiciones: [CGPoint] = []
        posiciones.reserveCapacity(valores.count)
        for i in valores.indices {
            let x = valores.count == 1 ? 38 + w / 2 : 38 + w * CGFloat(indices[i] - primero) / divisor
            let y = 4 + h * min(1, max(0, 1 - (valores[i] - inferior) / rango))
            posiciones.append(CGPoint(x: x, y: y))
        }
        return Geometria(inferior: inferior, superior: superior, bajo: bajo, media: media,
                         posiciones: posiciones, valores: valores, linea: Path { $0.addLines(posiciones) })
    }

    var body: some View {
        TrazadoGrafico(datos: ClaveDatos(revision: revision, cantidad: tiempos.count), preparar: preparar) { geometria in
            Canvas { dibujo, tamano in
                guard let geometria else { return }
                let inferior = geometria.inferior
                let superior = geometria.superior
                let rango = max(0.5, superior - inferior)
                let w = tamano.width - 40
                let h = tamano.height - 8
                for i in 0...4 {
                    let y = 4 + CGFloat(i) * h / 4
                    let regla = Path { p in
                        p.move(to: CGPoint(x: 38, y: y))
                        p.addLine(to: CGPoint(x: tamano.width, y: y))
                    }
                    dibujo.stroke(regla, with: .color(paleta.borde.opacity(0.35)), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                    if i.isMultiple(of: 2) {
                        dibujo.draw(Text(verbatim: "\((superior - Double(i) * (superior - inferior) / 4).formatted(.number.precision(.fractionLength(1))))s")
                            .font(TerminalFuente.media.font(10)).foregroundStyle(paleta.secundario), at: CGPoint(x: 0, y: y), anchor: .leading)
                    }
                }
                let yMedia = 4 + h * min(1, max(0, 1 - (geometria.media - inferior) / rango))
                let lineaMedia = Path {
                    $0.move(to: CGPoint(x: 38, y: yMedia))
                    $0.addLine(to: CGPoint(x: tamano.width, y: yMedia))
                }
                dibujo.stroke(lineaMedia, with: .color(paleta.tinta(.oro).opacity(0.85)),
                              style: StrokeStyle(lineWidth: 1.4, dash: [3, 2.2]))
                let posiciones = geometria.posiciones
                var capa = dibujo
                capa.clip(to: Path(CGRect(x: 36, y: 0, width: w + 4, height: tamano.height)))
                capa.stroke(geometria.linea, with: .color(paleta.tinta(.indigo)),
                            style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                if posiciones.count <= 35 {
                    for (indice, punto) in posiciones.enumerated() {
                        let mejor = geometria.valores[indice] == geometria.bajo
                        let ultimo = indice == posiciones.count - 1
                        let tinta: PaletaTicket.Tinta = mejor ? .teal : ultimo ? .coral : .indigo
                        let radio: CGFloat = mejor || ultimo ? 4.2 : 2.8
                        let marco = CGRect(x: punto.x - radio, y: punto.y - radio, width: radio * 2, height: radio * 2)
                        dibujo.fill(Path(ellipseIn: marco.insetBy(dx: -1.5, dy: -1.5)), with: .color(paleta.superficie))
                        dibujo.fill(Path(ellipseIn: marco), with: .color(paleta.tinta(tinta)))
                    }
                }
            }
        }
    }
}
