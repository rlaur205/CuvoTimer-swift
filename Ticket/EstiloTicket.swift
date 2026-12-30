import CoreText
import SwiftUI

struct PaletaTicket {
    enum Tinta: Int, CaseIterable {
        case teal, coral, oro, indigo, violeta, naranja
    }

    let oscura: Bool
    var tema: TemaApp { oscura ? .ticketOscuro : .ticketClaro }
    var fondo: Color { color(0xD7EBE4, 0x110E19) }
    var superficie: Color { color(0xFFFFFF, 0x1B1826) }
    var talon: Color { color(0xF1F7F4, 0x242033) }
    var borde: Color { color(0x7D9C92, 0x3E3854) }
    var sombra: Color { oscura ? color(0, 0x06040A) : texto.opacity(0.14) }
    var texto: Color { color(0x121A2B, 0xF8F7FC) }
    var secundario: Color { color(0x47605A, 0xA69EC0) }
    var terciario: Color { color(0x7A938C, 0x6E6787) }
    var acento: Color { tinta(.coral) }
    var hero: Color { color(0x2E44C8, 0x2A3372) }

    func tinta(_ tinta: Tinta) -> Color {
        let claro: [UInt32] = [0x0B8E69, 0xE63956, 0xD9820B, 0x2E44C8, 0x7334D9, 0xEE5A24]
        let oscuro: [UInt32] = [0x2EE6A6, 0xFF5C7A, 0xFFB830, 0x7B8FFF, 0xC084FC, 0xFF7B47]
        return color(claro[tinta.rawValue], oscuro[tinta.rawValue])
    }

    func suave(_ tinta: Tinta) -> Color {
        let claro: [UInt32] = [0xE6F8F2, 0xFDECEF, 0xFEF5E7, 0xEEF1FD, 0xF3ECFD, 0xFFF0EA]
        let oscuro: [UInt32] = [0x112C24, 0x321824, 0x2E2212, 0x1C203D, 0x26193A, 0x331D15]
        return color(claro[tinta.rawValue], oscuro[tinta.rawValue])
    }

    func sobre(_ tinta: Tinta) -> Color {
        if oscura && tinta != .coral && tinta != .indigo { return color(0x121A2B, 0x121A2B) }
        return .white
    }

    func mezcla(_ mezcla: String) -> AttributedString {
        var texto = AttributedString()
        for (indice, giro) in mezcla.split(separator: " ").enumerated() {
            if indice > 0 { texto.append(AttributedString(" ")) }
            var pieza = AttributedString(String(giro))
            let cara = giro.first(where: { $0.isLetter }).map { String($0).uppercased() }
            pieza.foregroundColor = switch cara {
            case "U": tinta(.naranja)
            case "D": tinta(.oro)
            case "L": tinta(.teal)
            case "R": tinta(.coral)
            case "F": tinta(.indigo)
            case "B": tinta(.violeta)
            default: self.texto
            }
            texto.append(pieza)
        }
        return texto
    }

    private func color(_ claro: UInt32, _ oscuro: UInt32) -> Color {
        let hex = oscura ? oscuro : claro
        return Color(red: Double(hex >> 16) / 255, green: Double((hex >> 8) & 255) / 255, blue: Double(hex & 255) / 255)
    }
}

enum FuenteTicket {
    private static let registrada: Bool = {
        guard let url = Bundle.main.url(forResource: "BarlowCondensed-Bold", withExtension: "ttf") else { return false }
        return CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
    }()

    static func titulo(_ tamano: CGFloat) -> Font {
        _ = registrada
        return .custom("BarlowCondensed-Bold", size: tamano, relativeTo: .headline)
    }
}

struct FondoTicket: View {
    let paleta: PaletaTicket
    var activo = false

