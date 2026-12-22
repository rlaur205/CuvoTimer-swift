import SwiftUI

private extension PestanaCuvoTimer {
    var tituloPlumon: LocalizedStringKey {
        switch self {
        case .cronometro: "Cronómetro"
        case .tiempos: "Tiempos"
        case .estadisticas: "Estadísticas"
        case .sesiones: "Sesiones"
        case .ajustes: "Ajustes"
        }
    }

    var iconoPlumon: String {
        switch self {
        case .cronometro: "stopwatch"
        case .tiempos: "tray"
        case .estadisticas: "chart.bar"
        case .sesiones: "archivebox"
        case .ajustes: "gearshape"
        }
    }

    var idAccesibilidadPlumon: String? {
        if self == .ajustes { return "tab-ajustes" }
        return nil
    }
}

struct PlumonContenedor: View {
    @ObservedObject var vm: RubikViewModel
    let abrirCompetencia: () -> Void
    @Binding var pestana: PestanaCuvoTimer
    @State private var movimientoPestanas = MovimientoPestanas<PestanaCuvoTimer>()
    private var movimiento = Movimiento()
    @Environment(\.colorScheme) private var esquema

    private var paleta: PaletaPlumon { PaletaPlumon(oscura: esquema == .dark) }

    var body: some View {
        GeometryReader { espacio in
            let zonaSegura = espacio.safeAreaInsets.bottom

            ZStack {
                pantalla.intercambiarPestana(pestana, movimiento: movimientoPestanas)
            }
                .animarMovimiento(.navegacion, valor: pestana)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    if vm.timerState.intentoActivo {
                        Color.clear
                            .frame(height: zonaInferior(zonaSegura))
                            .allowsHitTesting(false)
                    } else {
                        barraPlumon
                            .padding(.bottom, zonaInferior(zonaSegura))
                            .transition(movimiento.transicion(RespuestaMovimiento.barraCronometro))
                    }
                }
                .animarMovimiento(.estructura, valor: vm.timerState.intentoActivo, habilitado: !vm.timerState.intentoActivo)
                .ignoresSafeArea(.container, edges: .bottom)
        }
        .ignoresSafeArea(.container, edges: vm.timerState.estaCorriendo ? .all : [])
        .background(paleta.fondo.ignoresSafeArea())
        .foregroundStyle(paleta.tinta)
        .tint(paleta.azul)
        .environment(\.plumon, paleta)
        .environment(\.temaApp, paleta.oscura ? .oscuro : .claro)
        .environment(\.colorScheme, paleta.oscura ? .dark : .light)
    }

    private func zonaInferior(_ segura: CGFloat) -> CGFloat {
        if vm.timerState.estaCorriendo { return 0 }
        return vm.timerState.intentoActivo ? segura : max(10, segura - 10)
    }

    @ViewBuilder
    private var pantalla: some View {
        switch pestana {
        case .cronometro:
            PlumonCronometro(vm: vm, abrirCompetencia: abrirCompetencia)
        case .tiempos:
            PlumonTiempos(vm: vm)
        case .estadisticas:
            PlumonEstadisticas(vm: vm)
        case .sesiones:
            PlumonSesiones(vm: vm)
        case .ajustes:
            PlumonAjustes(vm: vm)
        }
    }

    private var barraPlumon: some View {
        BarraPlumon(opciones: PestanaCuvoTimer.allCases.map {
            ($0, $0.tituloPlumon, $0.iconoPlumon, $0.idAccesibilidadPlumon)
        }, pestana: pestana) { nueva in
            movimientoPestanas.seleccionar(nueva, desde: pestana)
            pestana = nueva
        }
    }
}

struct BarraPlumon<Destino: Hashable>: View {
    let opciones: [(Destino, LocalizedStringKey, String, String?)]
    let pestana: Destino
    let seleccionar: (Destino) -> Void
    @State private var animarSeleccion = false
    @Environment(\.plumon) private var paleta
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento

    var body: some View {
        HStack(spacing: 2) {
            ForEach(opciones.indices, id: \.self) { idx in
                let (opcion, titulo, icono, id) = opciones[idx]
                let elegida = pestana == opcion
                let boton = Button {
                    guard opcion != pestana else { return }
                    animarSeleccion = true
                    seleccionar(opcion)
                } label: {
                    ZStack {
                        if elegida {
                            CirculoPestanaPlumon(
                                semilla: 730 + idx,
                                color: paleta.azul,
                                animarAlAparecer: animarSeleccion,
                                reducirMovimiento: reducirMovimiento
                            )
                        }
                        Image(systemName: icono)
                            .font(.system(size: 19, weight: elegida ? .bold : .semibold))
                            .foregroundStyle(elegida ? paleta.azul : paleta.tinta.opacity(0.82))
                    }
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(titulo)
                .accessibilityAddTraits(elegida ? .isSelected : [])

                if let id {
                    boton.accessibilityIdentifier(id)
                } else {
                    boton
                }
            }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 4)
        .background {
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(paleta.fondo)
                .shadow(color: .black.opacity(paleta.oscura ? 0.40 : 0.22), radius: 8, x: 0, y: 4)
        }
        .marcoPlumon(color: paleta.tinta, semilla: 701, grosor: 3.4, radio: 26)
        .padding(.horizontal, 18)
        .padding(.top, 4)
    }
}

struct CirculoPestanaPlumon: View {
    private var movimiento = Movimiento()
    let semilla: Int
    let color: Color
    let animarAlAparecer: Bool
    let reducirMovimiento: Bool

    @State private var progreso: CGFloat

    init(semilla: Int, color: Color, animarAlAparecer: Bool, reducirMovimiento: Bool) {
        self.semilla = semilla
        self.color = color
        self.animarAlAparecer = animarAlAparecer
        self.reducirMovimiento = reducirMovimiento
        _progreso = State(initialValue: (animarAlAparecer && !reducirMovimiento) ? 0 : 1)
    }

    var body: some View {
        PlumonCirculoForma(semilla: semilla, grosor: 2.5, vueltasExtra: 0.09, progreso: progreso)
            .fill(color)
            .frame(width: 44, height: 36)
            .accessibilityHidden(true)
            .onAppear {
                guard animarAlAparecer, !reducirMovimiento, progreso < 1 else { return }
                withAnimation(movimiento.animacion(.panel, alternativa: .easeOut(duration: 0.25))) {
                    progreso = 1
                }
            }
    }
}
