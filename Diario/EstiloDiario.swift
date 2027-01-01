import CoreText
import SwiftUI
import UIKit

struct PaletaDiario: Equatable {
    let oscura: Bool

    enum Tinta: CaseIterable {
        case bermellon, cobalto, esmeralda, ocre, ciruela, petroleo, terracota
    }

    var fondo: Color { color(0xE7E3D8, 0x181614) }
    var superficie: Color { color(0xF7F5EE, 0x25211D) }
    var borde: Color { color(0x1F1915, 0x564B41) }
    var regla: Color { color(0xCBBBA2, 0x3E352C) }
    var texto: Color { color(0x171310, 0xF7EFE2) }
    var secundario: Color { texto.opacity(0.72) }
    var tema: TemaApp { oscura ? .diarioOscuro : .diarioClaro }

    func acento(_ tinta: Tinta) -> Color {
        switch tinta {
        case .bermellon: color(0xD93829, 0xFF6B5B)
        case .cobalto: color(0x1E56C5, 0x6EA8FF)
        case .esmeralda: color(0x147D54, 0x45D49B)
        case .ocre: color(0xD98E04, 0xFFC247)
        case .ciruela: color(0x963484, 0xEA7EC2)
        case .petroleo: color(0x0E7C86, 0x4ED3DF)
        case .terracota: color(0xDC5B24, 0xFF8F52)
        }
    }

    func suave(_ tinta: Tinta) -> Color {
        switch tinta {
        case .bermellon: color(0xFCE0DC, 0x3C201D)
        case .cobalto: color(0xDCE8FF, 0x1B2B44)
        case .esmeralda: color(0xD6F4E7, 0x173428)
        case .ocre: color(0xFFEFC4, 0x3A2D15)
        case .ciruela: color(0xF7DFF0, 0x341E30)
        case .petroleo: color(0xD9F3F5, 0x163135)
        case .terracota: color(0xFFE4D4, 0x3C2418)
        }
    }

    func sobre(_ tinta: Tinta) -> Color {
        tinta == .ocre || oscura ? color(0x171310, 0x171411) : .white
    }

    private func color(_ claro: UInt32, _ oscuro: UInt32) -> Color {
        let valor = oscura ? oscuro : claro
        return Color(red: Double((valor >> 16) & 255) / 255,
                     green: Double((valor >> 8) & 255) / 255,
                     blue: Double(valor & 255) / 255)
    }

    func mezcla(_ texto: String) -> AttributedString {
        let giros = texto.split(whereSeparator: \.isWhitespace)
        guard !giros.isEmpty else { return AttributedString() }
        var normalizado = String()
        normalizado.reserveCapacity(texto.utf8.count)
        var tramos: [(Range<String.Index>, Tinta)] = []
        tramos.reserveCapacity(giros.count)
        for (indice, giro) in giros.enumerated() {
            if indice > 0 { normalizado.append(" ") }
            let inicio = normalizado.endIndex
            normalizado.append(contentsOf: giro)
            let fin = normalizado.endIndex
            let tinta: Tinta = switch giro.first {
            case "R", "r", "L", "l": .cobalto
            case "U", "u", "D", "d": .bermellon
            case "F", "f", "B", "b": .esmeralda
            default:
                switch giro.uppercased().first {
                case "R", "L": .cobalto
                case "U", "D": .bermellon
                case "F", "B": .esmeralda
                default: .ocre
                }
            }
            tramos.append((inicio..<fin, tinta))
        }
        var salida = AttributedString(normalizado)
        for (rango, tinta) in tramos {
            if let lo = AttributedString.Index(rango.lowerBound, within: salida),
               let hi = AttributedString.Index(rango.upperBound, within: salida) {
                salida[lo..<hi].foregroundColor = acento(tinta)
            }
        }
        return salida
    }
}

@MainActor
enum FuenteDiario: String {
    case regular = "NotoSerif"
    case negrita = "NotoSerif-Bold"
    case cursiva = "NotoSerif-Italic"

    private static let registro: Void = {
        for archivo in ["NotoSerif-Regular", "NotoSerif-Bold", "NotoSerif-Italic"] {
            if let url = Bundle.main.url(forResource: archivo, withExtension: "ttf") {
                CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
            }
        }
    }()

    func font(_ puntos: CGFloat, relativa: Font.TextStyle = .body) -> Font {
        _ = Self.registro
        return .custom(rawValue, size: puntos, relativeTo: relativa)
    }
}

