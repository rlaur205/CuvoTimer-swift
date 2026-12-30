import SwiftUI

struct Item: Identifiable, Equatable {
    let value: Double
    let indice: Int
    var id: Int { indice }
}

struct EstadisticasView<Fuente: FuenteEstadisticasTematicas>: View {
    @ObservedObject var vm: Fuente
    var sesionSplits: SesionSplits? = nil
    @Environment(\.temaApp) private var temaApp
    var actual: [Tiempo] { vm.sesionActual.tiempos }

    private var estiloPromedios: EstiloBloqueTema { temaApp.estilo(.promedios) }
    private var estiloRecords: EstiloBloqueTema { temaApp.estilo(.records) }
    private var estiloProgreso: EstiloBloqueTema { temaApp.estilo(.progreso) }

    var body: some View {
        ContenedorNavegacionOpcional(omitirPila: temaApp.esTerminal) {
            Group {
                if actual.isEmpty {
                    PantallaConCabeceraDesplazable(centrarContenido: true) {
                        cabecera()
                    } contenido: {
                        TarjetaEstadoVacio(diseno: temaApp.esTerminal ? .terminal : .clasico, contenido: .estadisticas)
                            .padding(.bottom, 72)
                    }
                } else if temaApp.esTerminal {
                    contenidoTerminal
                } else {
                    lista
                }
            }
            .animarMovimiento(.contenido, valor: actual.isEmpty)
            .background(temaApp.fondo.ignoresSafeArea())
            .foregroundStyle(temaApp.texto)
            .toolbar(.hidden, for: .navigationBar)
            .fondoNavegacion(temaApp)
        }
        .task(id: vm.revisionEstadisticas) {
            await vm.cargarRecordsEstadisticos()
        }
    }

    @ViewBuilder private func cabecera() -> some View {
        if temaApp.esTerminal {
            let paleta = temaApp.paletaTerminal
            let puzzle = Text(vm.sesionActual.categoria)
                .foregroundColor(paleta.oro).font(TerminalFuente.negrita.font(12.5))
            let nombre = Text(vm.sesionActual.categoria.caseInsensitiveCompare(vm.sesionActual.nombre) == .orderedSame
                              ? "" : " / " + vm.sesionActual.nombre)
                .foregroundColor(paleta.secundario).font(TerminalFuente.media.font(11.5))
            PestanaTerminal(titulo: Text("Estadísticas"), rellenoVerticalTab: 13) {
                Text("\(puzzle)\(nombre)")
                    .font(TerminalFuente.seminegrita.font(12, relativa: .caption))
                    .lineLimit(1)
                    .padding(.horizontal, 14)
            }
        } else {
            CabeceraEstadisticasClasica()
        }
    }

    private var lista: some View {
        List {
            ResumenEstadisticasClasico(tiempos: actual, resumen: vm.resumenEstadistico)
            Section {
                TiemposActualesView(actual: actual, resumen: vm.resumenEstadistico, categoria: vm.sesionActual.categoria)
                    .listRowBackground(FondoBloqueEstadistico(estilo: estiloPromedios))
                    .listRowSeparator(.hidden)
            } header: {
                EncabezadoBloqueEstadistico(titulo: "Promedios actuales", sistema: "chart.line.uptrend.xyaxis", estilo: estiloPromedios)
            }
            Section {
                TiemposPBView(records: vm.recordsEstadisticos, desviacion: vm.resumenEstadistico.desviacion,
                              categoria: vm.sesionActual.categoria)
                    .listRowBackground(FondoBloqueEstadistico(estilo: estiloRecords))
                    .listRowSeparator(.hidden)
            } header: {
                EncabezadoBloqueEstadistico(titulo: "Récords personales", sistema: "trophy.fill", estilo: estiloRecords)
            }
            Section {
                GraficoProgresoEstadistico(
                    actual: actual,
                    revision: vm.revisionEstadisticas,
                    estilo: estiloProgreso,
                    temaApp: temaApp
                )
                .equatable()
                .listRowBackground(FondoBloqueEstadistico(estilo: estiloProgreso))
                .listRowSeparator(.hidden)
            } header: {
                EncabezadoBloqueEstadistico(titulo: "Progreso", sistema: "chart.xyaxis.line", estilo: estiloProgreso)
            }
        }
        .listStyle(.insetGrouped)
        .contentMargins(.top, 0, for: .scrollContent)
        .id(temaApp)
        .scrollContentBackground(.hidden)
    }

