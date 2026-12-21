import SwiftUI

struct TiemposPBView: View {
    let actual: [Tiempo]
    let categoria: String
    var vmDiario: RubikViewModel? = nil
    @State private var recordSeleccionado: TipoPromedioEstadistico?
    @State private var recordsDiario: [Int: ResultadoPB]?
    @State private var tiemposRecordsDiario: [Tiempo]?
    private let cantidades = [5, 12, 25, 50, 100, 200, 500, 1000]

    private var pbMo3: ResultadoPB {
        if temaApp.esDiario { return recordDiario(3) }
        return PBmo3(tiempos: actual)
    }

    @Environment(\.temaApp) private var temaApp
    private var columnas: [GridItem] {
        (temaApp.esTerminal || temaApp.esDiario || temaApp.esArcade || temaApp.esTicket || temaApp.esPlano) ? Array(repeating: GridItem(.flexible(minimum: 0), spacing: temaApp.esDiario || temaApp.esTicket || temaApp.esPlano ? 9 : 0), count: 2) : EstiloVisual.columnas
    }

    var body: some View {
        LazyVGrid(columns: columnas, alignment: .leading, spacing: temaApp.esTicket || temaApp.esPlano ? 9 : temaApp.esDiario ? 12 : (temaApp.esTerminal || temaApp.esArcade || temaApp.esTicket || temaApp.esPlano) ? 0 : 22) {
            MetricaConDetalle(
                titulo: "Mo3",
                tiempo: EstiloVisual.promedio(pbMo3.resultado, formato: .compacto),
                disponible: !pbMo3.tiempos.isEmpty,
                hintDisponible: "Muestra los tiempos de este récord",
                esRecord: true, tintaArcade: .magenta, capaPlano: 1
            ) {
                recordSeleccionado = .mo3
            }
            ForEach(cantidades.indices, id: \.self) { indice in
                let cantidad = cantidades[indice]
                let pb = temaApp.esDiario
                    ? recordDiario(cantidad)
                    : PBavg(tiempos: actual, cantidad: cantidad)
                MetricaConDetalle(
                    titulo: LocalizedStringKey("Ao" + String(cantidad)),
                    tiempo: EstiloVisual.promedio(pb.resultado, formato: .compacto),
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
        .task(id: actual) {
            guard temaApp.esDiario else { return }
            if let guardados = vmDiario?.recordsDiario, guardados.tiempos == actual {
                recordsDiario = guardados.resultados
                tiemposRecordsDiario = guardados.tiempos
                return
            }
            recordsDiario = nil
            tiemposRecordsDiario = nil
            let tiempos = actual
            let calculo = Task.detached(priority: .userInitiated) {
                var records = [3: PBmo3(tiempos: tiempos)]
                for cantidad in [5, 12, 25, 50, 100, 200, 500, 1000] {
                    guard !Task.isCancelled else { break }
                    records[cantidad] = PBavg(tiempos: tiempos, cantidad: cantidad)
                }
                return records
            }
            let records = await withTaskCancellationHandler {
                await calculo.value
            } onCancel: {
                calculo.cancel()
            }
            guard !Task.isCancelled else { return }
            recordsDiario = records
            tiemposRecordsDiario = tiempos
            vmDiario?.recordsDiario = (tiempos, records)
        }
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
        if temaApp.esDiario {
            switch record {
            case .mo3: return recordDiario(3).tiempos
            case .ao(let cantidad): return recordDiario(cantidad).tiempos
            }
        }
        switch record {
        case .mo3:
            return PBmo3(tiempos: actual).tiempos
        case .ao(let cantidad):
            return PBavg(tiempos: actual, cantidad: cantidad).tiempos
        }
    }

    private func recordDiario(_ cantidad: Int) -> ResultadoPB {
        guard tiemposRecordsDiario == actual, let record = recordsDiario?[cantidad] else {
            return ResultadoPB(resultado: .insuficiente, tiempos: [])
        }
        return record
    }
}
