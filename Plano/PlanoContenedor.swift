import SwiftUI

struct PlanoContenedor: View {
    @ObservedObject var vm: RubikViewModel
    let abrirCompetencia: () -> Void
    @Binding var pestana: PestanaCuvoTimer
    @Environment(\.temaApp) private var tema
    @Environment(\.accessibilityReduceMotion) private var reducir
    @State private var direccion: CGFloat = 1

    var body: some View {
        let p = tema.paletaPlano
        let activo = pestana == .cronometro && vm.timerState.intentoActivo
        ZStack(alignment: .bottom) {
            FondoPlano(paleta: p, activo: activo).ignoresSafeArea()
            ZStack {
                pantalla.padding(.top, activo ? 0 : -14).frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(.bottom, pestana == .cronometro && !activo ? BarraPlano<PestanaCuvoTimer>.altura + 3 : 0)
                    .id(pestana)
                    .transition(transicion)
            }
            .animation(reducir ? nil : .terminalResorte, value: pestana)
            if !activo {
                BarraPlano(opciones: [
                    (.cronometro, "Cronómetro", "stopwatch", "stopwatch.fill", p.cian),
                    (.tiempos, "Tiempos", "tray", "tray.fill", p.amarillo),
                    (.estadisticas, "Estadísticas", "chart.bar.xaxis", "chart.bar.fill", p.esmeralda),
                    (.sesiones, "Sesiones", "archivebox", "archivebox.fill", p.naranja),
                    (.ajustes, "Ajustes", "gearshape", "gearshape.fill", p.lila),
                ], seleccion: pestana, prefijo: "plano-tab") { nueva in
                    direccion = (PestanaCuvoTimer.allCases.firstIndex(of: nueva) ?? 0) >
                        (PestanaCuvoTimer.allCases.firstIndex(of: pestana) ?? 0) ? 1 : -1
                    pestana = nueva
                }
                .transition(reducir ? .identity : .asymmetric(
                    insertion: .offset(y: 72).animation(.terminalResorte).combined(with: .opacity.animation(.terminalFundido(0.22))),
                    removal: .offset(y: 72).animation(.terminalResorteRapido).combined(with: .opacity.animation(.terminalFundido(0.14)))))
            }
        }
        .animation(reducir ? nil : .terminalFundido(0.28), value: tema)
        .animation(reducir ? nil : .terminalResorte, value: activo)
        .overlay {
            if activo && vm.timerState.estaCorriendo {
                Color.clear.contentShape(Rectangle()).onTapGesture(perform: vm.detenerResolucion)
                    .ignoresSafeArea().accessibilityHidden(true)
            }
        }
        .font(FuentePlano.cuerpo(16))
        .foregroundStyle(p.texto).tint(p.acento)
        .onChange(of: pestana) { _, _ in vm.actualizarVista() }
    }

    private var transicion: AnyTransition {
        guard !reducir else { return .identity }
        return .asymmetric(
            insertion: .modifier(active: DesplazamientoDiario(fraccion: direccion / 7), identity: DesplazamientoDiario(fraccion: 0))
                .animation(.terminalResorte).combined(with: .opacity.animation(.terminalFundido(0.20))),
            removal: .modifier(active: DesplazamientoDiario(fraccion: -direccion / 9), identity: DesplazamientoDiario(fraccion: 0))
                .animation(.terminalResorte).combined(with: .opacity.animation(.terminalFundido(0.15))))
    }

    @ViewBuilder private var pantalla: some View {
        switch pestana {
        case .cronometro: PlanoCronometro(vm: vm, abrirCompetencia: abrirCompetencia)
        case .tiempos: ListaTiemposView(vm: vm)
        case .estadisticas: PlanoEstadisticas(vm: vm)
        case .sesiones: CategoriasView(vm: vm)
        case .ajustes: AjustesView(vm: vm)
        }
    }
}

struct BarraPlano<Destino: Hashable>: View {
    static var altura: CGFloat { 58 }
    let opciones: [(Destino, LocalizedStringKey, String, String, Color)]
    let seleccion: Destino
    let prefijo: String
    let seleccionar: (Destino) -> Void
    @Environment(\.temaApp) private var tema
    @Environment(\.accessibilityReduceMotion) private var reducir

    var body: some View {
        let p = tema.paletaPlano
        let indice = opciones.firstIndex { $0.0 == seleccion } ?? 0
        let tinta = opciones[indice].4
        let contraste = p.sobre(tinta)
        GeometryReader { geo in
            let ancho = geo.size.width / CGFloat(opciones.count)
            ZStack(alignment: .leading) {
                ChaflanPlano(corte: 6).fill(tinta)
                    .overlay(alignment: .top) {
                        Circle().fill(contraste.opacity(0.55)).frame(width: 3.2, height: 3.2).padding(.top, 3.4)
                    }
                    .frame(width: max(0, ancho - 4))
                    .animation(reducir ? nil : .terminalFundido(0.28), value: tinta)
                    .offset(x: ancho * CGFloat(indice) + 2)
                    .animation(reducir ? nil : .terminalResorteRapido, value: indice)
                HStack(spacing: 0) {
                    ForEach(opciones.indices, id: \.self) { i in
                        let (destino, titulo, normal, activo, _) = opciones[i]
                        Button { seleccionar(destino) } label: {
                            GlifoTerminal(sistema: i == indice ? activo : normal, tamano: 22)
                                .foregroundStyle(i == indice ? contraste : p.texto.opacity(0.72))
                                .animation(reducir ? nil : .terminalFundido(0.28), value: indice)
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(PulsacionIconoBarraPlano())
                        .accessibilityLabel(titulo)
                        .accessibilityAddTraits(i == indice ? .isSelected : [])
                        .accessibilityIdentifier("\(prefijo)-\(destino)")
                    }
                }
            }
        }
        .padding(.horizontal, 6).padding(.vertical, 5)
        .frame(height: Self.altura)
        .placaPlano(p)
        .background {
            ChaflanPlano(corte: 9).fill(p.superficie)
                .shadow(color: .black.opacity(p.oscura ? 0.66 : 0.29), radius: 6, y: 5)
        }
        .overlay {
            Canvas { dibujo, s in
                for (indice, x) in stride(from: CGFloat(19), to: s.width - 9, by: 10).enumerated() {
                    dibujo.lineaPlano(p.bordeSuave, 0.8, .init(x: x, y: s.height - (indice.isMultiple(of: 2) ? 4 : 2)), .init(x: x, y: s.height))
                }
            }
            .allowsHitTesting(false)
        }
        .padding(.horizontal, 16)
        .padding(.top, 4)
        .padding(.bottom, -3)
    }
}

private struct PulsacionIconoBarraPlano: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reducir
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.scaleEffect(configuration.isPressed ? 0.86 : 1)
            .animation(reducir ? nil : .interpolatingSpring(mass: 1, stiffness: 500, damping: sqrt(500)),
                       value: configuration.isPressed)
    }
}
