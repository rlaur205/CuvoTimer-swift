import SwiftUI

/// Presentación compartida; los cálculos y los datos permanecen en sus modelos originales.
enum EstiloVisual {
    static let mejor = Color("BestTimeColor")
    static let peligro = Color("DestructiveColor")
    static let columnas = [GridItem(.adaptive(minimum: 125), spacing: 20)]

    static func promedio(_ resultado: ResultadoPromedio, formato: FormatoVisualTiempo = .completo) -> String {
        switch resultado {
        case .insuficiente:
            return "—"
        case .valor(let valor):
            return formato.aplicar(String(formatoTiempo(valor).dropLast()))
        case .dnf:
            return "DNF"
        }
    }
}

struct MetricaView: View {
    let titulo: LocalizedStringKey
    let valor: String
    var color: Color?
    var destacadaTerminal = false
    var enlaceTerminal = false
    var miniTerminal = false
    var acentoTerminal: Color? = nil

    @Environment(\.temaApp) private var temaApp

    var body: some View {
        if temaApp.esTerminal {
            metricaTerminal
        } else {
            metricaClasica
        }
    }

    private var metricaClasica: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(titulo).font(.subheadline.weight(.semibold)).foregroundStyle(temaApp.texto.opacity(0.65))
            Text(valor)
                .font(.system(.title, design: .rounded, weight: .bold))
                .monospacedDigit()
                .foregroundStyle(color ?? temaApp.texto)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .sustituirContenido(alCambiar: valor)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private var metricaTerminal: some View {
        let paleta = temaApp.paletaTerminal
        let sinValor = valor == "—"
        let acento = acentoTerminal ?? paleta.azul
        return VStack(alignment: .leading, spacing: miniTerminal ? 2 : 4) {
            HStack {
                Text(titulo)
                    .textCase(.uppercase)
                    .tracking(0.7)
                    .font((destacadaTerminal || miniTerminal ? TerminalFuente.seminegrita : .negrita)
                        .font(destacadaTerminal ? 10.5 : miniTerminal ? 9.5 : 11, relativa: .caption))
                    .lineLimit(1)
                Spacer(minLength: 0)
                if enlaceTerminal {
                    GlifoTerminal(sistema: "arrow.up.right", tamano: 13).accessibilityHidden(true)
                }
            }
            .foregroundStyle(enlaceTerminal ? acento : sinValor ? paleta.terciario : paleta.secundario)
            Text(valor)
                .font(TerminalFuente.negrita.font(destacadaTerminal ? 28 : miniTerminal ? 16 : 22))
                .foregroundStyle(sinValor ? paleta.terciario : valor == "DNF" ? paleta.rojo : color ?? paleta.texto)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .padding(.horizontal, miniTerminal ? 14 : 16)
        .padding(.vertical, destacadaTerminal ? 14 : miniTerminal ? 10 : 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay { Rectangle().strokeBorder(paleta.divisor, lineWidth: 0.5) }
        .overlay(alignment: .leading) {
            if destacadaTerminal { (color ?? paleta.azul).frame(width: 3) }
        }
        .accessibilityElement(children: .combine)
    }

}

extension View {
    @ViewBuilder
    func accionPrincipal() -> some View {
        if #available(iOS 26.0, *) {
            self.buttonStyle(.glassProminent)
        } else {
            self.buttonStyle(.borderedProminent)
        }
    }
}
