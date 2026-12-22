import SwiftUI

struct TiemposBasicosView: View {
    let actual: [Tiempo]
    let resumen: ResumenEstadisticasPractica

    var body: some View {
        LazyVGrid(columns: EstiloVisual.columnas, alignment: .leading, spacing: 22) {
            MetricaView(titulo: "Solves", valor: "\(actual.count)")
            MetricaView(titulo: "Media", valor: EstiloVisual.promedio(resumen.media, formato: .compacto))
            MetricaView(titulo: "Mejor tiempo", valor: resumen.mejor?.texto(largo: true, formato: .compacto) ?? "—", color: EstiloVisual.mejor)
            MetricaView(titulo: "Peor tiempo", valor: resumen.peor?.texto(largo: true, formato: .compacto) ?? "—", color: EstiloVisual.peligro)
        }
        .padding(.vertical, 8)
    }
}
