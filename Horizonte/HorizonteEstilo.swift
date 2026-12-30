import SwiftUI

// MARK: - Selección y migración de diseño

enum DisenoApp: String, CaseIterable, Identifiable, Hashable, Sendable {
    case clasico
    case retro
    case horizonte
    case plumon
    case terminal
    case diario
    case arcade
    case ticket
    case plano

    var id: String { rawValue }

    var nombre: LocalizedStringKey {
        switch self {
        case .clasico: "Clásico"
        case .retro: "Retro"
        case .horizonte: "Horizonte"
        case .plumon: "Plumón"
        case .terminal: "Terminal"
        case .diario: "Diario"
        case .arcade: "Arcade"
        case .ticket: "Ticket"
        case .plano: "Plano"
        }
    }
}

enum VarianteHorizonte: String, CaseIterable, Identifiable, Hashable, Sendable {
    case claro
    case oscuro
    case sistema

    var id: String { rawValue }

    var nombre: LocalizedStringKey {
        switch self {
        case .claro: "Claro"
        case .oscuro: "Oscuro"
        case .sistema: "Sistema"
        }
    }

    var icono: String {
        switch self {
        case .claro: "sun.horizon.fill"
        case .oscuro: "moon.stars.fill"
        case .sistema: "circle.lefthalf.filled"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .claro: .light
        case .oscuro: .dark
        case .sistema: nil
        }
    }
}

enum AparienciaDiseno {
    static let claveDiseno = "disenoApp"
    static let claveVarianteHorizonte = "varianteHorizonte"
    static let claveVariantePlumon = "variantePlumon"
    static let claveVariantePlano = "variantePlano"
    static let claveVarianteTicket = "varianteTicket"
    static let claveVarianteArcade = "varianteArcade"
    static let claveVarianteDiario = "varianteDiario"
    static let claveVarianteTerminal = "varianteTerminal"
    static let claveRetroSistema = "modoRetroSistema"

    /// Migra las preferencias previas basadas en el booleano `modoRetro` y
    /// separa el seguimiento del sistema para Retro sin alterar la elección de Clásico.
    static func migrarSiEsNecesario(en defaults: UserDefaults = .standard) {
        if defaults.string(forKey: claveDiseno) == nil {
            let retroPrevio = defaults.bool(forKey: AparienciaRetro.claveActivada)
            let diseno: DisenoApp = retroPrevio ? .retro : .clasico
            defaults.set(diseno.rawValue, forKey: claveDiseno)
        }
        if defaults.object(forKey: claveRetroSistema) == nil {
            let sistemaPrevio = defaults.object(forKey: "temaDelSistema") as? Bool ?? true
            defaults.set(sistemaPrevio, forKey: claveRetroSistema)
        }
    }
}

// MARK: - Paleta multicolor y materiales de Horizonte

enum TonoHorizonte: Sendable {
    case coral
    case dorado
    case lavanda
    case teal
    case cielo

    func color(en paleta: PaletaHorizonte) -> Color {
        switch self {
        case .coral: paleta.acento
        case .dorado: paleta.dorado
        case .lavanda: paleta.lavanda
        case .teal: paleta.positivo
        case .cielo: paleta.cielo
        }
    }
}

struct PaletaHorizonte: Sendable, Equatable {
    static let nombreTexturaPincel = "HorizonteTexturaPincel"

    let oscura: Bool

    // Fondo pictórico multicolor (Amanecer / Anochecer) con reparto equilibrado ~50/50
    var fondoSuperior: Color { oscura ? Color(hex: 0x0B112E) : Color(hex: 0xF0B9A7) }
    var fondo: Color { oscura ? Color(hex: 0x10153B) : Color(hex: 0xF5D2B5) }
    var fondoCentro: Color { oscura ? Color(hex: 0x18133B) : Color(hex: 0xE3C6CB) }
    var fondoInferior: Color { oscura ? Color(hex: 0x1F113B) : Color(hex: 0xCFBCE0) }
    var fondoBase: Color { oscura ? Color(hex: 0x241242) : Color(hex: 0xC6B0DC) }

