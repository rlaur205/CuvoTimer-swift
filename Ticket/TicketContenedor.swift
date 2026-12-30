import SwiftUI

struct TicketContenedor: View {
    @ObservedObject var vm: RubikViewModel
    let abrirCompetencia: () -> Void
    @Binding var pestana: PestanaCuvoTimer
    var body: some View {
        DockFlotanteCronometro(diseno: .ticket, seleccion: $pestana, opciones: PestanaCuvoTimer.opcionesDock,
                                intentoActivo: vm.timerState.intentoActivo, corriendo: vm.timerState.estaCorriendo,
                                tocarCronometro: vm.detenerResolucion, pantalla: pantalla)
    }

    @ViewBuilder private func pantalla(_ destino: PestanaCuvoTimer) -> some View {
        switch destino {
        case .cronometro: TicketCronometro(vm: vm, abrirCompetencia: abrirCompetencia)
        case .tiempos: ListaTiemposView(vm: vm)
        case .estadisticas: TicketEstadisticas(vm: vm)
        case .sesiones: CategoriasView(vm: vm)
        case .ajustes: AjustesView(vm: vm)
        }
    }
}

struct DockFlotanteCronometro<Destino: Hashable & CaseIterable & Sendable, Pantalla: View>: View {
    let diseno: DisenoApp
    @Binding var seleccion: Destino
    let opciones: [OpcionDock<Destino>]
    let intentoActivo: Bool
    let corriendo: Bool
    let tocarCronometro: () -> Void
    @ViewBuilder let pantalla: (Destino) -> Pantalla
    @Environment(\.temaApp) private var tema
    @Environment(\.font) private var fuente
    @Environment(\.accessibilityReduceMotion) private var reducir
    @State private var movimientoPestanas = MovimientoPestanas<Destino>()
    private var movimiento = Movimiento()
    private var vibracion = PreferenciasVibracionCronometro()

    private var margenCronometro: CGFloat {
        switch diseno {
        case .arcade: 0
        case .diario: 4.5
        case .terminal: 4
        default: 6
        }
    }

    var body: some View {
        let esCronometro = opciones.contains { $0.id == seleccion && $0.funcion == .cronometro }
        let activo = esCronometro && intentoActivo
        DockInferiorCuvo(anclaje: DockFlotanteCuvo<Destino>.anclaje(para: diseno)) { reserva in
            ZStack {
                pantalla(seleccion)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(.bottom, esCronometro && (!activo || diseno == .terminal) ? reserva + margenCronometro : 0)
                    .intercambiarPestana(seleccion, movimiento: movimientoPestanas)
            }
            .animarMovimiento(.navegacion, valor: seleccion)
            .background {
                switch diseno {
                case .arcade:
                    FondoArcade(paleta: tema.paletaArcade, intentoActivo: activo).ignoresSafeArea()
                case .plano:
                    FondoPlano(paleta: tema.paletaPlano, activo: activo).ignoresSafeArea()
                case .diario:
                    FondoPapelDiario(paleta: tema.paletaDiario).equatable().ignoresSafeArea()
                case .terminal:
                    tema.fondo.ignoresSafeArea()
                default:
                    FondoTicket(paleta: tema.paletaTicket, activo: activo).ignoresSafeArea()
                }
            }
        } dock: {
            ZStack {
                if !activo {
                    DockFlotanteCuvo(diseno: diseno, opciones: opciones, seleccion: seleccion) { nueva in
                        movimientoPestanas.seleccionar(nueva, desde: seleccion)
                        seleccion = nueva
                    }
                    .transition(movimiento.transicion(RespuestaMovimiento.barraCronometro))
                }
            }
            .animarMovimiento(.estructura, valor: activo, habilitado: !activo)
        }
        .animation(reducir ? nil : .terminalFundido(0.28), value: tema)
        .overlay {
            if activo && corriendo {
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture { vibracion.detenerCronometro(tocarCronometro) }
                    .ignoresSafeArea(.container)
                    .accessibilityHidden(true)
            }
        }
        .foregroundStyle(tema.texto)
        .tint(tema.acento)
        .font(diseno == .plano ? FuentePlano.cuerpo(16) : fuente)
        .aparienciaTerminal(tema)
    }

}
