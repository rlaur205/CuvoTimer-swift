import SwiftUI

struct Item: Identifiable {
    let value: Double
    let indice: Int
    var id: Int { indice }
}

struct EstadisticasView: View {
    @ObservedObject var vm: RubikViewModel
    @Environment(\.temaApp) private var temaApp
    var actual: [Tiempo] { vm.sesionActual.tiempos }

    private var estiloResumen: EstiloBloqueTema { temaApp.estilo(.resumen) }
    private var estiloPromedios: EstiloBloqueTema { temaApp.estilo(.promedios) }
    private var estiloRecords: EstiloBloqueTema { temaApp.estilo(.records) }
    private var estiloProgreso: EstiloBloqueTema { temaApp.estilo(.progreso) }

    var body: some View {
        NavigationStack {
            Group {
                if temaApp.esTerminal {
                    if actual.isEmpty { vacioTerminal } else { contenidoTerminal }
                } else {
                    lista
                }
            }
            .background(temaApp.fondo.ignoresSafeArea())
            .foregroundStyle(temaApp.texto)
            .navigationTitle("Estadísticas")
            .toolbar(temaApp.esTerminal ? .hidden : .automatic, for: .navigationBar)
            .fondoNavegacion(temaApp)
            .toolbarBackground(temaApp.fondo, for: .navigationBar)
            .toolbarColorScheme(temaApp.colorScheme, for: .navigationBar)
            .safeAreaInset(edge: .top, spacing: 0) {
                if temaApp.esTerminal {
                    let paleta = temaApp.paletaTerminal
                    let puzzle = Text(vm.sesionActual.categoria)
                        .foregroundColor(paleta.oro).font(TerminalFuente.negrita.font(12.5))
                    let nombre = Text(vm.sesionActual.categoria.caseInsensitiveCompare(vm.sesionActual.nombre) == .orderedSame
                                      ? "" : " / " + vm.sesionActual.nombre)
                        .foregroundColor(paleta.secundario).font(TerminalFuente.media.font(11.5))
                    PestanaTerminal(titulo: Text("Estadísticas")) {
                        Text("\(puzzle)\(nombre)")
                            .font(TerminalFuente.seminegrita.font(12, relativa: .caption))
                            .lineLimit(1)
                            .padding(.horizontal, 14)
                    }
                }
            }
        }
    }

    private var lista: some View {
        List {
            if actual.isEmpty {
                ContentUnavailableView("Aún no hay estadísticas", systemImage: "chart.xyaxis.line", description: Text("Registra tu primer tiempo en el cronómetro para ver tu progreso."))
                    .foregroundStyle(temaApp.texto)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            } else {
                Section {
                    TiemposBasicosView(actual: actual)
                        .listRowBackground(FondoBloqueEstadistico(estilo: estiloResumen))
                        .listRowSeparator(.hidden)
                } header: {
                    EncabezadoBloqueEstadistico(titulo: "Resumen", sistema: "square.grid.2x2.fill", estilo: estiloResumen)
                }
                Section {
                    TiemposActualesView(actual: actual, categoria: vm.sesionActual.categoria)
                        .listRowBackground(FondoBloqueEstadistico(estilo: estiloPromedios))
                        .listRowSeparator(.hidden)
                } header: {
                    EncabezadoBloqueEstadistico(titulo: "Promedios actuales", sistema: "chart.line.uptrend.xyaxis", estilo: estiloPromedios)
                }
                Section {
                    TiemposPBView(actual: actual, categoria: vm.sesionActual.categoria)
                        .listRowBackground(FondoBloqueEstadistico(estilo: estiloRecords))
                        .listRowSeparator(.hidden)
                } header: {
                    EncabezadoBloqueEstadistico(titulo: "Récords personales", sistema: "trophy.fill", estilo: estiloRecords)
                }
                Section {
                    GraficoProgresoEstadistico(actual: actual, estilo: estiloProgreso)
                        .listRowBackground(FondoBloqueEstadistico(estilo: estiloProgreso))
                        .listRowSeparator(.hidden)
                } header: {
                    EncabezadoBloqueEstadistico(titulo: "Progreso", sistema: "chart.xyaxis.line", estilo: estiloProgreso)
                }
            }
        }
        .listStyle(.insetGrouped)
        .id(temaApp)
        .scrollContentBackground(.hidden)
    }