    private var contenidoTerminal: some View {
        let paleta = temaApp.paletaTerminal
        return PantallaConCabeceraDesplazable {
            cabecera()
        } contenido: {
            LazyVStack(spacing: 14) {
                Grid(horizontalSpacing: 0, verticalSpacing: 0) {
                    GridRow {
                        MetricaView(titulo: "Solves", valor: "\(actual.count)", destacadaTerminal: true)
                        MetricaView(titulo: "Media", valor: EstiloVisual.promedio(vm.resumenEstadistico.media, formato: .compacto), destacadaTerminal: true)
                    }
                    GridRow {
                        MetricaView(titulo: "Mejor", valor: vm.resumenEstadistico.mejor?.texto(largo: false, formato: .compacto) ?? "—", color: paleta.verde, miniTerminal: true)
                        MetricaView(titulo: "Peor", valor: vm.resumenEstadistico.peor?.texto(largo: false, formato: .compacto) ?? "—", color: paleta.rojo, miniTerminal: true)
                    }
                }
                .panelTerminal(paleta)
                .modifier(EntradaPanelEstadisticoTerminal(indice: 0))

                panelTerminal("Promedios actuales", acento: paleta.azul) {
                    TiemposActualesView(actual: actual, resumen: vm.resumenEstadistico, categoria: vm.sesionActual.categoria)
                }
                .modifier(EntradaPanelEstadisticoTerminal(indice: 1))
                panelTerminal("Récords personales", acento: paleta.oro) {
                    TiemposPBView(records: vm.recordsEstadisticos, desviacion: vm.resumenEstadistico.desviacion,
                                  categoria: vm.sesionActual.categoria)
                }
                .modifier(EntradaPanelEstadisticoTerminal(indice: 2))
                if let sesionSplits {
                    panelTerminal("Por fase", acento: paleta.azul) {
                        ResultadosPorFaseSplits(sesion: sesionSplits).padding(14)
                    }
                }
                panelTerminal("Progreso", acento: paleta.verde) {
                    GraficoTerminal(tiempos: actual, revision: vm.revisionEstadisticas, paleta: paleta)
                        .equatable()
                }
                .modifier(EntradaPanelEstadisticoTerminal(indice: 3))
            }
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .padding(.bottom, 12)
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

struct CabeceraEstadisticasClasica: View {
    var margenHorizontal: CGFloat = 16
    var margenInferior: CGFloat = 8

    var body: some View {
        CabeceraPrincipalClasica(titulo: "Estadísticas", margenHorizontal: margenHorizontal, margenSuperior: 13,
                                 margenInferior: margenInferior, alturaMinima: 0) { EmptyView() }
    }
}

struct ResumenEstadisticasClasico: View {
    let tiempos: [Tiempo]
    let resumen: ResumenEstadisticasPractica
    @Environment(\.temaApp) private var tema

    private var radio: CGFloat {
        if #available(iOS 26, *) { 26 } else { 16 }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 17) {
            CabeceraEstadisticasClasica(margenHorizontal: 0, margenInferior: 0)
            TiemposBasicosView(actual: tiempos, resumen: resumen)
                .padding(.horizontal, 20)
                .padding(.vertical, 11)
                .background(FondoBloqueEstadistico(estilo: tema.estilo(.resumen), radio: radio))
        }
        .filaCabeceraDesplazable()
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
