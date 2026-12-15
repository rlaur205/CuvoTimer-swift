import SwiftUI

struct TerminalContenedor: View {
    @ObservedObject var vm: RubikViewModel
    let abrirCompetencia: () -> Void
    @Binding var pestana: PestanaCuvoTimer
    let paleta: PaletaTerminal
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    @State private var direccion: CGFloat = 1

    private var intentoActivo: Bool { pestana == .cronometro && vm.timerState.intentoActivo }
    private var deslizamiento: Animation? {
        reducirMovimiento ? nil : .interpolatingSpring(stiffness: 380, damping: 2 * 0.82 * sqrt(380))
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            ZStack {
                pantalla
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(.bottom, pestana == .cronometro && !intentoActivo ? 72 : 0)
                    .id(pestana)
                    .transition(transicionPantalla)
            }
            .animation(deslizamiento, value: pestana)
            ZStack {
                if !intentoActivo {
                    barra
                        .padding(.horizontal, 16)
                        .padding(.bottom, 10)
                        .transition(reducirMovimiento ? .identity : .move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(deslizamiento, value: intentoActivo)
        }
            .ignoresSafeArea(.container, edges: intentoActivo && vm.timerState.estaCorriendo ? .all : [])
            .background(paleta.fondo.ignoresSafeArea())
            .aparienciaTerminal(paleta.tema)
            .environment(\.temaApp, paleta.tema)
            .environment(\.colorScheme, paleta.oscura ? .dark : .light)
            .onChange(of: pestana) { _, _ in vm.actualizarVista() }
    }

    private var transicionPantalla: AnyTransition {
        guard !reducirMovimiento else { return .identity }
        return .asymmetric(
            insertion: .modifier(
                active: DesplazamientoPestanaTerminal(fraccion: direccion / 7),
                identity: DesplazamientoPestanaTerminal(fraccion: 0)
            ).combined(with: .opacity),
            removal: .modifier(
                active: DesplazamientoPestanaTerminal(fraccion: -direccion / 9),
                identity: DesplazamientoPestanaTerminal(fraccion: 0)
            ).combined(with: .opacity)
        )
    }

    @ViewBuilder
    private var pantalla: some View {
        switch pestana {
        case .cronometro: CronometroView(vm: vm, abrirCompetencia: abrirCompetencia)
        case .tiempos: ListaTiemposView(vm: vm)
        case .estadisticas: EstadisticasView(vm: vm)
        case .sesiones: CategoriasView(vm: vm)
        case .ajustes: AjustesView(vm: vm)
        }
    }

    private var barra: some View {
        let opciones = PestanaCuvoTimer.allCases
        return BarraTerminal(
            paleta: paleta,
            indiceActivo: opciones.firstIndex(of: pestana),
            cantidadOpciones: opciones.count
        ) {
            ForEach(opciones, id: \.self) { opcion in
                let (titulo, icono) = datos(opcion)
                BotonPestanaTerminal(titulo: titulo, icono: icono, activa: pestana == opcion, paleta: paleta,
                                    usaIndicadorCompartido: true) {
                    if let actual = opciones.firstIndex(of: pestana), let siguiente = opciones.firstIndex(of: opcion) {
                        direccion = siguiente >= actual ? 1 : -1
                    }
                    pestana = opcion
                }
                .accessibilityIdentifier("terminal-tab-\(opcion)")
            }
        }
    }

    private func datos(_ opcion: PestanaCuvoTimer) -> (LocalizedStringKey, String) {
        switch opcion {
        case .cronometro: ("Cronómetro", "stopwatch")
        case .tiempos: ("Tiempos", "tray")
        case .estadisticas: ("Estadísticas", "chart.bar.xaxis")
        case .sesiones: ("Sesiones", "archivebox")
        case .ajustes: ("Ajustes", "gearshape")
        }
    }
}

private struct DesplazamientoPestanaTerminal: GeometryEffect {
    var fraccion: CGFloat

    var animatableData: CGFloat {
        get { fraccion }
        set { fraccion = newValue }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: size.width * fraccion, y: 0))
    }
}
