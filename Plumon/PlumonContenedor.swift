import SwiftUI

struct PlumonContenedor: View {
    @ObservedObject var vm: RubikViewModel
    let abrirCompetencia: () -> Void
    @Binding var pestana: PestanaCuvoTimer
    @State private var movimientoPestanas = MovimientoPestanas<PestanaCuvoTimer>()
    private var movimiento = Movimiento()
    @Environment(\.colorScheme) private var esquema

    private var paleta: PaletaPlumon { PaletaPlumon(oscura: esquema == .dark) }

    var body: some View {
        DockInferiorCuvo(anclaje: DockFlotanteCuvo<PestanaCuvoTimer>.anclaje(para: .plumon),
                         oculto: vm.timerState.intentoActivo, corriendo: vm.timerState.estaCorriendo) { _ in
            ZStack {
                pantalla.intercambiarPestana(pestana, movimiento: movimientoPestanas)
            }
            .animarMovimiento(.navegacion, valor: pestana)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } dock: {
            barraPlumon.transition(movimiento.transicion(RespuestaMovimiento.barraCronometro))
        }
        .animarMovimiento(.estructura, valor: vm.timerState.intentoActivo, habilitado: !vm.timerState.intentoActivo)
        .ignoresSafeArea(.container, edges: vm.timerState.estaCorriendo ? .all : [])
        .background(paleta.fondo.ignoresSafeArea())
        .foregroundStyle(paleta.tinta)
        .tint(paleta.azul)
        .environment(\.plumon, paleta)
        .environment(\.temaApp, paleta.oscura ? .oscuro : .claro)
        .environment(\.colorScheme, paleta.oscura ? .dark : .light)
    }

    @ViewBuilder
    private var pantalla: some View {
        switch pestana {
        case .cronometro:
            PlumonCronometro(vm: vm, abrirCompetencia: abrirCompetencia)
        case .tiempos:
            PlumonTiempos(vm: vm)
        case .estadisticas:
            PlumonEstadisticas(vm: vm)
        case .sesiones:
            PlumonSesiones(vm: vm)
        case .ajustes:
            PlumonAjustes(vm: vm)
        }
    }

    private var barraPlumon: some View {
        DockFlotanteCuvo(diseno: .plumon, opciones: PestanaCuvoTimer.opcionesDock, seleccion: pestana) { nueva in
            movimientoPestanas.seleccionar(nueva, desde: pestana)
            pestana = nueva
        }
    }
}
