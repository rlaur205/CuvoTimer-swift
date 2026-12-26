import SwiftUI

struct ArcadeContenedor: View {
    @ObservedObject var vm: RubikViewModel
    let abrirCompetencia: () -> Void
    @Binding var pestana: PestanaCuvoTimer
    @Environment(\.temaApp) private var tema
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    @State private var movimientoPestanas = MovimientoPestanas<PestanaCuvoTimer>()
    private var movimiento = Movimiento()

    var body: some View {
        let enCurso = pestana == .cronometro && vm.timerState.intentoActivo
        return DockInferiorCuvo(anclaje: DockFlotanteCuvo<PestanaCuvoTimer>.anclaje(para: .arcade)) { reserva in
            ZStack {
                pantalla
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(.bottom, pestana == .cronometro && !enCurso ? reserva : 0)
                    .intercambiarPestana(pestana, movimiento: movimientoPestanas)
            }
            .animarMovimiento(.navegacion, valor: pestana)
            .background { FondoArcade(paleta: tema.paletaArcade, intentoActivo: enCurso).ignoresSafeArea() }
        } dock: {
            ZStack {
                if !enCurso {
                    barra
                        .transition(movimiento.transicion(RespuestaMovimiento.barraCronometro))
                }
            }
            .animarMovimiento(.estructura, valor: enCurso, habilitado: !enCurso)
        }
        .overlay {
            if enCurso && vm.timerState.estaCorriendo {
                Color.clear.contentShape(Rectangle()).onTapGesture(perform: vm.detenerResolucion)
                    .ignoresSafeArea().accessibilityHidden(true)
            }
        }
        .foregroundStyle(tema.texto)
        .tint(tema.acento)
        .animation(reducirMovimiento ? nil : .terminalFundido(0.28), value: tema)
    }

    @ViewBuilder private var pantalla: some View {
        switch pestana {
        case .cronometro: ArcadeCronometro(vm: vm, abrirCompetencia: abrirCompetencia)
        case .tiempos: ListaTiemposView(vm: vm)
        case .estadisticas: ArcadeEstadisticas(vm: vm)
        case .sesiones: CategoriasView(vm: vm)
        case .ajustes: AjustesView(vm: vm)
        }
    }

    private var barra: some View {
        DockFlotanteCuvo(diseno: .arcade, opciones: PestanaCuvoTimer.opcionesDock, seleccion: pestana) { nueva in
            movimientoPestanas.seleccionar(nueva, desde: pestana)
            pestana = nueva
        }
    }
}
