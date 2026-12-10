import SwiftUI

enum VistaHistorialTiempo {
    static let claveCuadricula = "mostrarTiemposEnCuadricula"

    static func icono(muestraCuadricula: Bool) -> String {
        muestraCuadricula ? "list.bullet" : "square.grid.3x3"
    }

    static func accion(muestraCuadricula: Bool) -> LocalizedStringKey {
        muestraCuadricula ? "Mostrar lista" : "Mostrar cuadrícula"
    }
}

struct CuadriculaTiempos: View {
    let tiempos: [Tiempo]
    var diseno: DisenoApp = .clasico
    let abrirDetalle: (Tiempo) -> Void

    @Environment(\.dynamicTypeSize) private var tipoDinamico
    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    @ScaledMetric(relativeTo: .title3) private var anchoAccesible = 92.0

    private var columnas: [GridItem] {
        if tipoDinamico.isAccessibilitySize {
            return [GridItem(.adaptive(minimum: anchoAccesible), spacing: 10)]
        }
        return Array(repeating: GridItem(.flexible(minimum: 0), spacing: 10), count: 3)
    }

    var body: some View {
        LazyVGrid(columns: columnas, spacing: 10) {
            ForEach(tiempos) { tiempo in
                Button {
                    abrirDetalle(tiempo)
                } label: {
                    tarjeta(tiempo)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(tiempo.texto(largo: true)), \(Text(tiempo.fecha, format: .dateTime.year(.twoDigits).month(.twoDigits).day(.twoDigits).hour().minute()))")
            }
        }
    }

    private func tarjeta(_ tiempo: Tiempo) -> some View {
        let rellenoRetro = switch tiempo.penalizacion {
        case .ninguna: Color?.none
        case .masDos: paleta.amarillo
        case .dnf: paleta.coral
        }
        let texto: Color = switch diseno {
        case .clasico: tema.texto
        case .retro: rellenoRetro == nil ? paleta.texto : paleta.tinta
        case .horizonte:
            switch tiempo.penalizacion {
            case .ninguna: horizonte.texto
            case .masDos: horizonte.advertencia
            case .dnf: horizonte.peligro
            }
        }
        let fecha: Color = switch diseno {
        case .clasico: tema.texto.opacity(0.75)
        case .retro: rellenoRetro == nil ? paleta.secundario : paleta.tinta
        case .horizonte: horizonte.secundario
        }
        let disenoFuente: Font.Design = switch diseno {
        case .clasico: .rounded
        case .retro: .monospaced
        case .horizonte: .serif
        }

        return VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Text(tiempo.fecha, format: .dateTime.day(.twoDigits).month(.twoDigits))
                    .font(.system(.caption2, design: diseno == .retro ? .monospaced : .default, weight: .medium))
                    .foregroundStyle(fecha)
                Spacer(minLength: 0)
                if diseno == .horizonte {
                    InsigniaPenalizacionHorizonte(penalizacion: tiempo.penalizacion)
                }
            }
            Text(tiempo.texto(largo: false))
                .font(.system(.title3, design: disenoFuente, weight: diseno == .retro ? .black : .bold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .foregroundStyle(texto)
                .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, minHeight: 64, alignment: .topLeading)
        .modifier(FondoTarjetaTiempo(diseno: diseno, rellenoRetro: rellenoRetro))
        .contentShape(Rectangle())
    }
}

private struct FondoTarjetaTiempo: ViewModifier {
    let diseno: DisenoApp
    let rellenoRetro: Color?
    @Environment(\.temaApp) private var tema

    func body(content: Content) -> some View {
        switch diseno {
        case .retro:
            content.cajaRetro(rellenoRetro, radio: 10, desplazamiento: 2)
        case .horizonte:
            content.superficieHorizonte(radio: 14)
        case .clasico:
            let forma = RoundedRectangle(cornerRadius: 14)
            content
                .background(tema.superficie, in: forma)
                .overlay { forma.strokeBorder(tema.linea, lineWidth: 1).allowsHitTesting(false) }
        }
    }
}
