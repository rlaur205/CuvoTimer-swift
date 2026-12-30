import SwiftUI

extension EnvironmentValues {
    @Entry var filasEnPromedio = false
}

struct FechaFilaTiempo: View {
    let fecha: Date
    @Environment(\.filasEnPromedio) private var enPromedio
    @Environment(\.locale) private var locale
    @Environment(\.timeZone) private var zona
    @Environment(\.calendar) private var calendario

    var body: some View {
        if enPromedio {
            Text(fecha, format: .verbatim(
                "\(day: .twoDigits)/\(month: .twoDigits)/\(year: .twoDigits), \(hour: .twoDigits(clock: .twentyFourHour, hourCycle: .zeroBased)):\(minute: .twoDigits)",
                locale: locale, timeZone: zona, calendar: calendario
            ))
        } else {
            Text(fecha, format: .dateTime.year(.twoDigits).month(.twoDigits).day(.twoDigits).hour().minute())
        }
    }
}

struct TiempoRowView: View {
    let tiempo: Tiempo
    var mostrarScramble = false
    var cifras: Namespace.ID? = nil
    var propiedades: MatchedGeometryProperties = .position
    let abrirDetalle: () -> Void
    @Environment(\.temaApp) private var temaApp
    @Environment(\.filasEstadisticasSplits) private var desdeEstadisticasSplits
    @Environment(\.filasEnPromedio) private var enPromedio

    var body: some View {
        if temaApp.esPlano {
            FilaTiempoPlano(tiempo: tiempo, mostrarScramble: mostrarScramble, cifras: cifras, propiedades: propiedades)
                .modifier(AccionFilaTiempo(tiempo: tiempo, abrir: abrirDetalle))
                .buttonStyle(PulsacionPlano(escala: 0.975))
        } else if temaApp.esTicket {
            FilaTiempoTicket(tiempo: tiempo, mostrarScramble: mostrarScramble, cifras: cifras, propiedades: propiedades)
                .modifier(AccionFilaTiempo(tiempo: tiempo, abrir: abrirDetalle))
                .buttonStyle(PulsacionTicket(escala: 0.975))
                .accessibilityLabel("\(tiempo.texto(largo: true)), \(Text(tiempo.fecha, format: .dateTime.day(.twoDigits).month(.twoDigits).year(.twoDigits).hour().minute()))")
                .accessibilityHint("Abre los detalles del tiempo")
        } else {
            Group {
                if temaApp.esTerminal { contenidoTerminal }
                else if temaApp.esArcade { contenidoArcade }
                else if temaApp.esDiario { contenidoDiario }
                else { contenido }
            }
            .modifier(AccionFilaTiempo(tiempo: tiempo, abrir: abrirDetalle))
            .buttonStyle(PulsacionPlana())
            .accessibilityHint("Abre los detalles del tiempo")
        }
    }

    private var contenidoArcade: some View {
        let paleta = temaApp.paletaArcade
        let tinta = tintaPenalizacionArcade(tiempo.penalizacion)
        return VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                Text(tiempo.texto(largo: false))
                    .font(TerminalFuente.negrita.font(desdeEstadisticasSplits ? 30 : 22))
                    .foregroundStyle(tinta.map(paleta.tinta) ?? paleta.texto)
                    .geometriaMovimiento(tiempo.id, en: cifras, propiedades: propiedades)
                if let tinta {
                    EtiquetaArcade(titulo: Text(tiempo.penalizacion == .dnf ? "DNF" : "+2"), tinta: tinta, tamano: 11)
                }
                Spacer(minLength: 4)
                FechaFilaTiempo(fecha: tiempo.fecha)
                    .font(TerminalFuente.media.font(11)).foregroundStyle(paleta.secundario)
                    .lineLimit(1).minimumScaleFactor(0.7)
            }
            if mostrarScramble {
                ParcialesTiempoSplits(tiempo: tiempo, formato: .lista)
                ScrambleFilaTiempo(scramble: tiempo.scramble, color: paleta.secundario)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
        .frame(minHeight: 56)
        .marcoArcade(paleta, fondo: tinta.map(paleta.suave) ?? paleta.profunda, borde: tinta.map(paleta.tinta), paso: 3)
        .contentShape(Rectangle())
    }