private struct AzarPapelDiario {
    var estado: UInt64

    mutating func entero(_ rango: Range<Int>) -> Int {
        estado = estado &* 6364136223846793005 &+ 1442695040888963407
        return rango.lowerBound + Int((estado >> 32) % UInt64(rango.count))
    }
}

@MainActor
struct FondoPapelDiario: View, Equatable {
    let paleta: PaletaDiario
    private static let claro = grano(oscuro: false)
    private static let oscuro = grano(oscuro: true)

    nonisolated static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.paleta == rhs.paleta
    }

    var body: some View {
        ZStack {
            paleta.fondo
            Image(uiImage: paleta.oscura ? Self.oscuro : Self.claro)
                .resizable(resizingMode: .tile)
            GuiasPapelDiarioLayout {
                let colorGuia = paleta.borde.opacity(paleta.oscura ? 0.11 : 0.09)
                colorGuia
                colorGuia
                Color.black.opacity(paleta.oscura ? 0.22 : 0.06)
                Color.white.opacity(paleta.oscura ? 0.04 : 0.35)
            }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    private static func grano(oscuro: Bool) -> UIImage {
        let formato = UIGraphicsImageRendererFormat()
        formato.scale = 1
        formato.opaque = false
        var azar = AzarPapelDiario(estado: oscuro ? 4219 : 1731)
        let lado = 256
        let base = UIGraphicsImageRenderer(size: CGSize(width: lado, height: lado), format: formato).image { imagen in
            let dibujo = imagen.cgContext
            func color(_ rojo: CGFloat, _ verde: CGFloat, _ azul: CGFloat, _ alfa: Int) -> CGColor {
                CGColor(red: rojo / 255, green: verde / 255, blue: azul / 255, alpha: CGFloat(alfa) / 255)
            }
            func fibra(_ x: CGFloat, _ y: CGFloat, longitud: CGFloat, altura: CGFloat) {
                dibujo.move(to: CGPoint(x: x, y: y))
                dibujo.addLine(to: CGPoint(x: x + longitud, y: y + altura))
                dibujo.strokePath()
            }
            dibujo.setLineWidth(1.2)
            for _ in 0..<320 {
                let x = CGFloat(azar.entero(0..<lado)), y = CGFloat(azar.entero(0..<lado))
                let longitud = CGFloat(azar.entero(4..<14))
                let altura = CGFloat(azar.entero(-300..<300)) / 100
                let tinta = azar.entero(0..<2) == 0
                if oscuro {
                    dibujo.setStrokeColor(tinta ? color(0, 0, 0, azar.entero(14..<28)) : color(220, 206, 188, azar.entero(9..<18)))
                } else {
                    dibujo.setStrokeColor(tinta ? color(76, 64, 48, azar.entero(12..<24)) : color(255, 253, 248, azar.entero(14..<28)))
                }
                fibra(x, y, longitud: longitud, altura: altura)
            }
            dibujo.setLineWidth(0.8)
            dibujo.setStrokeColor(oscuro ? color(255, 244, 226, 10) : color(70, 58, 42, 11))
            for y in stride(from: 0, to: lado, by: 4) { fibra(0, CGFloat(y), longitud: CGFloat(lado), altura: 0) }
            for _ in 0..<2200 {
                let x = CGFloat(azar.entero(0..<lado)), y = CGFloat(azar.entero(0..<lado))
                let tinta = azar.entero(0..<100) < 65
                let alfa = tinta ? azar.entero(oscuro ? 20..<48 : 22..<54) : azar.entero(oscuro ? 14..<34 : 22..<46)
                let radio: CGFloat = azar.entero(0..<100) < 78 ? 1 : 1.6
                dibujo.setFillColor(tinta ? color(38, 30, 20, alfa) : color(255, 252, 244, alfa))
                dibujo.fillEllipse(in: CGRect(x: x - radio, y: y - radio, width: radio * 2, height: radio * 2))
            }
            dibujo.setLineWidth(1.05)
            for _ in 0..<180 {
                let x = CGFloat(azar.entero(0..<lado)), y = CGFloat(azar.entero(0..<lado))
                let alfa = azar.entero(oscuro ? 14..<28 : 18..<36)
                dibujo.setStrokeColor(oscuro ? color(225, 210, 190, alfa) : color(62, 50, 36, alfa))
                fibra(x, y, longitud: CGFloat(azar.entero(6..<18)), altura: CGFloat(azar.entero(-175..<175)) / 100)
            }
        }
        guard let cgImage = base.cgImage else { return base }
        return UIImage(cgImage: cgImage, scale: 2.75, orientation: .up)
    }
}

private struct GuiasPapelDiarioLayout: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        CGSize(width: proposal.width ?? 0, height: proposal.height ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard subviews.count == 4 else { return }
        let alto = bounds.height
        let posX: [(CGFloat, CGFloat)] = [
            (bounds.minX + bounds.width / 3, 0.9),
            (bounds.minX + bounds.width * 2 / 3, 0.9),
            (bounds.minX + bounds.width / 2 - 0.5, 1.0),
            (bounds.minX + bounds.width / 2 + 0.5, 1.0),
        ]
        for (indice, (x, grosor)) in posX.enumerated() {
            subviews[indice].place(
                at: CGPoint(x: x, y: bounds.midY),
                anchor: .center,
                proposal: ProposedViewSize(width: grosor, height: alto)
            )
        }
    }
}

