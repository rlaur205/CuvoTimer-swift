import CoreText
import os
import SwiftUI
import UIKit

func cambiarPantallaTerminal(_ cambios: () -> Void) {
    var transaccion = Transaction()
    transaccion.disablesAnimations = true
    withTransaction(transaccion, cambios)
}

struct PaletaTerminal: Equatable {
    let oscura: Bool

    var tema: TemaApp { oscura ? .terminalOscuro : .terminalClaro }
    var fondo: Color { color(0xFAFAFA, 0x282C34) }
    var fondoDialogo: Color { color(0xEAE4EE, 0x302D38) }
    var superficie: Color { color(0xEAEAEB, 0x21252B) }
    var elevada: Color { color(0xE0E2E7, 0x2C313C) }
    var borde: Color { color(0xCFD2D9, 0x3A3F4B) }
    var divisor: Color { color(0xDADCE2, 0x323842) }
    var texto: Color { color(0x24272E, 0xDCDFE4) }
    var secundario: Color { color(0x696F7C, 0x828997) }
    var codigo: Color { color(0x383A42, 0xABB2BF) }
    var azul: Color { color(0x4078F2, 0x61AFEF) }
    var cian: Color { color(0x0184BC, 0x56B6C2) }
    var oro: Color { color(0xC18401, 0xE5C07B) }
    var verde: Color { color(0x50A14F, 0x98C379) }
    var purpura: Color { color(0xA626A4, 0xC678DD) }
    var rojo: Color { color(0xE45649, 0xE06C75) }
    var terciario: Color { secundario.opacity(0.65) }

    private func color(_ claro: UInt32, _ oscuro: UInt32) -> Color {
        let hex = oscura ? oscuro : claro
        return Color(red: Double((hex >> 16) & 255) / 255,
                     green: Double((hex >> 8) & 255) / 255,
                     blue: Double(hex & 255) / 255)
    }

    func mezcla(_ texto: String) -> AttributedString {
        let giros = texto.split(whereSeparator: \.isWhitespace)
        guard !giros.isEmpty else { return AttributedString() }
        var normalizado = String()
        normalizado.reserveCapacity(texto.utf8.count)
        var tramos: [(Range<String.Index>, Color)] = []
        tramos.reserveCapacity(giros.count)
        var finAnterior = texto.startIndex
        for (indice, giro) in giros.enumerated() {
            if indice != 0 {
                let separador = texto[finAnterior..<giro.startIndex].contains(where: \.isNewline) ? "\n" : " "
                normalizado.append(separador)
            }
            finAnterior = giro.endIndex
            let inicio = normalizado.endIndex
            normalizado.append(contentsOf: giro)
            let fin = normalizado.endIndex
            let color: Color
            if giro.contains("2") {
                color = oro
            } else if giro.contains("'") || giro.contains("′") {
                color = purpura
            } else if giro.contains(where: { "w/()".contains($0) })
                        || giro.first.map({ "xyzXYZ".contains($0) }) == true {
                color = cian
            } else {
                color = codigo
            }
            tramos.append((inicio..<fin, color))
        }
        var salida = AttributedString(normalizado)
        for (rango, color) in tramos {
            if let lo = AttributedString.Index(rango.lowerBound, within: salida),
               let hi = AttributedString.Index(rango.upperBound, within: salida) {
                salida[lo..<hi].foregroundColor = color
            }
        }
        return salida
    }
}

enum TerminalFuente: String, Hashable {
    case media = "Medium"
    case seminegrita = "SemiBold"
    case negrita = "Bold"

    private struct ClaveCifras: Hashable {
        let peso: TerminalFuente
        let tamano: CGFloat
    }

    private static let cacheCifras = OSAllocatedUnfairLock<[ClaveCifras: UIFont]>(initialState: [:])

    func font(_ tamano: CGFloat, relativa: Font.TextStyle = .body) -> Font {
        .custom("JetBrainsMono-\(rawValue)", size: tamano, relativeTo: relativa)
    }

