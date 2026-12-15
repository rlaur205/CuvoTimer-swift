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
    var mejorID: UUID? = nil
    var ultimoID: UUID? = nil
    let abrirDetalle: (Tiempo) -> Void

    @Environment(\.dynamicTypeSize) private var tipoDinamico
    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon
    @ScaledMetric(relativeTo: .title3) private var anchoAccesible = 92.0

    private var columnas: [GridItem] {
        if tipoDinamico.isAccessibilitySize {
            return [GridItem(.adaptive(minimum: anchoAccesible), spacing: 10)]
        }
        return Array(repeating: GridItem(.flexible(minimum: 0), spacing: separacion), count: 3)
    }

    private var separacion: CGFloat { diseno == .terminal ? 8 : 10 }

    var body: some View {
        LazyVGrid(columns: columnas, spacing: separacion) {
            ForEach(tiempos) { tiempo in
                Button {
                    abrirDetalle(tiempo)
                } label: {
                    if diseno == .terminal {
                        tarjetaTerminal(tiempo)
                    } else {
                        tarjeta(tiempo)
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(tiempo.texto(largo: true)), \(Text(tiempo.fecha, format: .dateTime.year(.twoDigits).month(.twoDigits).day(.twoDigits).hour().minute()))")
            }
        }
    }

    private func tarjetaTerminal(_ tiempo: Tiempo) -> some View {
        let paleta = tema.paletaTerminal
        let valor = tiempo.texto(largo: false)
        let color: Color = switch tiempo.penalizacion {
        case .ninguna: paleta.texto
        case .masDos: paleta.oro
        case .dnf: paleta.rojo
        }
        return VStack(spacing: 0) {
            HStack {
                Text(tiempo.fecha, format: .dateTime.day(.twoDigits).month(.twoDigits))
                    .font(TerminalFuente.media.font(10))
                    .foregroundStyle(paleta.secundario)
                    .lineLimit(1)
                Spacer(minLength: 2)
                if tiempo.penalizacion == .masDos {
                    Text(verbatim: "+2")
                        .font(TerminalFuente.negrita.font(9.5))
                        .foregroundStyle(color)
                }
            }
            Spacer(minLength: 2)
            Text(valor)
                .font(TerminalFuente.negrita.cifras(valor.count >= 7 ? 15 : 18))
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Spacer(minLength: 2)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, minHeight: 82)
        .background(paleta.superficie)
        .overlay { Rectangle().strokeBorder(paleta.borde, lineWidth: 1) }
        .contentShape(Rectangle())
    }

    private func tarjeta(_ tiempo: Tiempo) -> some View {
        let esMejorPlumon = diseno == .plumon && tiempo.id == mejorID
        let esUltimoPlumon = diseno == .plumon && tiempo.id == ultimoID
        let rellenoRetro = switch tiempo.penalizacion {
        case .ninguna: Color?.none
        case .masDos: paleta.amarillo
        case .dnf: paleta.coral
        }
        let texto: Color = switch diseno {
        case .clasico, .terminal: tema.texto
        case .retro: rellenoRetro == nil ? paleta.texto : paleta.tinta
        case .horizonte:
            switch tiempo.penalizacion {
            case .ninguna: horizonte.texto
            case .masDos: horizonte.advertencia
            case .dnf: horizonte.peligro
            }
        case .plumon:
            switch tiempo.penalizacion {
            case .ninguna: esMejorPlumon ? plumon.verde : plumon.tinta
            case .masDos: plumon.amarilloTexto
            case .dnf: plumon.rojo
            }
        }
        let fecha: Color = switch diseno {
        case .clasico, .terminal: tema.texto.opacity(0.75)
        case .retro: rellenoRetro == nil ? paleta.secundario : paleta.tinta
        case .horizonte: horizonte.secundario
        case .plumon: plumon.secundario
        }
        let disenoFuente: Font.Design = switch diseno {
        case .clasico, .plumon, .terminal: .rounded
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
                } else if diseno == .plumon {
                    InsigniaPenalizacionPlumon(penalizacion: tiempo.penalizacion)
                }
            }
            VStack(spacing: 2) {
                Text(tiempo.texto(largo: false))
                    .font(.system(.title3, design: disenoFuente, weight: diseno == .retro || diseno == .plumon ? .heavy : .bold))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .foregroundStyle(texto)
                    .padding(.horizontal, esMejorPlumon ? 8 : 2)
                    .padding(.vertical, esMejorPlumon ? 3 : 0)
                    .overlay {
                        if esMejorPlumon {
                            PlumonCirculoForma(
                                semilla: semillaPlumonEstable(tiempo.id, salto: 3),
                                grosor: 2.2,
                                vueltasExtra: 0.09
                            )
                            .fill(plumon.verde)
                            .allowsHitTesting(false)
                        }
                    }

                if esUltimoPlumon {
                    PlumonSubrayadoForma(
                        semilla: semillaPlumonEstable(tiempo.id, salto: 7),
                        grosor: 2.4
                    )
                    .fill(plumon.azul)
                    .frame(width: 34, height: 3)
                    .accessibilityHidden(true)
                }
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, minHeight: diseno == .plumon ? 72 : 64, alignment: .topLeading)
        .modifier(FondoTarjetaTiempo(diseno: diseno, rellenoRetro: rellenoRetro, semillaPlumon: semillaPlumonEstable(tiempo.id)))
        .contentShape(Rectangle())
    }
}

private struct FondoTarjetaTiempo: ViewModifier {
    let diseno: DisenoApp
    let rellenoRetro: Color?
    let semillaPlumon: Int
    @Environment(\.temaApp) private var tema
    @Environment(\.plumon) private var plumon

    func body(content: Content) -> some View {
        switch diseno {
        case .retro:
            content.cajaRetro(rellenoRetro, radio: 10, desplazamiento: 2)
        case .horizonte:
            content.superficieHorizonte(radio: 14)
        case .plumon:
            content
                .background(plumon.fondo, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .bordePlumon(color: plumon.tinta, semilla: semillaPlumon, grosor: 2.9, radio: 14, irregularidad: 2.0)
        case .terminal:
            content.panelTerminal(tema.paletaTerminal)
        case .clasico:
            let forma = RoundedRectangle(cornerRadius: 14)
            content
                .background(tema.superficie, in: forma)
                .overlay { forma.strokeBorder(tema.linea, lineWidth: 1).allowsHitTesting(false) }
        }
    }
}
