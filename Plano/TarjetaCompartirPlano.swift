import SwiftUI

struct TarjetaCompartirPlano<Contenido: View>: View {
    let categoria: String
    let fecha: Date?
    let valor: String
    let paleta: PaletaPlano
    let fuente: FuenteTimerAjuste
    var titulo: String? = nil
    var sello: String? = nil
    var extra: String? = nil
    var colorValor: Color = .white
    @ViewBuilder var contenido: () -> Contenido

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 9) {
                HStack {
                    Label {
                        Text(categoria.uppercased()).lineLimit(1)
                    } icon: {
                        IconoPuzzle(categoria: categoria, size: 15)
                    }
                    .font(FuenteTicket.titulo(12))
                    .foregroundStyle(titulo == nil ? colorPlano(0x081B42) : .white)
                    .padding(.horizontal, 8).frame(height: 28)
                    .background(titulo == nil ? colorPlano(0x6BDBF7) : paleta.cian,
                                in: ChaflanPlano(corte: 6))
                    Spacer()
                    if let fecha {
                        Text(fecha, format: fechaTarjetaIndividual)
                            .font(TerminalFuente.media.font(10)).foregroundStyle(colorPlano(0xB9D7F5))
                    }
                }
                Color.white.opacity(0.22).frame(height: 1)
                if let titulo {
                    Text(titulo.uppercased()).font(FuenteTicket.titulo(15)).foregroundStyle(colorPlano(0xB9D7F5))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                Text(valor).font(fuente == .predeterminado ? TerminalFuente.negrita.font(titulo == nil ? 60 : 58) : fuente.font(tamano: 59))
                    .monospacedDigit().lineLimit(1).minimumScaleFactor(0.48)
                    .foregroundStyle(colorValor)
                    .frame(maxWidth: .infinity, alignment: titulo != nil && sello != nil ? .leading : .center)
                if let sello {
                    HStack(spacing: 7) {
                        Text(sello.uppercased()).font(FuenteTicket.titulo(11))
                        if let extra {
                            Text(verbatim: titulo == nil ? "(\(extra))" : extra)
                                .font(TerminalFuente.media.font(11))
                        }
                    }
                    .foregroundStyle(titulo == nil ? colorPlano(0x152448) : colorValor)
                    .padding(.horizontal, 11).frame(height: 24)
                    .background(titulo == nil ? colorValor : colorValor.opacity(0.22), in: ChaflanPlano(corte: 6))
                    .overlay { ChaflanPlano(corte: 6).strokeBorder(colorValor.opacity(0.7)) }
                }
            }
            .padding(.horizontal, 18).padding(.top, 16)
            .frame(minHeight: titulo == nil && sello == nil ? 176 : 190, alignment: .top)
            .background(paleta.hero)
            contenido()
                .padding(.horizontal, 18).padding(.vertical, 10)
                .frame(maxWidth: .infinity)
            Group {
                if titulo == nil {
                    FirmaTarjetaIndividual(edicion: "Plano Edition", tinta: paleta.texto,
                                            secundario: paleta.secundario, acento: paleta.acento,
                                            fuente: FuenteTicket.titulo(17),
                                            etiqueta: TerminalFuente.media.font(10), forma: AnyShape(ChaflanPlano(corte: 4)))
                } else {
                    HStack {
                        Text("CUVOTIMER · CAD").font(FuenteTicket.titulo(11)).foregroundStyle(paleta.secundario)
                        Spacer()
                        Text("REV 1:1").font(TerminalFuente.negrita.font(10.5)).foregroundStyle(paleta.cian)
                    }
                }
            }
            .padding(.horizontal, 18).frame(height: 42)
            .background(paleta.profunda)
            .overlay(alignment: .top) { paleta.borde.opacity(0.55).frame(height: 1.2) }
        }
        .foregroundStyle(paleta.texto)
        .background(paleta.superficie)
        .clipShape(ChaflanPlano(corte: 14))
        .overlay { ChaflanPlano(corte: 14).strokeBorder(paleta.borde, lineWidth: 1.8) }
        .overlay {
            Canvas { dibujo, s in
                for (i, esquina) in [CGPoint.zero, .init(x: s.width, y: 0), .init(x: 0, y: s.height), .init(x: s.width, y: s.height)].enumerated() {
                    let dx: CGFloat = i.isMultiple(of: 2) ? 1 : -1
                    let dy: CGFloat = i < 2 ? 1 : -1
                    dibujo.lineaPlano(paleta.capas[i], 2.4,
                                      .init(x: esquina.x - 8 * dx, y: esquina.y + 18 * dy),
                                      .init(x: esquina.x - 8 * dx, y: esquina.y),
                                      .init(x: esquina.x + 18 * dx, y: esquina.y - 8 * dy))
                }
            }
        }
        .padding(.horizontal, 24).padding(.vertical, 20)
        .background {
            Canvas { dibujo, s in
                let color = paleta.bordeSuave.opacity(paleta.oscura ? 0.45 : 0.55)
                let mayor = paleta.borde.opacity(paleta.oscura ? 0.22 : 0.20)
                for x in stride(from: CGFloat(0), through: s.width, by: 12) {
                    dibujo.lineaPlano(color, 0.8, .init(x: x, y: 0), .init(x: x, y: s.height))
                }
                for y in stride(from: CGFloat(0), through: s.height, by: 12) {
                    dibujo.lineaPlano(color, 0.8, .init(x: 0, y: y), .init(x: s.width, y: y))
                }
                for x in stride(from: CGFloat(0), through: s.width, by: 60) {
                    dibujo.lineaPlano(mayor, 1.1, .init(x: x, y: 0), .init(x: x, y: s.height))
                    for y in stride(from: CGFloat(0), through: s.height, by: 60) {
                        dibujo.lineaPlano(mayor, 1.1, .init(x: x - 4, y: y), .init(x: x + 4, y: y))
                        dibujo.lineaPlano(mayor, 1.1, .init(x: x, y: y - 4), .init(x: x, y: y + 4))
                    }
                }
            }
            .background(paleta.fondo)
        }
        .environment(\.temaApp, paleta.tema)
    }
}


struct CotaCompartirPlano: View {
    let titulo: LocalizedStringKey
    let paleta: PaletaPlano

    var body: some View {
        HStack(spacing: 8) {
            linea(extremoInicial: true)
            Text(titulo).textCase(.uppercase).font(FuenteTicket.titulo(11.5))
                .foregroundStyle(paleta.acento)
                .padding(.horizontal, 11).frame(height: 20)
                .placaPlano(paleta, fondo: paleta.cian.opacity(0.14), borde: paleta.cian, corte: 4, grosor: 1.2)
            linea(extremoInicial: false)
        }
    }

    private func linea(extremoInicial: Bool) -> some View {
        Canvas { dibujo, s in
            let x = extremoInicial ? 1.0 : max(0, s.width - 1)
            let tinta = paleta.cian.opacity(0.65)
            dibujo.lineaPlano(tinta, 1.2, .init(x: 1, y: 4), .init(x: max(1, s.width - 1), y: 4))
            dibujo.lineaPlano(tinta, 1.2, .init(x: x, y: 0), .init(x: x, y: 8))
        }
        .frame(height: 8)
    }
}
