import SwiftUI

enum VistaHistorialTiempo {
    static let claveCuadricula = "mostrarTiemposEnCuadricula"

    static func icono(muestraCuadricula: Bool) -> String {
        muestraCuadricula ? "list.bullet" : "square.grid.2x2"
    }

    static func accion(muestraCuadricula: Bool) -> LocalizedStringKey {
        muestraCuadricula ? "Mostrar lista" : "Mostrar cuadrícula"
    }
}

struct CuadriculaTiempos: View {
    let tiempos: [Tiempo]
    var diseno: DisenoApp = .clasico
    var geometriaTiempos: Namespace.ID? = nil
    var propiedadesGeometria: MatchedGeometryProperties = .position
    var ordenMovimiento: OrdenMovimientoHistorial? = nil
    var marcosMovimiento: MarcosHistorial? = nil
    let abrirDetalle: (Tiempo) -> Void

    @Environment(\.dynamicTypeSize) private var tipoDinamico
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon
    private var movimiento = Movimiento()
    @ScaledMetric(relativeTo: .title3) private var anchoAccesible = 92.0

    private var columnas: [GridItem] {
        if tipoDinamico.isAccessibilitySize {
            return [GridItem(.adaptive(minimum: anchoAccesible), spacing: 10)]
        }
        return Array(repeating: GridItem(.flexible(minimum: 0), spacing: separacion), count: 3)
    }

    private var separacion: CGFloat { diseno == .terminal || diseno == .plano ? 8 : diseno == .diario ? 12 : 10 }

    var body: some View {
        let historialLargo = tiempos.count > 100
        LazyVGrid(columns: columnas, spacing: separacion) {
            ForEach(tiempos) { tiempo in
                Button {
                    abrirDetalle(tiempo)
                } label: {
                    if diseno == .terminal {
                        tarjetaTerminal(tiempo, registrarEnReposo: !historialLargo)
                    } else if diseno == .plano {
                        FilaTiempoPlano(tiempo: tiempo, cuadricula: true, cifras: historialLargo && propiedadesGeometria.isEmpty ? nil : geometriaTiempos, propiedades: propiedadesGeometria)
                    } else if diseno == .ticket {
                        FilaTiempoTicket(tiempo: tiempo, cuadricula: true, cifras: historialLargo && propiedadesGeometria.isEmpty ? nil : geometriaTiempos, propiedades: propiedadesGeometria)
                    } else if diseno == .arcade {
                        tarjetaArcade(tiempo, registrarEnReposo: !historialLargo)
                    } else if diseno == .diario {
                        tarjetaDiario(tiempo, registrarEnReposo: !historialLargo)
                    } else {
                        tarjeta(tiempo, registrarEnReposo: !historialLargo)
                    }
                }
                .buttonStyle(PulsacionPlana(animada: diseno == .clasico))
                .transition(movimiento.transicion(
                    diseno == .clasico ? RespuestaMovimiento.aparicion : .opacity,
                    alternativa: (diseno == .terminal || diseno == .diario)
                        ? (reducirMovimiento ? .identity : .terminalElementoLista) : .opacity
                ))
                .accessibilityLabel("\(tiempo.texto(largo: true)), \(Text(tiempo.fecha, format: .dateTime.year(.twoDigits).month(.twoDigits).day(.twoDigits).hour().minute()))")
                .tarjetaMovimientoHistorial(tiempo.id, en: marcosMovimiento == nil ? nil : geometriaTiempos,
                                           propiedades: propiedadesGeometria, registrarEnReposo: !historialLargo)
                .arcoMovimientoHistorial(tiempo.id, orden: ordenMovimiento, marcos: marcosMovimiento)
            }
        }
        .entradaVentanaHistorial(ordenMovimiento, habilitada: marcosMovimiento != nil)
    }