    var superficie: Color {
        superficieSolida.opacity(oscura ? 0.86 : 1)
    }
    var superficieSolida: Color { oscura ? Color(hex: 0x14193D) : Color(hex: 0xFFFBF7) }
    var superficieTranslucida: Color {
        oscura ? Color(hex: 0x121738).opacity(0.86) : Color(hex: 0xFFFBF7).opacity(0.92)
    }
    var superficieSecundaria: Color {
        oscura ? Color(hex: 0x1C224F).opacity(0.90) : Color(hex: 0xF3E7DD)
    }
    var texto: Color { oscura ? Color(hex: 0xFAF6EC) : Color(hex: 0x17142E) }
    var secundario: Color { oscura ? Color(hex: 0xD0D4F0) : Color(hex: 0x3E3554) }
    var terciario: Color { oscura ? Color(hex: 0x9EA6D1) : Color(hex: 0x635A7A) }
    var borde: Color {
        oscura ? Color(hex: 0xC9C4FF).opacity(0.26) : Color(hex: 0x2F234A).opacity(0.28)
    }
    var separador: Color {
        oscura ? Color(hex: 0xC9C4FF).opacity(0.14) : Color(hex: 0x2F234A).opacity(0.15)
    }

    // Acentos cromáticos del horizonte (contrastes WCAG AA+ / AAA verificados)
    var acento: Color { oscura ? Color(hex: 0xFFC75F) : Color(hex: 0xA82442) }
    var dorado: Color { oscura ? Color(hex: 0xFFC75F) : Color(hex: 0x9A4D00) }
    var lavanda: Color { oscura ? Color(hex: 0xD2C4FF) : Color(hex: 0x4D3494) }
    var cielo: Color { oscura ? Color(hex: 0x8ED0FF) : Color(hex: 0x1E508A) }
    var rosa: Color { oscura ? Color(hex: 0xFF8DA6) : Color(hex: 0xB03252) }
    var pradera: Color { oscura ? Color(hex: 0x0C102B) : Color(hex: 0x262B52) }

    var textoSobreAcento: Color { oscura ? Color(hex: 0x0D122E) : Color(hex: 0xFFFBF7) }
    var positivo: Color { oscura ? Color(hex: 0x6EF0C2) : Color(hex: 0x0F6350) }
    var advertencia: Color { oscura ? Color(hex: 0xFFC55C) : Color(hex: 0x964A00) }
    var peligro: Color { oscura ? Color(hex: 0xFF8DA1) : Color(hex: 0xA81D3A) }

    // Intensidad centralizada de pinceladas (.overlay + .softLight)
    var opacidadTexturaFondo: Double { oscura ? 0.86 : 0.72 }
    var opacidadTexturaFondoActiva: Double { oscura ? 0.34 : 0.28 }
    var opacidadTexturaHoja: Double { oscura ? 0.56 : 0.46 }
    var opacidadTexturaSuperficie: Double { oscura ? 0.0 : 0.18 }
}

private extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 255) / 255,
            green: Double((hex >> 8) & 255) / 255,
            blue: Double(hex & 255) / 255
        )
    }
}

private struct PaletaHorizonteKey: EnvironmentKey {
    static let defaultValue = PaletaHorizonte(oscura: false)
}

extension EnvironmentValues {
    var horizonte: PaletaHorizonte {
        get { self[PaletaHorizonteKey.self] }
        set { self[PaletaHorizonteKey.self] = newValue }
    }
}

// MARK: - Tipografía editorial de Horizonte

enum HorizonteTipografia {
    static func titulo(_ estilo: Font.TextStyle = .largeTitle, peso: Font.Weight = .bold) -> Font {
        .system(estilo, design: .serif, weight: peso)
    }

    static func etiqueta(_ estilo: Font.TextStyle = .caption, peso: Font.Weight = .semibold) -> Font {
        .system(estilo, design: .default, weight: peso)
    }

