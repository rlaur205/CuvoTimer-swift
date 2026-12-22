import SwiftUI

struct TerminalContenedor: View {
    @ObservedObject var vm: RubikViewModel
    let abrirCompetencia: () -> Void
    @Binding var pestana: PestanaCuvoTimer
    let paleta: PaletaTerminal
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    private var movimiento = Movimiento()
    @State private var movimientoPestanas = MovimientoPestanas<PestanaCuvoTimer>()

    private var intentoActivo: Bool { pestana == .cronometro && vm.timerState.intentoActivo }
    var body: some View {
        ZStack(alignment: .bottom) {
            ZStack {
                pantalla
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(.bottom, pestana == .cronometro ? 72 : 0)
                    .intercambiarPestana(pestana, movimiento: movimientoPestanas)
            }
            .animarMovimiento(.navegacion, valor: pestana)
            ZStack {
                if !intentoActivo {
                    barra
                        .padding(.horizontal, 16)
                        .padding(.bottom, 10)
                        .transition(movimiento.transicion(RespuestaMovimiento.barraCronometro))
                }
            }
            .animarMovimiento(.estructura, valor: intentoActivo, habilitado: !intentoActivo)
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
                    movimientoPestanas.seleccionar(opcion, desde: pestana)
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
