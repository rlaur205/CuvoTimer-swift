import SwiftUI

struct FilaTiempoPlano: View {
    let tiempo: Tiempo
    var cuadricula = false
    var mostrarScramble = false
    var cifras: Namespace.ID? = nil
    var propiedades: MatchedGeometryProperties = .position
    @Environment(\.temaApp) private var tema
    @Environment(\.filasEstadisticasSplits) private var desdeEstadisticasSplits

    var body: some View {
        let p = tema.paletaPlano
        let tinta = p.penalizacion(tiempo.penalizacion)
        let valor = Text(tiempo.texto(largo: false, formato: cuadricula ? .compacto : .completo))
            .font(TerminalFuente.negrita.font(cuadricula ? 22 : (desdeEstadisticasSplits ? 30 : 24)))
            .foregroundStyle(tinta ?? p.texto).lineLimit(1).minimumScaleFactor(0.55)
            .geometriaMovimiento(tiempo.id, en: cifras, propiedades: propiedades)
        Group {
            if cuadricula {
                PosicionTiempoCuadricula(alturaMinima: 73, margen: 9) {
                    HStack {
                        Text(tiempo.fecha, format: .dateTime.day(.twoDigits).month(.twoDigits))
                            .font(TerminalFuente.media.font(10.5)).foregroundStyle(p.secundario)
                        Spacer(minLength: 1)
                        if tiempo.penalizacion == .masDos {
                            Text("+2").font(TerminalFuente.negrita.font(10)).foregroundStyle(p.amarillo)
                        }
                    }
                    .lineLimit(1).minimumScaleFactor(0.65)
                } valor: {
                    valor
                }
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 9) {
                        Rectangle().fill(tinta ?? p.cian).frame(width: 4, height: 28)
                        valor
                        Spacer(minLength: 8)
                        FechaFilaTiempo(fecha: tiempo.fecha)
                            .font(TerminalFuente.seminegrita.font(12)).foregroundStyle(p.secundario)
                            .lineLimit(1).minimumScaleFactor(0.63)
                    }
                    .frame(minHeight: mostrarScramble && !tiempo.scramble.isEmpty ? 28 : 56)
                    if mostrarScramble {
                        ParcialesTiempoSplits(tiempo: tiempo, formato: .lista)
                        ScrambleFilaTiempo(scramble: tiempo.scramble, color: p.secundario)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, mostrarScramble && !tiempo.scramble.isEmpty ? 9 : 0)
            }
        }
        .placaPlano(p, fondo: tinta.map(p.suave), borde: tinta)
        .contentShape(Rectangle())
    }
}

struct FilaSesionPlano: View {
    let sesion: Sesion
    let indice: Int
    let seleccionada: Bool
    var indicadorSesion: Namespace.ID? = nil
    @Environment(\.temaApp) private var tema

    var body: some View {
        let p = tema.paletaPlano
        let color = seleccionada ? p.cian : p.capas[indice % p.capas.count]
        HStack(spacing: 12) {
            IconoPuzzle(categoria: sesion.categoria, size: 26.4)
                .foregroundStyle(seleccionada ? Color.white : color)
                .frame(width: 45.6, height: 45.6)
                .placaPlano(p, fondo: seleccionada ? p.hero : p.suave(color), borde: color, corte: 8.4, grosor: 1.68)
                .frame(width: 65)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(sesion.nombre).font(FuentePlano.titulo(19)).lineLimit(1)
                Text("\(sesion.categoria) · \(sesion.tiempos.count) resoluciones")
                    .font(TerminalFuente.seminegrita.font(12))
                    .foregroundStyle(p.secundario)
                    .lineLimit(1).minimumScaleFactor(0.7)
            }
            Spacer()
            EspacioIndicadorSesion {
                if seleccionada {
                    Image(systemName: "checkmark").font(.system(size: 14, weight: .bold)).foregroundStyle(p.sobre(color))
                        .frame(width: 28, height: 28).background(color, in: ChaflanPlano(corte: 5))
                        .indicadorSesionMovimiento(en: indicadorSesion)
                }
            }
        }
        .padding(.horizontal, 12).frame(height: 74)
        .placaPlano(p, fondo: seleccionada ? p.suave(p.cian) : nil, borde: seleccionada ? p.cian : nil)
        .overlay {
            if seleccionada { ChaflanPlano(corte: 9).strokeBorder(p.bordeSuave).padding(3).allowsHitTesting(false) }
        }
        .contentShape(Rectangle())
    }
}
