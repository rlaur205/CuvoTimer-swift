import SwiftUI

struct TiemposPBView: View {
    @ObservedObject var vm: RubikViewModel
    let categoria: String
    @State private var recordSeleccionado: SeleccionPromedio?
    private let cantidades = ventanasAoEstadisticas

    @Environment(\.temaApp) private var temaApp
    private var columnas: [GridItem] {
        (temaApp.esTerminal || temaApp.esDiario || temaApp.esArcade || temaApp.esTicket || temaApp.esPlano) ? Array(repeating: GridItem(.flexible(minimum: 0), spacing: temaApp.esDiario || temaApp.esTicket || temaApp.esPlano ? 9 : 0), count: 2) : EstiloVisual.columnas
    }

    var body: some View {
        LazyVGrid(columns: columnas, alignment: .leading, spacing: temaApp.esTicket || temaApp.esPlano ? 9 : temaApp.esDiario ? 12 : (temaApp.esTerminal || temaApp.esArcade || temaApp.esTicket || temaApp.esPlano) ? 0 : 22) {
            let mo3 = vm.recordsEstadisticos[3] ?? .insuficiente
            MetricaConDetalle(
                titulo: "Mo3",
                tiempo: EstiloVisual.promedio(mo3.resultado, formato: .compacto),
                disponible: !mo3.tiempos.isEmpty,
                hintDisponible: "Muestra los tiempos de este récord",
                esRecord: true, tintaArcade: .magenta, capaPlano: 1
            ) {
                recordSeleccionado = SeleccionPromedio(promedio: .mo3, tiempos: mo3.tiempos, resultado: mo3.resultado, esRecord: true)
            }
            ForEach(cantidades.indices, id: \.self) { indice in
                let cantidad = cantidades[indice]
                let pb = vm.recordsEstadisticos[cantidad] ?? .insuficiente
                MetricaConDetalle(
                    titulo: LocalizedStringKey("Ao" + String(cantidad)),
                    tiempo: EstiloVisual.promedio(pb.resultado, formato: .compacto),
                    disponible: !pb.tiempos.isEmpty,
                    hintDisponible: "Muestra los tiempos de este récord",
                    esRecord: true, tintaArcade: ArcadeMetrica.tintas[(indice + 3) % ArcadeMetrica.tintas.count],
                    capaPlano: indice + 2
                ) {
                    recordSeleccionado = SeleccionPromedio(promedio: .ao(cantidad), tiempos: pb.tiempos,
                                                            resultado: pb.resultado, esRecord: true)
                }
            }
            if temaApp.esPlano {
                MetricaPlano(titulo: "Desviación", valor: vm.resumenEstadistico.desviacion, color: temaApp.paletaPlano.naranja, record: true)
            } else if temaApp.esTicket {
                MetricaTicket(titulo: "Desviación", valor: vm.resumenEstadistico.desviacion, tinta: .violeta, record: true)
            } else if temaApp.esArcade {
                ArcadeMetrica(titulo: "Desviación", valor: vm.resumenEstadistico.desviacion, tinta: .amarillo)
            } else if temaApp.esDiario {
                DiarioMetrica(titulo: "Desviación", valor: vm.resumenEstadistico.desviacion, tinta: .ocre)
            } else {
                MetricaView(titulo: "Desviación", valor: vm.resumenEstadistico.desviacion)
            }
        }
        .padding(.vertical, (temaApp.esTerminal || temaApp.esDiario || temaApp.esArcade || temaApp.esTicket || temaApp.esPlano) ? 0 : 8)
        .hojaTerminal(item: $recordSeleccionado, tema: temaApp) { record in
            DetalleTiemposSheet(seleccion: record, categoria: categoria)
        }
    }

}
