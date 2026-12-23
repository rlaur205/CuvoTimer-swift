import SwiftUI

struct DiarioContenedor: View {
    @ObservedObject var vm: RubikViewModel
    let abrirCompetencia: () -> Void
    @Binding var pestana: PestanaCuvoTimer
    @Environment(\.temaApp) private var tema
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    @State private var movimientoPestanas = MovimientoPestanas<PestanaCuvoTimer>()
    private var movimiento = Movimiento()

    var body: some View {
        ZStack(alignment: .bottom) {
            FondoPapelDiario(paleta: tema.paletaDiario).equatable().ignoresSafeArea()
            ZStack {
                pantalla
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(.bottom, pestana == .cronometro && !vm.timerState.intentoActivo ? 62.5 + BarraDiario<PestanaCuvoTimer>.margenInferior : 0)
                    .intercambiarPestana(pestana, movimiento: movimientoPestanas)
            }
            .animarMovimiento(.navegacion, valor: pestana)
            ZStack {
                if !(pestana == .cronometro && vm.timerState.intentoActivo) {
                    barra
                        .transition(movimiento.transicion(RespuestaMovimiento.barraCronometro))
                }
            }
            .animarMovimiento(.estructura, valor: vm.timerState.intentoActivo, habilitado: !vm.timerState.intentoActivo)
        }
        .overlay {
            if pestana == .cronometro && vm.timerState.estaCorriendo {
                Color.clear.contentShape(Rectangle())
                    .onTapGesture(perform: vm.detenerResolucion)
                    .ignoresSafeArea(.container)
                    .accessibilityHidden(true)
            }
        }
        .foregroundStyle(tema.texto)
        .tint(tema.acento)
        .animation(reducirMovimiento ? nil : .terminalFundido(0.28), value: tema.colorScheme)
    }

    @ViewBuilder
    private var pantalla: some View {
        switch pestana {
        case .cronometro: DiarioCronometro(vm: vm, abrirCompetencia: abrirCompetencia)
        case .tiempos: ListaTiemposView(vm: vm)
        case .estadisticas: DiarioEstadisticas(vm: vm)
        case .sesiones: CategoriasView(vm: vm)
        case .ajustes: AjustesView(vm: vm)
        }
    }

    private static let opcionesBarra: [(PestanaCuvoTimer, LocalizedStringKey, String, PaletaDiario.Tinta)] = [
        (.cronometro, "Cronómetro", "stopwatch", .bermellon),
        (.tiempos, "Tiempos", "tray", .cobalto),
        (.estadisticas, "Estadísticas", "chart.bar.xaxis", .esmeralda),
        (.sesiones, "Sesiones", "archivebox", .ocre),
        (.ajustes, "Ajustes", "gearshape", .ciruela)
    ]

    private var barra: some View {
        BarraDiario(opciones: Self.opcionesBarra, pestana: pestana, prefijo: "diario-tab") { nueva in
            movimientoPestanas.seleccionar(nueva, desde: pestana)
            pestana = nueva
        }
    }
}

struct BarraDiario<Destino: Hashable>: View {
    private var movimiento = Movimiento()
    static var margenInferior: CGFloat { 9 }
    let opciones: [(Destino, LocalizedStringKey, String, PaletaDiario.Tinta)]
    let pestana: Destino
    let prefijo: String
    let seleccionar: (Destino) -> Void
    @Environment(\.temaApp) private var tema
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento

    var body: some View {
        let paleta = tema.paletaDiario
        let seleccion = opciones.firstIndex { $0.0 == pestana } ?? 0
        return GeometryReader { espacio in
            let ancho = espacio.size.width / CGFloat(opciones.count)
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(paleta.acento(opciones[seleccion].3))
                    .animation(movimiento.animacion(.seleccion, alternativa: reducirMovimiento ? nil : .terminalFundido(0.28)), value: opciones[seleccion].3)
                    .frame(width: ancho)
                    .offset(x: ancho * CGFloat(seleccion))
                    .animation(movimiento.animacion(.navegacion, alternativa: reducirMovimiento ? nil : .terminalResorteRapido), value: seleccion)
                    .allowsHitTesting(false)
                HStack(spacing: 0) {
                    ForEach(opciones.indices, id: \.self) { indice in
                        let (opcion, titulo, icono, tinta) = opciones[indice]
                        let activa = opcion == pestana
                        Button {
                            seleccionar(opcion)
                        } label: {
                            GlifoTerminal(sistema: icono, tamano: 22)
                                .foregroundStyle(activa ? paleta.sobre(tinta) : paleta.texto.opacity(0.76))
                                .animation(movimiento.animacion(.seleccion, alternativa: reducirMovimiento ? nil : .terminalFundido(0.28)), value: activa)
                        }
                        .buttonStyle(PestanaDiarioBoton())
                        .accessibilityLabel(titulo)
                        .accessibilityAddTraits(activa ? .isSelected : [])
                        .accessibilityIdentifier("\(prefijo)-\(opcion)")
                    }
                }
            }
        }
        .frame(height: 48)
        .padding(5)
        .recorteDiario(paleta, radio: 28, sombra: 3.5)
        .padding(.leading, 16)
        .padding(.trailing, 19.5)
        .padding(.bottom, Self.margenInferior)
    }
}

struct PestanaDiarioBoton: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reducirMovimiento ? 0.88 : 1)
            .animarMovimiento(configuration.isPressed ? .pulsacion : .liberacion, valor: configuration.isPressed)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
    }
}