    private var vacioTerminal: some View {
        let paleta = temaApp.paletaTerminal
        return VStack(spacing: 8) {
            Text("Aún no hay estadísticas")
                .font(TerminalFuente.negrita.font(15))
            Text("Registra tu primer tiempo en el cronómetro para ver tu progreso.")
                .font(TerminalFuente.media.font(12))
                .lineSpacing(3)
                .foregroundStyle(paleta.secundario)
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, 24)
        .padding(.vertical, 28)
        .frame(maxWidth: .infinity)
        .panelTerminal(paleta)
        .padding(.horizontal, 16)
        .frame(maxHeight: .infinity)
        .padding(.bottom, 72)
    }

    private var contenidoTerminal: some View {
        let paleta = temaApp.paletaTerminal
        return ScrollView {
            LazyVStack(spacing: 14) {
                Grid(horizontalSpacing: 0, verticalSpacing: 0) {
                    GridRow {
                        MetricaView(titulo: "Mejor", valor: mejorTiempo(tiempos: actual)?.texto(largo: false, formato: .compacto) ?? "—", color: paleta.verde, destacadaTerminal: true)
                        MetricaView(titulo: "Media", valor: EstiloVisual.promedio(mediaTotal(tiempos: actual), formato: .compacto), destacadaTerminal: true)
                    }
                    GridRow {
                        MetricaView(titulo: "Solves", valor: "\(actual.count)", miniTerminal: true)
                        MetricaView(titulo: "Peor", valor: peorTiempo(tiempos: actual)?.texto(largo: false, formato: .compacto) ?? "—", color: paleta.rojo, miniTerminal: true)
                    }
                }
                .panelTerminal(paleta)
                .modifier(EntradaPanelEstadisticoTerminal(indice: 0))

                panelTerminal("Promedios actuales", acento: paleta.azul) {
                    TiemposActualesView(actual: actual, categoria: vm.sesionActual.categoria)
                }
                .modifier(EntradaPanelEstadisticoTerminal(indice: 1))
                panelTerminal("Récords personales", acento: paleta.oro) {
                    TiemposPBView(actual: actual, categoria: vm.sesionActual.categoria)
                }
                .modifier(EntradaPanelEstadisticoTerminal(indice: 2))
                panelTerminal("Progreso", acento: paleta.verde) {
                    GraficoTerminal(tiempos: actual)
                }
                .modifier(EntradaPanelEstadisticoTerminal(indice: 3))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .contentMargins(.bottom, 72, for: .scrollContent)
        .scrollIndicators(.hidden)
    }

    private func panelTerminal<Contenido: View>(_ titulo: LocalizedStringKey, acento: Color, @ViewBuilder contenido: () -> Contenido) -> some View {
        let paleta = temaApp.paletaTerminal
        return VStack(spacing: 0) {
            Text(titulo)
                .textCase(.uppercase)
                .font(TerminalFuente.negrita.font(11, relativa: .caption))
                .tracking(0.9)
                .foregroundStyle(paleta.secundario)
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(paleta.elevada)
                .overlay(alignment: .leading) { acento.frame(width: 2.5) }
                .accessibilityAddTraits(.isHeader)
            paleta.borde.frame(height: 1)
            contenido()
        }
        .panelTerminal(paleta)
    }
}

private struct EntradaPanelEstadisticoTerminal: ViewModifier {
    let indice: Int
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    @Environment(\.displayScale) private var escala
    @State private var visible = false

    func body(content: Content) -> some View {
        content
            .opacity(visible || reducirMovimiento ? 1 : 0)
            .offset(y: visible || reducirMovimiento ? 0 : 18 / escala)
            .task {
                guard !visible, !reducirMovimiento else { return }
                do {
                    try await Task.sleep(for: .milliseconds(indice * 35))
                } catch {
                    return
                }
                withAnimation(.interpolatingSpring(stiffness: 420, damping: 2 * 0.82 * sqrt(420))) {
                    visible = true
                }
            }
    }
}

#Preview { ContentView() }