    func cifras(_ tamano: CGFloat) -> Font {
        let clave = ClaveCifras(peso: self, tamano: tamano)
        let base: UIFont? = Self.cacheCifras.withLock { cache in
            if let existente = cache[clave] { return existente }
            guard let fuente = UIFont(name: "JetBrainsMono-\(rawValue)", size: tamano) else { return nil }
            let rasgos: [[UIFontDescriptor.FeatureKey: Int]] = [
                [.type: kTypographicExtrasType, .selector: kSlashedZeroOnSelector]
            ]
            let descriptor = fuente.fontDescriptor.addingAttributes([.featureSettings: rasgos])
            let construida = UIFont(descriptor: descriptor, size: tamano)
            cache[clave] = construida
            return construida
        }
        guard let base else {
            return .system(size: tamano, weight: .bold, design: .monospaced)
        }
        return Font(UIFontMetrics(forTextStyle: .largeTitle).scaledFont(for: base))
    }
}

struct ContenedorNavegacionOpcional<Contenido: View>: View {
    let omitirPila: Bool
    @ViewBuilder let contenido: () -> Contenido

    var body: some View {
        if omitirPila {
            contenido()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            NavigationStack(root: contenido)
        }
    }
}

struct PestanaTerminal<Acciones: View>: View {
    let titulo: Text
    var volver: (() -> Void)? = nil
    var maximoTitulo: CGFloat = 260
    var marcoPestana = true
    var subtitulo: String?
    var insignia: String?
    var rellenoVerticalTab: CGFloat? = nil
    var tituloCentrado: Bool = false
    var tamanoTituloCentrado: CGFloat = 15
    @ViewBuilder var acciones: () -> Acciones
    @Environment(\.temaApp) private var tema

    var body: some View {
        let paleta = tema.paletaTerminal
        Group {
            if tituloCentrado {
                ZStack {
                    titulo
                        .font(TerminalFuente.negrita.font(tamanoTituloCentrado))
                        .lineLimit(1)
                        .padding(.horizontal, 56)
                        .accessibilityAddTraits(.isHeader)
                    HStack(spacing: 0) {
                        if let volver {
                            Button(action: volver) {
                                GlifoTerminal(sistema: "chevron.left", tamano: 18)
                                    .foregroundStyle(tema.acento)
                                    .frame(width: 44, height: 46)
                                    .overlay(alignment: .trailing) { paleta.borde.frame(width: 1) }
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(PresionBarraTerminal(superficie: paleta.elevada))
                            .accessibilityLabel("Volver")
                        }
                        Spacer(minLength: 0)
                        acciones()
                    }
                }
                .overlay(alignment: .top) { paleta.azul.frame(height: 2) }
            } else {
                HStack(spacing: 0) {
                    if let volver {
                        BotonTerminal("Volver", icono: "chevron.left", accion: volver)
                    }
                    AnchoPestanaTerminal(maximo: marcoPestana ? maximoTitulo : nil, rellenoVertical: rellenoVerticalTab) {
                        HStack(spacing: 8) {
                            VStack(alignment: .leading, spacing: 0) {
                                titulo
                                    .font(TerminalFuente.negrita.font(13.5))
                                    .lineLimit(1)
                                if let subtitulo {
                                    Text(subtitulo)
                                        .font(TerminalFuente.media.font(10))
                                        .foregroundStyle(paleta.secundario)
                                        .lineLimit(1)
                                }
                            }
                            if let insignia {
                                Text(insignia)
                                    .font(TerminalFuente.negrita.font(11.5))
                                    .foregroundStyle(paleta.oro)
                                    .lineLimit(1)
                            }
                        }
                        .padding(.horizontal, 14)
                    }
                        .background(marcoPestana ? paleta.fondo : .clear, ignoresSafeAreaEdges: [])
                        .overlay(alignment: .top) {
                            if marcoPestana { paleta.azul.frame(height: 2) }
                        }
                        .overlay(alignment: .trailing) {
                            if marcoPestana { paleta.borde.frame(width: 1) }
                        }
                        .accessibilityAddTraits(.isHeader)
                    if marcoPestana { Spacer(minLength: 0) }
                    acciones()
                }
            }
        }
        .frame(minHeight: rellenoVerticalTab == nil ? 46 : nil)
        .padding(.bottom, 1)
        .background { paleta.superficie.ignoresSafeArea(edges: .top) }
        .overlay(alignment: .bottom) { paleta.borde.frame(height: 1) }
    }
}

private struct AnchoPestanaTerminal: Layout {
    let maximo: CGFloat?
    let rellenoVertical: CGFloat?

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let subvista = subviews.first else { return .zero }
        let ideal = subvista.sizeThatFits(.unspecified)
        let disponible = proposal.width ?? ideal.width
        let ancho = maximo.map { min(ideal.width, disponible, $0) } ?? disponible
        let altura = rellenoVertical.map { ideal.height + $0 * 2 } ?? 46
        return CGSize(width: ancho, height: altura)
    }

