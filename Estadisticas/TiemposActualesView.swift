import SwiftUI

struct TiemposActualesView: View {
    let actual: [Tiempo]
    let resumen: ResumenEstadisticasPractica
    let categoria: String
    @State private var promedioSeleccionado: SeleccionPromedio?
    private let cantidades = ventanasAoEstadisticas

    @Environment(\.temaApp) private var temaApp

    init(actual: [Tiempo], resumen: ResumenEstadisticasPractica, categoria: String) {
        self.actual = actual
        self.resumen = resumen
        self.categoria = categoria
    }

    init(vm: RubikViewModel, categoria: String) {
        self.init(actual: vm.sesionActual.tiempos, resumen: vm.resumenEstadistico, categoria: categoria)
    }
    private var formato: FormatoVisualTiempo {
        temaApp.esArcade || temaApp.esTicket ? .completo : .compacto
    }

    private var columnas: [GridItem] {
        (temaApp.esTerminal || temaApp.esDiario || temaApp.esArcade || temaApp.esTicket || temaApp.esPlano) ? Array(repeating: GridItem(.flexible(minimum: 0), spacing: temaApp.esDiario ? 12 : 0), count: 2) : EstiloVisual.columnas
    }

    var body: some View {
        LazyVGrid(columns: columnas, alignment: .leading, spacing: temaApp.esDiario ? 12 : (temaApp.esTerminal || temaApp.esArcade || temaApp.esTicket || temaApp.esPlano) ? 0 : 22) {
            if temaApp.esPlano {
                MetricaPlano(titulo: "Último", valor: actual.last?.texto(largo: false, formato: .compacto) ?? "—")
            } else if temaApp.esTicket {
                MetricaTicket(titulo: "Último", valor: actual.last?.texto(largo: false, formato: formato) ?? "—")
            } else if temaApp.esArcade {
                ArcadeMetrica(titulo: "Último", valor: actual.last?.texto(largo: false, formato: formato) ?? "—")
            } else if temaApp.esDiario {
                DiarioMetrica(titulo: "Último", valor: actual.last?.texto(largo: false, formato: .compacto) ?? "—", tinta: .terracota)
            } else {
                MetricaView(titulo: "Último", valor: actual.last?.texto(largo: false, formato: .compacto) ?? "—")
            }
            let mo3Actual = resumen.actuales[3] ?? .insuficiente
            MetricaConDetalle(
                titulo: "Mo3",
                tiempo: EstiloVisual.promedio(mo3Actual, formato: formato),
                disponible: mo3Actual != .insuficiente,
                hintDisponible: "Muestra los tiempos de este promedio", tintaDiario: .ciruela, indiceTabla: 1, capaPlano: 1
            ) {
                promedioSeleccionado = SeleccionPromedio(promedio: .mo3, tiempos: Array(actual.suffix(3)),
                                                          resultado: mo3Actual, esRecord: false)
            }
            ForEach(cantidades.indices, id: \.self) { indice in
                let cantidad = cantidades[indice]
                let resultado = resumen.actuales[cantidad] ?? .insuficiente
                MetricaConDetalle(
                    titulo: LocalizedStringKey("Ao" + String(cantidad)),
                    tiempo: EstiloVisual.promedio(resultado, formato: formato),
                    disponible: resultado != .insuficiente,
                    hintDisponible: "Muestra los tiempos de este promedio", tintaDiario: cantidad == 5 ? .cobalto : .petroleo,
                    indiceTabla: indice + 2,
                    capaPlano: indice + 2
                ) {
                    promedioSeleccionado = SeleccionPromedio(promedio: .ao(cantidad), tiempos: Array(actual.suffix(cantidad)),
                                                              resultado: resultado, esRecord: false)
                }
            }
        }
        .padding(.vertical, (temaApp.esTerminal || temaApp.esDiario || temaApp.esArcade || temaApp.esTicket || temaApp.esPlano) ? 0 : 8)
        .hojaPromedio(item: $promedioSeleccionado) { seleccion in
            DetalleTiemposSheet(seleccion: seleccion, categoria: categoria)
        }
    }
}
