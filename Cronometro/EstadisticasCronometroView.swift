import SwiftUI

struct EstadisticasCronometroView: View {
    let tiempos: [Tiempo]
    var resumenEstadistico: ResumenEstadisticasPractica? = nil
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.temaApp) private var temaApp
    @Binding var mostrarPromedios: Bool
    private var movimiento = Movimiento()

    var body: some View {
        let valores = metricas
        Button {
            withAnimation(movimiento.animacion(.estructura, alternativa: reducirMovimiento ? nil : .terminalResorte)) {
                mostrarPromedios.toggle()
            }
        } label: {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: dynamicTypeSize.isAccessibilitySize ? 2 : 4), spacing: 18) {
                ForEach(0..<(mostrarPromedios ? valores.count : 4), id: \.self) { index in
                    resumen(valores[index].0, valor: valores[index].1)
                        .transition(movimiento.transicion(.opacity))
                }
            }
            .padding(16)
            .background(FondoBloqueEstadistico(estilo: temaApp.estilo(.resumen), radio: 20))
            .contentShape(RoundedRectangle(cornerRadius: 20))
        }
        .buttonStyle(PulsacionPlana())
        .accessibilityValue(mostrarPromedios ? "Expandido" : "Contraído")
        .accessibilityHint(mostrarPromedios ? "Toca para ocultar los promedios" : "Toca para mostrar Mo3, Ao5, Ao12 y Ao50")
    }

    private var metricas: [(String, String)] {
        let estadisticas = resumenEstadistico ?? ResumenEstadisticasPractica(tiempos: tiempos)
        return [
            ("Solves", "\(tiempos.count)"),
            ("Media", EstiloVisual.promedio(estadisticas.media)),
            ("Mejor", estadisticas.mejor?.texto(largo: false) ?? "—"),
            ("Peor", estadisticas.peor?.texto(largo: false) ?? "—"),
            ("Mo3", EstiloVisual.promedio(mo3(tiempos: tiempos))),
            ("Ao5", EstiloVisual.promedio(avg(tiempos: tiempos, cantidad: 5))),
            ("Ao12", EstiloVisual.promedio(avg(tiempos: tiempos, cantidad: 12))),
            ("Ao50", EstiloVisual.promedio(avg(tiempos: tiempos, cantidad: 50)))
        ]
    }

    private func resumen(_ titulo: String, valor: String) -> some View {
        VStack(spacing: 5) {
            Text(LocalizedStringKey(titulo))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(temaApp.texto.opacity(0.65))
                .fixedSize(horizontal: false, vertical: true)
                .multilineTextAlignment(.center)
            Text(titulo == "Solves" ? valor : FormatoVisualTiempo.compacto.aplicar(valor))
                .foregroundStyle(titulo == "Mejor" ? EstiloVisual.mejor : titulo == "Peor" ? EstiloVisual.peligro : titulo.hasPrefix("Ao") ? temaApp.acento : temaApp.texto)
                .font(.system(.title3, design: .rounded, weight: .bold).monospacedDigit())
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .sustituirContenido(alCambiar: valor)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

}

struct TiemposRecientesCronometro: View {
    let tiempos: [Tiempo]

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.temaApp) private var temaApp
    @ScaledMetric(relativeTo: .title3) private var tamanoTexto: CGFloat = 20 * 0.85

    var body: some View {
        fila
            .padding(12)
            .background(FondoBloqueEstadistico(estilo: temaApp.estilo(.resumen), radio: 20))
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Últimos tiempos")
            .accessibilityIdentifier("cronometro-tiempos-recientes")
    }

    @ViewBuilder
    private var fila: some View {
        if dynamicTypeSize.isAccessibilitySize {
            ScrollView(.horizontal, showsIndicators: false) { ultimosTiempos }
        } else {
            ultimosTiempos
        }
    }

    private var ultimosTiempos: some View {
        let ultimos = Array(tiempos.suffix(5))

        return HStack(spacing: 3.5) {
            ForEach(Array(ultimos.reversed().enumerated()), id: \.element.id) { indice, tiempo in
                if indice > 0 {
                    Rectangle()
                        .fill(temaApp.texto.opacity(0.18))
                        .frame(width: 1, height: tamanoTexto * 1.12)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }

                Text(tiempo.texto(largo: false, formato: .compacto))
                    .font(.system(size: tamanoTexto, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(
                        colorUltimoTiempo(tiempo, entre: ultimos)
                    )
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .frame(maxWidth: .infinity)
                    .sustituirContenido(alCambiar: tiempo.penalizacion)
            }
        }
        .animarMovimiento(.estructura, valor: ultimos.map(\.id))
    }

    private func colorUltimoTiempo(
        _ tiempo: Tiempo,
        entre tiempos: [Tiempo]
    ) -> Color {
        switch estadoTiempoReciente(tiempo, entre: tiempos) {
        case .mejor: return EstiloVisual.mejor
        case .peor: return EstiloVisual.peligro
        case .normal: return temaApp.texto
        }
    }
}
