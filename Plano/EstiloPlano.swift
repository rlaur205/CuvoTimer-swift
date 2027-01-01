import CoreText
import SwiftUI

struct PaletaPlano {
    let oscura: Bool
    var tema: TemaApp { oscura ? .planoOscuro : .planoClaro }
    var fondo: Color { color(0xE6F0FC, 0x0A214A) }
    var superficie: Color { color(0xF7FBFF, 0x0F2D63) }
    var profunda: Color { color(0xD6E6FA, 0x071838) }
    var hero: Color { color(0x1246A6, 0x0D3475) }
    var borde: Color { color(0x1A56C4, 0x4A8FF5) }
    var bordeSuave: Color { borde.opacity(oscura ? 0.34 : 0.28) }
    var acento: Color { color(0x0E56D8, 0x38E8FF) }
    var texto: Color { color(0x0B2252, 0xF0F7FF) }
    var secundario: Color { color(0x3B5C96, 0x9AC2FA) }
    var terciario: Color { color(0x7796C7, 0x5D85C4) }
    var cian: Color { color(0x0369A1, 0x38E8FF) }
    var amarillo: Color { color(0xD97706, 0xFFD84D) }
    var coral: Color { color(0xE11D48, 0xFF6B7A) }
    var esmeralda: Color { color(0x047857, 0x3CE89E) }
    var naranja: Color { color(0xEA580C, 0xFF9B42) }
    var lila: Color { color(0x7C3AED, 0xC084FC) }
    var capas: [Color] { [cian, amarillo, esmeralda, coral, naranja, lila] }

    func suave(_ color: Color) -> Color { color.opacity(oscura ? 0.16 : 0.11) }
    func sobre(_ color: Color) -> Color { color.textoContraste == .black ? colorPlano(0x1D2520) : colorPlano(0xF6F0DD) }

    func penalizacion(_ tipo: PenalizacionTiempo) -> Color? {
        switch tipo {
        case .ninguna: nil
        case .masDos: amarillo
        case .dnf: coral
        }
    }

    func mezcla(_ scramble: String) -> AttributedString {
        var texto = AttributedString()
        var finAnterior = scramble.startIndex
        for (indice, token) in scramble.split(whereSeparator: \.isWhitespace).enumerated() {
            if indice > 0 {
                let separador = scramble[finAnterior..<token.startIndex].contains(where: \.isNewline) ? "\n" : " "
                texto.append(AttributedString(separador))
            }
            finAnterior = token.endIndex
            var pieza = AttributedString(String(token))
            pieza.foregroundColor = switch token.first?.uppercased() {
            case "U", "D": amarillo
            case "R", "L": cian
            case "F": coral
            case "B": esmeralda
            default: self.texto
            }
            texto.append(pieza)
        }
        return texto
    }

    private func color(_ claro: UInt32, _ oscuro: UInt32) -> Color { colorPlano(oscura ? oscuro : claro) }
}

func colorPlano(_ hex: UInt32) -> Color {
    Color(red: Double(hex >> 16) / 255, green: Double((hex >> 8) & 255) / 255, blue: Double(hex & 255) / 255)
}

enum FuentePlano {
    private static let registradas: Void = {
        for nombre in ["Barlow-Bold", "Jost-Medium"] {
            if let url = Bundle.main.url(forResource: nombre, withExtension: "ttf") {
                CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
            }
        }
    }()

    static func titulo(_ tamano: CGFloat) -> Font {
        _ = registradas
        return .custom("Barlow-Bold", size: tamano, relativeTo: .headline)
    }

    static func cuerpo(_ tamano: CGFloat) -> Font {
        _ = registradas
        return .custom("Jost-Medium", size: tamano, relativeTo: .body)
    }
}

