import SwiftUI

struct SesionTimeView<Fuente: FuenteSesionesTematicas>: View {
    @ObservedObject var vm: Fuente
    let sesion: Sesion
    var indice = 0
    var indicadorSesion: Namespace.ID? = nil
    let eliminarTiempo: () -> Void
    @Environment(\.temaApp) private var temaApp
    private var seleccionada: Bool { vm.sesionActual.id == sesion.id }

    var body: some View {
        if temaApp.esTerminal || temaApp.esDiario || temaApp.esArcade || temaApp.esTicket || temaApp.esPlano {
            contenidoEditorial
                .gesture(
                    LongPressGesture().exclusively(before: TapGesture())
                        .onEnded { gesto in
                            switch gesto {
                            case .first: eliminarTiempo()
                            case .second: vm.seleccionarSesion(sesion)
                            }
                        }
                )
                .accessibilityRepresentation {
                    Button {
                        vm.seleccionarSesion(sesion)
                     } label: {
                         contenidoEditorial
                            .habilitarMovimiento(false)
                    }
                    .accessibilityAction(named: Text("Eliminar sesión"), eliminarTiempo)
                    .accessibilityAddTraits(seleccionada ? .isSelected : [])
                }
        } else {
            FilaSesionClasica(nombre: sesion.nombre, categoria: sesion.categoria,
                              cantidadTiempos: sesion.tiempos.count, seleccionada: seleccionada,
                              indicadorSesion: indicadorSesion, reservaIndicador: true,
                              seleccionar: { vm.seleccionarSesion(sesion) }, eliminar: eliminarTiempo)
        }
    }

    @ViewBuilder
    private var contenidoEditorial: some View {
        if temaApp.esPlano {
            FilaSesionPlano(sesion: sesion, indice: indice, seleccionada: seleccionada, indicadorSesion: indicadorSesion)
        } else if temaApp.esTicket {
            FilaSesionTicket(sesion: sesion, indice: indice, seleccionada: seleccionada, indicadorSesion: indicadorSesion)
        } else if temaApp.esArcade { contenidoArcade }
        else if temaApp.esDiario { contenidoDiario } else { contenidoTerminal }
    }

    private var contenidoArcade: some View {
        let paleta = temaApp.paletaArcade
        let tintas: [PaletaArcade.Tinta] = [.cian, .amarillo, .magenta, .verde, .naranja, .azul]
        let tinta = tintas[indice % tintas.count]
        let color = paleta.tinta(tinta)
        return HStack(spacing: 12) {
            IconoPuzzle(categoria: sesion.categoria, size: 22, multiplicadorTrazo: 1.3)
                .foregroundStyle(seleccionada ? paleta.sobre(.amarillo) : color)
                .frame(width: 42, height: 42)
                .marcoArcade(paleta, fondo: seleccionada ? paleta.tinta(.amarillo) : paleta.suave(tinta),
                             borde: seleccionada ? paleta.sombra : color, paso: 3, doble: !seleccionada)
            VStack(alignment: .leading, spacing: 4) {
                Text(sesion.nombre).font(FuenteArcade.pixel(15)).tracking(0.8)
                    .lineLimit(1).minimumScaleFactor(0.6)
                HStack(spacing: 7) {
                    Text(sesion.categoria.uppercased())
                        .font(TerminalFuente.negrita.font(12))
                        .foregroundStyle(paleta.sobre(tinta))
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .marcoArcade(paleta, fondo: color, borde: paleta.sombra,
                                     paso: 2.5, escalones: false, sombra: CGSize(width: 1.5, height: 2), grosor: 1.6)
                    Text("\(sesion.tiempos.count) resoluciones")
                        .font(TerminalFuente.media.font(12))
                        .foregroundStyle(paleta.secundario)
                        .lineLimit(1).minimumScaleFactor(0.8)
                }
            }
            Spacer(minLength: 0)
            EspacioIndicadorSesion {
                if seleccionada {
                    GlifoTerminal(sistema: "checkmark", tamano: 16)
                        .foregroundStyle(paleta.sobre(.verde))
                        .frame(width: 28, height: 28)
                        .marcoArcade(paleta, fondo: paleta.tinta(.verde), borde: paleta.sombra, paso: 3)
                        .indicadorSesionMovimiento(en: indicadorSesion)
                }
            }
        }
        .padding(.horizontal, 14)
        .frame(minHeight: 86)
        .marcoArcade(paleta, fondo: seleccionada ? paleta.superficie : paleta.profunda,
                     borde: seleccionada ? paleta.tinta(.amarillo) : paleta.borde, paso: 5, doble: seleccionada,
                     sombra: CGSize(width: 2, height: 4))
        .contentShape(Rectangle())
        .padding(.trailing, 2)
        .padding(.bottom, 4)
    }

