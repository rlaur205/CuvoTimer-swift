import SwiftUI

struct HorizonteContenedor: View {
    @ObservedObject var vm: RubikViewModel
    let abrirCompetencia: () -> Void
    @Binding var pestana: PestanaCuvoTimer
    @Environment(\.colorScheme) private var esquema
    @State private var movimientoPestanas = MovimientoPestanas<PestanaCuvoTimer>()

    private var paleta: PaletaHorizonte { PaletaHorizonte(oscura: esquema == .dark) }

    var body: some View {
        DockHorizonte(seleccion: MovimientoPestanas.seleccion($pestana, movimiento: $movimientoPestanas),
                      opciones: PestanaCuvoTimer.opcionesDock, paleta: paleta) { destino in
            pantalla(destino)
                .entradaPestana(destino, movimiento: movimientoPestanas)
        }
        .foregroundStyle(paleta.texto)
        .environment(\.horizonte, paleta)
    }

    @ViewBuilder
    private func pantalla(_ destino: PestanaCuvoTimer) -> some View {
        switch destino {
        case .cronometro: HorizonteCronometro(vm: vm, abrirCompetencia: abrirCompetencia)
        case .tiempos: HorizonteTiempos(vm: vm)
        case .estadisticas: HorizonteEstadisticas(vm: vm)
        case .sesiones: HorizonteSesiones(vm: vm)
        case .ajustes: HorizonteAjustes(vm: vm)
        }
    }
}
