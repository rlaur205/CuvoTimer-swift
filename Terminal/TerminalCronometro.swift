import SwiftUI

struct ControlesCronometroTerminal: ViewModifier {
    let ocultos: Bool
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento

    func body(content: Content) -> some View {
        content
            .opacity(ocultos ? 0 : 1)
            .allowsHitTesting(!ocultos)
            .accessibilityHidden(ocultos)
            .animation(reducirMovimiento ? nil : .terminalFundido(0.16), value: ocultos)
    }
}

struct CajaMezclaTerminal: ViewModifier {
    let tema: TemaApp

    func body(content: Content) -> some View {
        if tema.esTerminal {
            content
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .panelTerminal(tema.paletaTerminal)
        } else {
            content
        }
    }
}

struct RecientesTerminal: View {
    let tiempos: [Tiempo]
    @Environment(\.temaApp) private var tema

    var body: some View {
        let ultimos = Array(tiempos.suffix(5))
        let paleta = tema.paletaTerminal
        HStack(spacing: 0) {
            ForEach(ultimos.reversed()) { tiempo in
                let estado = estadoTiempoReciente(tiempo, entre: ultimos)
                let color: Color = switch estado {
                case .mejor: paleta.verde
                case .peor: paleta.rojo
                case .normal: tiempo.penalizacion == .masDos ? paleta.oro : paleta.codigo
                }
                Text(tiempoCompactoCronometro(tiempo.texto(largo: false)))
                    .font((estado == .mejor ? TerminalFuente.negrita : TerminalFuente.media).cifras(14.5))
                    .foregroundStyle(color)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .overlay(alignment: .trailing) {
                        if tiempo.id != ultimos.first?.id { paleta.divisor.frame(width: 1) }
                    }
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .panelTerminal(paleta)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Últimos tiempos")
        .accessibilityIdentifier("cronometro-tiempos-recientes")
    }
}

struct MetricasCronometroTerminal: View {
    let tiempos: [Tiempo]
    @Binding var mostrarPromedios: Bool
    @Environment(\.temaApp) private var tema
    @Environment(\.dynamicTypeSize) private var tipoDinamico
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento

    var body: some View {
        let paleta = tema.paletaTerminal
        let columnas = tipoDinamico.isAccessibilitySize ? 2 : 4
        let metricas: [(LocalizedStringKey, String, Color)] = [
            ("Solves", "\(tiempos.count)", paleta.texto),
            ("Media", EstiloVisual.promedio(mediaTotal(tiempos: tiempos)), paleta.azul),
            ("Mejor", mejorTiempo(tiempos: tiempos)?.texto(largo: false) ?? "—", paleta.verde),
            ("Peor", peorTiempo(tiempos: tiempos)?.texto(largo: false) ?? "—", paleta.rojo),
            ("Mo3", EstiloVisual.promedio(mo3(tiempos: tiempos)), paleta.purpura),
            ("Ao5", EstiloVisual.promedio(avg(tiempos: tiempos, cantidad: 5)), paleta.cian),
            ("Ao12", EstiloVisual.promedio(avg(tiempos: tiempos, cantidad: 12)), paleta.purpura),
            ("Ao50", EstiloVisual.promedio(avg(tiempos: tiempos, cantidad: 50)), paleta.purpura)
        ]
        return Button {
            mostrarPromedios.toggle()
        } label: {
            VStack(spacing: 0) {
                cuadricula(metricas, indices: 0..<4, columnas: columnas, paleta: paleta)

                AlturaPromediosTerminal(fraccion: mostrarPromedios ? 1 : 0) {
                    cuadricula(metricas, indices: 4..<metricas.count, columnas: columnas, paleta: paleta)
                        .opacity(mostrarPromedios ? 1 : 0)
                        .animation(
                            reducirMovimiento ? nil : .timingCurve(0.4, 0, 0.2, 1, duration: mostrarPromedios ? 0.18 : 0.14),
                            value: mostrarPromedios
                        )
                }
                .clipped()
                .animation(
                    reducirMovimiento ? nil : .interpolatingSpring(stiffness: 380, damping: 2 * 0.82 * sqrt(380)),
                    value: mostrarPromedios
                )
                .accessibilityHidden(!mostrarPromedios)
            }
            .fixedSize(horizontal: false, vertical: true)
            .panelTerminal(paleta)
            .overlay(alignment: .topTrailing) {
                Text(mostrarPromedios ? "−" : "+")
                    .font(TerminalFuente.media.font(11))
                    .foregroundStyle(paleta.secundario)
                    .padding(4)
                    .accessibilityHidden(true)
            }
        }
        .buttonStyle(.plain)
        .accessibilityValue(mostrarPromedios ? "Expandido" : "Contraído")
        .accessibilityHint(mostrarPromedios ? "Toca para ocultar los promedios" : "Toca para mostrar Mo3, Ao5, Ao12 y Ao50")
    }

    private func cuadricula(
        _ metricas: [(LocalizedStringKey, String, Color)],
        indices: Range<Int>,
        columnas: Int,
        paleta: PaletaTerminal
    ) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(minimum: 0), spacing: 0), count: columnas), spacing: 0) {
            ForEach(indices, id: \.self) { indice in
                let (titulo, valor, acento) = metricas[indice]
                VStack(spacing: 3) {
                    Text(titulo)
                        .textCase(.uppercase)
                        .tracking(0.7)
                        .font(TerminalFuente.seminegrita.font(9.5, relativa: .caption2))
                        .foregroundStyle(paleta.secundario)
                    Text(tiempoCompactoCronometro(valor))
                        .font(TerminalFuente.negrita.cifras(17))
                        .foregroundStyle(valor == "—" ? paleta.terciario : acento)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.65)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .overlay(alignment: .trailing) {
                    if indice % columnas != columnas - 1 { paleta.divisor.frame(width: 1) }
                }
                .overlay(alignment: .top) {
                    if indice >= columnas { paleta.divisor.frame(height: 1) }
                }
                .accessibilityElement(children: .combine)
            }
        }
    }
}

private struct AlturaPromediosTerminal: Layout {
    var fraccion: CGFloat

    var animatableData: CGFloat {
        get { fraccion }
        set { fraccion = newValue }
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let tamano = subviews.first?.sizeThatFits(ProposedViewSize(width: proposal.width, height: nil)) ?? .zero
        return CGSize(width: tamano.width, height: tamano.height * max(0, fraccion))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard let contenido = subviews.first else { return }
        let espacio = ProposedViewSize(width: bounds.width, height: nil)
        let altura = contenido.sizeThatFits(espacio).height
        contenido.place(at: CGPoint(x: bounds.minX, y: bounds.maxY - altura), anchor: .topLeading, proposal: espacio)
    }
}
