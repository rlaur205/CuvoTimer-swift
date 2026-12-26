import SwiftUI

struct PlanoContenedor: View {
    @ObservedObject var vm: RubikViewModel
    let abrirCompetencia: () -> Void
    @Binding var pestana: PestanaCuvoTimer
    @Environment(\.temaApp) private var tema
    @Environment(\.accessibilityReduceMotion) private var reducir
    @State private var movimientoPestanas = MovimientoPestanas<PestanaCuvoTimer>()
    private var movimiento = Movimiento()

    var body: some View {
        let p = tema.paletaPlano
        let activo = pestana == .cronometro && vm.timerState.intentoActivo
        DockInferiorCuvo(anclaje: DockFlotanteCuvo<PestanaCuvoTimer>.anclaje(para: .plano)) { reserva in
            ZStack {
                pantalla.padding(.top, pestana == .cronometro ? 0 : -14).frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(.bottom, pestana == .cronometro && !activo ? reserva + 6 : 0)
                    .intercambiarPestana(pestana, movimiento: movimientoPestanas)
            }
            .animarMovimiento(.navegacion, valor: pestana)
            .background { FondoPlano(paleta: p, activo: activo).ignoresSafeArea() }
        } dock: {
            ZStack {
                if !activo {
                    DockFlotanteCuvo(diseno: .plano, opciones: PestanaCuvoTimer.opcionesDock, seleccion: pestana) { nueva in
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
        .font(FuentePlano.cuerpo(16))
        .foregroundStyle(p.texto).tint(p.acento)
    }

    @ViewBuilder private var pantalla: some View {
        switch pestana {
        case .cronometro: PlanoCronometro(vm: vm, abrirCompetencia: abrirCompetencia)
        case .tiempos: ListaTiemposView(vm: vm)
        case .estadisticas: PlanoEstadisticas(vm: vm)
        case .sesiones: CategoriasView(vm: vm)
        case .ajustes: AjustesView(vm: vm)
        }
    }
}
