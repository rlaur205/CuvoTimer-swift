import SwiftUI

struct TiemposActualesView: View {
    let actual: [Tiempo]
    let categoria: String
    @State private var promedioSeleccionado: TipoPromedioEstadistico?
    private let cantidades = [5, 12, 25, 50, 100, 200, 500, 1000]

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
            MetricaConDetalle(
                titulo: "Mo3",
                tiempo: EstiloVisual.promedio(mo3(tiempos: actual), formato: .compacto),
                disponible: actual.count >= 3,
                hintDisponible: "Muestra los tiempos de este promedio", tintaDiario: .ciruela, tintaArcade: .amarillo, capaPlano: 1
            ) {
                promedioSeleccionado = .mo3
            }
            ForEach(cantidades.indices, id: \.self) { indice in
                let cantidad = cantidades[indice]
                MetricaConDetalle(
                    titulo: LocalizedStringKey("Ao" + String(cantidad)),
                    tiempo: EstiloVisual.promedio(avg(tiempos: actual, cantidad: cantidad), formato: .compacto),
                    disponible: actual.count >= cantidad,
                    hintDisponible: "Muestra los tiempos de este promedio", tintaDiario: cantidad == 5 ? .cobalto : .petroleo,
                    tintaArcade: ArcadeMetrica.tintas[(indice + 2) % ArcadeMetrica.tintas.count],
                    capaPlano: indice + 2
                ) {
                    promedioSeleccionado = .ao(cantidad)
                }
            }
        }
        .padding(.vertical, (temaApp.esTerminal || temaApp.esDiario || temaApp.esArcade || temaApp.esTicket || temaApp.esPlano) ? 0 : 8)
        .hojaTerminal(item: $promedioSeleccionado, tema: temaApp) { promedio in
            DetalleTiemposSheet(
                promedio: promedio,
                categoria: categoria,
                tiempos: detallePromedio(promedio),
                esRecord: false
            )
        }
    }

    private func detallePromedio(_ promedio: TipoPromedioEstadistico) -> [Tiempo] {
        switch promedio {
        case .mo3:
            return actual.count >= 3 ? Array(actual.suffix(3)) : []
        case .ao(let cantidad):
            return actual.count >= cantidad ? Array(actual.suffix(cantidad)) : []
        }
    }
}
