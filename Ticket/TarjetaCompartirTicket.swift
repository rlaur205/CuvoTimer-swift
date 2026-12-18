import SwiftUI

struct TarjetaCompartirTicket<Contenido: View>: View {
    let categoria: String
    let fecha: Date
    let valor: String
    let paleta: PaletaTicket
    var tinta: PaletaTicket.Tinta? = nil
    var sello: String? = nil
    var extra: String? = nil
    var promedio = false
    var fuente: FuenteTimerAjuste = .predeterminado
    @ViewBuilder let contenido: () -> Contenido

    var body: some View {
        VStack(spacing: 0) {
            cabecera
            VStack(spacing: 0) {
                contenido().padding(.horizontal, 18).padding(.vertical, 8)
                PerforacionTicket(color: paleta.borde.opacity(0.65)).padding(.horizontal, 15)
                Group {
                    if promedio {
                        HStack {
                            Text(verbatim: "CUVOTIMER · TICKET")
                                .font(FuenteTicket.titulo(11)).foregroundStyle(paleta.secundario)
                            Spacer()
                            CodigoBarrasTicket(color: paleta.texto.opacity(0.8), barras: 24).frame(width: 80, height: 22)
                        }
                    } else {
                        FirmaTarjetaIndividual(edicion: "Ticket Edition", tinta: paleta.texto,
                                                secundario: paleta.secundario, acento: paleta.tinta(.indigo),
                                                fuente: FuenteTicket.titulo(17),
                                                etiqueta: TerminalFuente.media.font(10),
                                                forma: AnyShape(FormaBoleto(mordida: 3, corte: .esquinas)))
                    }
                }
                .padding(.horizontal, 18).frame(height: 55)
                .background(paleta.talon)
            }
        }
        .modifier(RecortePNGTicket(paleta: paleta, hero: promedio || sello != nil ? 196 : 176))
        .padding(.horizontal, 24).padding(.top, 20).padding(.bottom, 18)
        .background { FondoTicket(paleta: paleta) }
        .foregroundStyle(paleta.texto)
        .environment(\.temaApp, paleta.tema)
    }

    private var cabecera: some View {
        VStack(spacing: promedio ? 8 : 6) {
            HStack {
                HStack(spacing: 5) {
                    IconoPuzzle(categoria: categoria, size: 15)
                    Text(categoria.uppercased()).font(FuenteTicket.titulo(12))
                }
                .foregroundStyle(.white).padding(.horizontal, 8).frame(height: 27)
                .background(paleta.acento, in: RoundedRectangle(cornerRadius: 8))
                Spacer()
                Text(fecha, format: fechaTarjetaIndividual)
                    .font(TerminalFuente.media.font(10)).foregroundStyle(.white.opacity(0.82))
                    .lineLimit(1).minimumScaleFactor(0.7)
            }
            Color.white.opacity(0.2).frame(height: 1)
            if promedio, let sello {
                Text(sello.uppercased()).font(FuenteTicket.titulo(15))
                    .foregroundStyle(Color(red: 0.83, green: 0.86, blue: 1))
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                Spacer().frame(height: promedio ? 13 : 7)
            }
            HStack {
                Text(valor)
                    .font(fuente == .predeterminado ? TerminalFuente.negrita.font(promedio ? 58 : 60) :
                        fuente.font(tamano: promedio ? 58 : 60, pesoPredeterminado: .bold))
                    .lineLimit(1).minimumScaleFactor(0.46)
                    .foregroundStyle(tinta == .coral ? Color(red: 1, green: 0.706, blue: 0.75) :
                        tinta == .oro ? Color(red: 1, green: 0.878, blue: 0.541) : tinta == .teal ? .mint : .white)
                    .frame(maxWidth: .infinity, alignment: promedio && extra != nil ? .leading : .center)
                if promedio, let extra {
                    SelloGomaTicket(texto: extra, tinta: .teal)
                }
            }
            if !promedio { insignia }
        }
        .padding(.horizontal, 18).padding(.top, 14)
        .frame(height: promedio || sello != nil ? 196 : 176, alignment: .top)
        .background(paleta.hero)
        .overlay(alignment: .bottom) { PerforacionTicket(color: .white.opacity(0.54)) }
    }

    @ViewBuilder private var insignia: some View {
        if let sello {
            HStack(spacing: 7) {
                Text(sello.uppercased()).font(FuenteTicket.titulo(14)).tracking(0.7)
                if let extra { Text(verbatim: "(\(extra))").font(TerminalFuente.media.font(11)) }
            }
            .foregroundStyle(Color(red: 0.15, green: 0.09, blue: 0.08))
            .padding(.horizontal, 11).frame(height: 24)
            .background(paleta.tinta(tinta ?? .indigo), in: RoundedRectangle(cornerRadius: 6))
        }
    }
}

private struct RecortePNGTicket: ViewModifier {
    let paleta: PaletaTicket
    let hero: CGFloat
    func body(content: Content) -> some View {
        let forma = FormaPNGTicket(alturaHero: hero)
        content.background(paleta.superficie)
            .clipShape(forma)
            .background { forma.fill(paleta.sombra).offset(x: 2, y: 3) }
            .overlay { forma.stroke(paleta.borde, lineWidth: 1.2).allowsHitTesting(false) }
    }
}

private struct FormaPNGTicket: Shape {
    let alturaHero: CGFloat

    func path(in rect: CGRect) -> Path {
        let fraccion = min(0.86, alturaHero / max(1, rect.height))
        return FormaBoleto(radio: 15, mordida: 8, corte: .exportacion(fraccion)).path(in: rect)
    }
}
