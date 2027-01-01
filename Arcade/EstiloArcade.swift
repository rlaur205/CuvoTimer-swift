import CoreText
import SwiftUI

struct PaletaArcade {
    let oscura: Bool

    enum Tinta: Int, CaseIterable {
        case amarillo, cian, magenta, rojo, verde, naranja, azul
    }

    var tema: TemaApp { oscura ? .arcadeOscuro : .arcadeClaro }
    var fondo: Color { color(0xCFE6FF, 0x050924) }
    var superficie: Color { color(0xFFFDF2, 0x0C1445) }
    var profunda: Color { color(0xE6F2FF, 0x03061A) }
    var borde: Color { color(0x1A2B7A, 0x2B55FF) }
    var sombra: Color { color(0x14205C, 0x02030D) }
    var texto: Color { color(0x0E1642, 0xFFFFFF) }
    var secundario: Color { color(0x384070, 0x9EAAE6) }
    var acento: Color { color(0xFFB800, 0xFFD93B) }
    var textoSobreClaro: Color { color(0x050924, 0x050924) }
    var cianFormulario: Color { color(0x259BC8, 0x00F0FF) }
    var verdeFormulario: Color { color(0x26A852, 0x2DFF6B) }

    func tinta(_ tinta: Tinta) -> Color {
        let claros: [UInt32] = [0xE59F00, 0x0086B8, 0xD81E78, 0xDC2638, 0x10963E, 0xD95C08, 0x1F47D6]
        let oscuros: [UInt32] = [0xFFD93B, 0x00F0FF, 0xFF44B7, 0xFF3B4E, 0x2DFF6B, 0xFF8A1F, 0x4B7BFF]
        return color(claros[tinta.rawValue], oscuros[tinta.rawValue])
    }

    func suave(_ tinta: Tinta) -> Color {
        let claros: [UInt32] = [0xFFF5CC, 0xD6F5FF, 0xFFD9EE, 0xFFDCE0, 0xD5F7E0, 0xFFE6D1, 0xDCE6FF]
        let oscuros: [UInt32] = [0x241D0B, 0x072438, 0x2B0B26, 0x2E0B18, 0x07291A, 0x2B180A, 0x0C1A4A]
        return color(claros[tinta.rawValue], oscuros[tinta.rawValue])
    }

    func sobre(_ tinta: Tinta) -> Color {
        if tinta == .amarillo || (oscura && [.cian, .verde, .naranja].contains(tinta)) { return textoSobreClaro }
        return .white
    }

    func mezcla(_ mezcla: String) -> AttributedString {
        mezcla.components(separatedBy: " ").enumerated().reduce(into: AttributedString()) { resultado, paso in
            if paso.offset > 0 { resultado.append(AttributedString(" ")) }
            let color: Tinta = switch paso.element.uppercased().first {
            case "U", "D": .amarillo
            case "R", "L": .cian
            case "F", "B": .magenta
            default: .verde
            }
            var texto = AttributedString(paso.element)
            texto.foregroundColor = tinta(color)
            resultado.append(texto)
        }
    }

    private func color(_ claro: UInt32, _ oscuro: UInt32) -> Color {
        let rgb = oscura ? oscuro : claro
        return Color(red: Double(rgb >> 16) / 255, green: Double((rgb >> 8) & 255) / 255, blue: Double(rgb & 255) / 255)
    }
}

@MainActor
enum FuenteArcade {
    private static let registro: Void = {
        for archivo in ["silkscreen_regular", "silkscreen_bold"] {
            if let url = Bundle.main.url(forResource: archivo, withExtension: "ttf") {
                CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
            }
        }
    }()

    static func pixel(_ puntos: CGFloat, negrita: Bool = true) -> Font {
        _ = registro
        return .custom(negrita ? "Silkscreen-Bold" : "Silkscreen-Regular", size: puntos, relativeTo: .body)
    }
}

struct FormaArcade: Shape {
    var paso: CGFloat = 3
    var dobleEscalon = true

    func path(in rect: CGRect) -> Path {
        let p = min(paso, min(rect.width, rect.height) * (dobleEscalon ? 0.22 : 0.28))
        let w = rect.width
        let h = rect.height
        let vertices: [(CGFloat, CGFloat)]
        if dobleEscalon {
            let d = p * 2
            vertices = [(d,0), (w-d,0), (w-d,p), (w-p,p), (w-p,d), (w,d),
                        (w,h-d), (w-p,h-d), (w-p,h-p), (w-d,h-p), (w-d,h), (d,h),
                        (d,h-p), (p,h-p), (p,h-d), (0,h-d), (0,d), (p,d), (p,p), (d,p)]
        } else {
            vertices = [(p,0), (w-p,0), (w-p,p), (w,p), (w,h-p), (w-p,h-p),
                        (w-p,h), (p,h), (p,h-p), (0,h-p), (0,p), (p,p)]
        }
        return Path { ruta in
            ruta.addLines(vertices.map { CGPoint(x: rect.minX + $0.0, y: rect.minY + $0.1) })
            ruta.closeSubpath()
        }
    }
}

