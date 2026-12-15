import SwiftUI

struct SesionTimeView: View {
    @ObservedObject var vm: RubikViewModel
    let sesion: Sesion
    let eliminarTiempo: () -> Void
    @Environment(\.temaApp) private var temaApp
    private var seleccionada: Bool { vm.sesionActual.id == sesion.id }

    var body: some View {
        if temaApp.esTerminal {
            contenidoTerminal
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
                        contenidoTerminal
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
            .buttonStyle(.plain)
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
            }
        }
        .padding(.vertical, 8)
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
