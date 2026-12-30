import SwiftUI

struct DiarioContenedor: View {
    @ObservedObject var vm: RubikViewModel
    let abrirCompetencia: () -> Void
    @Binding var pestana: PestanaCuvoTimer
    var body: some View {
        DockFlotanteCronometro(diseno: .diario, seleccion: $pestana, opciones: PestanaCuvoTimer.opcionesDock,
                                intentoActivo: vm.timerState.intentoActivo, corriendo: vm.timerState.estaCorriendo,
                                tocarCronometro: vm.detenerResolucion, pantalla: pantalla)
    }

    @ViewBuilder
    private func pantalla(_ destino: PestanaCuvoTimer) -> some View {
        switch destino {
        case .cronometro: DiarioCronometro(vm: vm, abrirCompetencia: abrirCompetencia)
        case .tiempos: ListaTiemposView(vm: vm)
        case .estadisticas: DiarioEstadisticas(vm: vm)
        case .sesiones: CategoriasView(vm: vm)
        case .ajustes: AjustesView(vm: vm)
        }
    }

}
