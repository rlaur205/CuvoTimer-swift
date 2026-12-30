import SwiftUI

struct TiemposPBView: View {
    let records: [Int: ResultadoPB]
    let desviacion: String
    let categoria: String
    @State private var recordSeleccionado: SeleccionPromedio?
    private let cantidades = ventanasAoEstadisticas

    @Environment(\.temaApp) private var temaApp

    init(records: [Int: ResultadoPB], desviacion: String, categoria: String) {
        self.records = records
        self.desviacion = desviacion
        self.categoria = categoria
    }

    init(vm: RubikViewModel, categoria: String) {
        self.init(records: vm.recordsEstadisticos, desviacion: vm.resumenEstadistico.desviacion, categoria: categoria)
    }
    private var formato: FormatoVisualTiempo {
        temaApp.esArcade || temaApp.esTicket ? .completo : .compacto
    }

    private var columnas: [GridItem] {
        (temaApp.esTerminal || temaApp.esDiario || temaApp.esArcade || temaApp.esTicket || temaApp.esPlano) ? Array(repeating: GridItem(.flexible(minimum: 0), spacing: temaApp.esDiario || temaApp.esTicket || temaApp.esPlano ? 9 : 0), count: 2) : EstiloVisual.columnas
    }

    var body: some View {
        LazyVGrid(columns: columnas, alignment: .leading, spacing: temaApp.esTicket || temaApp.esPlano ? 9 : temaApp.esDiario ? 12 : (temaApp.esTerminal || temaApp.esArcade || temaApp.esTicket || temaApp.esPlano) ? 0 : 22) {
            let mo3 = records[3] ?? .insuficiente
            MetricaConDetalle(
                titulo: "Mo3",
                tiempo: EstiloVisual.promedio(mo3.resultado, formato: formato),
                disponible: !mo3.tiempos.isEmpty,
                hintDisponible: "Muestra los tiempos de este récord",
                esRecord: true, capaPlano: 1
            ) {
                recordSeleccionado = SeleccionPromedio(promedio: .mo3, tiempos: mo3.tiempos, resultado: mo3.resultado, esRecord: true)
            }
            ForEach(cantidades.indices, id: \.self) { indice in
                let cantidad = cantidades[indice]
                let pb = records[cantidad] ?? .insuficiente
                MetricaConDetalle(
                    titulo: LocalizedStringKey("Ao" + String(cantidad)),
                    tiempo: EstiloVisual.promedio(pb.resultado, formato: formato),
                    disponible: !pb.tiempos.isEmpty,
                    hintDisponible: "Muestra los tiempos de este récord",
                    esRecord: true, indiceTabla: indice + 1,
                    capaPlano: indice + 2
                ) {
                    recordSeleccionado = SeleccionPromedio(promedio: .ao(cantidad), tiempos: pb.tiempos,
                                                            resultado: pb.resultado, esRecord: true)
                }
            }
            if temaApp.esPlano {
                MetricaPlano(titulo: "Desviación", valor: desviacion, color: temaApp.paletaPlano.naranja, record: true)
            } else if temaApp.esTicket {
                MetricaTicket(titulo: "Desviación", valor: desviacion, tinta: .indigo, record: true)
            } else if temaApp.esArcade {
                ArcadeMetrica(titulo: "Desviación", valor: desviacion, tinta: .azul)
            } else if temaApp.esDiario {
                DiarioMetrica(titulo: "Desviación", valor: desviacion, tinta: .ocre)
            } else {
                MetricaView(titulo: "Desviación", valor: desviacion)
            }
        }
        .padding(.vertical, (temaApp.esTerminal || temaApp.esDiario || temaApp.esArcade || temaApp.esTicket || temaApp.esPlano) ? 0 : 8)
        .hojaPromedio(item: $recordSeleccionado) { record in
            DetalleTiemposSheet(seleccion: record, categoria: categoria)
        }
    }

}
