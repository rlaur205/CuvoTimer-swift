import SwiftUI

struct HorizonteContenedor: View {
    @ObservedObject var vm: RubikViewModel
    let abrirCompetencia: () -> Void
    @Binding var pestana: PestanaCuvoTimer
    @Environment(\.colorScheme) private var esquema

    private var paleta: PaletaHorizonte { PaletaHorizonte(oscura: esquema == .dark) }

    var body: some View {
        TabView(selection: $pestana) {
            HorizonteCronometro(vm: vm, abrirCompetencia: abrirCompetencia)
                .onAppear { vm.actualizarVista() }
                .tabItem {
                    Image(systemName: "stopwatch.fill")
                        .accessibilityLabel("Cronómetro")
                }
                .tag(PestanaCuvoTimer.cronometro)

            HorizonteTiempos(vm: vm)
                .onAppear { vm.actualizarVista() }
                .tabItem {
                    Image(systemName: "tray")
                        .accessibilityLabel("Tiempos")
                }
                .tag(PestanaCuvoTimer.tiempos)

            HorizonteEstadisticas(vm: vm)
                .onAppear { vm.actualizarVista() }
                .tabItem {
                    Image(systemName: "chart.bar")
                        .accessibilityLabel("Estadísticas")
                }
                .tag(PestanaCuvoTimer.estadisticas)

            HorizonteSesiones(vm: vm)
                .onAppear { vm.actualizarVista() }
                .tabItem {
                    Image(systemName: "archivebox")
                        .accessibilityLabel("Sesiones")
                }
                .tag(PestanaCuvoTimer.sesiones)

            HorizonteAjustes(vm: vm)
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