struct ChaflanPlano: InsettableShape {
    var corte: CGFloat = 9
    var margen: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        let r = rect.insetBy(dx: margen, dy: margen)
        guard r.width > 0, r.height > 0 else { return Path() }
        let c = min(corte, min(r.width, r.height) * 0.42)
        return Path { path in
            path.move(to: CGPoint(x: r.minX + c, y: r.minY))
            let puntos = [
                CGPoint(x: r.maxX - c, y: r.minY), CGPoint(x: r.maxX, y: r.minY + c),
                CGPoint(x: r.maxX, y: r.maxY - c), CGPoint(x: r.maxX - c, y: r.maxY),
                CGPoint(x: r.minX + c, y: r.maxY), CGPoint(x: r.minX, y: r.maxY - c),
                CGPoint(x: r.minX, y: r.minY + c),
            ]
            for punto in puntos { path.addLine(to: punto) }
            path.closeSubpath()
        }
    }

    func inset(by amount: CGFloat) -> ChaflanPlano {
        ChaflanPlano(corte: corte, margen: margen + amount)
    }
}

extension GraphicsContext {
    func lineaPlano(_ color: Color, _ grosor: CGFloat, _ puntos: CGPoint...) {
        stroke(Path { $0.addLines(puntos) }, with: .color(color), lineWidth: grosor)
    }
}

struct FondoPlano: View {
    let paleta: PaletaPlano
    var activo = false