    private func tarjetaArcade(_ tiempo: Tiempo, registrarEnReposo: Bool = true) -> some View {
        let paleta = tema.paletaArcade
        let tinta = tintaPenalizacionArcade(tiempo.penalizacion)
        return PosicionTiempoCuadricula(alturaMinima: 65, margen: 9) {
            HStack {
                Text(tiempo.fecha, format: .dateTime.day(.twoDigits).month(.twoDigits))
                    .foregroundStyle(paleta.secundario)
                Spacer(minLength: 1)
                if tiempo.penalizacion == .masDos { Text("+2").foregroundStyle(paleta.tinta(.amarillo)) }
            }
            .font(TerminalFuente.media.font(10))
        } valor: {
            Text(tiempo.texto(largo: false, formato: .compacto)).font(TerminalFuente.negrita.font(21.5))
                .foregroundStyle(tinta.map(paleta.tinta) ?? paleta.texto)
                .lineLimit(1).minimumScaleFactor(0.56)
                .geometriaMovimiento(tiempo.id, en: geometriaTiempos, propiedades: propiedadesGeometria, registrarEnReposo: registrarEnReposo)
        }
        .marcoArcade(paleta, fondo: tinta.map(paleta.suave) ?? paleta.profunda, borde: tinta.map(paleta.tinta), doble: true)
        .contentShape(Rectangle())
    }

    private func tarjetaDiario(_ tiempo: Tiempo, registrarEnReposo: Bool = true) -> some View {
        let paleta = tema.paletaDiario
        let tinta = tintaPenalizacionDiario(tiempo.penalizacion)
        return PosicionTiempoCuadricula(alturaMinima: 70, margen: 9) {
            HStack {
                Text(tiempo.fecha, format: .dateTime.day(.twoDigits).month(.twoDigits))
                    .foregroundStyle(paleta.secundario)
                Spacer(minLength: 2)
                if tiempo.penalizacion == .masDos {
                    Text("+2").fontWeight(.bold).foregroundStyle(paleta.acento(.ocre))
                }
            }
            .font(TerminalFuente.media.font(10))
            .lineLimit(1)
        } valor: {
            Text(tiempo.texto(largo: false, formato: .compacto))
                .font(FuenteDiario.negrita.font(23.5))
                .foregroundStyle(tinta.map(paleta.acento) ?? paleta.texto)
                .monospacedDigit().lineLimit(1).minimumScaleFactor(0.6)
                .geometriaMovimiento(tiempo.id, en: geometriaTiempos, propiedades: propiedadesGeometria, registrarEnReposo: registrarEnReposo)
        }
        .recorteDiario(paleta, tinta: tinta, radio: 6, sombra: 2, banda: true)
        .contentShape(Rectangle())
    }

    private func tarjetaTerminal(_ tiempo: Tiempo, registrarEnReposo: Bool = true) -> some View {
        let paleta = tema.paletaTerminal
        let valor = tiempo.texto(largo: false, formato: .compacto)
        let color: Color = switch tiempo.penalizacion {
        case .ninguna: paleta.texto
        case .masDos: paleta.oro
        case .dnf: paleta.rojo
        }
        return PosicionTiempoCuadricula(alturaMinima: 70, margen: 10) {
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
        } valor: {
            Text(valor)
                .font(TerminalFuente.negrita.cifras(valor.count >= 7 ? 17.5 : 21.5))
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .geometriaMovimiento(tiempo.id, en: geometriaTiempos, propiedades: propiedadesGeometria, registrarEnReposo: registrarEnReposo)
        }
        .background(paleta.superficie)
        .overlay { Rectangle().strokeBorder(paleta.borde, lineWidth: 1) }
        .contentShape(Rectangle())
    }

