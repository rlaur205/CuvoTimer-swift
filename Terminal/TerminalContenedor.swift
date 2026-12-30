import SwiftUI

struct TerminalContenedor: View {
    @ObservedObject var vm: RubikViewModel
    let abrirCompetencia: () -> Void
    @Binding var pestana: PestanaCuvoTimer
    let paleta: PaletaTerminal
    var body: some View {
        DockFlotanteCronometro(diseno: .terminal, seleccion: $pestana, opciones: PestanaCuvoTimer.opcionesDock,
                               intentoActivo: vm.timerState.intentoActivo, corriendo: vm.timerState.estaCorriendo,
                               tocarCronometro: vm.detenerResolucion, pantalla: pantalla)
            .environment(\.temaApp, paleta.tema)
            .environment(\.colorScheme, paleta.oscura ? .dark : .light)
    }

    @ViewBuilder
    private func pantalla(_ destino: PestanaCuvoTimer) -> some View {
        switch destino {
        case .cronometro: CronometroView(vm: vm, abrirCompetencia: abrirCompetencia)
        case .tiempos: ListaTiemposView(vm: vm)
        case .estadisticas: EstadisticasView(vm: vm)
        case .sesiones: CategoriasView(vm: vm)
        case .ajustes: AjustesView(vm: vm)
        }
    }
}

extension Animation {
    static var terminalResorte: Self {
        .interpolatingSpring(stiffness: 380, damping: 2 * 0.82 * sqrt(380))
    }

    static var terminalResorteRapido: Self {
        .interpolatingSpring(stiffness: 620, damping: 2 * 0.65 * sqrt(620))
    }

    static func terminalFundido(_ duracion: Double) -> Self {
        .timingCurve(0.4, 0, 0.2, 1, duration: duracion)
    }
}

extension AnyTransition {
    static var terminalElementoLista: Self {
        .asymmetric(
            insertion: .opacity.animation(.terminalFundido(0.22)),
            removal: .opacity.animation(.terminalFundido(0.18))
        )
    }
}