    private var contenidoDiario: some View {
        let paleta = temaApp.paletaDiario
        let tinta = tintaPenalizacionDiario(tiempo.penalizacion)
        return VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 10) {
                Text(tiempo.texto(largo: false))
                    .font(FuenteDiario.negrita.font(desdeEstadisticasSplits ? 30 : 23))
                    .monospacedDigit()
                    .foregroundStyle(tinta.map(paleta.acento) ?? paleta.texto)
                    .geometriaMovimiento(tiempo.id, en: cifras, propiedades: propiedades)
                Spacer(minLength: 6)
                FechaFilaTiempo(fecha: tiempo.fecha)
                    .font(TerminalFuente.media.font(11))
                    .foregroundStyle(paleta.secundario)
                if !enPromedio {
                    GlifoTerminal(sistema: "chevron.right", tamano: 10)
                        .foregroundStyle(paleta.secundario)
                        .accessibilityHidden(true)
                }
            }
            if mostrarScramble {
                ParcialesTiempoSplits(tiempo: tiempo, formato: .lista)
                ScrambleFilaTiempo(scramble: tiempo.scramble, color: paleta.secundario)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .recorteDiario(paleta, tinta: tinta, radio: 6, doble: mostrarScramble, sombra: 2, banda: mostrarScramble)
        .contentShape(Rectangle())
    }

    private var contenidoTerminal: some View {
        let paleta = temaApp.paletaTerminal
        let color: Color = switch tiempo.penalizacion {
        case .ninguna: paleta.texto
        case .masDos: paleta.oro
        case .dnf: paleta.rojo
        }
        return VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 8) {
                Text(tiempo.texto(largo: false))
                    .font(TerminalFuente.negrita.font(22))
                    .foregroundStyle(color)
                    .geometriaMovimiento(tiempo.id, en: cifras, propiedades: propiedades)
                Spacer()
                FechaFilaTiempo(fecha: tiempo.fecha)
                    .font(TerminalFuente.media.font(11, relativa: .caption))
                    .foregroundStyle(paleta.secundario)
                    .multilineTextAlignment(.trailing)
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(paleta.secundario)
                    .accessibilityHidden(true)
            }
            if mostrarScramble {
                ParcialesTiempoSplits(tiempo: tiempo, formato: .lista)
                ScrambleFilaTiempo(scramble: tiempo.scramble, color: paleta.secundario)
            }
        }
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }

    private var contenido: some View {
        VStack(alignment: .leading, spacing: 10) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline) {
                    valor
                    Spacer(minLength: 16)
                    fecha
                }
                VStack(alignment: .leading, spacing: 4) { valor; fecha }
            }
            if mostrarScramble { ParcialesTiempoSplits(tiempo: tiempo, formato: .lista) }
            ScrambleFilaTiempo(scramble: tiempo.scramble, color: temaApp.texto.opacity(0.65))
        }
        .padding(.top, 8)
        .padding(.bottom, desdeEstadisticasSplits && mostrarScramble && !tiempo.scramble.isEmpty ? 8 * 1.8 : 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }

    private var valor: some View {
        Text(tiempo.texto(largo: true))
            .font(.system(.title, design: .rounded, weight: .bold))
            .monospacedDigit()
            .foregroundStyle(temaApp.texto)
            .sustituirContenido(alCambiar: tiempo.penalizacion)
            .geometriaMovimiento(tiempo.id, en: cifras, propiedades: propiedades)
    }

    private var fecha: some View {
        FechaFilaTiempo(fecha: tiempo.fecha)
            .font(.subheadline)
            .monospacedDigit()
            .foregroundStyle(temaApp.texto.opacity(0.8))
    }
}

struct ScrambleFilaTiempo: View {
    let scramble: String
    let color: Color

    var body: some View {
        if !scramble.isEmpty {
            Text(scramble)
                .font(.system(.footnote, design: .monospaced))
                .foregroundStyle(color)
                .lineLimit(2)
                .truncationMode(.tail)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
