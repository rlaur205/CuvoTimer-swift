import SwiftUI

struct TerminalContenedor: View {
    @ObservedObject var vm: RubikViewModel
    let abrirCompetencia: () -> Void
    @Binding var pestana: PestanaCuvoTimer
    let paleta: PaletaTerminal
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    @State private var direccion: CGFloat = 1

    private var intentoActivo: Bool { pestana == .cronometro && vm.timerState.intentoActivo }
    var body: some View {
        ZStack(alignment: .bottom) {
            ZStack {
                pantalla
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(.bottom, pestana == .cronometro ? 72 : 0)
                    .id(pestana)
                    .transition(transicionPantalla)
            }
            .animation(reducirMovimiento ? nil : .terminalResorte, value: pestana)
            ZStack {
                if !intentoActivo {
                    barra
                        .padding(.horizontal, 16)
                        .padding(.bottom, 10)
                        .transition(transicionBarra)
                }
            }
            .animation(reducirMovimiento ? nil : .terminalResorte, value: intentoActivo)
        }
            .overlay {
                if intentoActivo && vm.timerState.estaCorriendo {
                    Color.clear
                        .contentShape(Rectangle())
                        .onTapGesture(perform: vm.detenerResolucion)
                        .ignoresSafeArea(.container)
                        .accessibilityHidden(true)
                }
            }
            .background(paleta.fondo.ignoresSafeArea())
            .aparienciaTerminal(paleta.tema)
            .environment(\.temaApp, paleta.tema)
            .environment(\.colorScheme, paleta.oscura ? .dark : .light)
            .animation(reducirMovimiento ? nil : .terminalFundido(0.28), value: paleta.oscura)
            .onChange(of: pestana) { _, _ in vm.actualizarVista() }
    }

    private var transicionPantalla: AnyTransition {
        guard !reducirMovimiento else { return .identity }
        return .asymmetric(
            insertion: .modifier(
                active: DesplazamientoPestanaTerminal(fraccion: direccion / 7),
                identity: DesplazamientoPestanaTerminal(fraccion: 0)
            ).animation(.terminalResorte).combined(with: .opacity.animation(.terminalFundido(0.20))),
            removal: .modifier(
                active: DesplazamientoPestanaTerminal(fraccion: -direccion / 9),
                identity: DesplazamientoPestanaTerminal(fraccion: 0)
            ).animation(.terminalResorte).combined(with: .opacity.animation(.terminalFundido(0.15)))
        )
    }

    private var transicionBarra: AnyTransition {
        guard !reducirMovimiento else { return .identity }
        return .asymmetric(
            insertion: .offset(y: 72).animation(.terminalResorte)
                .combined(with: .opacity.animation(.terminalFundido(0.22))),
            removal: .offset(y: 72).animation(.terminalResorteRapido)
                .combined(with: .opacity.animation(.terminalFundido(0.14)))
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
