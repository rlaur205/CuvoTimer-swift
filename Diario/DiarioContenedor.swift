import SwiftUI

struct DiarioContenedor: View {
    @ObservedObject var vm: RubikViewModel
    let abrirCompetencia: () -> Void
    @Binding var pestana: PestanaCuvoTimer
    @Environment(\.temaApp) private var tema
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    @State private var direccion: CGFloat = 1

    var body: some View {
        ZStack(alignment: .bottom) {
            FondoPapelDiario(paleta: tema.paletaDiario).ignoresSafeArea()
            ZStack {
                pantalla
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(.bottom, pestana == .cronometro && !vm.timerState.intentoActivo ? 62.5 + BarraDiario<PestanaCuvoTimer>.margenInferior : 0)
                    .id(pestana)
                    .transition(transicion)
            }
            .animation(reducirMovimiento ? nil : .terminalResorte, value: pestana)
            ZStack {
                if !(pestana == .cronometro && vm.timerState.intentoActivo) {
                    barra
                        .transition(reducirMovimiento ? .identity : .asymmetric(
                            insertion: .offset(y: 58).animation(.terminalResorte)
                                .combined(with: .opacity.animation(.terminalFundido(0.22))),
                            removal: .offset(y: 58).animation(.terminalResorteRapido)
                                .combined(with: .opacity.animation(.terminalFundido(0.14)))
                        ))
                }
            }
            .animation(reducirMovimiento ? nil : .terminalResorte, value: vm.timerState.intentoActivo)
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

    private var transicion: AnyTransition {
        guard !reducirMovimiento else { return .identity }
        return .asymmetric(
            insertion: .modifier(active: DesplazamientoDiario(fraccion: direccion / 7), identity: DesplazamientoDiario(fraccion: 0))
                .animation(.terminalResorte).combined(with: .opacity.animation(.terminalFundido(0.20))),
            removal: .modifier(active: DesplazamientoDiario(fraccion: -direccion / 9), identity: DesplazamientoDiario(fraccion: 0))
                .animation(.terminalResorte).combined(with: .opacity.animation(.terminalFundido(0.15)))
        )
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

    private var barra: some View {
        let opciones: [(PestanaCuvoTimer, LocalizedStringKey, String, PaletaDiario.Tinta)] = [
            (.cronometro, "Cronómetro", "stopwatch", .bermellon),
            (.tiempos, "Tiempos", "tray", .cobalto),
            (.estadisticas, "Estadísticas", "chart.bar.xaxis", .esmeralda),
            (.sesiones, "Sesiones", "archivebox", .ocre),
            (.ajustes, "Ajustes", "gearshape", .ciruela)
        ]
        return BarraDiario(opciones: opciones, pestana: pestana, prefijo: "diario-tab") { nueva in
            let anterior = opciones.firstIndex { $0.0 == pestana } ?? 0
            let destino = opciones.firstIndex { $0.0 == nueva } ?? 0
            direccion = destino >= anterior ? 1 : -1
            pestana = nueva
        }
    }
}

struct BarraDiario<Destino: Hashable>: View {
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
                    .animation(reducirMovimiento ? nil : .terminalFundido(0.28), value: opciones[seleccion].3)
                    .frame(width: ancho)
                    .offset(x: ancho * CGFloat(seleccion))
                    .animation(reducirMovimiento ? nil : .terminalResorteRapido, value: seleccion)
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
                                .animation(reducirMovimiento ? nil : .terminalFundido(0.28), value: activa)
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

struct DesplazamientoDiario: GeometryEffect {
    var fraccion: CGFloat
    var animatableData: CGFloat {
        get { fraccion }
        set { fraccion = newValue }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: size.width * fraccion, y: 0))
    }
}

struct PestanaDiarioBoton: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reducirMovimiento ? 0.88 : 1)
            .animation(reducirMovimiento ? nil : .interpolatingSpring(stiffness: 500, damping: sqrt(500)),
                       value: configuration.isPressed)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
    }
}