    static func digito(tamano: CGFloat, fuente: FuenteTimerAjuste = .predeterminado) -> Font {
        if fuente == .predeterminado {
            return .system(size: tamano, weight: .semibold, design: .serif)
        }
        return fuente.font(tamano: tamano, pesoPredeterminado: .semibold)
    }

    static func cifra(_ estilo: Font.TextStyle = .headline, peso: Font.Weight = .semibold) -> Font {
        .system(estilo, design: .serif, weight: peso)
    }
}

// MARK: - Fondo pictórico tonal compartido

struct HorizonteFondoPintura: View {
    let paleta: PaletaHorizonte
    let opacidadTextura: Double
    var ignorarAreasSeguras = true

    var body: some View {
        let capa = ZStack {
            LinearGradient(
                stops: [
                    .init(color: paleta.fondoSuperior, location: 0.0),
                    .init(color: paleta.fondo, location: 0.26),
                    .init(color: paleta.fondoCentro, location: 0.50),
                    .init(color: paleta.fondoInferior, location: 0.72),
                    .init(color: paleta.fondoBase, location: 1.0)
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            if opacidadTextura > 0 {
                Image(PaletaHorizonte.nombreTexturaPincel)
                    .resizable(resizingMode: .tile)
                    .blendMode(.overlay)
                    .opacity(opacidadTextura)

                Image(PaletaHorizonte.nombreTexturaPincel)
                    .resizable(resizingMode: .tile)
                    .blendMode(.softLight)
                    .opacity(opacidadTextura * 0.72)
            }
        }
        .compositingGroup()
        .allowsHitTesting(false)
        .accessibilityHidden(true)

        if ignorarAreasSeguras {
            capa.ignoresSafeArea()
        } else {
            capa
        }
    }
}

struct HorizontePaisajeView: View {
    enum Modo {
        case completo(atenuado: Bool)
        case encabezado(altura: CGFloat)
        case sutil(altura: CGFloat)
        case miniatura
    }

    let modo: Modo
    var oscuraOverride: Bool? = nil

    @Environment(\.horizonte) private var paleta
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento

    private var esOscura: Bool { oscuraOverride ?? paleta.oscura }
    private var paletaActiva: PaletaHorizonte { PaletaHorizonte(oscura: esOscura) }

    var body: some View {
        switch modo {
        case .completo(let atenuado):
            HorizonteFondoPintura(
                paleta: paletaActiva,
                opacidadTextura: atenuado ? paletaActiva.opacidadTexturaFondoActiva : paletaActiva.opacidadTexturaFondo
            )
            .animation(reducirMovimiento ? nil : .easeOut(duration: 0.22), value: atenuado)

        case .encabezado:
            HorizonteFondoPintura(
                paleta: paletaActiva,
                opacidadTextura: paletaActiva.opacidadTexturaFondo * 0.88
            )

        case .sutil:
            HorizonteFondoPintura(
                paleta: paletaActiva,
                opacidadTextura: paletaActiva.opacidadTexturaHoja
            )

        case .miniatura:
            HorizonteFondoPintura(
                paleta: paletaActiva,
                opacidadTextura: paletaActiva.opacidadTexturaFondo,
                ignorarAreasSeguras: false
            )
        }
    }
}

// MARK: - Superficies, franja pictórica y separadores

struct HorizonteFranjaHorizonte: View {
    @Environment(\.horizonte) private var paleta
    var grosor: CGFloat = 2.5

    var body: some View {
        LinearGradient(
            colors: [paleta.rosa, paleta.dorado, paleta.lavanda],
            startPoint: .leading,
            endPoint: .trailing
        )
        .frame(height: grosor)
        .accessibilityHidden(true)
    }
}

extension View {
    func superficieHorizonte(
        translucida: Bool = false,
        radio: CGFloat = 10,
        bordeAcento: Bool = false,
        relleno: Color? = nil
    ) -> some View {
        modifier(SuperficieHorizonteModifier(
            translucida: translucida,
            radio: radio,
            bordeAcento: bordeAcento,
            relleno: relleno
        ))
    }
}

private struct SuperficieHorizonteModifier: ViewModifier {
    @Environment(\.horizonte) private var paleta
    let translucida: Bool
    let radio: CGFloat
    let bordeAcento: Bool
    let relleno: Color?

    func body(content: Content) -> some View {
        let forma = RoundedRectangle(cornerRadius: radio, style: .continuous)
        let colorRelleno = relleno ?? (translucida ? paleta.superficieTranslucida : paleta.superficie)
        let colorBorde = bordeAcento ? paleta.acento : paleta.borde

        content
            .background {
                ZStack {
                    forma.fill(colorRelleno)
                    if relleno == nil && paleta.opacidadTexturaSuperficie > 0 {
                        Image(PaletaHorizonte.nombreTexturaPincel)
                            .resizable(resizingMode: .tile)
                            .blendMode(.overlay)
                            .opacity(paleta.opacidadTexturaSuperficie)
                    }
                }
                .compositingGroup()
                .clipShape(forma)
            }
            .overlay {
                forma.strokeBorder(colorBorde, lineWidth: bordeAcento ? 1.25 : 1)
                    .allowsHitTesting(false)
            }
    }
}

struct HorizonteSeparador: View {
    @Environment(\.horizonte) private var paleta
    var opacidad: Double = 1.0
    var vertical: Bool = false
    var color: Color? = nil

    var body: some View {
        Rectangle()
            .fill((color ?? paleta.separador).opacity(opacidad))
            .frame(width: vertical ? 1 : nil, height: vertical ? nil : 1)
            .accessibilityHidden(true)
    }
}

// MARK: - Botones e insignias

struct BotonHorizonte: ButtonStyle {
    enum Estilo {
        case primario
        case secundario
        case destructivo
    }

    var estilo: Estilo = .secundario
    var rellenoSala: Color? = nil
    var tintaSala: Color? = nil
    var fondoSolido = false
    var margenHorizontal: CGFloat = 14
    @Environment(\.horizonte) private var paleta
    @Environment(\.isEnabled) private var habilitado

    func makeBody(configuration: Configuration) -> some View {
        let fondo: Color = if !habilitado {
            fondoSolido ? paleta.superficieSolida : paleta.superficieSecundaria
        } else if let rellenoSala {
            rellenoSala
        } else {
            switch estilo {
            case .primario: paleta.acento
            case .secundario: fondoSolido ? paleta.superficieSolida : paleta.superficie
            case .destructivo: paleta.peligro
            }
        }
        let texto: Color = if !habilitado {
            paleta.secundario
        } else if let tintaSala {
            tintaSala
        } else {
            switch estilo {
            case .primario: paleta.textoSobreAcento
            case .secundario: paleta.texto
            case .destructivo: paleta.oscura ? paleta.textoSobreAcento : .white
            }
        }
        let forma = RoundedRectangle(cornerRadius: 9, style: .continuous)

        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(texto)
            .padding(.horizontal, margenHorizontal)
            .frame(minHeight: 44)
            .contentShape(forma)
            .background(fondo, in: forma)
            .overlay {
                if !habilitado || estilo == .secundario {
                    forma.strokeBorder(paleta.borde, lineWidth: 1)
                        .allowsHitTesting(false)
                }
            }
            .opacity(habilitado && configuration.isPressed ? 0.78 : 1)
            .animarMovimiento(configuration.isPressed ? .pulsacion : .liberacion, valor: configuration.isPressed)
    }
}

struct IconoBotonHorizonte: View {
    @Environment(\.horizonte) private var paleta
    let titulo: LocalizedStringKey
    let icono: String
    var destacado = false
    var destructivo = false
    var colorAcento: Color? = nil
    var colorBorde: Color? = nil
    let accion: () -> Void

    var body: some View {
        let forma = RoundedRectangle(cornerRadius: 9, style: .continuous)
        let colorIcono: Color = if destructivo {
            paleta.peligro
        } else if destacado {
            paleta.textoSobreAcento
        } else if let colorAcento {
            colorAcento
        } else {
            paleta.texto
        }

        let fondo: Color = if destacado {
            paleta.acento
        } else {
            paleta.oscura ? Color(hex: 0x14193D).opacity(0.92) : Color(hex: 0xFFFBF7).opacity(0.94)
        }

        let borde: Color = if let colorBorde {
            colorBorde
        } else if destacado {
            paleta.acento
        } else if destructivo {
            paleta.peligro.opacity(0.55)
        } else if let colorAcento {
            colorAcento.opacity(0.55)
        } else {
            paleta.borde
        }

        Button(role: destructivo ? .destructive : nil, action: accion) {
            Image(systemName: icono)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(colorIcono)
                .frame(width: 40, height: 40)
                .background(fondo, in: forma)
                .overlay {
                    forma.strokeBorder(borde, lineWidth: 1)
                        .allowsHitTesting(false)
                }
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(titulo)
    }
}

struct InsigniaPenalizacionHorizonte: View {
    let penalizacion: PenalizacionTiempo
    @Environment(\.horizonte) private var paleta

    var body: some View {
        if penalizacion != .ninguna {
            let color = penalizacion == .masDos ? paleta.advertencia : paleta.peligro
            let icono = penalizacion == .masDos ? "plus.circle.fill" : "xmark.octagon.fill"
            let texto = penalizacion == .masDos ? "+2" : "DNF"
            let forma = RoundedRectangle(cornerRadius: 6, style: .continuous)

            HStack(spacing: 4) {
                Image(systemName: icono)
                    .font(.caption2.weight(.bold))
                Text(texto)
                    .font(.caption2.weight(.bold))
                    .monospacedDigit()
            }
            .lineLimit(1)
            .fixedSize()
            .foregroundStyle(color)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background {
                ZStack {
                    forma.fill(paleta.oscura ? Color(hex: 0x14193D).opacity(0.94) : Color(hex: 0xFFFBF7).opacity(0.95))
                    forma.fill(color.opacity(paleta.oscura ? 0.14 : 0.10))
                }
            }
            .overlay {
                forma.strokeBorder(color.opacity(0.50), lineWidth: 0.9)
            }
            .accessibilityLabel(LocalizedStringKey(penalizacion.titulo))
        }
    }
}

// MARK: - Contenedores compartidos de pantalla y panel

struct HorizonteEncabezado<Acciones: View>: View {
    @Environment(\.horizonte) private var paleta
    let titulo: LocalizedStringKey
    var contador: Int? = nil
    @ViewBuilder var acciones: () -> Acciones

    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(titulo)
                    .font(HorizonteTipografia.titulo(.largeTitle, peso: .bold))
                    .foregroundStyle(paleta.texto)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
                    .accessibilityAddTraits(.isHeader)

                if let contador {
                    let fondoContador = paleta.oscura ? Color(hex: 0x14193D).opacity(0.94) : Color(hex: 0xFFFBF7).opacity(0.94)
                    Text(contador, format: .number)
                        .font(.caption.monospacedDigit().weight(.bold))
                        .foregroundStyle(paleta.lavanda)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(fondoContador, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .strokeBorder(paleta.lavanda.opacity(0.50), lineWidth: 1)
                        }
                        .accessibilityLabel("Total: \(contador)")
                }
            }
            Spacer(minLength: 4)
            acciones()
        }
    }
}