    var body: some View {
        paleta.fondo.overlay {
            Canvas { dibujo, size in
                let menor = paleta.borde.opacity(paleta.oscura ? 0.16 : 0.15)
                let mayor = paleta.borde.opacity(paleta.oscura ? 0.36 : 0.32)
                let cruz = paleta.cian.opacity(paleta.oscura ? 0.48 : 0.42)
                for x in stride(from: CGFloat(16), to: size.width, by: 16) {
                    dibujo.lineaPlano(menor, 0.85, .init(x: x, y: 0), .init(x: x, y: size.height))
                }
                for y in stride(from: CGFloat(16), to: size.height, by: 16) {
                    dibujo.lineaPlano(menor, 0.85, .init(x: 0, y: y), .init(x: size.width, y: y))
                }
                for x in stride(from: CGFloat(64), to: size.width, by: 64) {
                    dibujo.lineaPlano(mayor, 1.2, .init(x: x, y: 0), .init(x: x, y: size.height))
                    for y in stride(from: CGFloat(64), to: size.height, by: 64) {
                        dibujo.lineaPlano(cruz, 1.4, .init(x: x - 4.5, y: y), .init(x: x + 4.5, y: y))
                        dibujo.lineaPlano(cruz, 1.4, .init(x: x, y: y - 4.5), .init(x: x, y: y + 4.5))
                    }
                }
                for y in stride(from: CGFloat(64), to: size.height, by: 64) {
                    dibujo.lineaPlano(mayor, 1.2, .init(x: 0, y: y), .init(x: size.width, y: y))
                }
                let marca = paleta.borde.opacity(paleta.oscura ? 0.46 : 0.42)
                for (indice, y) in stride(from: CGFloat(8), to: size.height, by: 8).enumerated() {
                    let largo: CGFloat = (indice + 1).isMultiple(of: 4) ? 10 : 5
                    dibujo.lineaPlano(marca, 1.15, .init(x: 0, y: y), .init(x: largo, y: y))
                    dibujo.lineaPlano(marca, 1.15, .init(x: size.width - largo, y: y), .init(x: size.width, y: y))
                }
            }
            .opacity(activo ? 0 : 1)
            .animation(nil, value: activo)
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

extension View {
    func placaPlano(_ paleta: PaletaPlano, fondo: Color? = nil, borde: Color? = nil,
                    corte: CGFloat = 9, grosor: CGFloat = 1.4) -> some View {
        let forma = ChaflanPlano(corte: corte)
        return background(fondo ?? paleta.superficie, in: forma)
            .overlay { forma.strokeBorder(borde ?? paleta.borde, lineWidth: grosor).allowsHitTesting(false) }
    }

    func marcoPlano(_ paleta: PaletaPlano, fondo: Color? = nil, cronometro: Bool = false) -> some View {
        let ov: CGFloat = cronometro ? 8 : 6
        return background {
            Canvas { dibujo, s in
                let w = s.width - ov * 2
                let h = s.height - ov * 2
                guard w > 0, h > 0 else { return }
                dibujo.translateBy(x: ov, y: ov)
                let largo: CGFloat = cronometro ? 20 : 14
                let borde = paleta.borde.opacity(0.85)
                dibujo.fill(Path(CGRect(origin: .zero, size: .init(width: w, height: h))), with: .color(fondo ?? paleta.superficie))
                for y in [CGFloat(0), h] {
                    dibujo.lineaPlano(borde, 1.35, .init(x: -ov, y: y), .init(x: w + ov, y: y))
                }
                for x in [CGFloat(0), w] {
                    dibujo.lineaPlano(borde, 1.35, .init(x: x, y: -ov), .init(x: x, y: h + ov))
                }
                for (i, esquina) in [CGPoint.zero, .init(x: w, y: 0), .init(x: 0, y: h), .init(x: w, y: h)].enumerated() {
                    let dx: CGFloat = i.isMultiple(of: 2) ? 1 : -1
                    let dy: CGFloat = i < 2 ? 1 : -1
                    let color = cronometro ? paleta.capas[i] : paleta.cian
                    dibujo.lineaPlano(color, cronometro ? 3 : 2,
                                      .init(x: esquina.x + dx * largo, y: esquina.y), esquina,
                                      .init(x: esquina.x, y: esquina.y + dy * largo))
                    let dentro = CGPoint(x: esquina.x + dx * 4, y: esquina.y + dy * 4)
                    dibujo.lineaPlano(color.opacity(0.45), 1,
                                      .init(x: dentro.x + dx * largo * 0.55, y: dentro.y), dentro,
                                      .init(x: dentro.x, y: dentro.y + dy * largo * 0.55))
                }
                if cronometro {
                    for x in [CGFloat(0), w] {
                        let interior = x == 0 ? 10.0 : w - 10
                        dibujo.lineaPlano(paleta.cian.opacity(0.78), 1.6, .init(x: x, y: h / 2), .init(x: interior, y: h / 2))
                        dibujo.lineaPlano(paleta.cian.opacity(0.78), 1.1, .init(x: interior, y: h / 2 - 3), .init(x: interior, y: h / 2 + 3))
                    }
                    for y in [CGFloat(0), h] {
                        let interior = y == 0 ? 10.0 : h - 10
                        dibujo.lineaPlano(paleta.cian.opacity(0.78), 1.6, .init(x: w / 2, y: y), .init(x: w / 2, y: interior))
                        dibujo.lineaPlano(paleta.cian.opacity(0.78), 1.1, .init(x: w / 2 - 3, y: interior), .init(x: w / 2 + 3, y: interior))
                    }
                    for (centro, angulo, color) in [(CGPoint.zero, 0.0, paleta.cian), (CGPoint(x: w, y: h), 180.0, paleta.coral)] {
                        let arco = Path { $0.addRelativeArc(center: centro, radius: 16, startAngle: .degrees(angulo), delta: .degrees(90)) }
                        dibujo.stroke(arco, with: .color(color.opacity(0.35)), lineWidth: 1)
                    }
                    if w > 64 { ReglaPlano.dibujar(dibujo, ancho: w, y: h - 12, margen: 22, borde: borde, acento: paleta.cian) }
                }
            }
            .padding(-ov)
            .allowsHitTesting(false)
        }
    }
}

struct ReglaPlano: View {
    let borde: Color
    let acento: Color
    var body: some View {
        Canvas { dibujo, tamano in
            Self.dibujar(dibujo, ancho: tamano.width, y: tamano.height / 2, margen: 2, borde: borde, acento: acento)
        }
        .frame(height: 8)
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    static func dibujar(_ dibujo: GraphicsContext, ancho: CGFloat, y: CGFloat, margen: CGFloat, borde: Color, acento: Color) {
        dibujo.lineaPlano(borde, 1.35, .init(x: margen, y: y), .init(x: ancho - margen, y: y))
        for x in [margen, ancho - margen] {
            dibujo.lineaPlano(acento, 1.8, .init(x: x - 2.5, y: y + 4), .init(x: x + 2.5, y: y - 4))
        }
    }
}

struct CotaPlano: View {
    let titulo: LocalizedStringKey
    var color: Color? = nil
    var fondoSolido = false
    @Environment(\.temaApp) private var tema

    var body: some View {
        let p = tema.paletaPlano
        let tinta = color ?? p.cian
        HStack(spacing: 8) {
            LineaCotaPlano(borde: p.borde.opacity(0.85), acento: tinta, ladoIzquierdo: true)
            Text(titulo).textCase(.uppercase).font(FuentePlano.titulo(12)).tracking(1)
                .foregroundStyle(fondoSolido ? p.texto : tinta).lineLimit(1).minimumScaleFactor(0.75)
                .padding(.horizontal, 13).frame(height: 34)
                .fixedSize(horizontal: true, vertical: false)
                .placaPlano(p, fondo: fondoSolido ? p.superficie : p.suave(tinta), borde: tinta, corte: 7)
            LineaCotaPlano(borde: p.borde.opacity(0.85), acento: tinta, ladoIzquierdo: false)
        }
        .padding(.vertical, 2)
        .accessibilityAddTraits(.isHeader)
    }
}

private struct LineaCotaPlano: View {
    let borde: Color
    let acento: Color
    let ladoIzquierdo: Bool

    var body: some View {
        Canvas { dibujo, tamano in
            let cy = tamano.height / 2
            let w = tamano.width
            let tick: CGFloat = 5.5
            let testigo: CGFloat = 8
            dibujo.lineaPlano(borde, 1.4, .init(x: 0, y: cy), .init(x: w, y: cy))
            if ladoIzquierdo {
                dibujo.lineaPlano(acento, 1.8, .init(x: 0.9, y: cy - testigo), .init(x: 0.9, y: cy + testigo))
                dibujo.lineaPlano(acento, 2.2, .init(x: 0, y: cy + tick), .init(x: tick * 1.1, y: cy - tick))
            } else {
                dibujo.lineaPlano(acento, 2.2, .init(x: w - tick * 1.1, y: cy + tick), .init(x: w, y: cy - tick))
                dibujo.lineaPlano(acento, 1.8, .init(x: w - 0.9, y: cy - testigo), .init(x: w - 0.9, y: cy + testigo))
            }
        }
        .frame(height: 20)
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

struct EtiquetaPlano: View {
    let titulo: String
    let color: Color
    var relleno = false
    var fondoSolido = false
    @Environment(\.temaApp) private var tema

    var body: some View {
        let p = tema.paletaPlano
        Text(titulo.uppercased()).font(FuentePlano.titulo(13)).tracking(0.8)
            .foregroundStyle(relleno ? Color.white : color)
            .lineLimit(1).minimumScaleFactor(0.55)
            .padding(.horizontal, 9).frame(minHeight: 34)
            .placaPlano(p, fondo: relleno ? p.hero : fondoSolido ? p.superficie : p.suave(color),
                        borde: color, corte: 7, grosor: fondoSolido ? 1.8 : 1.4)
    }
}

struct CabeceraPlano<Acciones: View>: View {
    let titulo: LocalizedStringKey
    var subtitulo: Text? = nil
    var volver: (() -> Void)? = nil
    var herramientasSolidas = false
    var mostrarDivisor = true
    var margenSuperior: CGFloat = 12
    var margenInferior: CGFloat = 6
    var tituloCentrado: Bool = false
    @ViewBuilder var acciones: () -> Acciones
    @Environment(\.temaApp) private var tema

    var body: some View {
        let p = tema.paletaPlano
        VStack(spacing: 8) {
            if tituloCentrado {
                ZStack {
                    Text(titulo)
                        .font(FuentePlano.titulo(26))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .padding(.horizontal, 52)
                        .accessibilityAddTraits(.isHeader)
                    HStack(spacing: 6) {
                        if let volver {
                            HerramientaPlano(titulo: "Volver", icono: "chevron.left", fondoSolido: herramientasSolidas, accion: volver)
                        }
                        Spacer(minLength: 0)
                        acciones()
                    }
                }
            } else {
                HStack(spacing: 6) {
                    if let volver {
                        HerramientaPlano(titulo: "Volver", icono: "chevron.left", fondoSolido: herramientasSolidas, accion: volver)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(titulo).font(FuentePlano.titulo(32)).accessibilityAddTraits(.isHeader)
                        subtitulo?.font(TerminalFuente.seminegrita.font(14)).foregroundStyle(p.secundario)
                    }
                    .lineLimit(1).minimumScaleFactor(0.67)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    acciones()
                }
            }
            if mostrarDivisor { ReglaPlano(borde: p.borde, acento: p.cian) }
        }
        .foregroundStyle(p.texto)
        .padding(.horizontal, 16)
        .padding(.top, margenSuperior)
        .padding(.bottom, margenInferior)
    }
}

struct PulsacionPlano: ButtonStyle {
    var escala: CGFloat = 0.97
    @Environment(\.accessibilityReduceMotion) private var reducir
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.scaleEffect(configuration.isPressed && !reducir ? escala : 1)
            .animarMovimiento(configuration.isPressed ? .pulsacion : .liberacion, valor: configuration.isPressed)
    }
}

struct HerramientaPlano: View {
    let titulo: LocalizedStringKey
    let icono: String
    var color: Color? = nil
    var fondoSolido = false
    var accion: () -> Void
    @Environment(\.temaApp) private var tema
    @Environment(\.isEnabled) private var habilitado

    var body: some View {
        let p = tema.paletaPlano
        let tinta = color ?? p.cian
        Button(action: accion) {
            GlifoTerminal(sistema: icono, tamano: 18)
                .foregroundStyle(habilitado ? tinta : p.terciario)
                .frame(width: 38, height: 38)
                .placaPlano(p, fondo: habilitado ? (fondoSolido ? p.superficie : p.suave(tinta)) : p.profunda,
                            borde: habilitado ? tinta : p.bordeSuave, corte: 6, grosor: fondoSolido ? 1.8 : 1.2)
                .contentShape(Rectangle())
        }
        .buttonStyle(PulsacionPlano(escala: 0.92))
        .opacity(habilitado ? 1 : 0.36)
        .accessibilityLabel(titulo)
    }
}

struct BotonPlano: ButtonStyle {
    var color: Color? = nil
    var relleno = true
    var mayusculas = true
    var anchoCompleto = false
    var atenuaDeshabilitado = true
    @Environment(\.temaApp) private var tema
    @Environment(\.isEnabled) private var habilitado
    @Environment(\.accessibilityReduceMotion) private var reducir

    func makeBody(configuration: Configuration) -> some View {
        let p = tema.paletaPlano
        let tinta = color ?? p.cian
        configuration.label
            .font(FuentePlano.titulo(14.5)).textCase(mayusculas ? .uppercase : nil).tracking(mayusculas ? 0.8 : 0)
            .foregroundStyle(relleno ? p.sobre(tinta) : tinta)
            .frame(maxWidth: anchoCompleto ? .infinity : nil, minHeight: 48)
            .padding(.horizontal, 12)
            .placaPlano(p, fondo: relleno ? tinta : p.suave(tinta), borde: relleno ? p.borde : tinta, corte: 8)
            .opacity(habilitado || !atenuaDeshabilitado ? 1 : 0.42)
            .contentShape(Rectangle())
            .scaleEffect(configuration.isPressed && !reducir ? 0.97 : 1)
            .animation(reducir ? nil : .terminalResorteRapido, value: configuration.isPressed)
    }
}

struct InterruptorPlano: ToggleStyle {
    @Environment(\.temaApp) private var tema
    @Environment(\.accessibilityReduceMotion) private var reducir

    func makeBody(configuration: Configuration) -> some View {
        let p = tema.paletaPlano
        let activo = configuration.isOn
        return Toggle(isOn: configuration.$isOn) {
            HStack {
                configuration.label
                Spacer(minLength: 8)
                ZStack(alignment: .leading) {
                    Color.clear.placaPlano(p, fondo: activo ? p.cian.opacity(0.20) : p.profunda,
                                          borde: activo ? p.cian : p.borde, corte: 5, grosor: 1.4)
                    Color.clear.placaPlano(p, fondo: activo ? p.cian : p.secundario,
                                          borde: activo ? p.cian : p.borde, corte: 3, grosor: 1)
                        .frame(width: 18, height: 18)
                        .offset(x: activo ? 23 : 3)
                        .animation(reducir ? nil : .interpolatingSpring(mass: 1, stiffness: 500, damping: sqrt(500)), value: activo)
                }
                .frame(width: 48, height: 26).accessibilityHidden(true)
            }
        }
        .toggleStyle(.button)
        .buttonStyle(.plain)
    }
}
