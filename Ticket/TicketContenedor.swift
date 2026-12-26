import SwiftUI

struct TicketContenedor: View {
    @ObservedObject var vm: RubikViewModel
    let abrirCompetencia: () -> Void
    @Binding var pestana: PestanaCuvoTimer
    @Environment(\.temaApp) private var tema
    @Environment(\.accessibilityReduceMotion) private var reducir
    @State private var movimientoPestanas = MovimientoPestanas<PestanaCuvoTimer>()
    private var movimiento = Movimiento()

    var body: some View {
        let activo = pestana == .cronometro && vm.timerState.intentoActivo
        DockInferiorCuvo(anclaje: DockFlotanteCuvo<PestanaCuvoTimer>.anclaje(para: .ticket)) { reserva in
            ZStack {
                pantalla
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(.bottom, pestana == .cronometro && !activo ? reserva + 6 : 0)
                    .intercambiarPestana(pestana, movimiento: movimientoPestanas)
            }
            .animarMovimiento(.navegacion, valor: pestana)
            .background { FondoTicket(paleta: tema.paletaTicket, activo: activo).ignoresSafeArea() }
        } dock: {
            ZStack {
                if !activo {
                    DockFlotanteCuvo(diseno: .ticket, opciones: PestanaCuvoTimer.opcionesDock, seleccion: pestana) { nueva in
                        movimientoPestanas.seleccionar(nueva, desde: pestana)
                        pestana = nueva
                    }
                    .transition(movimiento.transicion(RespuestaMovimiento.barraCronometro))
                }
            }
            .animarMovimiento(.estructura, valor: activo, habilitado: !activo)
        }
        .animation(reducir ? nil : .terminalFundido(0.28), value: tema)
        .overlay {
            if activo && vm.timerState.estaCorriendo {
                Color.clear.contentShape(Rectangle()).onTapGesture(perform: vm.detenerResolucion)
                    .ignoresSafeArea().accessibilityHidden(true)
            }
        }
        .foregroundStyle(tema.texto)
        .tint(tema.acento)
    }

    @ViewBuilder private var pantalla: some View {
        switch pestana {
        case .cronometro: TicketCronometro(vm: vm, abrirCompetencia: abrirCompetencia)
        case .tiempos: ListaTiemposView(vm: vm)
        case .estadisticas: TicketEstadisticas(vm: vm)
        case .sesiones: CategoriasView(vm: vm)
        case .ajustes: AjustesView(vm: vm)
        }
    }
}