struct HorizontePantalla<Contenido: View>: View {
    @Environment(\.horizonte) private var paleta
    var alturaPaisaje: CGFloat = 136
    var sutil = false
    var margenSuperior: CGFloat = 12
    var alturaContenido: Binding<CGFloat>? = nil
    @ViewBuilder var contenido: () -> Contenido

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 18, content: contenido)
                .padding(.horizontal, 18)
                .padding(.top, margenSuperior)
                .padding(.bottom, 28)
                .background {
                    if let alturaContenido {
                        Color.clear.onGeometryChange(for: CGFloat.self) { geo in
                            geo.size.height.rounded(.up)
                        } action: { altura in
                            alturaContenido.wrappedValue = altura
                        }
                    }
                }
        }
        .background {
            HorizontePaisajeView(modo: sutil ? .sutil(altura: alturaPaisaje) : .encabezado(altura: alturaPaisaje))
        }
        .scrollDismissesKeyboard(.interactively)
    }
}

struct HorizontePanel<Accesorios: View, Contenido: View>: View {
    @Environment(\.horizonte) private var paleta
    @Environment(\.dismiss) private var cerrar
    let titulo: LocalizedStringKey?
    var conPaisaje = false
    var alturaContenido: Binding<CGFloat>? = nil
    var margenSuperior: CGFloat = 18
    var margenInferior: CGFloat = 24
    var muestraCerrar = true
    var muestraFondo = true
    var separacion: CGFloat = 16
    @ViewBuilder var accesorios: () -> Accesorios
    @ViewBuilder var contenido: () -> Contenido

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: separacion) {
                if let titulo {
                    HStack(alignment: .center, spacing: 10) {
                        Text(titulo)
                            .font(HorizonteTipografia.titulo(.title2, peso: .bold))
                            .foregroundStyle(paleta.texto)
                            .accessibilityAddTraits(.isHeader)
                        Spacer(minLength: 4)
                        accesorios()
                        if muestraCerrar {
                            IconoBotonHorizonte(titulo: "Cerrar", icono: "xmark", accion: { cerrar() })
                        }
                    }
                }
                contenido()
            }
            .padding(.horizontal, 18)
            .padding(.top, margenSuperior)
            .padding(.bottom, margenInferior)
            .background {
                if let alturaContenido {
                    Color.clear.onGeometryChange(for: CGFloat.self) { geo in
                        geo.size.height.rounded(.up)
                    } action: { altura in
                        alturaContenido.wrappedValue = altura
                    }
                }
            }
        }
        .entradaPanelMovimiento()
        .background {
            if muestraFondo {
                HorizonteFondoPintura(
                    paleta: paleta,
                    opacidadTextura: conPaisaje ? paleta.opacidadTexturaHoja : paleta.opacidadTexturaHoja * 0.72
                )
            }
        }
        .foregroundStyle(paleta.texto)
        .tint(paleta.acento)
        .presentationBackground(paleta.fondo)
    }
}

