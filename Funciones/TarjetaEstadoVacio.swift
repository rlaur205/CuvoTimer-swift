import SwiftUI

struct TarjetaEstadoVacio: View {
    enum Contenido {
        case tiempos, estadisticas

        var icono: String {
            switch self {
            case .tiempos: "stopwatch"
            case .estadisticas: "chart.xyaxis.line"
            }
        }

        var titulo: LocalizedStringKey {
            switch self {
            case .tiempos: "Aún no hay tiempos"
            case .estadisticas: "Aún no hay estadísticas"
            }
        }

        var mensaje: LocalizedStringKey {
            switch self {
            case .tiempos: "Tus tiempos aparecerán aquí después de tu primera resolución."
            case .estadisticas: "Registra tu primer tiempo en el cronómetro para ver tu progreso."
            }
        }
    }

    let diseno: DisenoApp
    var contenido: Contenido = .tiempos
    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var retro
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon

    private var acento: Color {
        switch diseno {
        case .retro: retro.lima
        case .horizonte: horizonte.acento
        case .plumon: plumon.azul
        case .diario: tema.paletaDiario.acento(.cobalto)
        case .arcade: tema.paletaArcade.tinta(.cian)
        case .ticket: tema.paletaTicket.tinta(.indigo)
        case .plano: tema.paletaPlano.cian
        case .terminal, .clasico: tema.acento
        }
    }

    private var texto: Color {
        switch diseno {
        case .retro: retro.texto
        case .horizonte: horizonte.texto
        case .plumon: plumon.tinta
        default: tema.texto
        }
    }

    private var fuenteTitulo: Font {
        switch diseno {
        case .retro: .system(.headline, design: .rounded, weight: .black)
        case .horizonte: HorizonteTipografia.titulo(.headline, peso: .bold)
        case .plumon: .system(.headline, design: .rounded, weight: .bold)
        case .terminal: TerminalFuente.negrita.font(16, relativa: .headline)
        case .diario: FuenteDiario.negrita.font(18)
        case .arcade: FuenteArcade.pixel(13)
        case .ticket: FuenteTicket.titulo(19)
        case .plano: FuentePlano.titulo(17)
        case .clasico: .headline
        }
    }

    var body: some View {
        let icono = Image(systemName: contenido.icono)
            .font(.system(size: 22, weight: .semibold))
            .foregroundStyle(diseno == .retro ? retro.tinta : acento)
            .frame(width: 44, height: 44)
        let tarjeta = VStack(spacing: 10) {
            marco(icono, insignia: true).accessibilityHidden(true)
            Text(contenido.titulo)
                .font(fuenteTitulo)
                .accessibilityAddTraits(.isHeader)
            Text(contenido.mensaje)
                .font(diseno == .terminal ? TerminalFuente.media.font(13, relativa: .subheadline) : .subheadline)
                .foregroundStyle(texto.opacity(0.76))
            if diseno == .ticket, contenido == .tiempos {
                PerforacionTicket(color: acento.opacity(0.68))
                CodigoBarrasTicket(color: acento.opacity(0.82)).frame(width: 72, height: 14)
            }
            if diseno == .diario {
                RegistroDiario(paleta: tema.paletaDiario)
            }
        }
        .foregroundStyle(texto)
        .multilineTextAlignment(.center)
        .padding(.horizontal, 20)
        .padding(.vertical, 22)
        .frame(maxWidth: .infinity)

        marco(tarjeta)
            .frame(maxWidth: 340)
            .padding(.horizontal, 24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    private func marco<Contenido: View>(_ contenido: Contenido, insignia: Bool = false) -> some View {
        let fondo = insignia ? acento.opacity(0.15) : nil
        switch diseno {
        case .retro:
            contenido.cajaRetro(insignia ? acento : nil, radio: insignia ? 8 : 16, desplazamiento: 3)
        case .horizonte:
            if insignia {
                contenido.background(acento.opacity(0.14), in: RoundedRectangle(cornerRadius: 10))
            } else {
                contenido.superficieHorizonte(radio: 16)
            }
        case .plumon:
            contenido
                .background(fondo ?? plumon.fondo, in: RoundedRectangle(cornerRadius: insignia ? 9 : 16))
                .bordePlumon(color: insignia ? acento : plumon.tinta, semilla: insignia ? 53 : 211,
                             grosor: insignia ? 1.7 : 2.8, radio: insignia ? 9 : 16)
        case .terminal:
            contenido.background(fondo ?? tema.superficie)
                .overlay { Rectangle().strokeBorder(insignia ? acento.opacity(0.6) : tema.linea) }
        case .diario:
            contenido.recorteDiario(tema.paletaDiario, tinta: insignia ? .cobalto : nil,
                                    radio: insignia ? 6 : 8, doble: !insignia, sombra: 2, banda: !insignia)
        case .arcade:
            contenido.marcoArcade(tema.paletaArcade, fondo: fondo ?? tema.paletaArcade.profunda,
                                  borde: insignia ? acento : nil, paso: insignia ? 3 : 5,
                                  doble: !insignia, sombra: CGSize(width: 2, height: 3))
        case .ticket:
            if self.contenido == .estadisticas, !insignia {
                contenido
                    .overlay(alignment: .top) { acento.frame(height: 4) }
                    .marcoTicket(tema.paletaTicket, corte: .recibo(doble: true),
                                 borde: acento.opacity(0.66), mordida: 4)
            } else {
                contenido.marcoTicket(tema.paletaTicket, corte: insignia ? .esquinas : .lateral(0.73),
                                      fondo: fondo, borde: acento.opacity(insignia ? 1 : 0.66), mordida: insignia ? 5 : 9)
            }
        case .plano:
            if insignia {
                contenido.placaPlano(tema.paletaPlano, fondo: fondo, borde: acento, corte: 6)
            } else {
                contenido.marcoPlano(tema.paletaPlano)
            }
        case .clasico:
            let forma = RoundedRectangle(cornerRadius: insignia ? 10 : 16)
            contenido.background(fondo ?? tema.superficie, in: forma)
                .overlay { forma.strokeBorder(tema.linea.opacity(0.65)) }
        }
    }
}
