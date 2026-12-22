import SwiftUI

struct FilaTiempoPlano: View {
    let tiempo: Tiempo
    var cuadricula = false
    var mostrarScramble = false
    var cifras: Namespace.ID? = nil
    var propiedades: MatchedGeometryProperties = .position
    @Environment(\.temaApp) private var tema

    var body: some View {
        let p = tema.paletaPlano
        let tinta = p.penalizacion(tiempo.penalizacion)
        let valor = Text(tiempo.texto(largo: false, formato: cuadricula ? .compacto : .completo))
            .font(TerminalFuente.negrita.font(cuadricula ? 20 : 24))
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
                        Text(tiempo.fecha, format: .dateTime.day(.twoDigits).month(.twoDigits).year(.twoDigits).hour().minute())
                            .font(TerminalFuente.seminegrita.font(12)).foregroundStyle(p.secundario)
                            .lineLimit(1).minimumScaleFactor(0.63)
                    }
                    .frame(minHeight: mostrarScramble && !tiempo.scramble.isEmpty ? 28 : 56)
                    if mostrarScramble {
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
            EtiquetaPlano(titulo: sesion.categoria, color: color, relleno: seleccionada)
                .frame(width: 65)
            VStack(alignment: .leading, spacing: 4) {
                Text(sesion.nombre).font(FuentePlano.titulo(19)).lineLimit(1)
                Text("\(sesion.tiempos.count) solves").font(TerminalFuente.seminegrita.font(12)).foregroundStyle(p.secundario)
            }
            Spacer()
            if seleccionada {
                Image(systemName: "checkmark").font(.system(size: 13, weight: .semibold)).foregroundStyle(.white)
                    .frame(width: 29, height: 29).background(color, in: ChaflanPlano(corte: 6))
                    .accessibilityLabel("Sesión actual")
                    .indicadorSesionMovimiento(en: indicadorSesion)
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
