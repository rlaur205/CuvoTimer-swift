import SwiftUI

struct SelectorDiseno: View {
    @Binding var diseno: DisenoApp
    let esquemaClasico: ColorScheme
    let esquemaRetro: ColorScheme
    let esquemaHorizonte: ColorScheme
    let esquemaPlumon: ColorScheme
    let texto: Color
    let linea: Color
    let seleccion: Color
    var escalaTexto: CGFloat = 1

    @ScaledMetric(relativeTo: .subheadline) private var tituloTamano: CGFloat = 15
    @ScaledMetric(relativeTo: .caption) private var nombreTamano: CGFloat = 11.5
    @ScaledMetric(relativeTo: .caption) private var anchoMinimo: CGFloat = 88
    @State private var columnasPorAncho = 3

    @AppStorage(AparienciaDiseno.claveVariantePlano) private var variantePlano: VarianteHorizonte = .sistema
    @AppStorage(AparienciaDiseno.claveVarianteTicket) private var varianteTicket: VarianteHorizonte = .sistema
    @AppStorage(AparienciaDiseno.claveVarianteArcade) private var varianteArcade: VarianteHorizonte = .sistema
    @AppStorage(AparienciaDiseno.claveVarianteDiario) private var varianteDiario: VarianteHorizonte = .sistema
    @AppStorage(AparienciaDiseno.claveVarianteTerminal) private var varianteTerminal: VarianteHorizonte = .sistema
    @Environment(\.dynamicTypeSize) private var tamanoTexto
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.temaApp) private var temaApp
    @Environment(\.retro) private var retro
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon

    private enum Miniatura: String, CaseIterable, Identifiable {
        case clasico, retro, horizonte
        case plumon, diario, ticket
        case arcade, plano, terminal

        var id: String { rawValue }
        var diseno: DisenoApp? { DisenoApp(rawValue: rawValue) }
        var nombre: LocalizedStringKey { diseno?.nombre ?? LocalizedStringKey(rawValue.capitalized) }
        var nombreTerminal: Text {
            switch self {
            case .horizonte: Text(verbatim: "Horizonte")
            case .plumon: Text(verbatim: "Plumón")
            default: Text(nombre)
            }
        }
    }

    private var columnas: Int {
        tamanoTexto.isAccessibilitySize ? 1 : columnasPorAncho
    }

    private func columnas(para ancho: CGFloat) -> Int {
        if ancho >= 3 * anchoMinimo + 14 { return 3 }
        return ancho >= 2 * anchoMinimo + 7 ? 2 : 1
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text("Diseño de la app")
                .font(diseno == .plano ? FuentePlano.titulo(15) : diseno == .terminal ? TerminalFuente.seminegrita.font(15) : .system(size: tituloTamano * escalaTexto, weight: diseno == .retro ? .heavy : .semibold))
                .accessibilityAddTraits(.isHeader)

            cuadricula
        }
        .onGeometryChange(for: Int.self) { espacio in
            columnas(para: espacio.size.width)
        } action: { nuevas in
            if nuevas != columnasPorAncho { columnasPorAncho = nuevas }
        }
        .foregroundStyle(texto)
    }

    private var cuadricula: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 7), count: columnas), spacing: 10) {
            ForEach(Miniatura.allCases) { opcion in
                tarjeta(opcion, compacta: columnas == 3)
            }
        }
    }

    private func esquema(de opcion: Miniatura) -> ColorScheme {
        switch opcion {
        case .clasico: diseno == .diario ? .light : esquemaClasico
        case .retro: esquemaRetro
        case .horizonte: esquemaHorizonte
        case .plumon: esquemaPlumon
        case .terminal: diseno == .diario ? .light : varianteTerminal.colorScheme ?? colorScheme
        case .diario: varianteDiario.colorScheme ?? colorScheme
        case .arcade: varianteArcade.colorScheme ?? colorScheme
        case .ticket: varianteTicket.colorScheme ?? colorScheme
        case .plano: variantePlano.colorScheme ?? colorScheme
        }
    }

    private func superficie(activa: Bool) -> Color {
        switch diseno {
        case .clasico: temaApp.superficie
        case .retro:
            activa ? (retro.oscura ? Color(red: 35 / 255, green: 41 / 255, blue: 25 / 255)
                                  : Color(red: 243 / 255, green: 239 / 255, blue: 224 / 255)) : retro.papel
        case .horizonte: horizonte.superficie
        case .plumon: plumon.superficie
        case .diario, .arcade, .ticket, .plano: temaApp.superficie
        case .terminal: activa ? temaApp.paletaTerminal.elevada : temaApp.superficie
        }
    }

    private func tarjeta(_ opcion: Miniatura, compacta: Bool) -> some View {
        let disponible = opcion.diseno != nil
        let activa = opcion.diseno == diseno
        let forma = RoundedRectangle(cornerRadius: diseno == .terminal || diseno == .arcade ? 0 : diseno == .diario ? 6 : (compacta ? 12 : 14))
        let nombreImagen = "Diseno-\(opcion.rawValue)"
        let rasgos = UITraitCollection(userInterfaceStyle: esquema(de: opcion) == .dark ? .dark : .light)
        let recurso = UIImage(named: nombreImagen, in: .main, compatibleWith: rasgos)
        let miniatura = diseno == .plano ? recurso.flatMap { $0.imageAsset?.image(with: rasgos) } ?? recurso : recurso

        return Button {
            if let nuevoDiseno = opcion.diseno { diseno = nuevoDiseno }
        } label: {
            VStack(spacing: 0) {
                if let miniatura {
                    Image(uiImage: miniatura)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(maxWidth: .infinity)
                        .padding(compacta ? 4 : 5)
                        .accessibilityHidden(true)
                }
                HStack(spacing: 4) {
                    (diseno == .terminal ? opcion.nombreTerminal : Text(opcion.nombre))
                        .font(diseno == .terminal ? TerminalFuente.seminegrita.font(nombreTamano) : .system(size: (nombreTamano + (compacta ? 0 : 2.5)) * escalaTexto,
                                      weight: activa || diseno == .retro ? .heavy : .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    indicador(activo: activa, compacta: compacta)
                }
                .opacity(disponible || diseno == .diario || diseno == .arcade ? 1 : 0.58)
                .padding(.horizontal, compacta ? 7 : 10)
                .padding(.vertical, compacta ? 7 : 9)
            }
            .background(superficie(activa: activa), in: forma)
            .overlay {
                forma.strokeBorder(activa ? seleccion : linea.opacity(disponible ? 0.75 : 0.45),
                                   lineWidth: activa ? 2.2 : 1.1)
            }
            .contentShape(forma)
        }
        .buttonStyle(TarjetaDisenoButtonStyle(usaMovimientoRetro: diseno == .retro))
        .disabled(!disponible)
        .accessibilityLabel(diseno == .terminal ? opcion.nombreTerminal : Text(opcion.nombre))
        .accessibilityValue(disponible ? Text("") : Text("Próximamente"))
        .accessibilityAddTraits(activa ? .isSelected : [])
        .accessibilityIdentifier("diseno-\(opcion.rawValue)")
    }

    private func indicador(activo: Bool, compacta: Bool) -> some View {
        let tamano: CGFloat = compacta ? 16 : 20
        return ZStack {
            if activo {
                RoundedRectangle(cornerRadius: diseno == .terminal ? 0 : tamano / 2).fill(seleccion)
                if diseno == .terminal {
                    GlifoTerminal(sistema: "checkmark", tamano: compacta ? 10 : 12)
                        .foregroundStyle(temaApp.textoSobreAcento)
                } else {
                    Image(systemName: "checkmark")
                        .font(.system(size: compacta ? 10 : 12, weight: .semibold))
                        .foregroundStyle(esquema(de: Miniatura(rawValue: diseno.rawValue) ?? .clasico) == .dark ? .black : .white)
                }
            } else {
                RoundedRectangle(cornerRadius: diseno == .terminal ? 0 : tamano / 2).strokeBorder(texto.opacity(0.28), lineWidth: compacta ? 1.3 : 1.6)
            }
        }
        .frame(width: tamano, height: tamano)
        .accessibilityHidden(true)
    }
}

private struct TarjetaDisenoButtonStyle: ButtonStyle {
    let usaMovimientoRetro: Bool
    private var movimiento = Movimiento()
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento

    func makeBody(configuration: Configuration) -> some View {
        let puedeAnimar = !reducirMovimiento && (!movimiento.habilitado || movimiento.activo)
        let presion = configuration.isPressed && puedeAnimar
        let ritmo: RitmoMovimiento = presion ? .pulsacion : .liberacion
        let original: Animation? = puedeAnimar ? .easeOut(duration: 0.15) : nil
        return configuration.label
            .scaleEffect(presion ? 0.96 : 1)
            .animation(usaMovimientoRetro ? movimiento.animacion(ritmo, alternativa: original) : original, value: presion)
    }
}