    func placeSubviews(in limites: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(at: CGPoint(x: limites.minX, y: limites.midY), anchor: .leading,
                             proposal: ProposedViewSize(width: limites.width, height: limites.height))
    }
}

struct BotonTerminal: View {
    let titulo: LocalizedStringKey
    let icono: String
    let color: Color?
    let altura: CGFloat
    let accion: () -> Void

    @Environment(\.temaApp) private var tema
    @Environment(\.isEnabled) private var habilitado

    init(_ titulo: LocalizedStringKey, icono: String, color: Color? = nil, altura: CGFloat = 46, accion: @escaping () -> Void) {
        self.titulo = titulo
        self.icono = icono
        self.color = color
        self.altura = altura
        self.accion = accion
    }

    var body: some View {
        Button(action: accion) {
            GlifoTerminal(sistema: icono, tamano: 19)
                .foregroundStyle((color ?? tema.acento).opacity(habilitado ? 1 : 0.32))
                .frame(width: 44, height: altura)
                .padding(.leading, 1)
                .overlay(alignment: .leading) { tema.paletaTerminal.borde.frame(width: 1) }
                .contentShape(Rectangle())
        }
        .buttonStyle(PresionBarraTerminal(superficie: tema.paletaTerminal.elevada))
        .accessibilityLabel(titulo)
    }
}

private struct PresionBarraTerminal: ButtonStyle {
    let superficie: Color
    @Environment(\.isEnabled) private var habilitado

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(configuration.isPressed && habilitado ? superficie : .clear, ignoresSafeAreaEdges: [])
    }
}

struct EncabezadoPanelTerminal: View {
    let titulo: LocalizedStringKey
    let acento: Color
    var alturaMinima: CGFloat = 0

    @Environment(\.temaApp) private var tema

    var body: some View {
        HStack(spacing: 8) {
            Rectangle().fill(acento).frame(width: 2.5, height: 12).accessibilityHidden(true)
            Text(titulo)
                .font(TerminalFuente.negrita.font(11, relativa: .caption))
                .textCase(.uppercase)
                .tracking(1)
                .lineLimit(1)
                .accessibilityAddTraits(.isHeader)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
        .padding(.bottom, 1)
        .frame(minHeight: alturaMinima)
        .background(tema.paletaTerminal.elevada)
        .overlay(alignment: .bottom) { tema.linea.frame(height: 1) }
        .foregroundStyle(tema.texto)
    }
}

extension View {
    func panelTerminal(_ paleta: PaletaTerminal, seleccionado: Bool = false, fondo: Color? = nil) -> some View {
        background(fondo ?? (seleccionado ? paleta.elevada : paleta.superficie))
            .overlay { Rectangle().strokeBorder(seleccionado ? paleta.azul : paleta.borde, lineWidth: 1) }
            .overlay(alignment: .leading) {
                if seleccionado { paleta.azul.frame(width: 2) }
            }
    }