struct TramaDiario: View {
    let color: Color
    var paso: CGFloat = 3.25
    @Environment(\.displayScale) private var escala
    @Environment(\.colorScheme) private var esquema

    private struct ClaveMosaico: Hashable {
        let rojo: UInt8
        let verde: UInt8
        let azul: UInt8
        let alfa: UInt8
        let pasoCent: Int
        let escalaCent: Int
    }

    private static var cacheMosaico: [ClaveMosaico: UIImage] = [:]

    private static func mosaico(color: Color, paso: CGFloat, escala: CGFloat, esquema: ColorScheme) -> UIImage {
        let rasgos = UITraitCollection(userInterfaceStyle: esquema == .dark ? .dark : .light)
        let uiColor = UIColor(color).resolvedColor(with: rasgos)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        uiColor.getRed(&r, green: &g, blue: &b, alpha: &a)
        let clave = ClaveMosaico(
            rojo: UInt8((min(max(r, 0), 1) * 255).rounded()),
            verde: UInt8((min(max(g, 0), 1) * 255).rounded()),
            azul: UInt8((min(max(b, 0), 1) * 255).rounded()),
            alfa: UInt8((min(max(a, 0), 1) * 255).rounded()),
            pasoCent: Int((paso * 100).rounded()),
            escalaCent: Int((escala * 100).rounded())
        )
        if let existente = cacheMosaico[clave] { return existente }

        let escalaSegura = max(1, escala)
        let repeticiones = repeticionesExactas(paso: paso, escala: escalaSegura)
        let lado = paso * CGFloat(repeticiones)
        let formato = UIGraphicsImageRendererFormat()
        formato.scale = escalaSegura
        formato.opaque = false
        let construida = UIGraphicsImageRenderer(size: CGSize(width: lado, height: lado), format: formato).image { imagen in
            let contexto = imagen.cgContext
            contexto.setFillColor(uiColor.cgColor)
            let radio = paso * 0.26
            // Los círculos se extienden entre los bordes para que el mosaico no tenga cortes.
            for fila in -1...repeticiones {
                for col in -1...repeticiones {
                    let baseX = CGFloat(col) * paso
                    let baseY = CGFloat(fila) * paso
                    let c1x = baseX + paso * 0.25
                    let c1y = baseY + paso * 0.25
                    contexto.fillEllipse(in: CGRect(x: c1x - radio, y: c1y - radio, width: radio * 2, height: radio * 2))
                    let c2x = baseX + paso * 0.75
                    let c2y = baseY + paso * 0.75
                    contexto.fillEllipse(in: CGRect(x: c2x - radio, y: c2y - radio, width: radio * 2, height: radio * 2))
                }
            }
        }
        if cacheMosaico.count >= 64 { cacheMosaico.removeAll(keepingCapacity: true) }
        cacheMosaico[clave] = construida
        return construida
    }

    private static func repeticionesExactas(paso: CGFloat, escala: CGFloat) -> Int {
        // Busca el menor múltiplo entre 6 y 12 que alinee paso*n a píxeles físicos exactos.
        let pasoPx = paso * escala
        var mejorN = 8
        var mejorError = CGFloat.greatestFiniteMagnitude
        for n in 6...12 {
            let totalPx = pasoPx * CGFloat(n)
            let err = abs(totalPx - totalPx.rounded())
            if err < mejorError {
                mejorError = err
                mejorN = n
                if err < 0.001 { break }
            }
        }
        return mejorN
    }