    var body: some View {
        Canvas { dibujo, tamano in
            guard !activo else { return }
            let tono = paleta.oscura ? paleta.secundario.opacity(0.08) : Color(red: 42/255, green: 91/255, blue: 78/255).opacity(0.09)
            for y in stride(from: CGFloat(9), to: tamano.height, by: 18) {
                for x in stride(from: CGFloat(9), to: tamano.width, by: 18) {
                    dibujo.fill(Path(ellipseIn: CGRect(x: x - 1, y: y - 1, width: 2, height: 2)), with: .color(tono))
                }
            }
        }
        .background(paleta.fondo)
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

struct FormaBoleto: Shape {
    enum Corte: Equatable {
        case sencillo
        case lateral(CGFloat)
        case exportacion(CGFloat)
        case talon(CGFloat)
        case cabecera(talon: CGFloat, cupones: CGFloat)
        case rifa(Int)
        case recibo(doble: Bool)
        case esquinas
    }

    var radio: CGFloat = 12
    var mordida: CGFloat = 5
    var corte: Corte = .sencillo

    func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        guard w > 0, h > 0 else { return Path() }
        let r = min(radio, min(w, h) * 0.28)
        let n = min(mordida, min(w, h) * 0.18)
        var forma = Path()

        func linea(_ x: CGFloat, _ y: CGFloat) { forma.addLine(to: CGPoint(x: x, y: y)) }
        func curva(_ x: CGFloat, _ y: CGFloat, _ cx: CGFloat, _ cy: CGFloat) {
            forma.addQuadCurve(to: CGPoint(x: x, y: y), control: CGPoint(x: cx, y: cy))
        }
        func arco(_ x: CGFloat, _ y: CGFloat, _ inicio: Double, _ final: Double) {
            forma.addArc(center: CGPoint(x: x, y: y), radius: n, startAngle: .degrees(inicio), endAngle: .degrees(final), clockwise: true)
        }
        func dientes(_ inicio: CGFloat, _ final: CGFloat, _ nivel: CGFloat, _ profundidad: CGFloat, _ pares: Int, horizontal: Bool) {
            for indice in 1...(pares * 2) {
                let posicion = inicio + (final - inicio) * CGFloat(indice) / CGFloat(pares * 2)
                let otro = nivel + (indice.isMultiple(of: 2) ? 0 : profundidad)
                if horizontal { linea(posicion, otro) } else { linea(otro, posicion) }
            }
        }

        switch corte {
        case .esquinas:
            forma.move(to: CGPoint(x: n, y: 0))
            linea(w-n, 0); arco(w, 0, 180, 90)
            linea(w, h-n); arco(w, h, 270, 180)
            linea(n, h); arco(0, h, 0, -90)
            linea(0, n); arco(0, 0, 90, 0)
        case .rifa(let segmentos):
            let d = min(4, n)
            let ancho = (w - d * 2) / CGFloat(max(1, segmentos))
            let cortes = (1..<max(1, segmentos)).map { d + CGFloat($0) * ancho }
            forma.move(to: CGPoint(x: d, y: 0))
            for x in cortes { linea(x-n, 0); arco(x, 0, 180, 0) }
            linea(w-d, 0)
            dientes(0, h, w-d, d, 4, horizontal: false)
            for x in cortes.reversed() { linea(x+n, h); arco(x, h, 0, -180) }
            linea(d, h)
            dientes(h, 0, d, -d, 4, horizontal: false)
        case .recibo(let doble):
            let pares = max(1, Int(w / 15))
            let d = min(5, n)
            forma.move(to: CGPoint(x: 0, y: doble ? d : r))
            if doble { dientes(0, w, d, -d, pares, horizontal: true) }
            else {
                curva(r, 0, 0, 0); linea(w-r, 0); curva(w, r, w, 0)
            }
            linea(w, h-d)
            dientes(w, 0, h-d, d, pares, horizontal: true)
        case .cabecera(let talon, let cupones):
            let cortes = [talon * w, cupones * w]
            let d = min(4.5, n)
            forma.move(to: CGPoint(x: r, y: 0))
            for x in cortes { linea(x-n, 0); arco(x, 0, 180, 0) }
            linea(w-d, 0)
            dientes(0, h, w-d, d, 4, horizontal: false)
            for x in cortes.reversed() { linea(x+n, h); arco(x, h, 0, -180) }
            linea(r, h); curva(0, h-r, 0, h)
            linea(0, r); curva(r, 0, 0, 0)
        case .exportacion(let fraccion):
            let y = min(max(h * fraccion, r+n), h-r-n)
            let d = min(5, n)
            forma.move(to: CGPoint(x: r, y: 0))
            linea(w-r, 0); curva(w, r, w, 0)
            linea(w, y-n); arco(w, y, -90, -270)
            linea(w, h-d)
            dientes(w, 0, h-d, d, max(1, Int(w / 13)), horizontal: true)
            linea(0, y+n); arco(0, y, 90, -90)
            linea(0, r); curva(r, 0, 0, 0)
        case .sencillo, .lateral, .talon:
            let x: CGFloat? = if case .talon(let fraccion) = corte { min(max(w * fraccion, r+n), w-r-n) } else { nil }
            let y: CGFloat? = if case .lateral(let fraccion) = corte { min(max(h * fraccion, r+n), h-r-n) } else { nil }
            forma.move(to: CGPoint(x: r, y: 0))
            if let x { linea(x-n, 0); arco(x, 0, 180, 0) }
            linea(w-r, 0); curva(w, r, w, 0)
            if let y { linea(w, y-n); arco(w, y, -90, -270) }
            linea(w, h-r); curva(w-r, h, w, h)
            if let x { linea(x+n, h); arco(x, h, 0, -180) }
            linea(r, h); curva(0, h-r, 0, h)
            if let y { linea(0, y+n); arco(0, y, 90, -90) }
            linea(0, r); curva(r, 0, 0, 0)
        }
        forma.closeSubpath()
        return forma.offsetBy(dx: rect.minX, dy: rect.minY)
    }
}

struct FormaBoletoFranja: Shape {
    enum Region: Equatable {
        case izquierda(CGFloat)
        case izquierdaFraccion(CGFloat)
        case derecha(CGFloat)
        case derechaFraccion(CGFloat)
        case superior(CGFloat)
        case segmento(indice: Int, total: Int)
    }

