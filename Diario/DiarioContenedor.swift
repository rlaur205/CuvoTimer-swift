import SwiftUI

struct DiarioContenedor: View {
    @ObservedObject var vm: RubikViewModel
    let abrirCompetencia: () -> Void
    @Binding var pestana: PestanaCuvoTimer
    @Environment(\.temaApp) private var tema
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    @State private var movimientoPestanas = MovimientoPestanas<PestanaCuvoTimer>()
    private var movimiento = Movimiento()

    var body: some View {
        DockInferiorCuvo(anclaje: DockFlotanteCuvo<PestanaCuvoTimer>.anclaje(para: .diario)) { reserva in
            ZStack {
                pantalla
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(.bottom, pestana == .cronometro && !vm.timerState.intentoActivo ? reserva + 4.5 : 0)
                    .intercambiarPestana(pestana, movimiento: movimientoPestanas)
            }
            .animarMovimiento(.navegacion, valor: pestana)
            .background { FondoPapelDiario(paleta: tema.paletaDiario).equatable().ignoresSafeArea() }
        } dock: {
            ZStack {
                if !(pestana == .cronometro && vm.timerState.intentoActivo) {
                    barra
                        .transition(movimiento.transicion(RespuestaMovimiento.barraCronometro))
                }
            }
            .animarMovimiento(.estructura, valor: vm.timerState.intentoActivo, habilitado: !vm.timerState.intentoActivo)
        }
        .overlay {
            if pestana == .cronometro && vm.timerState.estaCorriendo {
                Color.clear.contentShape(Rectangle())
                    .onTapGesture(perform: vm.detenerResolucion)
                    .ignoresSafeArea(.container)
                    .accessibilityHidden(true)
            }
        }
        .foregroundStyle(tema.texto)
        .tint(tema.acento)
        .animation(reducirMovimiento ? nil : .terminalFundido(0.28), value: tema.colorScheme)
    }

    @ViewBuilder
    private var pantalla: some View {
        switch pestana {
        case .cronometro: DiarioCronometro(vm: vm, abrirCompetencia: abrirCompetencia)
        case .tiempos: ListaTiemposView(vm: vm)
        case .estadisticas: DiarioEstadisticas(vm: vm)
        case .sesiones: CategoriasView(vm: vm)
        case .ajustes: AjustesView(vm: vm)
        }
    }

    private var barra: some View {
        DockFlotanteCuvo(diseno: .diario, opciones: PestanaCuvoTimer.opcionesDock, seleccion: pestana) { nueva in
            movimientoPestanas.seleccionar(nueva, desde: pestana)
            pestana = nueva
        }
    }
}