    var body: some View {
        Image(uiImage: Self.mosaico(color: color, paso: paso, escala: escala, esquema: esquema))
            .resizable(resizingMode: .tile)
            .accessibilityHidden(true)
            .allowsHitTesting(false)
    }
}

extension View {
    func recorteDiario(_ paleta: PaletaDiario, tinta: PaletaDiario.Tinta? = nil, radio: CGFloat = 6,
                       doble: Bool = false, sombra: CGFloat = 4, banda: Bool = false, fondo: Color? = nil) -> some View {
        let forma = RoundedRectangle(cornerRadius: radio)
        let borde = tinta.map(paleta.acento) ?? paleta.borde
        return background {
            forma.fill(fondo ?? tinta.map(paleta.suave) ?? paleta.superficie)
        }
        .overlay {
            forma.strokeBorder(borde.opacity(tinta == nil ? 0.72 : 0.75), lineWidth: 1.3)
            if doble { forma.inset(by: 3).strokeBorder(borde.opacity(0.25), lineWidth: 0.7) }
        }
        .overlay(alignment: .top) {
            if banda { borde.frame(height: 3.5).clipShape(forma) }
        }
        .background {
            if sombra > 0 {
                TramaDiario(color: borde.opacity(0.28))
                    .clipShape(forma)
                    .offset(x: sombra, y: sombra)
            }
        }
    }

    func marcasCorteDiario(color: Color) -> some View {
        overlay {
            Canvas { contexto, size in
                let tick: CGFloat = 7
                let inset: CGFloat = 7
                var trazo = Path()
                trazo.move(to: CGPoint(x: inset, y: inset + tick))
                trazo.addLine(to: CGPoint(x: inset, y: inset))
                trazo.addLine(to: CGPoint(x: inset + tick, y: inset))
                trazo.move(to: CGPoint(x: size.width - inset - tick, y: inset))
                trazo.addLine(to: CGPoint(x: size.width - inset, y: inset))
                trazo.addLine(to: CGPoint(x: size.width - inset, y: inset + tick))
                trazo.move(to: CGPoint(x: inset, y: size.height - inset - tick))
                trazo.addLine(to: CGPoint(x: inset, y: size.height - inset))
                trazo.addLine(to: CGPoint(x: inset + tick, y: size.height - inset))
                trazo.move(to: CGPoint(x: size.width - inset - tick, y: size.height - inset))
                trazo.addLine(to: CGPoint(x: size.width - inset, y: size.height - inset))
                trazo.addLine(to: CGPoint(x: size.width - inset, y: size.height - inset - tick))
                contexto.stroke(trazo, with: .color(color), lineWidth: 1)
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }
}

struct RegistroDiario: View {
    let paleta: PaletaDiario
    var mostrarLinea = true

    var body: some View {
        VStack(spacing: 3) {
            HStack(spacing: 4) {
                Text("⊕")
                ForEach([PaletaDiario.Tinta.bermellon, .ocre, .esmeralda, .cobalto], id: \.self) {
                    RoundedRectangle(cornerRadius: 1.5).fill(paleta.acento($0)).frame(height: 4)
                }
                Text("⊕")
            }
            .font(.system(size: 10, weight: .bold))
            .foregroundStyle(paleta.borde.opacity(0.6))
            if mostrarLinea { paleta.borde.opacity(0.45).frame(height: 0.9) }
        }
        .accessibilityHidden(true)
    }
}

struct CabeceraDiario<Acciones: View>: View {
    let titulo: LocalizedStringKey
    var subtitulo: Text? = nil
    var gruesa: Bool = false
    var volver: (() -> Void)? = nil
    var tituloVolver: LocalizedStringKey = "Volver"
    var iconoVolver: String? = nil
    var tintaVolver: PaletaDiario.Tinta? = nil
    var mostrarLineaRegistro = true
    var margenSuperior: CGFloat = 14
    var tituloCentrado: Bool = false
    @ViewBuilder var acciones: () -> Acciones
    @Environment(\.temaApp) private var tema

    var body: some View {
        VStack(spacing: 7) {
            if tituloCentrado {
                ZStack {
                    Text(titulo)
                        .font(FuenteDiario.negrita.font(gruesa ? 32 : 26, relativa: .title))
                        .tracking(-0.6)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .padding(.horizontal, 52)
                        .accessibilityAddTraits(.isHeader)
                    HStack(spacing: 10) {
                        if let volver {
                            if let iconoVolver {
                                SelloDiario(titulo: tituloVolver, icono: iconoVolver, tinta: tintaVolver ?? .cobalto, rellenoPapel: tintaVolver == nil, neutral: tintaVolver == nil, accion: volver)
                            } else {
                                Button(tituloVolver, action: volver).buttonStyle(BotonDiario())
                            }
                        }
                        Spacer(minLength: 4)
                        acciones()
                    }
                }
            } else {
                HStack(spacing: 10) {
                    if let volver {
                        if let iconoVolver {
                            SelloDiario(titulo: tituloVolver, icono: iconoVolver, tinta: tintaVolver ?? .cobalto, rellenoPapel: tintaVolver == nil, neutral: tintaVolver == nil, accion: volver)
                        } else {
                            Button(tituloVolver, action: volver).buttonStyle(BotonDiario())
                        }
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(titulo)
                            .font(FuenteDiario.negrita.font(gruesa ? 34 : 28, relativa: .title))
                            .tracking(-0.6)
                            .accessibilityAddTraits(.isHeader)
                        if let subtitulo {
                            subtitulo.font(FuenteDiario.cursiva.font(13)).foregroundStyle(tema.paletaDiario.secundario)
                        }
                    }
                    .lineLimit(1)
                    Spacer(minLength: 4)
                    acciones()
                }
            }
            RegistroDiario(paleta: tema.paletaDiario, mostrarLinea: mostrarLineaRegistro)
        }
        .padding(.horizontal, 16)
        .padding(.top, margenSuperior)
        .padding(.bottom, 6)
    }
}

struct SelloDiario: View {
    let titulo: LocalizedStringKey
    let icono: String
    let tinta: PaletaDiario.Tinta
    var rellenoPapel = false
    var neutral = false
    let accion: () -> Void
    @Environment(\.temaApp) private var tema

    var body: some View {
        let paleta = tema.paletaDiario
        let color = neutral ? paleta.texto : paleta.acento(tinta)
        let forma = RoundedRectangle(cornerRadius: 6)
        return Button(action: accion) {
            GlifoTerminal(sistema: icono, tamano: 18)
                .foregroundStyle(color)
                .frame(width: 37.5, height: 37.5)
                .background(rellenoPapel ? paleta.superficie : paleta.suave(tinta), in: forma)
                .overlay { forma.strokeBorder(color.opacity(0.72), lineWidth: 1.4) }
                .background {
                    TramaDiario(color: color.opacity(0.45), paso: 2.6)
                        .clipShape(forma).offset(x: 2.5, y: 2.5)
                }
                .padding([.trailing, .bottom], 2.5)
                .contentShape(Rectangle())
        }
        .buttonStyle(PulsacionSelloDiario())
        .accessibilityLabel(titulo)
    }
}

private struct PulsacionSelloDiario: ButtonStyle {
    @Environment(\.isEnabled) private var habilitado
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reducirMovimiento ? 0.90 : 1)
            .opacity(habilitado ? 1 : 0.35)
    }
}

