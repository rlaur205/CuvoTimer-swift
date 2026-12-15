import SwiftUI

struct TarjetaCompartirTerminal<Detalle: View>: View {
    let categoria: String
    let fecha: Date
    let valor: String
    let paleta: PaletaTerminal
    var acentoResultado: Color? = nil
    var sello: String? = nil
    var datoSello: String? = nil
    var fuenteTimer: FuenteTimerAjuste = .predeterminado
    var esPromedio = false
    @ViewBuilder var detalle: () -> Detalle

    var body: some View {
        VStack(spacing: 0) {
            cabecera
            ZStack {
                Text(valor)
                    .font(fuenteTimer.fuenteTerminal(tamano: 64, pesoPredeterminado: .bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .monospacedDigit()
                    .foregroundStyle(acentoResultado ?? paleta.texto)
                    .offset(y: esPromedio ? 16 : sello == nil ? 0 : -13)
                if let sello {
                    HStack(spacing: 8) {
                        Text(sello)
                            .font(TerminalFuente.negrita.font(11.5))
                        if let datoSello {
                            if esPromedio {
                                Image(systemName: "star.fill")
                                    .font(.system(size: 8.5))
                            }
                            Text(datoSello)
                                .font(TerminalFuente.media.font(11.5))
                                .foregroundStyle(esPromedio ? (acentoResultado ?? paleta.azul) : paleta.secundario)
                        }
                    }
                    .foregroundStyle(acentoResultado ?? paleta.azul)
                    .padding(.horizontal, esPromedio ? 11 : 9)
                    .frame(height: 24)
                    .background(esPromedio ? paleta.superficie : (acentoResultado ?? paleta.azul).opacity(0.14))
                    .overlay { Rectangle().strokeBorder((acentoResultado ?? paleta.azul).opacity(0.65), lineWidth: 1) }
                    .offset(y: esPromedio ? -44 : 36)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: esPromedio ? 152 : sello == nil ? 128 : 148)
            .padding(.horizontal, 24)

            detalle()
                .padding(.horizontal, 24)
                .padding(.top, esPromedio ? 14 : 16)
                .padding(.bottom, 18)

            Text("CuvoTimer")
                .font(TerminalFuente.negrita.font(12.5))
                .foregroundStyle(paleta.azul)
                .padding(.horizontal, 24)
                .frame(maxWidth: .infinity, minHeight: 46, alignment: .leading)
                .background(paleta.superficie)
                .overlay(alignment: .top) { paleta.borde.frame(height: 1) }
        }
        .background(paleta.fondo)
        .foregroundStyle(paleta.texto)
        .overlay { Rectangle().strokeBorder(paleta.borde, lineWidth: 1) }
        .environment(\.temaApp, paleta.tema)
    }

    private var cabecera: some View {
        HStack(spacing: 0) {
            HStack(spacing: 6) {
                IconoPuzzle(categoria: categoria, size: 16, multiplicadorTrazo: 1.2)
                Text(categoria)
                    .font(TerminalFuente.negrita.font(12.5))
                    .lineLimit(1)
            }
            .foregroundStyle(paleta.oro)
            .padding(.leading, 12)
            .padding(.trailing, 12)
            .frame(height: 44)
            .background(paleta.fondo)
            .overlay(alignment: .top) { paleta.azul.frame(height: 2.5) }
            .overlay(alignment: .trailing) { paleta.borde.frame(width: 1) }
            Spacer(minLength: 12)
            Text(fecha, format: .dateTime.year().month(.abbreviated).day().hour().minute())
                .font(TerminalFuente.media.font(11))
                .foregroundStyle(paleta.secundario)
                .padding(.trailing, 24)
        }
        .background(paleta.superficie)
        .overlay(alignment: .bottom) { paleta.borde.frame(height: 1) }
    }
}

struct ScrambleTarjetaTerminal: View {
    let mezcla: String
    let categoria: String
    let diagrama: UIImage?
    let tamano: CGFloat
    let paleta: PaletaTerminal

    var body: some View {
        if !mezcla.isEmpty {
            VStack(spacing: 0) {
                EncabezadoPanelTerminal(titulo: "Scramble", acento: paleta.azul)
                dibujo
                Text(mezcla)
                    .font(TerminalFuente.media.font(tamano))
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 14)
                    .padding(.top, 12)
                    .padding(.bottom, 26)
            }
            .panelTerminal(paleta)
        }
    }

    @ViewBuilder
    private var dibujo: some View {
        let borde = Color(red: 31 / 255, green: 36 / 255, blue: 45 / 255)
        if let cubo = CuboDiagramaTerminal(categoria: categoria, scramble: mezcla) {
            marcoDiagrama { DibujoCuboTarjetaTerminal(cubo: cubo, oscura: paleta.oscura) }
        } else if categoria == "Pyraminx", let pyraminx = DibujoPyraminxTarjetaTerminal(scramble: mezcla, borde: borde) {
            marcoDiagrama { pyraminx }
        } else if categoria == "Square 1", let square1 = DibujoSquare1TarjetaTerminal(scramble: mezcla, borde: borde) {
            marcoDiagrama { square1 }
        } else if categoria == "Skewb", let skewb = SkewbDiagramaTerminal(scramble: mezcla) {
            marcoDiagrama { DibujoSkewbTerminal(skewb: skewb, borde: borde).environment(\.displayScale, 1) }
        } else if categoria == "Megaminx", let megaminx = MegaminxDiagramaTerminal(scramble: mezcla) {
            marcoDiagrama { DibujoMegaminxTerminal(megaminx: megaminx, borde: borde).environment(\.displayScale, 1) }
        } else if categoria == "FTO", let fto = FTODiagramaTerminal(scramble: mezcla) {
            marcoDiagrama { DibujoFTOTerminal(fto: fto, borde: borde) }
        } else if let diagrama {
            marcoDiagrama { Image(uiImage: diagrama).resizable().scaledToFit() }
        }
    }

    private func marcoDiagrama<Contenido: View>(@ViewBuilder _ contenido: () -> Contenido) -> some View {
        VStack(spacing: 0) {
            contenido()
                .frame(width: 220, height: 156)
                .padding(.top, 10)
                .padding(.bottom, 15)
            paleta.divisor.frame(height: 1)
        }
    }
}

struct FilasTarjetaTerminal: View {
    let filas: [FilaTarjetaCompartida]
    let paleta: PaletaTerminal

    var body: some View {
        VStack(spacing: 0) {
            EncabezadoPanelTerminal(titulo: "Tiempos", acento: paleta.oro)
            ForEach(filas, id: \.numero) { fila in
                HStack {
                    let color = fila.dnf || fila.peor ? paleta.rojo : fila.mejor ? paleta.verde : fila.penalizada ? paleta.oro : paleta.texto
                    Text(verbatim: "#\(fila.numero)")
                        .font(TerminalFuente.media.font(11.5))
                        .foregroundStyle(paleta.secundario)
                        .frame(width: 32, alignment: .leading)
                    Text(fila.valor)
                        .font(TerminalFuente.negrita.font(14))
                        .foregroundStyle(color)
                    Spacer()
                    if fila.mejor || fila.peor || fila.penalizada {
                        Text(verbatim: fila.mejor ? "BEST" : fila.peor ? "WORST" : "+2")
                            .font(TerminalFuente.negrita.font(10.5))
                            .foregroundStyle(color)
                    }
                }
                .padding(.horizontal, 14)
                .frame(minHeight: 38)
                .overlay(alignment: .top) { paleta.divisor.frame(height: 1) }
            }
        }
        .panelTerminal(paleta)
    }
}
