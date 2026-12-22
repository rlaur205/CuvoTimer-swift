import SwiftUI

struct TicketEstadisticas: View {
    @ObservedObject var vm: RubikViewModel
    @Environment(\.temaApp) private var tema
    private var paleta: PaletaTicket { tema.paletaTicket }
    private var tiempos: [Tiempo] { vm.sesionActual.tiempos }

    var body: some View {
        PantallaConCabeceraDesplazable(centrarContenido: tiempos.isEmpty) {
            CabeceraTicket(titulo: "Estadísticas", subtitulo: Text(vm.sesionActual.nombre)) {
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
                    TiemposActualesView(vm: vm, categoria: vm.sesionActual.categoria)
                        .padding(.horizontal, 7).padding(.vertical, 9)
                        .marcoTicket(paleta, corte: .recibo(doble: true))
                    CorteSeccionTicket(titulo: "Récords personales", tinta: .oro)
                    TiemposPBView(vm: vm, categoria: vm.sesionActual.categoria)
                    CorteSeccionTicket(titulo: "Progreso", tinta: .coral)
                    GraficoTicket(tiempos: tiempos)
                }
                .padding(.horizontal, 16)
                .padding(.top, 5)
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
                celda("Mejor", vm.resumenEstadistico.mejor?.texto(largo: false, formato: .compacto) ?? "—", Color(red: 0.58, green: 0.77, blue: 0.99), .green)
                Color.white.opacity(0.22).frame(width: 1, height: 58)
                celda("Media", EstiloVisual.promedio(vm.resumenEstadistico.media, formato: .compacto), .yellow, .white)
            }
            .padding(12)
            .frame(minHeight: 93)
            .background(paleta.hero)
            PerforacionTicket(color: paleta.borde.opacity(0.5))
            HStack(spacing: 0) {
                celda("Solves", String(tiempos.count), paleta.tinta(.oro), paleta.texto)
                paleta.borde.opacity(0.34).frame(width: 1, height: 56)
                celda("Peor", vm.resumenEstadistico.peor?.texto(largo: true) ?? "—", paleta.acento, paleta.acento)
                PerforacionTicket(color: paleta.borde.opacity(0.5), vertical: true).frame(height: 54)
                CodigoBarrasTicket(color: paleta.texto.opacity(0.75))
                    .frame(width: 58, height: 13).rotationEffect(.degrees(90)).frame(width: 27, height: 58)
            }
            .padding(12)
            .frame(minHeight: 86)
        }
        .marcoTicket(paleta, corte: .lateral(0.52), radio: 14, mordida: 7)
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
    @Environment(\.temaApp) private var tema

    var body: some View {
        let paleta = tema.paletaTicket
        let habilitado = valor != "—"
        let tono = habilitado ? paleta.tinta(tinta) : paleta.terciario
        let colorValor = habilitado ? paleta.texto : paleta.terciario
        HStack(spacing: 6) {
            if record {
                Text(titulo).textCase(.uppercase).font(FuenteTicket.titulo(14))
                    .foregroundStyle(habilitado ? paleta.sobre(tinta) : paleta.terciario)
                    .frame(width: 61, height: 54)
                    .background(habilitado ? tono : paleta.talon)
            } else {
                RoundedRectangle(cornerRadius: 2).fill(tono.opacity(habilitado ? 1 : 0.35)).frame(width: 4, height: 24)
                Text(titulo).textCase(.uppercase).font(FuenteTicket.titulo(15)).lineLimit(1)
                    .foregroundStyle(habilitado ? paleta.texto : paleta.terciario)
                PerforacionTicket(color: tono.opacity(0.42))
            }
            Text(valor).font(TerminalFuente.negrita.font(25)).foregroundStyle(colorValor)
                .lineLimit(1).minimumScaleFactor(0.53)
                .frame(maxWidth: record ? .infinity : nil, alignment: .trailing)
            if enlace {
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(tono).frame(width: 18, height: 18)
                    .background(paleta.suave(tinta), in: Circle()).accessibilityHidden(true)
            }
        }
        .padding(.leading, record ? 0 : 7)
        .padding(.trailing, 6)
        .frame(maxWidth: .infinity, minHeight: record ? 54 : 57, alignment: .leading)
        .background(record ? .clear : paleta.talon.opacity(habilitado ? 0 : 0.7))
        .overlay(alignment: .bottom) {
            if !record { PerforacionTicket(color: paleta.borde.opacity(0.35)) }
        }
        .background {
            if record { Color.clear.marcoTicket(paleta, corte: .talon(0.35)) }
        }
        .clipShape(record ? FormaBoleto(corte: .talon(0.35)) : FormaBoleto(radio: 0))
        .accessibilityElement(children: .combine)
    }
}

private struct GraficoTicket: View {
    let tiempos: [Tiempo]
    @Environment(\.temaApp) private var tema

    var body: some View {
        let paleta = tema.paletaTicket
        let puntos = grafica(tiempos: tiempos)
        VStack(alignment: .leading, spacing: 10) {
            if !puntos.isEmpty {
                let media = tiempos.filter { $0.penalizacion != .dnf }.reduce(0) { $0 + $1.tiempo } / Double(puntos.count)
                TrazoTicket(puntos: puntos, media: media, paleta: paleta).frame(height: 170)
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
    let puntos: [Item]
    let media: Double
    let paleta: PaletaTicket

    private struct Geometria {
        let inferior: Double
        let superior: Double
        let bajo: Double
        let posiciones: [CGPoint]
        let linea: Path
    }

    private func preparar(_ puntos: [Item], _ tamano: CGSize) -> Geometria? {
        guard let primero = puntos.first, let ultimo = puntos.last,
              let bajo = puntos.min(by: { $0.value < $1.value })?.value,
              let alto = puntos.max(by: { $0.value < $1.value })?.value else { return nil }
        let amplitud = max(0.5, alto - bajo)
        let inferior = max(0, bajo - amplitud * 0.1)
        let superior = alto + amplitud * 0.1
        let rango = max(0.5, superior - inferior)
        let w = tamano.width - 40
        let h = tamano.height - 8
        let posiciones = puntos.map { punto in
            CGPoint(x: puntos.count == 1 ? 38 + w / 2 : 38 + w * CGFloat(punto.indice - primero.indice) / CGFloat(max(1, ultimo.indice - primero.indice)),
                    y: 4 + h * min(1, max(0, 1 - (punto.value - inferior) / rango)))
        }
        return Geometria(inferior: inferior, superior: superior, bajo: bajo, posiciones: posiciones,
                         linea: Path { $0.addLines(posiciones) })
    }

    var body: some View {
        TrazadoGrafico(datos: puntos, preparar: preparar) { geometria in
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
                let yMedia = 4 + h * min(1, max(0, 1 - (media - inferior) / rango))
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
                        let mejor = puntos[indice].value == geometria.bajo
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