    @ViewBuilder
    func aparienciaTerminal(_ tema: TemaApp) -> some View {
        if tema.esTerminal {
            font(TerminalFuente.media.font(14))
                .tint(tema.acento)
                .foregroundStyle(tema.texto)
                .toggleStyle(InterruptorTerminal(paleta: tema.paletaTerminal))
                .buttonBorderShape(.roundedRectangle(radius: 0))
        } else {
            self
        }
    }
}

struct SelectorVarianteTerminal: View {
    @Binding var variante: VarianteHorizonte
    @Environment(\.temaApp) private var tema
    @Environment(\.dynamicTypeSize) private var tipoDinamico

    var body: some View {
        let disposicion = tipoDinamico.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 1)) : AnyLayout(HStackLayout(spacing: 1))
        disposicion {
            ForEach([VarianteHorizonte.claro, .oscuro, .sistema]) { opcion in
                let activa = variante == opcion
                CeldaSelectorTerminal(activa: activa, acento: tema.acento, alto: 40) {
                    variante = opcion
                } contenido: {
                    Text(opcion.nombre)
                        .font((activa ? TerminalFuente.negrita : .media).font(12, relativa: .caption))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .padding(.horizontal, 4)
                }
                .accessibilityIdentifier("terminal-variante-\(opcion.rawValue)")
            }
        }
        .background(tema.paletaTerminal.divisor)
        .overlay { Rectangle().strokeBorder(tema.linea, lineWidth: 1) }
    }

}

struct TiradorTerminal: View {
    var alto: CGFloat = 24
    var fondo: Color? = nil
    @Environment(\.temaApp) private var tema

    var body: some View {
        Rectangle()
            .fill(tema.linea)
            .frame(width: 40, height: 4)
            .frame(maxWidth: .infinity, minHeight: alto)
            .background(fondo ?? tema.superficie)
            .accessibilityHidden(true)
    }
}

struct CeldaSelectorTerminal<Contenido: View>: View {
    let activa: Bool
    let acento: Color
    let alto: CGFloat
    let accion: () -> Void
    @ViewBuilder var contenido: () -> Contenido
    @Environment(\.temaApp) private var tema