extension HorizontePanel where Accesorios == EmptyView {
    init(
        titulo: LocalizedStringKey?,
        conPaisaje: Bool = false,
        alturaContenido: Binding<CGFloat>? = nil,
        margenSuperior: CGFloat = 18,
        margenInferior: CGFloat = 24,
        @ViewBuilder contenido: @escaping () -> Contenido
    ) {
        self.init(
            titulo: titulo,
            conPaisaje: conPaisaje,
            alturaContenido: alturaContenido,
            margenSuperior: margenSuperior,
            margenInferior: margenInferior,
            accesorios: { EmptyView() },
            contenido: contenido
        )
    }
}

struct HorizonteEtiquetaSeccion: View {
    @ScaledMetric(relativeTo: .caption2) private var tamanoBase: CGFloat = 11
    var escalaTexto: CGFloat = 1
    @Environment(\.horizonte) private var paleta
    let titulo: LocalizedStringKey
    var tono: TonoHorizonte? = nil

    var body: some View {
        if let colorTono = tono?.color(en: paleta) {
            let fondoPastilla = paleta.oscura ? Color(hex: 0x14193D).opacity(0.94) : Color(hex: 0xFFFBF7).opacity(0.95)
            HStack(spacing: 6) {
                Circle()
                    .fill(colorTono)
                    .frame(width: 6, height: 6)
                    .accessibilityHidden(true)
                Text(titulo)
                    .font(.system(size: tamanoBase * escalaTexto, weight: .bold))
                    .tracking(0.8)
                    .textCase(.uppercase)
                    .foregroundStyle(colorTono)
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(fondoPastilla, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .strokeBorder(colorTono.opacity(0.45), lineWidth: 0.9)
            }
            .accessibilityAddTraits(.isHeader)
        } else {
            Text(titulo)
                .font(.system(size: tamanoBase * escalaTexto, weight: .semibold))
                .tracking(0.8)
                .textCase(.uppercase)
                .foregroundStyle(paleta.secundario)
                .padding(.horizontal, 2)
                .accessibilityAddTraits(.isHeader)
        }
    }
}

struct HorizonteSeccion<Contenido: View>: View {
    @Environment(\.horizonte) private var paleta
    let titulo: LocalizedStringKey?
    var tono: TonoHorizonte? = nil
    var paddingInterno: CGFloat = 14
    var escalaTitulo: CGFloat = 1
    var rellenoVertical: CGFloat? = nil
    var borde: Color? = nil
    @ViewBuilder var contenido: () -> Contenido

