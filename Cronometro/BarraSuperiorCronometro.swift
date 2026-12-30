import SwiftUI

struct BarraSuperiorCronometro: View {
    static let margenSuperior: CGFloat = 6
    fileprivate static let alturaBoton: CGFloat = 44
    fileprivate static let alturaBoleto: CGFloat = 50
    static let inicioPanel = alturaBoton + 16
    static let inicioPanelBoleto = alturaBoleto + 16

    let estilo: EstiloBarraCronometro
    let sesion: Sesion
    let puedeBorrar: Bool
    let diagramaDisponible: Bool
    var tituloDiagrama: LocalizedStringKey = "Ver diagrama"
    let competir: (() -> Void)?
    let borrar: () -> Void
    let diagrama: () -> Void
    var salida: AnyView? = nil

    @Environment(\.temaApp) private var tema

    var body: some View {
        let paleta = estilo.paleta(oscura: tema.colorScheme == .dark)
        HStack(spacing: 8) {
            if let competir {
                boton("Competir", icono: "trophy", colores: paleta.competir, accion: competir)
            } else if let salida {
                salida
            }

            VStack(alignment: .leading, spacing: 1) {
                Text(sesion.nombre)
                    .font(estilo.fuenteSesion)
                    .foregroundStyle(paleta.texto)
                Text(sesion.categoria)
                    .font(TerminalFuente.seminegrita.font(10))
                    .foregroundStyle(paleta.secundario)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)

            HStack(spacing: estilo == .ticket ? 0 : 2) {
                boton("Eliminar último tiempo", icono: "trash", colores: paleta.borrar, accion: borrar)
                    .disabled(!puedeBorrar)
                boton(tituloDiagrama, icono: "cube.transparent", colores: paleta.diagrama, accion: diagrama)
                    .disabled(!diagramaDisponible)
            }
        }
        .background {
            if estilo == .ticket {
                BoletoCabeceraCronometro(paleta: tema.paletaTicket, talon: paleta.competir.fondo)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
    }

    private func boton(_ titulo: LocalizedStringKey, icono: String, colores: ColorAccionCronometro,
                       accion: @escaping () -> Void) -> some View {
        AccionBarraCronometro(titulo: titulo, icono: icono, estilo: estilo, colores: colores, accion: accion)
    }
}

struct AccionBarraCronometro: View {
    let titulo: LocalizedStringKey
    let icono: String
    let estilo: EstiloBarraCronometro
    let colores: ColorAccionCronometro
    let accion: () -> Void
    @Environment(\.temaApp) private var tema

    var body: some View {
        Button(action: accion) {
            GlifoTerminal(sistema: icono, tamano: 19)
                .foregroundStyle(colores.tinta)
                .frame(width: 38, height: estilo == .arcade ? 35 : 38)
                .background {
                    if estilo == .arcade {
                        BrilloArcade(paleta: tema.paletaArcade, color: colores.fondo, labio: 3, bisel: true)
                    } else if estilo != .ticket {
                        FondoAccionCronometro(estilo: estilo, colores: colores)
                    }
                }
                .frame(width: 44, height: estilo == .ticket ? BarraSuperiorCronometro.alturaBoleto : BarraSuperiorCronometro.alturaBoton)
                .contentShape(Rectangle())
        }
        .buttonStyle(PulsacionBarraCronometro())
        .accessibilityLabel(titulo)
    }
}

private struct PulsacionBarraCronometro: ButtonStyle {
    @Environment(\.isEnabled) private var habilitado

    func makeBody(configuration: Configuration) -> some View {
        configuration.label.opacity(habilitado ? (configuration.isPressed ? 0.72 : 1) : 0.35)
    }
}

private struct FondoAccionCronometro: View {
    let estilo: EstiloBarraCronometro
    let colores: ColorAccionCronometro

    var body: some View {
        Canvas { contexto, tamano in
            let base = CGRect(origin: .zero, size: tamano)
            let rect = base.insetBy(dx: 1.5, dy: 1.5)
            switch estilo {
            case .diario:
                let forma = RoundedRectangle(cornerRadius: 5, style: .circular).path(in: rect)
                let sombra = forma.offsetBy(dx: 1.5, dy: 1.5)
                var puntos = Path()
                for posicion in stride(from: 7.0, through: 33.0, by: 2.6) {
                    puntos.addEllipse(in: CGRect(x: posicion, y: 36.7, width: 1, height: 1))
                    puntos.addEllipse(in: CGRect(x: 36.7, y: posicion, width: 1, height: 1))
                }
                contexto.fill(sombra, with: .color(colores.tinta.opacity(0.15)))
                contexto.fill(puntos, with: .color(colores.tinta.opacity(0.55)))
                contexto.fill(forma, with: .color(colores.fondo))
                contexto.stroke(forma, with: .color(colores.tinta.opacity(0.75)), lineWidth: 1.25)
            case .plano:
                let forma = ChaflanPlano(corte: 6).path(in: rect)
                contexto.fill(forma, with: .color(colores.fondo))
                contexto.stroke(forma, with: .color(colores.tinta.opacity(0.68)), lineWidth: 1.2)
            case .terminal:
                let tecla = RoundedRectangle(cornerRadius: 3, style: .circular).path(in: rect)
                contexto.fill(tecla, with: .color(colores.fondo))
                contexto.stroke(tecla, with: .color(colores.tinta.opacity(0.32)), lineWidth: 1)
            case .arcade, .ticket:
                break
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct BoletoCabeceraCronometro: View {
    let paleta: PaletaTicket
    let talon: Color

    var body: some View {
        Canvas { contexto, tamano in
            let alto = tamano.height
            let ancho = tamano.width
            let cortes: [CGFloat] = [44, ancho - 88]
            let silueta = Path { ruta in
                ruta.move(to: CGPoint(x: 8, y: 1))
                ruta.addLine(to: CGPoint(x: ancho - 3.5, y: 1))
                for diente in 1...8 {
                    ruta.addLine(to: CGPoint(x: ancho - (diente.isMultiple(of: 2) ? 3.5 : 1),
                                             y: 1 + (alto - 2) * CGFloat(diente) / 8))
                }
                ruta.addLine(to: CGPoint(x: 8, y: alto - 1))
                ruta.addQuadCurve(to: CGPoint(x: 1, y: alto - 8), control: CGPoint(x: 1, y: alto - 1))
                ruta.addLine(to: CGPoint(x: 1, y: 8))
                ruta.addQuadCurve(to: CGPoint(x: 8, y: 1), control: CGPoint(x: 1, y: 1))
                ruta.closeSubpath()
            }
            let muescas = Path { ruta in
                for x in cortes {
                    for y in [CGFloat(1), alto - 1] {
                        ruta.addEllipse(in: CGRect(x: x - 3.5, y: y - 3.5, width: 7, height: 7))
                    }
                }
            }
            let boleto = silueta.subtracting(muescas)
            contexto.fill(boleto.offsetBy(dx: 0, dy: 1.5), with: .color(paleta.sombra.opacity(0.7)))
            contexto.fill(boleto, with: .color(paleta.superficie))
            var papel = contexto
            papel.clip(to: boleto)
            papel.fill(Path(CGRect(x: 0, y: 0, width: 44, height: alto)), with: .color(talon))
            papel.fill(Path(CGRect(x: ancho - 88, y: 0, width: 88, height: alto)), with: .color(paleta.talon))

            let perforaciones = Path { ruta in
                for x in cortes + [ancho - 44] {
                    ruta.move(to: CGPoint(x: x, y: 6))
                    ruta.addLine(to: CGPoint(x: x, y: alto - 6))
                }
            }
            papel.stroke(perforaciones, with: .color(paleta.borde.opacity(0.8)),
                         style: StrokeStyle(lineWidth: 1, lineCap: .round, dash: [1, 2]))
            contexto.stroke(boleto, with: .color(paleta.borde), lineWidth: 1)
        }
    }
}

enum EstiloBarraCronometro {
    case diario, ticket, arcade, plano, terminal

    @MainActor
    var fuenteSesion: Font {
        switch self {
        case .diario: FuenteDiario.negrita.font(18)
        case .ticket: FuenteTicket.titulo(21)
        case .arcade: FuenteArcade.pixel(14)
        case .plano: FuentePlano.titulo(19)
        case .terminal: TerminalFuente.negrita.font(16)
        }
    }

    func paleta(oscura: Bool) -> PaletaBarraCronometro {
        switch self {
        case .diario:
            oscura ? .init(0xFCF0DB, 0xC2AC8D, .init(0x392B18, 0xEDC277), .init(0x42231E, 0xF18F7F), .init(0x202D46, 0x9BBDFB))
                   : .init(0x2B2017, 0x725B47, .init(0xFFF0CF, 0x925810), .init(0xFCE6DF, 0x9F382F), .init(0xE4EEFC, 0x2757A3))
        case .ticket:
            oscura ? .init(0xFBF4FF, 0xB9ACCA, .init(0xF26C86, 0x2D1424), .init(0x422331, 0xFF91A9), .init(0x322A4C, 0xAFB4FF))
                   : .init(0x15282A, 0x526C65, .init(0xBF3552, 0xFFFFFF), .init(0xFCE7E9, 0xA92B4A), .init(0xEBECFB, 0x344DB1))
        case .arcade:
            oscura ? .init(0xF1F4FF, 0xADB8E3, .init(0xFFD93B, 0x050924), .init(0xFF3B4E, 0xFFFFFF), .init(0x00F0FF, 0x050924))
                   : .init(0x142B53, 0x486397, .init(0xE59F00, 0x050924), .init(0xDC2638, 0xFFFFFF), .init(0x0086B8, 0xFFFFFF))
        case .plano:
            oscura ? .init(0xEDF8FF, 0x9FC3E4, .init(0x302C20, 0xF4D679), .init(0x392B48, 0xFF91A1), .init(0x113B5B, 0x8CDBFF))
                   : .init(0x19365F, 0x496B91, .init(0xFFF2D1, 0x935B12), .init(0xFBE7EC, 0xA22D49), .init(0xDFEFFC, 0x215C95))
        case .terminal:
            oscura ? .init(0xEDF2FA, 0xA5B3C7, .init(0x373026, 0xE5C07B), .init(0x303641, 0xF99AA8), .init(0x303641, 0x8DE0F3))
                   : .init(0x222E3E, 0x546475, .init(0xF2E8D2, 0x79520F), .init(0xECEEF2, 0xA33248), .init(0xECEEF2, 0x175E78))
        }
    }
}

struct PaletaBarraCronometro {
    let texto, secundario: Color
    let competir, borrar, diagrama: ColorAccionCronometro

    init(_ texto: UInt32, _ secundario: UInt32, _ competir: ColorAccionCronometro,
         _ borrar: ColorAccionCronometro, _ diagrama: ColorAccionCronometro) {
        self.texto = colorBarra(texto)
        self.secundario = colorBarra(secundario)
        self.competir = competir
        self.borrar = borrar
        self.diagrama = diagrama
    }
}

struct ColorAccionCronometro {
    let fondo: Color
    let tinta: Color

    init(_ fondo: UInt32, _ tinta: UInt32) {
        self.fondo = colorBarra(fondo)
        self.tinta = colorBarra(tinta)
    }
}

private func colorBarra(_ hex: UInt32) -> Color {
    Color(red: Double(hex >> 16) / 255, green: Double((hex >> 8) & 255) / 255, blue: Double(hex & 255) / 255)
}