    private func tarjeta(_ tiempo: Tiempo, registrarEnReposo: Bool = true) -> some View {
        let rellenoRetro = switch tiempo.penalizacion {
        case .ninguna: Color?.none
        case .masDos: paleta.amarillo
        case .dnf: paleta.coral
        }
        let texto: Color = switch diseno {
        case .clasico, .terminal, .diario, .arcade, .ticket, .plano: tema.texto
        case .retro: rellenoRetro == nil ? paleta.texto : paleta.tinta
        case .horizonte:
            switch tiempo.penalizacion {
            case .ninguna: horizonte.texto
            case .masDos: horizonte.advertencia
            case .dnf: horizonte.peligro
            }
        case .plumon:
            switch tiempo.penalizacion {
            case .ninguna: plumon.tinta
            case .masDos: plumon.amarilloTexto
            case .dnf: plumon.rojo
            }
        }
        let fecha: Color = switch diseno {
        case .clasico, .terminal, .diario, .arcade, .ticket, .plano: tema.texto.opacity(0.75)
        case .retro: rellenoRetro == nil ? paleta.secundario : paleta.tinta
        case .horizonte: horizonte.secundario
        case .plumon: plumon.secundario
        }
        let disenoFuente: Font.Design = switch diseno {
        case .clasico, .plumon, .terminal, .diario, .arcade, .ticket, .plano: .rounded
        case .retro: .monospaced
        case .horizonte: .serif
        }

        let tamanoValor: CGFloat = switch diseno {
        case .retro: 21
        case .horizonte, .plumon: 22.5
        default: 22
        }
        return PosicionTiempoCuadricula(
            alturaMinima: diseno == .plumon ? 72 : diseno == .retro ? 55 : 64,
            margen: 8,
            margenSuperior: diseno == .retro ? 5 : 8
        ) {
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
        } valor: {
            Text(tiempo.texto(largo: false, formato: .compacto))
                .font(.system(size: tamanoValor, weight: diseno == .retro || diseno == .plumon ? .heavy : .bold, design: disenoFuente))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .foregroundStyle(texto)
                .padding(.horizontal, 2)
                .sustituirContenido(alCambiar: tiempo.penalizacion, habilitado: diseno == .clasico)
                .geometriaMovimiento(tiempo.id, en: geometriaTiempos, propiedades: propiedadesGeometria, registrarEnReposo: registrarEnReposo)
        }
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
        case .clasico, .diario, .arcade, .ticket, .plano:
            let forma = RoundedRectangle(cornerRadius: 14)
            content
                .background(tema.superficie, in: forma)
                .overlay { forma.strokeBorder(tema.linea, lineWidth: 1).allowsHitTesting(false) }
        }
    }
}

struct PosicionTiempoCuadricula<Cabecera: View, Valor: View>: View {
    let alturaMinima: CGFloat
    let margen: CGFloat
    var margenSuperior: CGFloat = 7
    @ViewBuilder let cabecera: () -> Cabecera
    @ViewBuilder let valor: () -> Valor

    var body: some View {
        AlineacionTiempoCuadricula(alturaMinima: alturaMinima, margen: margen, margenSuperior: margenSuperior) {
            cabecera()
            valor()
        }
    }
}

private struct AlineacionTiempoCuadricula: Layout {
    let alturaMinima: CGFloat
    let margen: CGFloat
    var margenSuperior: CGFloat = 7
    private let centro: CGFloat = 0.55

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let ancho = proposal.width ?? subviews.map { $0.sizeThatFits(.unspecified).width }.max() ?? 0
        let interior = ProposedViewSize(width: max(0, ancho - 2 * margen), height: nil)
        let cabecera = subviews[0].sizeThatFits(interior).height
        let mitadValor = subviews[1].sizeThatFits(interior).height / 2
        let altura = max(alturaMinima, (margenSuperior + cabecera + 2 + mitadValor) / centro,
                         (mitadValor + 3) / (1 - centro))
        return CGSize(width: ancho, height: altura)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let interior = ProposedViewSize(width: max(0, bounds.width - 2 * margen), height: nil)
        subviews[0].place(at: CGPoint(x: bounds.minX + margen, y: bounds.minY + margenSuperior),
                          anchor: .topLeading, proposal: interior)
        subviews[1].place(at: CGPoint(x: bounds.midX, y: bounds.minY + bounds.height * centro),
                          anchor: .center, proposal: interior)
    }
}
