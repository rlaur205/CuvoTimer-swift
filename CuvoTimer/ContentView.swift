import SwiftUI

enum PestanaCuvoTimer: CaseIterable {
    case cronometro, tiempos, estadisticas, sesiones, ajustes
}

struct ContentView: View {
    @StateObject var vm = RubikViewModel()
    @StateObject private var simulador = SimuladorCompetencia()
    @AppStorage("temaApp") private var temaElegido: TemaApp = .claro
    @AppStorage("temaDelSistema") private var temaDelSistema = true
    @AppStorage(AparienciaRetro.claveActivada) private var retroActivo = false
    @AppStorage(AparienciaRetro.claveOscura) private var retroOscuro = false
    @AppStorage(IdiomaAjuste.clave) private var idiomaElegido: IdiomaAjuste = .sistema
    @State private var pestana: PestanaCuvoTimer = .cronometro
    @State private var mostrarCompetencia = false
    @Environment(\.colorScheme) private var colorScheme

    private var temaEfectivo: TemaApp {
        guard temaDelSistema else { return temaElegido }
        return colorScheme == .dark ? .oscuro : .claro
    }

    private var esquemaManual: ColorScheme {
        retroActivo ? (retroOscuro ? .dark : .light) : temaElegido.colorScheme
    }

    var body: some View {
        Group {
            if retroActivo {
                RetroContenedor(vm: vm, simulador: simulador, abrirCompetencia: abrirCompetencia, pestana: $pestana)
            } else {
                interfazOriginal
            }
        }
        .environment(\.locale, idiomaElegido.locale)
        .preferredColorScheme(temaDelSistema ? nil : esquemaManual)
        .fullScreenCover(isPresented: $mostrarCompetencia) {
            let esquema = retroActivo ? (temaDelSistema ? colorScheme : esquemaManual) : temaEfectivo.colorScheme
            CompetenciasView(simulador: simulador, estiloRetro: retroActivo)
                .environment(\.locale, idiomaElegido.locale)
                .environment(\.temaApp, temaEfectivo)
                .environment(\.colorScheme, esquema)
                .environment(\.retro, PaletaRetro(oscura: esquema == .dark))
        }
    }

    private func abrirCompetencia() {
        mostrarCompetencia = true
    }

    private var interfazOriginal: some View {
        TabView(selection: $pestana) {
            CronometroView(vm: vm, simulador: simulador, abrirCompetencia: abrirCompetencia)
                .onAppear { vm.actualizarVista() }
                .tabItem {
                    Image(systemName: "stopwatch.fill").accessibilityLabel("Cronómetro")
                }
                .tag(PestanaCuvoTimer.cronometro)

            ListaTiemposView(vm: vm)
                .onAppear { vm.actualizarVista() }
                .tabItem {
                    Image(systemName: "tray").accessibilityLabel("Tiempos")
                }
                .tag(PestanaCuvoTimer.tiempos)

            EstadisticasView(vm: vm)
                .onAppear { vm.actualizarVista() }
                .tabItem {
                    Image(systemName: "chart.bar").accessibilityLabel("Estadísticas")
                }
                .tag(PestanaCuvoTimer.estadisticas)

            CategoriasView(vm: vm)
                .onAppear { vm.actualizarVista() }
                .tabItem {
                    Image(systemName: "archivebox").accessibilityLabel("Sesiones")
                }
                .tag(PestanaCuvoTimer.sesiones)
            

            AjustesView(vm: vm)
                .tabItem {
                    Image(systemName: "gearshape")
                        .accessibilityLabel("Ajustes")
                        .accessibilityIdentifier("tab-ajustes")
                }
                .tag(PestanaCuvoTimer.ajustes)
        }
        .tint(temaEfectivo.acento)
        .background(temaEfectivo.fondo.ignoresSafeArea())
        .foregroundStyle(temaEfectivo.texto)
        .toolbarBackground(temaEfectivo.fondo, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
        .toolbarColorScheme(temaEfectivo.colorScheme, for: .tabBar)
        .environment(\.temaApp, temaEfectivo)
        .environment(\.colorScheme, temaEfectivo.colorScheme)
    }
}

#Preview {
    ContentView()
}
