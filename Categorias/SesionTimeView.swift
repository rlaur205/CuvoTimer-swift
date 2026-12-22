import SwiftUI

struct SesionTimeView: View {
    @ObservedObject var vm: RubikViewModel
    let sesion: Sesion
    var indice = 0
    var indicadorSesion: Namespace.ID? = nil
    let eliminarTiempo: () -> Void
    @Environment(\.temaApp) private var temaApp
    private var movimiento = Movimiento()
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
            Button {
                vm.seleccionarSesion(sesion)
            } label: {
                contenidoClasico
            }
            .buttonStyle(PulsacionPlana())
            .accessibilityAddTraits(seleccionada ? .isSelected : [])
            .contextMenu {
                Button("Eliminar sesión", systemImage: "trash", role: .destructive, action: eliminarTiempo)
            }
        }
    }

    private var contenidoClasico: some View {
        HStack(spacing: 14) {
            IconoPuzzle(categoria: sesion.categoria, size: 36, multiplicadorTrazo: 1.45)
                .foregroundStyle(seleccionada ? temaApp.acento : temaApp.texto.opacity(0.85))
                .frame(width: 38)
            VStack(alignment: .leading, spacing: 4) {
                Text(sesion.nombre).font(.system(.title3, weight: .semibold)).foregroundStyle(temaApp.texto)
                Text("\(sesion.categoria) · \(sesion.tiempos.count) resoluciones")
                    .font(.body)
                    .foregroundStyle(temaApp.texto.opacity(0.75))
            }
            Spacer(minLength: 8)
            if seleccionada {
                Image(systemName: "checkmark.circle.fill")
                    .font(.title3)
                    .foregroundStyle(temaApp.acento)
                    .accessibilityLabel("Sesión actual")
                    .indicadorSesionMovimiento(en: indicadorSesion, transicion: RespuestaMovimiento.aparicion)
            }
        }
        .padding(.vertical, 8)
        .contentShape(Rectangle())
        .animarMovimiento(.seleccion, valor: seleccionada)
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
        return HStack(spacing: 13) {
            IconoPuzzle(categoria: sesion.categoria, size: 22)
                .foregroundStyle(seleccionada ? paleta.sobre(.amarillo) : color)
                .frame(width: 42, height: 42)
                .marcoArcade(paleta, fondo: seleccionada ? paleta.tinta(.amarillo) : paleta.suave(tinta),
                             borde: seleccionada ? paleta.sombra : color, paso: 3.5, doble: !seleccionada)
            VStack(alignment: .leading, spacing: 5) {
                Text(sesion.nombre).font(FuenteArcade.pixel(15)).tracking(1)
                    .lineLimit(1).minimumScaleFactor(0.6)
                EtiquetaArcade(titulo: Text(sesion.categoria), tinta: tinta, tamano: 11)
            }
            Spacer(minLength: 4)
            VStack(alignment: .trailing, spacing: 6) {
                Text("\(sesion.tiempos.count)").font(TerminalFuente.negrita.font(21))
                    .foregroundStyle(seleccionada ? paleta.tinta(.amarillo) : paleta.texto)
                if seleccionada {
                    GlifoTerminal(sistema: "checkmark", tamano: 12).foregroundStyle(paleta.tinta(.verde))
                        .accessibilityLabel("Sesión actual")
                        .indicadorSesionMovimiento(en: indicadorSesion)
                } else {
                    Text("Solves").font(FuenteArcade.pixel(9)).tracking(1).foregroundStyle(paleta.secundario)
                }
            }
        }
        .padding(.horizontal, 15)
        .frame(minHeight: 86)
        .marcoArcade(paleta, fondo: seleccionada ? paleta.superficie : paleta.profunda,
                     borde: seleccionada ? paleta.tinta(.amarillo) : paleta.borde, paso: 5, doble: seleccionada,
                     sombra: CGSize(width: 2, height: 4))
        .contentShape(Rectangle())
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
                Text(sesion.categoria.uppercased())
                    .font(TerminalFuente.negrita.font(10))
                    .tracking(0.5)
                    .foregroundStyle(paleta.sobre(tinta))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 6)
                    .background(color, in: RoundedRectangle(cornerRadius: 4))
            }
            .lineLimit(1)
            Spacer(minLength: 6)
            VStack(alignment: .trailing, spacing: 4) {
                Text("\(sesion.tiempos.count)")
                    .font(FuenteDiario.negrita.font(21))
                    .foregroundStyle(seleccionada ? color : paleta.texto)
                if seleccionada {
                    Image(systemName: "checkmark")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(paleta.acento(.esmeralda))
                        .accessibilityLabel("Sesión actual")
                        .indicadorSesionMovimiento(en: indicadorSesion)
                } else {
                    Text("Solves").textCase(.uppercase)
                        .font(TerminalFuente.negrita.font(9))
                        .tracking(0.5)
                        .foregroundStyle(paleta.secundario)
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
                Text(sesion.categoria)
                    .font(TerminalFuente.media.font(11, relativa: .caption))
                    .foregroundStyle(acento)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 3) {
                Text("\(sesion.tiempos.count)")
                    .font(TerminalFuente.negrita.cifras(15))
                    .foregroundStyle(seleccionada ? paleta.texto : paleta.secundario)
                if seleccionada {
                    GlifoTerminal(sistema: "checkmark", tamano: 14)
                        .foregroundStyle(paleta.verde)
                        .accessibilityLabel("Sesión actual")
                        .indicadorSesionMovimiento(en: indicadorSesion)
                } else {
                    Text("Solves")
                        .font(TerminalFuente.media.font(10, relativa: .caption))
                        .foregroundStyle(paleta.secundario)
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