    var body: some View {
        let colorTono = tono?.color(en: paleta)

        VStack(alignment: .leading, spacing: 7) {
            if let titulo {
                HorizonteEtiquetaSeccion(escalaTexto: escalaTitulo, titulo: titulo, tono: tono)
            }

            VStack(alignment: .leading, spacing: paddingInterno == 0 ? 0 : 12, content: contenido)
                .padding(.horizontal, paddingInterno)
                .padding(.vertical, rellenoVertical ?? paddingInterno)
                .frame(maxWidth: .infinity, alignment: .leading)
                .overlay(alignment: .top) {
                    if let colorTono {
                        Rectangle()
                            .fill(colorTono.opacity(0.65))
                            .frame(height: 2)
                            .accessibilityHidden(true)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .superficieHorizonte(radio: 10)
                .overlay {
                    if let borde {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .strokeBorder(borde, lineWidth: 1)
                            .allowsHitTesting(false)
                    }
                }
        }
    }
}

struct VacioHorizonte: View {
    @Environment(\.horizonte) private var paleta
    let icono: String
    let titulo: LocalizedStringKey
    let mensaje: LocalizedStringKey

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icono)
                .font(.title2.weight(.medium))
                .foregroundStyle(paleta.acento)
                .accessibilityHidden(true)
            Text(titulo)
                .font(HorizonteTipografia.titulo(.title3, peso: .bold))
                .foregroundStyle(paleta.texto)
            Text(mensaje)
                .font(.subheadline)
                .foregroundStyle(paleta.secundario)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .superficieHorizonte(radio: 10)
    }
}

struct ConfirmacionHorizonte: View {
    @Environment(\.horizonte) private var paleta
    @Environment(\.dismiss) private var cerrar
    let titulo: LocalizedStringKey
    let mensaje: LocalizedStringKey
    let accionTitulo: LocalizedStringKey
    let accion: () -> Void

    var body: some View {
        HorizontePanel(titulo: titulo) {
            Text(mensaje)
                .font(.body)
                .foregroundStyle(paleta.secundario)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 10) {
                Button("Cancelar") { cerrar() }
                    .buttonStyle(BotonHorizonte(estilo: .secundario))
                    .frame(maxWidth: .infinity)
                Button(accionTitulo, role: .destructive) {
                    accion()
                    cerrar()
                }
                .buttonStyle(BotonHorizonte(estilo: .destructivo))
                .frame(maxWidth: .infinity)
            }
        }
        .presentationDetents([.height(220), .medium])
        .presentationDragIndicator(.visible)
    }
}

struct InterruptorHorizonte: ToggleStyle {
    var tamanoTexto: CGFloat? = nil
    @Environment(\.horizonte) private var paleta

    func makeBody(configuration: Configuration) -> some View {
        Toggle(isOn: configuration.$isOn) {
            configuration.label
                .font(tamanoTexto.map { .system(size: $0, weight: .medium) } ?? .subheadline.weight(.medium))
                .foregroundStyle(paleta.texto)
        }
        .tint(paleta.acento)
    }
}
