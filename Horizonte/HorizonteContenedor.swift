import SwiftUI

struct HorizonteContenedor: View {
    @ObservedObject var vm: RubikViewModel
    let abrirCompetencia: () -> Void
    @Binding var pestana: PestanaCuvoTimer
    @Environment(\.colorScheme) private var esquema
    @State private var movimientoPestanas = MovimientoPestanas<PestanaCuvoTimer>()

    private var paleta: PaletaHorizonte { PaletaHorizonte(oscura: esquema == .dark) }

    var body: some View {
        TabView(selection: MovimientoPestanas.seleccion($pestana, movimiento: $movimientoPestanas)) {
            HorizonteCronometro(vm: vm, abrirCompetencia: abrirCompetencia)
                .entradaPestana(.cronometro, movimiento: movimientoPestanas)
                .tabItem {
                    Image(systemName: "stopwatch.fill")
                        .accessibilityLabel("Cronómetro")
                }
                .tag(PestanaCuvoTimer.cronometro)

            HorizonteTiempos(vm: vm)
                .entradaPestana(.tiempos, movimiento: movimientoPestanas)
                .tabItem {
                    Image(systemName: "tray")
                        .accessibilityLabel("Tiempos")
                }
                .tag(PestanaCuvoTimer.tiempos)

            HorizonteEstadisticas(vm: vm)
                .entradaPestana(.estadisticas, movimiento: movimientoPestanas)
                .tabItem {
                    Image(systemName: "chart.bar")
                        .accessibilityLabel("Estadísticas")
                }
                .tag(PestanaCuvoTimer.estadisticas)

            HorizonteSesiones(vm: vm)
                .entradaPestana(.sesiones, movimiento: movimientoPestanas)
                .tabItem {
                    Image(systemName: "archivebox")
                        .accessibilityLabel("Sesiones")
                }
                .tag(PestanaCuvoTimer.sesiones)

            HorizonteAjustes(vm: vm)
                .entradaPestana(.ajustes, movimiento: movimientoPestanas)
                .tabItem {
                    Image(systemName: "gearshape")
                        .accessibilityLabel("Ajustes")
                        .accessibilityIdentifier("tab-ajustes")
                }
                .tag(PestanaCuvoTimer.ajustes)
        }
        .tint(paleta.acento)
        .foregroundStyle(paleta.texto)
        .toolbarColorScheme(paleta.oscura ? .dark : .light, for: .tabBar)
        .environment(\.horizonte, paleta)
    }
}
