import SwiftUI

private extension PestanaCuvoTimer {
    var titulo: LocalizedStringKey {
        switch self {
        case .cronometro: "Cronómetro"
        case .tiempos: "Tiempos"
        case .estadisticas: "Estadísticas"
        case .sesiones: "Sesiones"
        case .ajustes: "Ajustes"
        }
    }

    var icono: String {
        switch self {
        case .cronometro: "stopwatch"
        case .tiempos: "list.bullet.rectangle"
        case .estadisticas: "chart.bar.xaxis"
        case .sesiones: "square.stack"
        case .ajustes: "slider.horizontal.3"
        }
    }
}

struct RetroContenedor: View {
    @ObservedObject var vm: RubikViewModel
    let abrirCompetencia: () -> Void
    @Binding var pestana: PestanaCuvoTimer
    @Environment(\.colorScheme) private var esquema
    @Environment(\.layoutDirection) private var direccionLectura
    @State private var pestanas = MovimientoPestanas<PestanaCuvoTimer>()
    private var movimiento = Movimiento()
    private var paleta: PaletaRetro { PaletaRetro(oscura: esquema == .dark) }

    var body: some View {
        GeometryReader { espacio in
            let zonaInferior = espacio.safeAreaInsets.bottom
            ZStack {
                pantalla
                    .id(pestana)
                    .transition(movimiento.transicion(
                        pestanas.entrada(para: pestana)?.intercambio(direccionLectura: direccionLectura) ?? .opacity,
                        alternativa: .opacity.combined(with: .offset(y: 9))
                    ))
            }
            .animarMovimiento(.navegacion, valor: pestana)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if vm.timerState.intentoActivo {
                    Color.clear
                        .frame(height: zonaInferiorRetro(zonaInferior))
                        .allowsHitTesting(false)
                } else {
                    barra
                        .padding(.bottom, zonaInferiorRetro(zonaInferior))
                        .transition(movimiento.transicion(.offset(y: 20).combined(with: .opacity)))
                }
            }
            .animarMovimiento(.estructura, valor: vm.timerState.intentoActivo, habilitado: !vm.timerState.intentoActivo)
            .ignoresSafeArea(.container, edges: .bottom)
        }
        .ignoresSafeArea(.container, edges: vm.timerState.estaCorriendo ? .all : [])
        .background(paleta.fondo.ignoresSafeArea())
        .foregroundStyle(paleta.texto)
        .tint(paleta.oscura ? paleta.lima : paleta.tinta)
        .environment(\.retro, paleta)
    }

    private func zonaInferiorRetro(_ segura: CGFloat) -> CGFloat {
        if vm.timerState.estaCorriendo { return 0 }
        return vm.timerState.intentoActivo ? segura : max(10, segura - 12)
    }

    @ViewBuilder private var pantalla: some View {
        switch pestana {
        case .cronometro: RetroCronometro(vm: vm, abrirCompetencia: abrirCompetencia)
        case .tiempos: RetroTiempos(vm: vm)
        case .estadisticas: RetroEstadisticas(vm: vm)
        case .sesiones: RetroSesiones(vm: vm)
        case .ajustes: RetroAjustes(vm: vm)
        }
    }

    private var barra: some View {
        BarraRetro(opciones: PestanaCuvoTimer.allCases.map { ($0, $0.titulo, $0.icono) },
                   pestana: pestana, prefijo: "retro-tab") { nueva in
            pestanas.seleccionar(nueva, desde: pestana)
            pestana = nueva
        }
    }
}

struct BarraRetro<Destino: Hashable>: View {
    let opciones: [(Destino, LocalizedStringKey, String)]
    let pestana: Destino
    let prefijo: String
    let seleccionar: (Destino) -> Void
    @Environment(\.retro) private var paleta
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    private var movimiento = Movimiento()
    private let separacionPestanas: CGFloat = 2

    var body: some View {
        HStack(spacing: separacionPestanas) {
            ForEach(opciones.indices, id: \.self) { indice in
                let (opcion, titulo, icono) = opciones[indice]
                let elegida = pestana == opcion
                Button {
                    if movimiento.habilitado {
                        seleccionar(opcion)
                    } else {
                        withAnimation(reducirMovimiento ? nil : .spring(response: 0.40, dampingFraction: 0.78)) {
                            seleccionar(opcion)
                        }
                    }
                } label: {
                    Image(systemName: icono)
                        .font(.system(size: 21, weight: .bold))
                        .scaleEffect(elegida && !reducirMovimiento ? 1.15 : 1)
                        .offset(y: elegida && !reducirMovimiento ? -1 : 0)
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                        .foregroundStyle(elegida ? paleta.tinta : paleta.texto)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PulsacionPlana())
                .accessibilityLabel(titulo)
                .accessibilityAddTraits(elegida ? .isSelected : [])
                .accessibilityIdentifier("\(prefijo)-\(opcion)")
            }
        }
        .background {
            GeometryReader { espacio in
                let pestanas = opciones.map { $0.0 }
                let ancho = (espacio.size.width - separacionPestanas * CGFloat(pestanas.count - 1)) / CGFloat(pestanas.count)
                let indice = CGFloat(pestanas.firstIndex(of: pestana) ?? 0)
                Capsule()
                    .fill(paleta.lima)
                    .frame(width: max(0, ancho), height: espacio.size.height)
                    .offset(x: indice * (ancho + separacionPestanas))
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
        .animarMovimiento(.navegacion, valor: pestana)
        .padding(4)
        .cajaRetro(radio: 28)
        .padding(.horizontal, 16)
        .padding(.top, 7)
    }
}
