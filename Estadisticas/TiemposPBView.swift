import SwiftUI

struct TiemposPBView: View {
    let actual: [Tiempo]
    let categoria: String
    @State private var recordSeleccionado: TipoPromedioEstadistico?

    private var pbMo3: ResultadoPB { PBmo3(tiempos: actual) }

    @Environment(\.temaApp) private var temaApp
    private var columnas: [GridItem] {
        temaApp.esTerminal ? Array(repeating: GridItem(.flexible(minimum: 0), spacing: 0), count: 2) : EstiloVisual.columnas
    }

    var body: some View {
        LazyVGrid(columns: columnas, alignment: .leading, spacing: temaApp.esTerminal ? 0 : 22) {
            MetricaConDetalle(
                titulo: "Mo3",
                tiempo: EstiloVisual.promedio(pbMo3.resultado),
                disponible: !pbMo3.tiempos.isEmpty,
                hintDisponible: "Muestra los tiempos de este récord",
                esRecord: true
            ) {
                recordSeleccionado = .mo3
            }
            ForEach([5, 12, 25, 50, 100, 200, 500, 1000], id: \.self) { cantidad in
                let pb = PBavg(tiempos: actual, cantidad: cantidad)
                MetricaConDetalle(
                    titulo: LocalizedStringKey("Ao" + String(cantidad)),
                    tiempo: EstiloVisual.promedio(pb.resultado),
                    disponible: !pb.tiempos.isEmpty,
                    hintDisponible: "Muestra los tiempos de este récord",
                    esRecord: true
                ) {
                    recordSeleccionado = .ao(cantidad)
                }
            }
            MetricaView(titulo: "Desviación", valor: desviacion(tiempos: actual))
        }
        .padding(.vertical, temaApp.esTerminal ? 0 : 8)
        .hojaTerminal(item: $recordSeleccionado, tema: temaApp) { record in
            DetalleTiemposSheet(
                promedio: record,
                categoria: categoria,
                tiempos: detalleRecord(record),
                esRecord: true
            )
        }
    }

    private func detalleRecord(_ record: TipoPromedioEstadistico) -> [Tiempo] {
        switch record {
        case .mo3:
            return PBmo3(tiempos: actual).tiempos
        case .ao(let cantidad):
            return PBavg(tiempos: actual, cantidad: cantidad).tiempos
        }
    }
}
