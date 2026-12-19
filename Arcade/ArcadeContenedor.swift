import SwiftUI

struct ArcadeContenedor: View {
    @ObservedObject var vm: RubikViewModel
    let abrirCompetencia: () -> Void
    @Binding var pestana: PestanaCuvoTimer
    @Environment(\.temaApp) private var tema
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    @State private var direccion: CGFloat = 1
    private let altoIconosDock: CGFloat = 48
    private let rellenoVerticalDock: CGFloat = 6

    private static let opciones: [(PestanaCuvoTimer, LocalizedStringKey, String, String, PaletaArcade.Tinta)] = [
        (.cronometro, "Cronómetro", "stopwatch", "stopwatch.fill", .rojo),
        (.tiempos, "Tiempos", "tray", "tray.fill", .cian),
        (.estadisticas, "Estadísticas", "chart.bar.xaxis", "chart.bar.fill", .amarillo),
        (.sesiones, "Sesiones", "archivebox", "archivebox.fill", .verde),
        (.ajustes, "Ajustes", "gearshape", "gearshape.fill", .magenta)
    ]

    var body: some View {
        let enCurso = pestana == .cronometro && vm.timerState.intentoActivo
        let espacioDock = altoIconosDock + 2 * rellenoVerticalDock + BarraArcade<PestanaCuvoTimer>.margenInferior
        return ZStack(alignment: .bottom) {
            FondoArcade(paleta: tema.paletaArcade, intentoActivo: enCurso).ignoresSafeArea()
            ZStack {
                pantalla
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(.bottom, pestana == .cronometro && !enCurso ? espacioDock : 0)
                    .id(pestana)
                    .transition(transicion)
            }
            .animation(reducirMovimiento ? nil : .terminalResorte, value: pestana)
            ZStack {
                if !enCurso {
                    barra
                        .transition(reducirMovimiento ? .identity : .asymmetric(
                            insertion: .offset(y: 60).animation(.terminalResorte)
                                .combined(with: .opacity.animation(.terminalFundido(0.22))),
                            removal: .offset(y: 60).animation(.terminalResorteRapido)
                                .combined(with: .opacity.animation(.terminalFundido(0.14)))))
                }
            }
            .animation(reducirMovimiento ? nil : .terminalResorte, value: enCurso)
        }
        .overlay {
            if enCurso && vm.timerState.estaCorriendo {
                Color.clear.contentShape(Rectangle()).onTapGesture(perform: vm.detenerResolucion)
                    .ignoresSafeArea().accessibilityHidden(true)
            }
        }
        .foregroundStyle(tema.texto)
        .tint(tema.acento)
        .animation(reducirMovimiento ? nil : .terminalFundido(0.28), value: tema)
        .onChange(of: pestana) { _, _ in vm.actualizarVista() }
    }

    private var transicion: AnyTransition {
        guard !reducirMovimiento else { return .identity }
        return .asymmetric(
            insertion: .modifier(active: DesplazamientoDiario(fraccion: direccion / 7), identity: DesplazamientoDiario(fraccion: 0))
                .animation(.terminalResorte).combined(with: .opacity.animation(.terminalFundido(0.20))),
            removal: .modifier(active: DesplazamientoDiario(fraccion: -direccion / 9), identity: DesplazamientoDiario(fraccion: 0))
                .animation(.terminalResorte).combined(with: .opacity.animation(.terminalFundido(0.15))))
    }

    @ViewBuilder private var pantalla: some View {
        switch pestana {
        case .cronometro: ArcadeCronometro(vm: vm, abrirCompetencia: abrirCompetencia)
        case .tiempos: ListaTiemposView(vm: vm)
        case .estadisticas: ArcadeEstadisticas(vm: vm)
        case .sesiones: CategoriasView(vm: vm)
        case .ajustes: AjustesView(vm: vm)
        }
    }

    private var barra: some View {
        BarraArcade(opciones: Self.opciones, pestana: pestana, prefijo: "arcade-tab") { nueva in
            let anterior = Self.opciones.firstIndex { $0.0 == pestana } ?? 0
            let destino = Self.opciones.firstIndex { $0.0 == nueva } ?? 0
            direccion = destino >= anterior ? 1 : -1
            pestana = nueva
        }
    }
}

struct BarraArcade<Destino: Hashable>: View {
    static var margenInferior: CGFloat { 9 }
    let opciones: [(Destino, LocalizedStringKey, String, String, PaletaArcade.Tinta)]
    let pestana: Destino
    let prefijo: String
    let seleccionar: (Destino) -> Void
    @Environment(\.temaApp) private var tema
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    private let altoIconosDock: CGFloat = 48
    private let rellenoVerticalDock: CGFloat = 6

    var body: some View {
        let paleta = tema.paletaArcade
        let seleccion = opciones.firstIndex { $0.0 == pestana } ?? 0
        return GeometryReader { espacio in
            let ancho = espacio.size.width / CGFloat(opciones.count)
            ZStack(alignment: .leading) {
                BrilloArcade(paleta: paleta, color: paleta.tinta(opciones[seleccion].4))
                    .animation(reducirMovimiento ? nil : .terminalFundido(0.28), value: opciones[seleccion].4)
                    .frame(width: 44, height: 42)
                    .offset(x: ancho * CGFloat(seleccion) + (ancho - 44) / 2)
                    .animation(reducirMovimiento ? nil : .terminalResorteRapido, value: seleccion)
                HStack(spacing: 0) {
                    ForEach(opciones.indices, id: \.self) { indice in
                        let (tab, titulo, icono, activo, tinta) = opciones[indice]
                        Button {
                            seleccionar(tab)
                        } label: {
                            GlifoTerminal(sistema: indice == seleccion ? activo : icono, tamano: 22)
                                .foregroundStyle(indice == seleccion ? paleta.sobre(tinta) : paleta.texto.opacity(0.78))
                                .animation(reducirMovimiento ? nil : .terminalFundido(0.28), value: seleccion)
                        }
                        .buttonStyle(IconoDockArcade())
                        .accessibilityLabel(titulo)
                        .accessibilityAddTraits(indice == seleccion ? .isSelected : [])
                        .accessibilityIdentifier("\(prefijo)-\(tab)")
                    }
                }
            }
        }
        .frame(height: altoIconosDock)
        .padding(.horizontal, 8)
        .padding(.vertical, rellenoVerticalDock)
        .marcoArcade(paleta, paso: 6, doble: true, sombra: CGSize(width: 2, height: 4))
        .padding(.leading, 16)
        .padding(.trailing, 18)
        .padding(.bottom, Self.margenInferior)
    }
}

private struct IconoDockArcade: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reducirMovimiento ? 0.86 : 1)
            .animation(reducirMovimiento ? nil : .interpolatingSpring(stiffness: 500, damping: sqrt(500)),
                       value: configuration.isPressed)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
    }
}