    private var contenidoDiario: some View {
        let paleta = temaApp.paletaDiario
        let tintas: [PaletaDiario.Tinta] = [.terracota, .ciruela, .cobalto, .petroleo, .esmeralda, .ocre]
        let tinta = seleccionada ? .bermellon : tintas[indice % tintas.count]
        let color = paleta.acento(tinta)
        return HStack(spacing: 12) {
            IconoPuzzle(categoria: sesion.categoria, size: 23, multiplicadorTrazo: 1.1)
                .foregroundStyle(seleccionada ? paleta.sobre(tinta) : color)
                .frame(width: 41, height: 41)
                .background(seleccionada ? color : paleta.superficie, in: RoundedRectangle(cornerRadius: 5))
                .overlay { RoundedRectangle(cornerRadius: 5).strokeBorder(color) }
            VStack(alignment: .leading, spacing: 4) {
                Text(sesion.nombre).font(FuenteDiario.negrita.font(18))
                HStack(spacing: 7) {
                    Text(sesion.categoria.uppercased())
                        .font(TerminalFuente.negrita.font(10))
                        .tracking(0.5)
                        .foregroundStyle(paleta.sobre(tinta))
                        .padding(.horizontal, 8).padding(.vertical, 6)
                        .background(color, in: RoundedRectangle(cornerRadius: 4))
                    Text("\(sesion.tiempos.count) resoluciones")
                        .font(TerminalFuente.media.font(12))
                        .foregroundStyle(paleta.secundario)
                        .lineLimit(1).minimumScaleFactor(0.8)
                }
            }
            .lineLimit(1)
            Spacer(minLength: 6)
            EspacioIndicadorSesion {
                if seleccionada {
                    GlifoTerminal(sistema: "checkmark", tamano: 16)
                        .foregroundStyle(paleta.acento(.esmeralda))
                        .frame(width: 28, height: 28)
                        .recorteDiario(paleta, tinta: .esmeralda, sombra: 2)
                        .indicadorSesionMovimiento(en: indicadorSesion)
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .frame(minHeight: 84)
        .background(seleccionada ? paleta.superficie : paleta.suave(tinta), in: RoundedRectangle(cornerRadius: 6))
        .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(color.opacity(0.82), lineWidth: 1.3) }
        .overlay(alignment: .top) { color.frame(height: 3.5).clipShape(RoundedRectangle(cornerRadius: 6)) }
        .background { TramaDiario(color: color.opacity(0.3)).clipShape(RoundedRectangle(cornerRadius: 6)).offset(x: 2, y: 3) }
        .contentShape(Rectangle())
    }

    private var contenidoTerminal: some View {
        let paleta = temaApp.paletaTerminal
        let acento = seleccionada ? paleta.azul : paleta.oro
        return HStack(spacing: 12) {
            IconoPuzzle(categoria: sesion.categoria, size: 24, multiplicadorTrazo: 1.3)
                .foregroundStyle(acento)
                .frame(width: 40, height: 40)
                .background(paleta.fondo)
                .overlay { Rectangle().strokeBorder(seleccionada ? acento : paleta.borde, lineWidth: 1) }
            VStack(alignment: .leading, spacing: 3) {
                Text(sesion.nombre).font(TerminalFuente.negrita.font(15))
                Text("\(sesion.categoria) · \(sesion.tiempos.count) resoluciones")
                    .font(TerminalFuente.media.font(11, relativa: .caption))
                    .foregroundStyle(acento)
            }
            Spacer()
            EspacioIndicadorSesion {
                if seleccionada {
                    GlifoTerminal(sistema: "checkmark", tamano: 17)
                        .foregroundStyle(paleta.verde)
                        .indicadorSesionMovimiento(en: indicadorSesion)
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(minHeight: 73)
        .contentShape(Rectangle())
        .panelTerminal(paleta, seleccionado: seleccionada)
    }
}

struct EspacioIndicadorSesion<Contenido: View>: View {
    var ancho: CGFloat? = 30
    @ViewBuilder var contenido: () -> Contenido

    var body: some View {
        ZStack { contenido() }
            .frame(width: ancho)
            .accessibilityHidden(true)
    }
}

struct FilaSesionClasica: View {
    let nombre: String
    let categoria: String
    let cantidadTiempos: Int
    let seleccionada: Bool
    let indicadorSesion: Namespace.ID?
    var reservaIndicador = false
    let seleccionar: () -> Void
    let eliminar: () -> Void

    @Environment(\.temaApp) private var tema

    var body: some View {
        Button(action: seleccionar) {
            HStack(spacing: 14) {
                IconoPuzzle(categoria: categoria, size: 36, multiplicadorTrazo: 1.45)
                    .foregroundStyle(seleccionada ? tema.acento : tema.texto.opacity(0.85))
                    .frame(width: 38)
                VStack(alignment: .leading, spacing: 4) {
                    Text(nombre).font(.system(.title3, weight: .semibold)).foregroundStyle(tema.texto)
                    Text("\(categoria) · \(cantidadTiempos) resoluciones")
                        .font(.body)
                        .foregroundStyle(tema.texto.opacity(0.75))
                }
                Spacer(minLength: 8)
                EspacioIndicadorSesion(ancho: reservaIndicador ? 30 : nil) {
                    if seleccionada {
                        Group {
                            if reservaIndicador {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundStyle(tema.acento.textoContraste)
                                    .frame(width: 26, height: 26)
                                    .background(tema.acento, in: Circle())
                            } else {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.title3)
                                    .foregroundStyle(tema.acento)
                            }
                        }
                            .indicadorSesionMovimiento(en: indicadorSesion, transicion: RespuestaMovimiento.aparicion)
                    }
                }
            }
            .padding(.vertical, 8)
            .contentShape(Rectangle())
            .animarMovimiento(.seleccion, valor: seleccionada)
        }
        .buttonStyle(PulsacionPlana())
        .accessibilityAddTraits(seleccionada ? .isSelected : [])
        .contextMenu {
            Button("Eliminar sesión", systemImage: "trash", role: .destructive, action: eliminar)
        }
    }
}
