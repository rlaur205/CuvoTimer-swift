import SwiftUI

struct ArcadeContenedor: View {
    @ObservedObject var vm: RubikViewModel
    let abrirCompetencia: () -> Void
    @Binding var pestana: PestanaCuvoTimer
    var body: some View {
        DockFlotanteCronometro(diseno: .arcade, seleccion: $pestana, opciones: PestanaCuvoTimer.opcionesDock,
                               intentoActivo: vm.timerState.intentoActivo, corriendo: vm.timerState.estaCorriendo,
                               tocarCronometro: vm.detenerResolucion, pantalla: pantalla)
    }

    @ViewBuilder private func pantalla(_ destino: PestanaCuvoTimer) -> some View {
        switch destino {
        case .cronometro: ArcadeCronometro(vm: vm, abrirCompetencia: abrirCompetencia)
        case .tiempos: ListaTiemposView(vm: vm)
        case .estadisticas: ArcadeEstadisticas(vm: vm)
        case .sesiones: CategoriasView(vm: vm)
        case .ajustes: AjustesView(vm: vm)
        }
    }
}