extension View {
    func marcoArcade(_ paleta: PaletaArcade, fondo: Color? = nil, borde: Color? = nil,
                     paso: CGFloat = 3, doble: Bool = false, escalones: Bool = true,
                     sombra: CGSize = .zero, grosor: CGFloat = 2) -> some View {
        let forma = FormaArcade(paso: paso, dobleEscalon: escalones)
        let riel = borde ?? paleta.borde
        return background {
            if sombra != .zero {
                forma.fill(paleta.sombra).offset(x: sombra.width, y: sombra.height)
            }
            forma.fill(fondo ?? paleta.superficie)
        }
        .overlay {
            forma.stroke(riel, lineWidth: grosor)
            if doble {
                FormaArcade(paso: paso * 0.72)
                    .stroke(riel.opacity(0.36), lineWidth: 1.1)
                    .padding(4.5)
            }
        }
    }
}

struct FondoArcade: View {
    let paleta: PaletaArcade
    var intentoActivo = false

    var body: some View {
        Canvas { dibujo, tamano in
            let w = tamano.width
            let h = tamano.height
            func bloque(_ x: CGFloat, _ y: CGFloat, _ ancho: CGFloat, _ alto: CGFloat, _ color: Color) {
                dibujo.fill(Path(CGRect(x: x, y: y, width: ancho, height: alto)), with: .color(color))
            }
            bloque(0, 0, w, h, paleta.fondo)
            if paleta.oscura {
                for y in stride(from: CGFloat(0), to: h, by: 4) {
                    bloque(0, y, w, 1, .black.opacity(intentoActivo ? 0.04 : 0.09))
                }
                if !intentoActivo {
                    let estrellas: [(CGFloat, CGFloat, Color)] = [
                        (0.08, 0.16, paleta.tinta(.amarillo)), (0.24, 0.25, .white), (0.84, 0.18, paleta.tinta(.cian)),
                        (0.91, 0.32, paleta.tinta(.magenta)), (0.14, 0.49, paleta.tinta(.cian)),
                        (0.79, 0.53, paleta.tinta(.amarillo)), (0.06, 0.72, .white), (0.93, 0.67, paleta.tinta(.verde))
                    ]
                    for (x, y, color) in estrellas { bloque(w*x, h*y, 2.5, 2.5, color.opacity(0.5)) }
                    for (x, y, tinta) in [(0.16, 0.36, PaletaArcade.Tinta.amarillo), (0.87, 0.42, .cian)] {
                        for (dx, dy) in [(-2.5, 0.0), (2.5, 0), (0, -2.5), (0, 2.5)] {
                            bloque(w*x+dx, h*y+dy, 2.5, 2.5, paleta.tinta(tinta).opacity(0.42))
                        }
                    }
                }
            } else {
                for x in stride(from: CGFloat(9), to: w, by: 18) {
                    for y in stride(from: CGFloat(9), to: h, by: 18) {
                        bloque(x, y, 1.5, 1.5, paleta.borde.opacity(intentoActivo ? 0.03 : 0.055))
                    }
                }
                if !intentoActivo {
                    for (x, y, u) in [(w*0.16, h*0.25, CGFloat(7)), (w*0.82, h*0.36, CGFloat(6))] {
                        let color = Color.white.opacity(0.40)
                        bloque(x-u*2, y, u*4, u, color)
                        bloque(x-u*3, y+u, u*6, u, color)
                        bloque(x-u, y-u, u*2, u, color)
                    }
                }
            }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

struct ArcadePulsador: View {
    let titulo: LocalizedStringKey
    let icono: String
    let tinta: PaletaArcade.Tinta?
    var tamano: CGFloat = 40
    let accion: () -> Void
    @Environment(\.temaApp) private var tema

    var body: some View {
        Button(action: accion) {
            GlifoTerminal(sistema: icono, tamano: tamano * 0.45)
        }
        .buttonStyle(EstiloPulsadorArcade(paleta: tema.paletaArcade, tinta: tinta, tamano: tamano))
        .accessibilityLabel(titulo)
    }
}

private struct EstiloPulsadorArcade: ButtonStyle {
    let paleta: PaletaArcade
    let tinta: PaletaArcade.Tinta?
    let tamano: CGFloat
    @Environment(\.isEnabled) private var habilitado

    func makeBody(configuration: Configuration) -> some View {
        let presionado = configuration.isPressed && habilitado
        configuration.label
            .foregroundStyle(habilitado ? tinta.map(paleta.sobre) ?? paleta.texto : paleta.secundario)
            .frame(width: tamano, height: tamano - 3)
            .background {
                BrilloArcade(paleta: paleta, color: habilitado ? tinta.map(paleta.tinta) ?? paleta.superficie : paleta.superficie,
                             labio: presionado ? 1 : 3, brillo: habilitado)
            }
            .offset(y: presionado ? 2 : 0)
            .frame(height: tamano)
            .contentShape(Rectangle())
    }
}

struct BrilloArcade: View {
    let paleta: PaletaArcade
    let color: Color
    var labio: CGFloat = 2.5
    var brillo = true
    var bisel = false

    var body: some View {
        let forma = FormaArcade(paso: 3.5)
        GeometryReader { espacio in
            forma.fill(paleta.sombra).offset(y: labio)
            forma.fill(color)
            if bisel {
                Canvas { dibujo, tamano in
                    var recorte = dibujo
                    recorte.clip(to: forma.path(in: CGRect(origin: .zero, size: tamano)))
                    recorte.fill(Path(CGRect(x: 0, y: 0, width: tamano.width, height: 4)), with: .color(.white.opacity(0.30)))
                    recorte.fill(Path(CGRect(x: 0, y: tamano.height - 4, width: tamano.width, height: 4)),
                                 with: .color(.black.opacity(0.20)))
                }
            }
            if brillo {
                Color.white.opacity(0.45).frame(width: 3.5, height: 3.5)
                    .offset(x: espacio.size.width * 0.25, y: espacio.size.height * 0.22)
            }
            forma.stroke(paleta.sombra, lineWidth: 2)
        }
        .allowsHitTesting(false)
    }
}

struct EtiquetaArcade: View {
    let titulo: Text
    let tinta: PaletaArcade.Tinta
    var tamano: CGFloat = 12
    @Environment(\.temaApp) private var tema

    var body: some View {
        let paleta = tema.paletaArcade
        titulo.font(FuenteArcade.pixel(tamano)).tracking(1).lineLimit(1)
            .minimumScaleFactor(0.65)
            .foregroundStyle(paleta.sobre(tinta))
            .padding(.horizontal, 9).padding(.vertical, 5)
            .marcoArcade(paleta, fondo: paleta.tinta(tinta), borde: paleta.sombra,
                         paso: 3, sombra: CGSize(width: 1.5, height: 2))
            .padding(.trailing, 1.5)
            .padding(.bottom, 2)
    }
}

struct CabeceraArcade<Acciones: View>: View {
    let titulo: LocalizedStringKey
    var subtitulo: Text? = nil
    var volver: (() -> Void)? = nil
    var margenSuperior: CGFloat = 12
    var tituloCentrado: Bool = false
    @ViewBuilder var acciones: () -> Acciones
    @Environment(\.temaApp) private var tema

    var body: some View {
        Group {
            if tituloCentrado {
                ZStack {
                    Text(titulo)
                        .font(FuenteArcade.pixel(20))
                        .textCase(.uppercase)
                        .lineLimit(1)
                        .minimumScaleFactor(0.66)
                        .padding(.horizontal, 52)
                        .accessibilityAddTraits(.isHeader)
                    HStack(spacing: 8) {
                        if let volver { ArcadePulsador(titulo: "Volver", icono: "chevron.left", tinta: .cian, accion: volver) }
                        Spacer(minLength: 2)
                        acciones()
                    }
                }
            } else {
                HStack(spacing: 8) {
                    if let volver { ArcadePulsador(titulo: "Volver", icono: "chevron.left", tinta: .cian, accion: volver) }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(titulo).font(FuenteArcade.pixel(volver == nil ? 25 : 20))
                            .lineLimit(1).minimumScaleFactor(0.66).accessibilityAddTraits(.isHeader)
                        if let subtitulo {
                            subtitulo.font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(tema.paletaArcade.secundario).lineLimit(1)
                        }
                    }
                    Spacer(minLength: 2)
                    acciones()
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, margenSuperior)
        .padding(.bottom, 12)
    }
}

struct SelloArcade: View {
    let titulo: LocalizedStringKey
    let tinta: PaletaArcade.Tinta
    var fondoFormulario: Color? = nil
    @Environment(\.temaApp) private var tema

    var body: some View {
        let paleta = tema.paletaArcade
        let acento = fondoFormulario ?? paleta.tinta(tinta)
        let colorTexto: Color = if !paleta.oscura && (tinta == .cian || tinta == .verde) {
            .white
        } else {
            fondoFormulario != nil ? paleta.textoSobreClaro : paleta.sobre(tinta)
        }
        HStack(spacing: 10) {
            Text(titulo)
                .font(FuenteArcade.pixel(12))
                .textCase(.uppercase)
                .lineLimit(1)
                .minimumScaleFactor(0.65)
                .foregroundStyle(colorTexto)
                .padding(.horizontal, 11)
                .padding(.vertical, 5)
                .marcoArcade(paleta, fondo: acento, borde: paleta.sombra,
                             paso: 3.5, sombra: CGSize(width: 2, height: 2.5))
                .padding(.trailing, 2)
                .padding(.bottom, 2.5)
                .accessibilityAddTraits(.isHeader)
            Canvas { dibujo, espacio in
                for x in stride(from: CGFloat(0), to: espacio.width, by: 10) {
                    dibujo.fill(Path(CGRect(x: x, y: 0, width: 4, height: 4)),
                                  with: .color(acento.opacity(0.66)))
                }
            }
            .frame(height: 4)
            .accessibilityHidden(true)
        }
    }
}

struct DialogoArcade: View {
    let titulo: LocalizedStringKey
    var detalle: Text? = nil
    let confirmarTitulo: LocalizedStringKey
    let cancelar: () -> Void
    let confirmar: () -> Void
    @Environment(\.temaApp) private var tema

    var body: some View {
        let paleta = tema.paletaArcade
        ZStack {
            Color.black.opacity(0.60).ignoresSafeArea().onTapGesture(perform: cancelar)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 15) {
                Text(titulo).font(FuenteArcade.pixel(15)).accessibilityAddTraits(.isHeader)
                if let detalle { detalle.font(TerminalFuente.media.font(14)).foregroundStyle(paleta.secundario) }
                HStack(spacing: 16) {
                    Spacer(minLength: 0)
                    Button("Cancelar", action: cancelar)
                    Button(confirmarTitulo, role: .destructive, action: confirmar)
                        .foregroundStyle(paleta.tinta(.rojo))
                }
                .font(FuenteArcade.pixel(12))
                .buttonStyle(.plain)
            }
            .padding(24)
            .frame(maxWidth: 315)
            .background(paleta.superficie)
            .padding(.horizontal, 24)
            .accessibilityAddTraits(.isModal)
            .accessibilityAction(.escape, cancelar)
        }
    }
}

func tintaPenalizacionArcade(_ penalizacion: PenalizacionTiempo) -> PaletaArcade.Tinta? {
    switch penalizacion {
    case .ninguna: nil
    case .masDos: .amarillo
    case .dnf: .rojo
    }
}

struct InterruptorArcade: ToggleStyle {
    let paleta: PaletaArcade
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento

    func makeBody(configuration: Configuration) -> some View {
        Button { configuration.isOn.toggle() } label: {
            HStack {
                configuration.label
                Spacer()
                ZStack(alignment: configuration.isOn ? .trailing : .leading) {
                    FormaArcade(paso: 2, dobleEscalon: false).fill(paleta.profunda)
                    FormaArcade(paso: 2, dobleEscalon: false)
                        .fill(configuration.isOn ? paleta.tinta(.verde) : paleta.secundario)
                        .frame(width: 17, height: 16).padding(3)
                }
                .frame(width: 46, height: 24)
                .overlay {
                    FormaArcade(paso: 2, dobleEscalon: false)
                        .stroke(configuration.isOn ? paleta.tinta(.verde) : paleta.borde, lineWidth: 1.4)
                }
                .animation(reducirMovimiento ? nil : .terminalResorteRapido, value: configuration.isOn)
                .accessibilityHidden(true)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(configuration.isOn ? .isSelected : [])
    }
}

struct BotonArcade: ButtonStyle {
    var tinta: PaletaArcade.Tinta = .cian
    var relleno = true
    var anchoCompleto = false
    var tamanoTexto: CGFloat = 12
    var salidaSala = false
    var resaltaFoco = false
    var paso: CGFloat = 3
    var atenuaDeshabilitado = true
    var rellenoPersonalizado: Color? = nil
    @Environment(\.temaApp) private var tema
    @Environment(\.isEnabled) private var habilitado
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento

    func makeBody(configuration: Configuration) -> some View {
        let paleta = tema.paletaArcade
        let color = rellenoPersonalizado ?? paleta.tinta(tinta)
        let textoRelleno = rellenoPersonalizado == nil ? paleta.sobre(tinta) : paleta.textoSobreClaro
        configuration.label
            .font(FuenteArcade.pixel(tamanoTexto))
            .foregroundStyle(relleno && habilitado ? textoRelleno : salidaSala && !paleta.oscura ? paleta.tinta(.rojo) : paleta.texto)
            .padding(.horizontal, 12)
            .frame(minHeight: 42)
            .frame(maxWidth: anchoCompleto ? .infinity : nil)
            .marcoArcade(paleta, fondo: relleno && habilitado ? color : paleta.superficie,
                         borde: relleno && habilitado ? paleta.sombra : paleta.borde, paso: paso, doble: resaltaFoco && habilitado,
                         sombra: CGSize(width: 2, height: configuration.isPressed && !reducirMovimiento ? 1 : 3))
            .offset(y: configuration.isPressed && !reducirMovimiento ? 2 : 0)
            .animarMovimiento(configuration.isPressed ? .pulsacion : .liberacion, valor: configuration.isPressed)
            .compositingGroup()
            .opacity(habilitado || !atenuaDeshabilitado ? 1 : 0.48)
            .contentShape(Rectangle())
    }
}

struct BotonRectangularArcade: ButtonStyle {
    var acento: PaletaArcade.Tinta? = nil
    var relleno = false
    var anchoCompleto = true
    var alto: CGFloat = 44
    @Environment(\.temaApp) private var tema
    @Environment(\.isEnabled) private var habilitado

    func makeBody(configuration: Configuration) -> some View {
        let paleta = tema.paletaArcade
        let color = acento.map(paleta.tinta) ?? paleta.borde
        let activo = relleno && habilitado
        configuration.label
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(activo ? .white : acento.map(paleta.tinta) ?? paleta.texto)
            .padding(.horizontal, 14)
            .frame(maxWidth: anchoCompleto ? .infinity : nil, minHeight: alto)
            .background(activo ? color : paleta.superficie)
            .overlay { Rectangle().strokeBorder(activo ? paleta.sombra : color, lineWidth: 1).allowsHitTesting(false) }
            .opacity(!habilitado ? 0.45 : configuration.isPressed ? 0.76 : 1)
            .contentShape(Rectangle())
    }
}

struct DivisorPelletsArcade: View {
    let color: Color

    var body: some View {
        Canvas { dibujo, tamano in
            for x in stride(from: CGFloat(0), to: tamano.width - 2, by: 9) {
                dibujo.fill(Path(CGRect(x: x, y: 0, width: 3, height: 3)), with: .color(color))
            }
        }
        .frame(height: 3)
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

struct TiradorArcade: View {
    var tinta: PaletaArcade.Tinta = .cian
    var alto: CGFloat = 24
    var fondo: Color? = nil
    @Environment(\.temaApp) private var tema
    var body: some View {
        tema.paletaArcade.tinta(tinta).frame(width: 40, height: 4)
            .frame(maxWidth: .infinity, minHeight: alto)
            .background(fondo ?? tema.paletaArcade.profunda)
            .accessibilityHidden(true)
    }
}

struct IconoSalaArcade: View {
    let icono: String
    var tinta: PaletaArcade.Tinta = .cian
    @Environment(\.temaApp) private var tema

    var body: some View {
        let paleta = tema.paletaArcade
        GlifoTerminal(sistema: icono, tamano: 22)
            .foregroundStyle(paleta.tinta(tinta))
            .frame(width: 46, height: 46)
            .marcoArcade(paleta, fondo: paleta.suave(tinta), borde: paleta.tinta(tinta), paso: 4, doble: true)
            .accessibilityHidden(true)
    }
}

extension View {
    @ViewBuilder
    func panelDiarioOArcade(_ tema: TemaApp, profundo: Bool = false, fondo: Color? = nil) -> some View {
        if tema.esPlano {
            let p = tema.paletaPlano
            placaPlano(p, fondo: fondo ?? (profundo ? p.profunda : p.superficie))
        } else if tema.esTicket {
            let paleta = tema.paletaTicket
            marcoTicket(paleta, corte: profundo ? .recibo(doble: true) : .lateral(0.5), fondo: fondo, radio: 14)
        } else if tema.esArcade {
            let paleta = tema.paletaArcade
            marcoArcade(paleta, fondo: fondo ?? (profundo ? paleta.profunda : paleta.superficie),
                        paso: 5, doble: true, sombra: CGSize(width: 2, height: 4))
        } else {
            recorteDiario(tema.paletaDiario, radio: 8, fondo: fondo)
        }
    }
}
