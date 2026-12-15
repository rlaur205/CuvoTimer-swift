import SwiftUI

struct TiemposPBView: View {
    let actual: [Tiempo]
    let categoria: String
    @State private var recordSeleccionado: TipoPromedioEstadistico?
    private let cantidades = [5, 12, 25, 50, 100, 200, 500, 1000]

    private var pbMo3: ResultadoPB { PBmo3(tiempos: actual) }

    @Environment(\.temaApp) private var temaApp
    private var columnas: [GridItem] {
        (temaApp.esTerminal || temaApp.esDiario || temaApp.esArcade || temaApp.esTicket || temaApp.esPlano) ? Array(repeating: GridItem(.flexible(minimum: 0), spacing: temaApp.esDiario || temaApp.esTicket || temaApp.esPlano ? 9 : 0), count: 2) : EstiloVisual.columnas
    }

    var body: some View {
        LazyVGrid(columns: columnas, alignment: .leading, spacing: temaApp.esTicket || temaApp.esPlano ? 9 : temaApp.esDiario ? 12 : (temaApp.esTerminal || temaApp.esArcade || temaApp.esTicket || temaApp.esPlano) ? 0 : 22) {
            MetricaConDetalle(
                titulo: "Mo3",
                tiempo: EstiloVisual.promedio(pbMo3.resultado),
                disponible: !pbMo3.tiempos.isEmpty,
                hintDisponible: "Muestra los tiempos de este récord",
                esRecord: true, tintaArcade: .magenta, capaPlano: 1
            ) {
                recordSeleccionado = .mo3
            }
            ForEach(cantidades.indices, id: \.self) { indice in
                let cantidad = cantidades[indice]
                let pb = PBavg(tiempos: actual, cantidad: cantidad)
                MetricaConDetalle(
                    titulo: LocalizedStringKey("Ao" + String(cantidad)),
                    tiempo: EstiloVisual.promedio(pb.resultado),
                    disponible: !pb.tiempos.isEmpty,
                    hintDisponible: "Muestra los tiempos de este récord",
                    esRecord: true, tintaArcade: ArcadeMetrica.tintas[(indice + 3) % ArcadeMetrica.tintas.count],
                    capaPlano: indice + 2
                ) {
                    recordSeleccionado = .ao(cantidad)
                }
            }
            if temaApp.esPlano {
                MetricaPlano(titulo: "Desviación", valor: desviacion(tiempos: actual), color: temaApp.paletaPlano.naranja, record: true)
            } else if temaApp.esTicket {
                MetricaTicket(titulo: "Desviación", valor: desviacion(tiempos: actual), tinta: .violeta, record: true)
            } else if temaApp.esArcade {
                ArcadeMetrica(titulo: "Desviación", valor: desviacion(tiempos: actual), tinta: .amarillo)
            } else if temaApp.esDiario {
                DiarioMetrica(titulo: "Desviación", valor: desviacion(tiempos: actual), tinta: .ocre)
            } else {
                MetricaView(titulo: "Desviación", valor: desviacion(tiempos: actual))
            }
        }
        .padding(.vertical, (temaApp.esTerminal || temaApp.esDiario || temaApp.esArcade || temaApp.esTicket || temaApp.esPlano) ? 0 : 8)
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