    let forma: FormaBoleto
    let region: Region

    func path(in rect: CGRect) -> Path {
        guard rect.width > 0, rect.height > 0 else { return Path() }
        let recorte: CGRect
        switch region {
        case .izquierda(let ancho):
            recorte = CGRect(x: rect.minX, y: rect.minY, width: min(rect.width, max(0, ancho)), height: rect.height)
        case .izquierdaFraccion(let fraccion):
            recorte = CGRect(x: rect.minX, y: rect.minY, width: rect.width * min(1, max(0, fraccion)), height: rect.height)
        case .derecha(let ancho):
            let w = min(rect.width, max(0, ancho))
            recorte = CGRect(x: rect.maxX - w, y: rect.minY, width: w, height: rect.height)
        case .derechaFraccion(let fraccion):
            let w = rect.width * min(1, max(0, fraccion))
            recorte = CGRect(x: rect.maxX - w, y: rect.minY, width: w, height: rect.height)
        case .superior(let alto):
            recorte = CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: min(rect.height, max(0, alto)))
        case .segmento(let indice, let total):
            let ancho = rect.width / CGFloat(max(1, total))
            recorte = CGRect(x: rect.minX + CGFloat(indice) * ancho, y: rect.minY, width: ancho, height: rect.height)
        }
        return forma.path(in: rect).intersection(Path(recorte))
    }
}

struct FormaBoletoBordeInterior: Shape {
    let forma: FormaBoleto
    let grosor: CGFloat

    func path(in rect: CGRect) -> Path {
        guard rect.width > 0, rect.height > 0 else { return Path() }
        let ruta = forma.path(in: rect)
        return ruta.intersection(ruta.strokedPath(StrokeStyle(lineWidth: grosor)))
    }
}

