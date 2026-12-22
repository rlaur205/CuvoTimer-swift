import SwiftUI

struct TiemposActualesView: View {
    @ObservedObject var vm: RubikViewModel
    private var actual: [Tiempo] { vm.sesionActual.tiempos }
    let categoria: String
    @State private var promedioSeleccionado: SeleccionPromedio?
    private let cantidades = ventanasAoEstadisticas

    @Environment(\.temaApp) private var temaApp
    private var columnas: [GridItem] {
        (temaApp.esTerminal || temaApp.esDiario || temaApp.esArcade || temaApp.esTicket || temaApp.esPlano) ? Array(repeating: GridItem(.flexible(minimum: 0), spacing: temaApp.esDiario ? 12 : 0), count: 2) : EstiloVisual.columnas
    }

    var body: some View {
        LazyVGrid(columns: columnas, alignment: .leading, spacing: temaApp.esDiario ? 12 : (temaApp.esTerminal || temaApp.esArcade || temaApp.esTicket || temaApp.esPlano) ? 0 : 22) {
            if temaApp.esPlano {
                MetricaPlano(titulo: "Último", valor: actual.last?.texto(largo: false, formato: .compacto) ?? "—")
            } else if temaApp.esTicket {
                MetricaTicket(titulo: "Último", valor: actual.last?.texto(largo: false, formato: .compacto) ?? "—")
            } else if temaApp.esArcade {
                ArcadeMetrica(titulo: "Último", valor: actual.last?.texto(largo: false, formato: .compacto) ?? "—")
            } else if temaApp.esDiario {
                DiarioMetrica(titulo: "Último", valor: actual.last?.texto(largo: false, formato: .compacto) ?? "—", tinta: .terracota)
            } else {
                MetricaView(titulo: "Último", valor: actual.last?.texto(largo: false, formato: .compacto) ?? "—")
            }
            let mo3Actual = vm.resumenEstadistico.actuales[3] ?? .insuficiente
            MetricaConDetalle(
                titulo: "Mo3",
                tiempo: EstiloVisual.promedio(mo3Actual, formato: .compacto),
                disponible: mo3Actual != .insuficiente,
                hintDisponible: "Muestra los tiempos de este promedio", tintaDiario: .ciruela, tintaArcade: .amarillo, capaPlano: 1
            ) {
                promedioSeleccionado = SeleccionPromedio(promedio: .mo3, tiempos: Array(actual.suffix(3)),
                                                          resultado: mo3Actual, esRecord: false)
            }
            ForEach(cantidades.indices, id: \.self) { indice in
                let cantidad = cantidades[indice]
                let resultado = vm.resumenEstadistico.actuales[cantidad] ?? .insuficiente
                MetricaConDetalle(
                    titulo: LocalizedStringKey("Ao" + String(cantidad)),
                    tiempo: EstiloVisual.promedio(resultado, formato: .compacto),
                    disponible: resultado != .insuficiente,
                    hintDisponible: "Muestra los tiempos de este promedio", tintaDiario: cantidad == 5 ? .cobalto : .petroleo,
                    tintaArcade: ArcadeMetrica.tintas[(indice + 2) % ArcadeMetrica.tintas.count],
                    capaPlano: indice + 2
                ) {
                    promedioSeleccionado = SeleccionPromedio(promedio: .ao(cantidad), tiempos: Array(actual.suffix(cantidad)),
                                                              resultado: resultado, esRecord: false)
                }
            }
        }
        .padding(.vertical, (temaApp.esTerminal || temaApp.esDiario || temaApp.esArcade || temaApp.esTicket || temaApp.esPlano) ? 0 : 8)
        .hojaTerminal(item: $promedioSeleccionado, tema: temaApp) { seleccion in
            DetalleTiemposSheet(seleccion: seleccion, categoria: categoria)
        }
    }
}
