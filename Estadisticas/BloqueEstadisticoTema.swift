import SwiftUI
import Charts

// MARK: - Roles de los bloques

/// Los cuatro bloques de Estadísticas, con un acento propio por tema.
enum BloqueTema: Int, CaseIterable {
    case resumen
    case promedios
    case records
    case progreso
}

struct EstiloBloqueTema: Equatable {
    let superficie: Color
    let acento: Color

    /// Lavado apenas perceptible sobre la superficie del bloque.
    var gradiente: LinearGradient {
        LinearGradient(
            stops: [
                .init(color: superficie, location: 0),
                .init(color: superficie, location: 0.72),
                .init(color: acento.opacity(0.055), location: 1)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    var borde: Color {
        acento.opacity(0.22)
    }
}

// MARK: - Fondo del bloque

struct FondoBloqueEstadistico: View {
    let estilo: EstiloBloqueTema
    var radio: CGFloat = 16

    var body: some View {
        RoundedRectangle(cornerRadius: radio, style: .continuous)
            .fill(estilo.gradiente)
            .background(estilo.superficie, in: RoundedRectangle(cornerRadius: radio, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: radio, style: .continuous)
                    .strokeBorder(estilo.borde, lineWidth: 1)
            }
    }
}

// MARK: - Encabezado del bloque

struct EncabezadoBloqueEstadistico: View {
    let titulo: LocalizedStringKey
    let sistema: String
    let estilo: EstiloBloqueTema

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: sistema)
                .font(.caption.weight(.semibold))
                .foregroundStyle(estilo.acento)
                .padding(5)
                .background(
                    estilo.acento.opacity(0.14),
                    in: RoundedRectangle(cornerRadius: 6, style: .continuous)
                )
                .accessibilityHidden(true)

            Text(titulo)
                .font(.headline.weight(.bold))
                .foregroundStyle(estilo.acento)
        }
        .textCase(nil)
        .accessibilityAddTraits(.isHeader)
    }
}

// MARK: - Gráfico de progreso

struct GraficoProgresoEstadistico: View, Equatable {
    let actual: [Tiempo]
    let revision: Int
    let estilo: EstiloBloqueTema
    let temaApp: TemaApp

    @Environment(\.colorScheme) private var esquema

    nonisolated static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.revision == rhs.revision
            && lhs.actual.count == rhs.actual.count
            && lhs.estilo == rhs.estilo
            && lhs.temaApp == rhs.temaApp
    }

    var body: some View {
        let serie = SerieProgresoGrafico(tiempos: actual)
        let mostrarArea = !temaApp.esTerminal
        let coloresArea = [estilo.acento.opacity(0.12), estilo.acento.opacity(0.01)]
        let estiloLinea = StrokeStyle(lineWidth: 2.0, lineCap: .butt, lineJoin: .round)

        Group {
            if let serie {
                let gradiente = LinearGradient(
                    colors: coloresArea,
                    startPoint: .top,
                    endPoint: .bottom
                )
                Chart(serie.anclas) { item in
                    if mostrarArea {
                        AreaMark(
                            x: .value("Resolución", item.indice),
                            yStart: .value("Base", serie.yMin),
                            yEnd: .value("Segundos", item.value)
                        )
                        .foregroundStyle(gradiente)
                        .opacity(0)
                        .accessibilityHidden(true)
                    }

                    LineMark(
                        x: .value("Resolución", item.indice),
                        y: .value("Segundos", item.value)
                    )
                    .foregroundStyle(estilo.acento)
                    .opacity(0)
                    .accessibilityHidden(true)

                    PointMark(
                        x: .value("Resolución", item.indice),
                        y: .value("Segundos", item.value)
                    )
                    .foregroundStyle(estilo.acento)
                    .symbolSize(12)
                    .opacity(0)
                    .accessibilityHidden(true)
                }
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: 5)) { _ in
                        AxisGridLine().foregroundStyle(temaApp.linea.opacity(0.7))
                        AxisTick().foregroundStyle(temaApp.linea)
                        AxisValueLabel().foregroundStyle(temaApp.texto.opacity(0.65))
                    }
                }
                .chartYAxis {
                    AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { _ in
                        AxisGridLine().foregroundStyle(temaApp.linea.opacity(0.7))
                        AxisTick().foregroundStyle(temaApp.linea)
                        AxisValueLabel().foregroundStyle(temaApp.texto.opacity(0.65))
                    }
                }
                .chartXAxisLabel {
                    Text("Resolución")
                        .font(.caption)
                        .foregroundStyle(temaApp.texto.opacity(0.65))
                }
                .chartYAxisLabel {
                    Text("Segundos")
                        .font(.caption)
                        .foregroundStyle(temaApp.texto.opacity(0.65))
                }
                .chartOverlay { proxy in
                    GeometryReader { geo in
                        if let plotAnchor = proxy.plotFrame,
                           let posMin = proxy.position(for: (x: serie.xMin, y: serie.yMin)),
                           let posMax = proxy.position(for: (x: serie.xMax, y: serie.yMax)) {
                            CapaGraficoProgreso(
                                serie: serie,
                                clave: .init(
                                    revision: revision,
                                    cantidad: serie.puntos.count,
                                    plotFrame: geo[plotAnchor],
                                    posMin: posMin,
                                    posMax: posMax,
                                    desdeBasePlot: false,
                                    mostrarArea: mostrarArea,
                                    tamanoPunto: 12
                                ),
                                coloresArea: coloresArea,
                                colorLinea: estilo.acento,
                                estiloLinea: estiloLinea,
                                colorPunto: estilo.acento,
                                esquema: esquema
                            )
                            .equatable()
                        }
                    }
                }
                .accessibilityChartDescriptor(
                    DescriptorGraficoProgreso(
                        titulo: String(localized: "Progreso de los tiempos de la sesión"),
                        puntos: serie.puntos,
                        xMin: serie.xMin,
                        xMax: serie.xMax,
                        yMin: serie.yMin,
                        yMax: serie.yMax,
                        incluirCeroEnY: true
                    )
                )
                .accessibilityElement(children: .contain)
                .frame(height: 200)
            } else {
                Text("Sin tiempos válidos para mostrar")
                    .font(.subheadline)
                    .foregroundStyle(temaApp.texto.opacity(0.65))
                    .frame(maxWidth: .infinity, minHeight: 200)
            }
        }
        .animarMovimiento(.contenido, valor: serie == nil)
        .padding(.vertical, 12)
        .accessibilityLabel("Progreso de los tiempos de la sesión")
    }
}