extension View {
    func marcoTicket(_ paleta: PaletaTicket, corte: FormaBoleto.Corte = .sencillo, fondo: Color? = nil,
                     borde: Color? = nil, radio: CGFloat = 12, mordida: CGFloat = 5, sombra: Bool = true,
                     franjas: [(FormaBoletoFranja.Region, Color)] = []) -> some View {
        let forma = FormaBoleto(radio: radio, mordida: mordida, corte: corte)
        return background {
            if sombra { forma.fill(paleta.sombra).offset(x: 1, y: 2.5) }
            forma.fill(fondo ?? paleta.superficie)
            if !franjas.isEmpty {
                ForEach(franjas.indices, id: \.self) { indice in
                    FormaBoletoFranja(forma: forma, region: franjas[indice].0).fill(franjas[indice].1)
                }
            }
        }
        .overlay { forma.stroke(borde ?? paleta.borde, lineWidth: 1.1).allowsHitTesting(false) }
    }
}

struct PerforacionTicket: View {
    let color: Color
    var vertical = false

    var body: some View {
        Canvas { dibujo, tamano in
            let linea = Path {
                $0.move(to: .zero)
                $0.addLine(to: CGPoint(x: vertical ? 0 : tamano.width, y: vertical ? tamano.height : 0))
            }
            dibujo.stroke(linea, with: .color(color), style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
        }
        .frame(width: vertical ? 1 : nil, height: vertical ? nil : 1)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

struct CodigoBarrasTicket: View {
    let color: Color
    var barras = 41

    var body: some View {
        Canvas { dibujo, tamano in
            let unidad = tamano.width / CGFloat(barras)
            var indice = 0
            let anchos = [1, 2, 1, 3, 1, 1, 2, 3, 2, 1, 1, 2]
            while indice < barras {
                let ancho = min(anchos[indice % anchos.count], barras - indice)
                dibujo.fill(Path(CGRect(x: CGFloat(indice) * unidad, y: 0, width: CGFloat(ancho) * unidad, height: tamano.height)),
                            with: .color(color))
                indice += ancho + 1
            }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

struct PulsacionTicket: ButtonStyle {
    var escala: CGFloat = 0.97
    var hundimiento: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reducir
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .contentShape(Rectangle())
            .offset(y: configuration.isPressed && !reducir ? hundimiento : 0)
            .scaleEffect(configuration.isPressed && !reducir ? escala : 1)
            .animarMovimiento(configuration.isPressed ? .pulsacion : .liberacion, valor: configuration.isPressed)
    }
}

struct BotonIconoTicket: View {
    let titulo: LocalizedStringKey
    let icono: String
    var tinta: PaletaTicket.Tinta = .coral
    var cupon = false
    var neutral = false
    let accion: () -> Void
    @Environment(\.temaApp) private var tema
    @Environment(\.isEnabled) private var habilitado

    var body: some View {
        let paleta = tema.paletaTicket
        Button(action: accion) {
            GlifoTerminal(sistema: icono, tamano: 18)
                .frame(width: cupon ? 40 : 41, height: cupon ? 44 : 42)
                .foregroundStyle(cupon ? paleta.tinta(tinta) : neutral ? paleta.texto : paleta.sobre(tinta))
                .background {
                    if !cupon {
                        FormaBoleto(mordida: 4, corte: .esquinas)
                            .fill(neutral ? paleta.superficie : paleta.tinta(tinta))
                            .shadow(color: paleta.sombra, radius: 0.7, y: 2)
                    }
                }
                .opacity(habilitado ? 1 : cupon ? 0.35 : 0.42)
        }
        .buttonStyle(PulsacionTicket(escala: cupon ? 0.90 : 0.95, hundimiento: cupon ? 0 : 1.5))
        .accessibilityLabel(titulo)
    }
}

struct CabeceraTicket<Acciones: View>: View {
    let titulo: LocalizedStringKey
    var subtitulo: Text? = nil
    var volver: (() -> Void)? = nil
    var separacionPerforacion: CGFloat = 10
    var margenSuperior: CGFloat = 8
    var margenInferior: CGFloat = 8
    var mostrarDivisor = true
    var tituloCentrado: Bool = false
    @ViewBuilder var acciones: () -> Acciones
    @Environment(\.temaApp) private var tema

    var body: some View {
        let paleta = tema.paletaTicket
        VStack(spacing: separacionPerforacion) {
            if tituloCentrado {
                ZStack {
                    Text(titulo)
                        .font(FuenteTicket.titulo(26))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .padding(.horizontal, 52)
                        .accessibilityAddTraits(.isHeader)
                    HStack(alignment: .center, spacing: 7) {
                        if let volver { BotonIconoTicket(titulo: "Volver", icono: "chevron.left", tinta: .indigo, accion: volver) }
                        Spacer(minLength: 0)
                        acciones()
                    }
                }
            } else {
                HStack(alignment: .center, spacing: 7) {
                    if let volver { BotonIconoTicket(titulo: "Volver", icono: "chevron.left", tinta: .indigo, accion: volver) }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(titulo).font(FuenteTicket.titulo(30)).accessibilityAddTraits(.isHeader)
                        if let subtitulo { subtitulo.font(TerminalFuente.media.font(13)).foregroundStyle(paleta.secundario) }
                    }
                    Spacer(minLength: 0)
                    acciones()
                }
            }
            if mostrarDivisor { PerforacionTicket(color: paleta.borde.opacity(0.45)) }
        }
        .padding(.horizontal, 16)
        .padding(.top, margenSuperior)
        .padding(.bottom, margenInferior)
    }
}

struct CorteSeccionTicket: View {
    let titulo: LocalizedStringKey
    var tinta: PaletaTicket.Tinta = .indigo
    @Environment(\.temaApp) private var tema
    var body: some View {
        let paleta = tema.paletaTicket
        let color = paleta.tinta(tinta)
        HStack(spacing: 0) {
            Image(systemName: "scissors").font(.system(size: 13)).foregroundStyle(color)
            PerforacionTicket(color: color.opacity(0.65))
            HStack(spacing: 6) {
                Circle().fill(color).frame(width: 5, height: 5)
                Text(titulo).textCase(.uppercase).font(FuenteTicket.titulo(13)).tracking(0.9).lineLimit(1)
                Circle().fill(color).frame(width: 5, height: 5)
            }
            .fixedSize(horizontal: true, vertical: false)
            .layoutPriority(1)
            .padding(.horizontal, 11)
            .frame(minHeight: 31)
            .marcoTicket(paleta, corte: .esquinas, borde: color, mordida: 4)
            PerforacionTicket(color: color.opacity(0.65))
            Circle().fill(color).frame(width: 5, height: 5)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(titulo)
        .accessibilityAddTraits(.isHeader)
    }
}

struct BotonTicket: ButtonStyle {
    var tinta: PaletaTicket.Tinta = .coral
    var relleno = true
    var estiloSalaEspera = false
    var atenuaDeshabilitado = true
    @Environment(\.temaApp) private var tema
    @Environment(\.isEnabled) private var habilitado
    func makeBody(configuration: Configuration) -> some View {
        let paleta = tema.paletaTicket
        let fondo = relleno ? paleta.tinta(tinta) : paleta.superficie
        let texto = estiloSalaEspera && !relleno && tinta == .indigo ? paleta.texto : paleta.tinta(tinta)
        PulsacionTicket(escala: 0.97, hundimiento: 1.5).makeBody(configuration: configuration)
            .font(FuenteTicket.titulo(15)).tracking(0.6)
            .textCase(estiloSalaEspera ? .uppercase : nil)
            .foregroundStyle(relleno ? paleta.sobre(tinta) : texto)
            .padding(.horizontal, 13)
            .frame(minHeight: estiloSalaEspera ? 48 : 44)
            .marcoTicket(paleta, corte: .esquinas, fondo: fondo, borde: estiloSalaEspera ? paleta.borde : paleta.tinta(tinta))
            .opacity(habilitado || !atenuaDeshabilitado ? 1 : 0.46)
            .contentShape(Rectangle())
    }
}

struct IconoSalaTicket: View {
    @Environment(\.temaApp) private var tema
    var body: some View {
        let paleta = tema.paletaTicket
        GlifoTerminal(sistema: "person.crop.circle", tamano: 21)
            .foregroundStyle(paleta.tinta(.indigo))
            .frame(width: 44, height: 44)
            .marcoTicket(paleta, corte: .esquinas, fondo: paleta.suave(.indigo), borde: paleta.tinta(.indigo))
            .accessibilityHidden(true)
    }
}
