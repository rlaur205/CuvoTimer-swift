import SwiftUI

struct TicketContenedor: View {
    @ObservedObject var vm: RubikViewModel
    let abrirCompetencia: () -> Void
    @Binding var pestana: PestanaCuvoTimer
    @Environment(\.temaApp) private var tema
    @Environment(\.accessibilityReduceMotion) private var reducir
    @State private var direccion: CGFloat = 1

    var body: some View {
        let activo = pestana == .cronometro && vm.timerState.intentoActivo
        ZStack(alignment: .bottom) {
            FondoTicket(paleta: tema.paletaTicket, activo: activo).ignoresSafeArea()
            ZStack {
                pantalla
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(.bottom, pestana == .cronometro && !activo ? 72 : 0)
                    .id(pestana)
                    .transition(transicion)
            }
            .animation(reducir ? nil : .terminalResorte, value: pestana)
            if !activo {
                DockTicket(opciones: [
                    (.cronometro, "Cronómetro", "stopwatch", "stopwatch.fill", .coral),
                    (.tiempos, "Tiempos", "tray", "tray.fill", .indigo),
                    (.estadisticas, "Estadísticas", "chart.bar.xaxis", "chart.bar.fill", .teal),
                    (.sesiones, "Sesiones", "archivebox", "archivebox.fill", .oro),
                    (.ajustes, "Ajustes", "gearshape", "gearshape.fill", .violeta),
                ], seleccion: pestana, prefijo: "ticket-tab") { nueva in
                    direccion = (PestanaCuvoTimer.allCases.firstIndex(of: nueva) ?? 0) >=
                        (PestanaCuvoTimer.allCases.firstIndex(of: pestana) ?? 0) ? 1 : -1
                    pestana = nueva
                }
                .transition(reducir ? .identity : .asymmetric(
                    insertion: .offset(y: 58).animation(.terminalResorte).combined(with: .opacity.animation(.terminalFundido(0.22))),
                    removal: .offset(y: 58).animation(.terminalResorteRapido).combined(with: .opacity.animation(.terminalFundido(0.14)))))
            }
        }
        .animation(reducir ? nil : .terminalResorte, value: activo)
        .animation(reducir ? nil : .terminalFundido(0.28), value: tema)
        .overlay {
            if activo && vm.timerState.estaCorriendo {
                Color.clear.contentShape(Rectangle()).onTapGesture(perform: vm.detenerResolucion)
                    .ignoresSafeArea().accessibilityHidden(true)
            }
        }
        .foregroundStyle(tema.texto)
        .tint(tema.acento)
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
        case .cronometro: TicketCronometro(vm: vm, abrirCompetencia: abrirCompetencia)
        case .tiempos: ListaTiemposView(vm: vm)
        case .estadisticas: TicketEstadisticas(vm: vm)
        case .sesiones: CategoriasView(vm: vm)
        case .ajustes: AjustesView(vm: vm)
        }
    }
}

struct DockTicket<Destino: Hashable>: View {
    let opciones: [(Destino, LocalizedStringKey, String, String, PaletaTicket.Tinta)]
    let seleccion: Destino
    let prefijo: String
    let seleccionar: (Destino) -> Void
    @Environment(\.temaApp) private var tema
    @Environment(\.accessibilityReduceMotion) private var reducir

    var body: some View {
        let paleta = tema.paletaTicket
        let indice = opciones.firstIndex { $0.0 == seleccion } ?? 0
        let cantidad = max(1, opciones.count)
        GeometryReader { espacio in
            let ancho = (espacio.size.width - 8) / CGFloat(cantidad)
            ZStack(alignment: .leading) {
                paleta.tinta(opciones[indice].4)
                    .frame(width: ancho + ((indice == 0 || indice == cantidad - 1) ? 4 : 0))
                    .offset(x: indice == 0 ? 0 : 4 + CGFloat(indice) * ancho)
                    .animation(reducir ? nil : .terminalResorteRapido, value: indice)
                HStack(spacing: 0) {
                    ForEach(opciones.indices, id: \.self) { i in
                        let (destino, titulo, normal, activo, tinta) = opciones[i]
                        Button { seleccionar(destino) } label: {
                            GlifoTerminal(sistema: i == indice ? activo : normal, tamano: 19)
                                .foregroundStyle(i == indice ? paleta.sobre(tinta) : paleta.texto.opacity(0.8))
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                                .contentShape(Rectangle())
                                .overlay(alignment: .top) {
                                    if i == indice {
                                        Circle().fill(paleta.sobre(tinta).opacity(0.55)).frame(width: 3, height: 3)
                                            .padding(.top, 5).allowsHitTesting(false)
                                    }
                                }
                        }
                        .buttonStyle(.plain)
                        .overlay(alignment: .trailing) {
                            if i < cantidad - 1 { PerforacionTicket(color: paleta.borde.opacity(0.45), vertical: true).padding(.vertical, 6) }
                        }
                        .accessibilityLabel(titulo)
                        .accessibilityAddTraits(i == indice ? .isSelected : [])
                        .accessibilityIdentifier("\(prefijo)-\(destino)")
                    }
                }.padding(.horizontal, 4)
            }
        }
        .frame(height: 56)
        .marcoTicket(paleta, corte: .rifa(cantidad), mordida: 3.5)
        .background {
            FormaBoleto(radio: 12, mordida: 3.5, corte: .rifa(cantidad))
                .fill(paleta.superficie)
                .shadow(color: .black.opacity(paleta.oscura ? 0.66 : 0.27), radius: 6, y: 5)
        }
        .padding(.horizontal, 14)
        .padding(.bottom, 10)
    }
}