struct EncabezadoSeccionDiario: View {
    let titulo: LocalizedStringKey
    let tinta: PaletaDiario.Tinta
    var mostrarReglas = true
    var mostrarReglaInferior = true
    @Environment(\.temaApp) private var tema

    var body: some View {
        let paleta = tema.paletaDiario
        VStack(spacing: 6) {
            if mostrarReglas { paleta.borde.opacity(0.75).frame(height: 2) }
            HStack(spacing: 10) {
                Text(titulo)
                    .textCase(.uppercase)
                    .font(FuenteDiario.negrita.font(14))
                    .tracking(0.8)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                    .foregroundStyle(paleta.sobre(tinta))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(paleta.acento(tinta), in: RoundedRectangle(cornerRadius: 3))
                    .accessibilityAddTraits(.isHeader)
                TramaDiario(color: paleta.acento(tinta).opacity(0.55), paso: 2.9).frame(minWidth: 0, maxWidth: .infinity).frame(height: 10)
            }
            if mostrarReglas && mostrarReglaInferior { paleta.regla.frame(height: 0.9) }
        }
    }
}

struct DialogoDiario: View {
    let titulo: LocalizedStringKey
    var mensaje: LocalizedStringKey?
    let accion: LocalizedStringKey
    let tinta: PaletaDiario.Tinta
    let cerrar: () -> Void
    let confirmar: () -> Void
    @Environment(\.temaApp) private var tema
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    @State private var visible = false

