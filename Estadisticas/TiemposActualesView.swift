import SwiftUI

struct TiemposActualesView: View {
    let actual: [Tiempo]
    let categoria: String
    @State private var promedioSeleccionado: TipoPromedioEstadistico?

    @Environment(\.temaApp) private var temaApp
    private var columnas: [GridItem] {
        temaApp.esTerminal ? Array(repeating: GridItem(.flexible(minimum: 0), spacing: 0), count: 2) : EstiloVisual.columnas
    }

    var body: some View {
        LazyVGrid(columns: columnas, alignment: .leading, spacing: temaApp.esTerminal ? 0 : 22) {
            MetricaView(
                titulo: "Último",
                valor: actual.last?.texto(largo: false) ?? "—"
            )
            MetricaConDetalle(
                titulo: "Mo3",
                tiempo: EstiloVisual.promedio(mo3(tiempos: actual)),
                disponible: actual.count >= 3,
                hintDisponible: "Muestra los tiempos de este promedio"
            ) {
                promedioSeleccionado = .mo3
            }
            ForEach([5, 12, 25, 50, 100, 200, 500, 1000], id: \.self) { cantidad in
                MetricaConDetalle(
                    titulo: LocalizedStringKey("Ao" + String(cantidad)),
                    tiempo: EstiloVisual.promedio(avg(tiempos: actual, cantidad: cantidad)),
                    disponible: actual.count >= cantidad,
                    hintDisponible: "Muestra los tiempos de este promedio"
                ) {
                    promedioSeleccionado = .ao(cantidad)
                }
            }
        }
        .padding(.vertical, temaApp.esTerminal ? 0 : 8)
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