    var body: some View {
        Button(action: accion) {
            contenido()
                .foregroundStyle(activa ? acento : tema.paletaTerminal.secundario)
                .frame(maxWidth: .infinity, minHeight: alto)
                .background(activa ? tema.fondo : tema.superficie)
                .overlay(alignment: .top) {
                    if activa { acento.frame(height: 2) }
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(activa ? .isSelected : [])
    }
}

extension View {
    func pantallaOHoja(
        presentada: Binding<Bool>,
        pantallaCompleta: Bool,
        alCerrar: (() -> Void)? = nil,
        @ViewBuilder contenido: @escaping () -> some View
    ) -> some View {
        let pantalla = Binding(
            get: { pantallaCompleta && presentada.wrappedValue },
            set: { if pantallaCompleta { presentada.wrappedValue = $0 } }
        )
        let hoja = Binding(
            get: { !pantallaCompleta && presentada.wrappedValue },
            set: { if !pantallaCompleta { presentada.wrappedValue = $0 } }
        )
        return sheet(isPresented: hoja, onDismiss: alCerrar, content: contenido)
            .fullScreenCover(isPresented: pantalla, onDismiss: alCerrar, content: contenido)
    }
}

extension View {
    func panelAncladoTerminal<Contenido: View>(
        visible: Bool,
        margen: CGFloat = 0,
        cerrar: @escaping () -> Void,
        @ViewBuilder contenido: @escaping () -> Contenido
    ) -> some View {
        modifier(PanelAncladoTerminal(visible: visible, margen: margen, cerrar: cerrar, panel: contenido))
    }
}

private struct PanelAncladoTerminal<Panel: View>: ViewModifier {
    private var movimiento = Movimiento()
    let visible: Bool
    let margen: CGFloat
    let cerrar: () -> Void
    let panel: () -> Panel
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento

    func body(content: Content) -> some View {
        content.overlay(alignment: .topTrailing) {
            ZStack(alignment: .topTrailing) {
                if visible {
                    Rectangle()
                        .fill(.clear)
                        .contentShape(Rectangle())
                        .onTapGesture(perform: cerrar)
                        .accessibilityHidden(true)
                    panel()
                        .transition(movimiento.transicion(RespuestaMovimiento.elemento,
                            alternativa: reducirMovimiento ? .identity : .opacity.combined(with: .scale(scale: 0.8, anchor: .topTrailing))))
                        .padding(.trailing, margen)
                        .accessibilityElement(children: .contain)
                        .accessibilityAction(.escape, cerrar)
                }
            }
            .animation(movimiento.animacion(.panel, alternativa: reducirMovimiento ? nil : .easeOut(duration: visible ? 0.16 : 0.09)), value: visible)
            .allowsHitTesting(visible)
        }
    }
}

struct DialogoTerminal: View {
    let titulo: LocalizedStringKey
    var mensaje: LocalizedStringKey? = nil
    let accion: LocalizedStringKey
    let destructiva: Bool
    var superficie = false
    var permiteCancelar = true
    var tituloCancelar: LocalizedStringKey = "Cancelar"
    var estiloSala = false
    let cerrar: () -> Void
    let confirmar: () -> Void
    @Environment(\.temaApp) private var tema

    var body: some View {
        let paleta = tema.paletaTerminal
        ZStack {
            Color.black.opacity(0.60)
                .ignoresSafeArea()
                .onTapGesture(perform: cerrar)
                .accessibilityHidden(true)
                .aparicionHojaTerminal()
            VStack(alignment: .leading, spacing: 16) {
                Text(titulo)
                    .font(superficie && !estiloSala ? .system(size: 24, weight: .bold)
                          : TerminalFuente.negrita.font(estiloSala ? 22 : 24, relativa: .title2))
                    .accessibilityAddTraits(.isHeader)
                if let mensaje {
                    Text(mensaje)
                        .font(TerminalFuente.media.font(14))
                        .foregroundStyle(superficie ? paleta.secundario : paleta.texto)
                        .lineSpacing(superficie ? 3 : 0)
                }
                HStack(spacing: 24) {
                    Spacer(minLength: 0)
                    if permiteCancelar {
                        Button(tituloCancelar, action: cerrar)
                            .foregroundStyle(estiloSala ? paleta.texto : superficie ? paleta.secundario : paleta.azul)
                    }
                    Button(accion, role: destructiva ? .destructive : nil, action: confirmar)
                        .foregroundStyle(destructiva ? paleta.rojo : paleta.azul)
                }
                .font(superficie && !estiloSala ? .system(size: 14, weight: .semibold) : TerminalFuente.seminegrita.font(14))
                .buttonStyle(.plain)
                .frame(minHeight: 48)
            }
            .padding(24)
            .frame(minWidth: 280, maxWidth: estiloSala ? 296 : 344, alignment: .leading)
            .background(superficie ? paleta.superficie : paleta.fondoDialogo)
            .padding(.horizontal, 24)
            .aparicionHojaTerminal(escala: 0.94)
            .accessibilityElement(children: .contain)
            .accessibilityAddTraits(.isModal)
            .accessibilityAction(.escape, cerrar)
        }
    }
}

struct InterruptorTerminal: ToggleStyle {
    let paleta: PaletaTerminal
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento

    func makeBody(configuration: Configuration) -> some View {
        Button {
            configuration.isOn.toggle()
        } label: {
            HStack(spacing: 12) {
                configuration.label
                Spacer(minLength: 4)
                Rectangle()
                    .fill(configuration.isOn ? paleta.azul : paleta.secundario)
                    .frame(width: 18, height: 18)
                    .offset(x: configuration.isOn ? 23 : 3)
                    .frame(width: 48, height: 26, alignment: .leading)
                    .background(configuration.isOn ? paleta.azul.opacity(0.22) : paleta.fondo)
                    .overlay { Rectangle().strokeBorder(configuration.isOn ? paleta.azul : paleta.borde, lineWidth: 1) }
                    .animation(reducirMovimiento ? nil : .snappy, value: configuration.isOn)
                    .accessibilityHidden(true)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityRepresentation {
            Toggle(isOn: configuration.$isOn) { configuration.label }
                .toggleStyle(.switch)
        }
    }
}

private struct FondoHojaTerminal: ViewModifier {
    let altura: CGFloat
    let paleta: PaletaTerminal
    let permiteCerrar: Bool
    let fraccionInicial: CGFloat?
    let permiteArrastre: Bool
    let alturaMaxima: CGFloat?
    @Environment(\.cerrarHojaTerminal) private var cerrar
    @Environment(\.movimientoHojaTerminal) private var movimiento
    private var ritmo = Movimiento()
    @GestureState private var arrastre: CGFloat = 0
    @State private var expandida = false

    func body(content: Content) -> some View {
        GeometryReader { espacio in
            let topeBase = espacio.size.height * (expandida ? 1 : fraccionInicial ?? 1)
            let tope = alturaMaxima.map { maximo in
                min(topeBase, max(0, (maximo - espacio.safeAreaInsets.bottom).rounded(.down)))
            } ?? topeBase
            ZStack(alignment: .bottom) {
                Color.black.opacity(0.32)
                    .ignoresSafeArea()
                    .onTapGesture { if permiteCerrar { cerrar() } }
                    .accessibilityHidden(true)
                    .aparicionHojaTerminal()
                content
                    .frame(height: min(altura > 0 ? altura : 480, tope))
                    .frame(maxWidth: .infinity)
                    .background { paleta.fondo.ignoresSafeArea(edges: .bottom) }
                    .overlay(alignment: .top) {
                        if permiteArrastre {
                            Color.clear
                                .frame(height: 24)
                                .contentShape(Rectangle())
                                .gesture(
                                    DragGesture()
                                        .updating($arrastre) { gesto, estado, _ in
                                            if permiteCerrar { estado = max(0, gesto.translation.height) }
                                        }
                                        .onEnded { gesto in
                                            let distancia = gesto.predictedEndTranslation.height
                                            if distancia < -45, fraccionInicial != nil {
                                                withAnimation(ritmo.animacion(.seleccion)) { expandida = true }
                                            } else if permiteCerrar, distancia > 90 {
                                                if expandida {
                                                    withAnimation(ritmo.animacion(.seleccion)) { expandida = false }
                                                } else {
                                                    cerrar()
                                                }
                                            }
                                        }
                                )
                                .accessibilityHidden(true)
                        }
                    }
                    .offset(y: movimiento?.visible == false ? espacio.size.height + espacio.safeAreaInsets.bottom : arrastre)
            }
        }
        .accessibilityAction(.escape) { if permiteCerrar { cerrar() } }
    }
}

extension View {
    @ViewBuilder
    func fondoHojaTerminal(_ tema: TemaApp, altura: CGFloat, permiteCerrar: Bool = true,
                           fraccionInicial: CGFloat? = nil, permiteArrastre: Bool = true,
                           alturaMaxima: CGFloat? = nil) -> some View {
        if tema.esTerminal {
            modifier(FondoHojaTerminal(altura: altura, paleta: tema.paletaTerminal,
                                       permiteCerrar: permiteCerrar, fraccionInicial: fraccionInicial,
                                       permiteArrastre: permiteArrastre, alturaMaxima: alturaMaxima))
        } else {
            self
        }
    }

    func hojaTerminal<Contenido: View>(
        presentada: Binding<Bool>,
        tema: TemaApp,
        @ViewBuilder contenido: @escaping () -> Contenido
    ) -> some View {
        let item = Binding(
            get: { presentada.wrappedValue ? HojaTerminalVisible() : nil },
            set: { presentada.wrappedValue = $0 != nil }
        )
        return hojaTerminal(item: item, tema: tema) { _ in contenido() }
    }

    func hojaPromedio<Item: Identifiable, Contenido: View>(
        item: Binding<Item?>,
        @ViewBuilder contenido: @escaping (Item) -> Contenido
    ) -> some View {
        background { AnclaHojaTerminal(item: item, alCerrar: nil, contenido: contenido) }
    }

    func hojaTerminal<Item: Identifiable, Contenido: View>(
        item: Binding<Item?>,
        tema: TemaApp,
        alCerrar: (() -> Void)? = nil,
        @ViewBuilder contenido: @escaping (Item) -> Contenido
    ) -> some View {
        let hoja = Binding<Item?>(
            get: { tema.esTerminal ? nil : item.wrappedValue },
            set: { if !tema.esTerminal { item.wrappedValue = $0 } }
        )
        let pantalla = Binding<Item?>(
            get: { tema.esTerminal ? item.wrappedValue : nil },
            set: { if tema.esTerminal { item.wrappedValue = $0 } }
        )
        return sheet(item: hoja, onDismiss: alCerrar, content: contenido)
            .background {
                if tema.esTerminal {
                    AnclaHojaTerminal(item: pantalla, alCerrar: alCerrar, contenido: contenido)
                }
            }
    }
}

private struct AnclaHojaTerminal<Item: Identifiable, Contenido: View>: View {
    @Binding var item: Item?
    let alCerrar: (() -> Void)?
    let contenido: (Item) -> Contenido
    @State private var activo = false

    var body: some View {
        let montado = activo || item != nil
        Color.clear
            .onChange(of: item?.id, initial: true) { _, nuevo in
                if nuevo != nil { activo = true }
            }
            .background {
                if montado {
                    PresentadorHojaTerminal(item: $item, alCerrar: {
                        if item == nil { activo = false }
                        alCerrar?()
                    }, contenido: contenido)
                }
            }
    }
}


private struct HojaTerminalVisible: Identifiable {
    let id = 0
}

extension EnvironmentValues {
    @Entry var cerrarHojaSuperpuesta: (() -> Void)?
    var cerrarHojaTerminal: () -> Void { cerrarHojaSuperpuesta ?? {} }
    @Entry fileprivate var movimientoHojaTerminal: MovimientoHojaTerminal? = nil

    var hojaSuperpuestaVisible: Bool { movimientoHojaTerminal?.visible ?? true }
}

@Observable
private final class MovimientoHojaTerminal {
    var visible = false
}

extension View {
    func aparicionHojaTerminal(escala: CGFloat = 1) -> some View {
        modifier(AparicionHojaTerminal(escala: escala))
    }
}

private struct AparicionHojaTerminal: ViewModifier {
    let escala: CGFloat
    @Environment(\.movimientoHojaTerminal) private var movimiento

    func body(content: Content) -> some View {
        let visible = movimiento?.visible ?? true
        content
            .opacity(visible ? 1 : 0)
            .scaleEffect(visible ? 1 : escala)
    }
}

private struct PresentadorHojaTerminal<Item: Identifiable, Contenido: View>: UIViewControllerRepresentable {
    @Binding var item: Item?
    @Environment(\.self) private var entorno
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    private var ritmo = Movimiento()
    let alCerrar: (() -> Void)?
    let contenido: (Item) -> Contenido

    func makeUIViewController(context: Context) -> UIViewController {
        let ancla = UIViewController()
        ancla.view.backgroundColor = .clear
        ancla.view.isUserInteractionEnabled = false
        return ancla
    }

    func makeCoordinator() -> Coordinador { Coordinador() }

    func updateUIViewController(_ ancla: UIViewController, context: Context) {
        let coordinador = context.coordinator
        guard self.item != nil || coordinador.presentada != nil else { return }
        coordinador.actualizar = { [weak ancla, weak coordinador] in
            guard let ancla, let coordinador, ancla.viewIfLoaded?.window != nil else { return }
            guard let item = self.item else {
                guard let actual = coordinador.presentada, !coordinador.cerrando else { return }
                coordinador.cerrando = true
                withAnimation(ritmo.animacion(.panel, alternativa: reducirMovimiento ? nil : .easeIn(duration: 0.20)), completionCriteria: .removed) {
                    coordinador.movimiento?.visible = false
                } completion: { [weak coordinador, weak actual] in
                    guard let coordinador, let actual, coordinador.presentada === actual else { return }
                    actual.dismiss(animated: false) { [weak coordinador] in
                        guard let coordinador else { return }
                        coordinador.presentada = nil
                        coordinador.movimiento = nil
                        coordinador.cerrando = false
                        alCerrar?()
                        coordinador.actualizar?()
                    }
                }
                return
            }
            guard coordinador.presentada == nil else { return }
            let movimiento = MovimientoHojaTerminal()
            movimiento.visible = reducirMovimiento
            let vista = contenido(item)
                .id(item.id)
                .environment(\.cerrarHojaSuperpuesta, { self.item = nil })
                .environment(\.movimientoHojaTerminal, movimiento)
                .environment(\.self, entorno)
            let hoja = UIHostingController(rootView: vista)
            hoja.view.backgroundColor = .clear
            hoja.modalPresentationStyle = .overFullScreen
            coordinador.presentada = hoja
            coordinador.movimiento = movimiento
            ancla.present(hoja, animated: false) { [weak coordinador, weak hoja] in
                guard let coordinador, let hoja, coordinador.presentada === hoja, !coordinador.cerrando else { return }
                withAnimation(ritmo.animacion(.panel, alternativa: reducirMovimiento ? nil : .easeOut(duration: 0.28))) {
                    movimiento.visible = true
                }
            }
        }
        DispatchQueue.main.async { coordinador.actualizar?() }
    }

    static func dismantleUIViewController(_ uiViewController: UIViewController, coordinator: Coordinador) {
        coordinator.actualizar = nil
        coordinator.presentada?.presentingViewController?.dismiss(animated: false)
    }

    @MainActor
    final class Coordinador {
        weak var presentada: UIViewController?
        var movimiento: MovimientoHojaTerminal?
        var cerrando = false
        var actualizar: (() -> Void)?
    }
}


struct VacioTerminal: View {
    let icono: String
    let titulo: LocalizedStringKey
    let descripcion: LocalizedStringKey
    var ocupaAlto = false
    @Environment(\.temaApp) private var tema

    var body: some View {
        let paleta = tema.paletaTerminal
        VStack(spacing: 12) {
            GlifoTerminal(sistema: icono, tamano: 22)
                .foregroundStyle(paleta.azul)
                .frame(width: 48, height: 48)
                .background(paleta.fondo)
                .overlay { Rectangle().strokeBorder(paleta.borde, lineWidth: 1) }
                .accessibilityHidden(true)
            Text(titulo).font(TerminalFuente.negrita.font(15))
            Text(descripcion)
                .font(TerminalFuente.media.font(12.5))
                .foregroundStyle(paleta.secundario)
                .lineSpacing(3)
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, 24)
        .padding(.vertical, 28)
        .frame(maxWidth: .infinity, maxHeight: ocupaAlto ? .infinity : nil, alignment: .top)
        .panelTerminal(paleta)
    }
}