    var body: some View {
        let paleta = tema.paletaDiario
        ZStack {
            Color.black.opacity(0.55).ignoresSafeArea()
                .onTapGesture(perform: cerrar)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 14) {
                Text(titulo)
                    .font(FuenteDiario.negrita.font(23, relativa: .title2))
                    .accessibilityAddTraits(.isHeader)
                RegistroDiario(paleta: paleta)
                if let mensaje {
                    Text(mensaje)
                        .font(FuenteDiario.regular.font(14))
                        .foregroundStyle(paleta.secundario)
                }
                HStack(spacing: 12) {
                    Spacer(minLength: 0)
                    Button("Cancelar", action: cerrar)
                        .foregroundStyle(paleta.texto)
                    Button(accion, role: tinta == .bermellon ? .destructive : nil, action: confirmar)
                        .foregroundStyle(paleta.sobre(tinta))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .background(paleta.acento(tinta), in: RoundedRectangle(cornerRadius: 5))
                }
                .font(FuenteDiario.negrita.font(14))
                .buttonStyle(.plain)
            }
            .padding(22)
            .frame(maxWidth: 310)
            .recorteDiario(paleta, radio: 12, doble: true)
            .padding(.horizontal, 24)
            .scaleEffect(visible || reducirMovimiento ? 1 : 0.94)
            .accessibilityElement(children: .contain)
            .accessibilityAddTraits(.isModal)
            .accessibilityAction(.escape, cerrar)
        }
        .opacity(visible || reducirMovimiento ? 1 : 0)
        .onAppear { withAnimation(reducirMovimiento ? nil : .terminalFundido(0.20)) { visible = true } }
    }
}

func tintaPenalizacionDiario(_ penalizacion: PenalizacionTiempo) -> PaletaDiario.Tinta? {
    switch penalizacion {
    case .ninguna: nil
    case .masDos: .ocre
    case .dnf: .bermellon
    }
}

struct InterruptorDiario: ToggleStyle {
    let paleta: PaletaDiario
    let tinta: PaletaDiario.Tinta
    var rectangular = false
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento

    func makeBody(configuration: Configuration) -> some View {
        Button {
            configuration.isOn.toggle()
        } label: {
            HStack(spacing: 10) {
                configuration.label
                Spacer(minLength: 4)
                ZStack(alignment: configuration.isOn ? .trailing : .leading) {
                    let pista = RoundedRectangle(cornerRadius: rectangular ? 6 : 13)
                    pista.fill(configuration.isOn ? paleta.suave(tinta) : rectangular ? paleta.fondo : paleta.superficie)
                        .overlay { pista.strokeBorder(configuration.isOn ? paleta.acento(tinta) : paleta.borde, lineWidth: rectangular ? 1.5 : 1) }
                    RoundedRectangle(cornerRadius: rectangular ? 4 : 10)
                        .fill(configuration.isOn ? paleta.acento(tinta) : paleta.secundario)
                        .frame(width: 20, height: 20)
                        .padding(3)
                }
                .frame(width: 48, height: 26)
                .animation(reducirMovimiento ? nil : .terminalResorteRapido, value: configuration.isOn)
                .accessibilityHidden(true)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(configuration.isOn ? .isSelected : [])
        .accessibilityValue(configuration.isOn ? "Activado" : "Desactivado")
    }
}

struct BotonDiario: ButtonStyle {
    var tinta: PaletaDiario.Tinta? = nil
    var relleno = false
    var anchoCompleto = false
    var papelNeutro = false
    @Environment(\.temaApp) private var tema
    @Environment(\.isEnabled) private var habilitado

    func makeBody(configuration: Configuration) -> some View {
        let paleta = tema.paletaDiario
        let color = tinta.map { paleta.acento($0) } ?? paleta.texto
        let fondo = tinta.map { relleno ? paleta.acento($0) : papelNeutro ? paleta.superficie : paleta.suave($0) } ?? paleta.superficie
        let forma = RoundedRectangle(cornerRadius: 6)
        configuration.label
            .font(papelNeutro ? FuenteDiario.negrita.font(15) : .system(size: 14, weight: .medium))
            .padding(.horizontal, 12)
            .frame(minHeight: 46)
            .frame(maxWidth: anchoCompleto ? .infinity : nil)
            .foregroundStyle(relleno ? tinta.map { paleta.sobre($0) } ?? color : color)
            .background(fondo, in: forma)
            .overlay { forma.strokeBorder(paleta.borde, lineWidth: 1.5).allowsHitTesting(false) }
            .opacity(habilitado ? (configuration.isPressed ? 0.8 : 1) : 0.42)
            .contentShape(forma)
    }
}
