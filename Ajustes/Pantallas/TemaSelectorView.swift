import SwiftUI

struct TemaSelectorView: View {
    @ScaledMetric(relativeTo: .footnote) private var textoPlumon: CGFloat = 14.95
    var diseno: DisenoApp = .clasico
    var seleccionSala: Binding<TemaApp?>? = nil
    var seleccionPersonalizada: Binding<TemaApp?>? = nil
    var temaHeredado: TemaApp? = nil
    var seleccionHorizonte: Binding<VarianteHorizonte>? = nil
    var seleccionPlumon: Binding<VariantePlumon>? = nil
    @AppStorage("temaApp") private var temaElegido: TemaApp = .claro
    @AppStorage("temaDelSistema") private var temaDelSistema = true
    @AppStorage(AparienciaRetro.claveOscura) private var retroOscuro = false
    @AppStorage(AparienciaDiseno.claveRetroSistema) private var retroDelSistema = true
    @AppStorage(AparienciaDiseno.claveVarianteHorizonte) private var varianteHorizonte: VarianteHorizonte = .sistema
    @AppStorage(AparienciaDiseno.claveVariantePlumon) private var variantePlumon: VariantePlumon = .sistema
    @AppStorage(AparienciaDiseno.claveVarianteTerminal) private var varianteTerminal: VarianteHorizonte = .sistema
    @Environment(\.temaApp) private var temaApp
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var tamanoTexto

    private var temaSeleccionado: TemaApp? {
        if let seleccion = seleccionPersonalizada ?? seleccionSala { return seleccion.wrappedValue }
        switch diseno {
        case .clasico, .diario, .arcade, .ticket, .plano:
            return temaDelSistema ? nil : temaElegido
        case .retro:
            return retroDelSistema ? nil : (retroOscuro ? .oscuro : .claro)
        case .horizonte:
            switch seleccionHorizonte?.wrappedValue ?? varianteHorizonte {
            case .sistema: return nil
            case .claro: return .claro
            case .oscuro: return .oscuro
            }
        case .terminal:
            return varianteTerminal.colorScheme.map { $0 == .dark ? .terminalOscuro : .terminalClaro }
        case .plumon:
            switch seleccionPlumon?.wrappedValue ?? variantePlumon {
            case .sistema: return nil
            case .claro: return .claro
            case .oscuro: return .oscuro
            }
        }
    }

    private var temaVisible: TemaApp {
        if let tema = temaSeleccionado ?? temaHeredado { return tema }
        switch diseno {
        case .clasico, .diario, .arcade, .ticket, .plano: return temaApp
        case .retro: return paleta.oscura ? .oscuro : .claro
        case .horizonte: return colorScheme == .dark ? .oscuro : .claro
        case .terminal: return colorScheme == .dark ? .terminalOscuro : .terminalClaro
        case .plumon: return colorScheme == .dark ? .oscuro : .claro
        }
    }

    private var fondoSelector: Color {
        switch diseno {
        case .clasico, .diario, .arcade, .ticket, .plano: temaVisible.superficie
        case .retro: PaletaRetro(oscura: temaVisible == .oscuro).papel
        case .horizonte: PaletaHorizonte(oscura: temaVisible == .oscuro).fondo
        case .plumon: PaletaPlumon(oscura: temaVisible == .oscuro).fondo
        case .terminal: temaVisible.fondo
        }
    }

    private var acentoSelector: Color {
        switch diseno {
        case .clasico, .diario, .arcade, .ticket, .plano: temaVisible.acento
        case .retro: PaletaRetro(oscura: temaVisible == .oscuro).tinta
        case .horizonte: PaletaHorizonte(oscura: temaVisible == .oscuro).acento
        case .plumon: PaletaPlumon(oscura: temaVisible == .oscuro).azul
        case .terminal: temaVisible.acento
        }
    }

    var body: some View {
        NavigationStack {
            PantallaConCabeceraDesplazable {
                CabeceraNativaDesplazable(titulo: Text(seleccionSala == nil ? "Tema de la app" : "Tema de la sala")) {
                    BotonCabeceraClasica(titulo: "Listo", icono: "checkmark") { dismiss() }
                        .accessibilityIdentifier("cerrar-selector-tema")
                }
                .foregroundStyle(temaVisible.texto)
                .padding(.top, 18)
            } contenido: {
                if diseno == .terminal {
                    SelectorVarianteTerminal(variante: $varianteTerminal)
                        .padding(16)
                        .environment(\.temaApp, temaVisible)
                } else if diseno == .horizonte {
                    LazyVGrid(columns: columnas, spacing: 12) {
                        ForEach(VarianteHorizonte.allCases) { variante in
                            tarjetaHorizonte(variante)
                        }
                    }
                    .padding()
                } else if diseno == .plumon {
                    LazyVGrid(columns: columnas, spacing: 12) {
                        ForEach(VariantePlumon.allCases) { variante in
                            tarjetaPlumon(variante)
                        }
                    }
                    .padding()
                } else {
                    LazyVGrid(columns: columnas, spacing: 10) {
                        AjustesTarjetaTema(tema: temaHeredado, seleccionado: temaSeleccionado == nil,
                                          etiqueta: temaHeredado == nil ? nil : "Tema principal") {
                            elegirTema(nil)
                        }
                        ForEach(diseno == .retro ? [.claro, .oscuro] : TemaApp.temasClasicos) { tema in
                            AjustesTarjetaTema(
                                tema: tema,
                                seleccionado: temaSeleccionado == tema
                            ) {
                                elegirTema(tema)
                            }
                        }
                    }
                    .padding()
                }
            }
            .background(fondoSelector)
            .toolbar(.hidden, for: .navigationBar)
            .tint(acentoSelector)
        }
        .environment(\.temaApp, temaVisible)
        .environment(\.colorScheme, temaVisible.colorScheme)
        .environment(\.horizonte, PaletaHorizonte(oscura: temaVisible == .oscuro))
        .environment(\.plumon, PaletaPlumon(oscura: temaVisible == .oscuro))
        .preferredColorScheme(temaSeleccionado?.colorScheme)
        .presentationDetents(detentes)
        .presentationDragIndicator(.visible)
        .presentationBackground(fondoSelector)
    }

    private func elegirTema(_ opcion: TemaApp?) {
        if let seleccion = seleccionPersonalizada ?? seleccionSala {
            seleccion.wrappedValue = opcion
        } else if diseno == .retro {
            if let opcion { retroOscuro = opcion == .oscuro }
            retroDelSistema = opcion == nil
        } else {
            if let opcion { temaElegido = opcion }
            temaDelSistema = opcion == nil
        }
    }

    private func tarjetaHorizonte(_ variante: VarianteHorizonte) -> some View {
        let activa = (seleccionHorizonte?.wrappedValue ?? varianteHorizonte) == variante
        let paletaActiva = PaletaHorizonte(oscura: temaVisible == .oscuro)
        let forma = RoundedRectangle(cornerRadius: 14, style: .continuous)

        return Button {
            if let seleccionHorizonte { seleccionHorizonte.wrappedValue = variante }
            else { varianteHorizonte = variante }
        } label: {
            VStack(spacing: 8) {
                Group {
                    switch variante {
                    case .claro:
                        HorizontePaisajeView(modo: .miniatura, oscuraOverride: false)
                    case .oscuro:
                        HorizontePaisajeView(modo: .miniatura, oscuraOverride: true)
                    case .sistema:
                        HorizontePaisajeView(modo: .miniatura, oscuraOverride: false)
                            .overlay {
                                HorizontePaisajeView(modo: .miniatura, oscuraOverride: true)
                                    .mask { MitadDiagonalHorizonte() }
                            }
                    }
                }
                .frame(height: 76)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(activa ? paletaActiva.acento : paletaActiva.borde, lineWidth: activa ? 2 : 1)
                }

                HStack(spacing: 4) {
                    Text(variante.nombre)
                        .font(.footnote.weight(activa ? .bold : .medium))
                        .foregroundStyle(paletaActiva.texto)
                    if activa {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.caption)
                            .foregroundStyle(paletaActiva.acento)
                    }
                }
            }
            .padding(6)
            .background(activa ? paletaActiva.acento.opacity(0.10) : .clear, in: forma)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(activa ? .isSelected : [])
        .accessibilityIdentifier("tema-\(variante.rawValue)")
    }

    private func tarjetaPlumon(_ variante: VariantePlumon) -> some View {
        let activa = (seleccionPlumon?.wrappedValue ?? variantePlumon) == variante
        let paletaActiva = PaletaPlumon(oscura: temaVisible == .oscuro)
        let forma = RoundedRectangle(cornerRadius: 14, style: .continuous)

        return Button {
            if let seleccionPlumon { seleccionPlumon.wrappedValue = variante }
            else { variantePlumon = variante }
        } label: {
            VStack(spacing: 8) {
                Group {
                    switch variante {
                    case .claro:
                        miniaturaPlumon(oscura: false)
                    case .oscuro:
                        miniaturaPlumon(oscura: true)
                    case .sistema:
                        miniaturaPlumon(oscura: false)
                            .overlay {
                                miniaturaPlumon(oscura: true)
                                    .mask { MitadDiagonalHorizonte() }
                            }
                    }
                }
                .frame(height: 76)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay {
                    PlumonCajaForma(
                        semilla: 125 + variante.hashValue,
                        grosor: activa ? 2.6 : 1.8,
                        radio: 10,
                        irregularidad: 1.0
                    )
                    .fill(activa ? paletaActiva.azul : paletaActiva.trazoMedio)
                }

                HStack(spacing: 4) {
                    Text(variante.nombre)
                        .font(.system(size: textoPlumon, weight: activa ? .bold : .medium))
                        .foregroundStyle(activa ? paletaActiva.azul : paletaActiva.tinta)
                    if activa {
                        PlumonCheckForma(semilla: 131 + variante.hashValue, grosor: 2.2)
                            .fill(paletaActiva.verde)
                            .frame(width: 12, height: 12)
                    }
                }
            }
            .padding(6)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(activa ? .isSelected : [])
        .accessibilityIdentifier("tema-\(variante.rawValue)")
    }

    private func miniaturaPlumon(oscura: Bool) -> some View {
        let p = PaletaPlumon(oscura: oscura)
        return ZStack {
            p.fondo
            VStack(spacing: 6) {
                PlumonCajaForma(semilla: 121, grosor: 2.0, radio: 8, irregularidad: 1.0)
                    .fill(p.tinta)
                    .frame(height: 16)
                    .padding(.horizontal, 14)

                PlumonCirculoForma(semilla: 127, grosor: 1.8, vueltasExtra: 0.08)
                    .fill(p.verde)
                    .frame(width: 26, height: 14)

                PlumonCajaForma(semilla: 129, grosor: 1.8, radio: 7, irregularidad: 0.9)
                    .fill(p.tinta)
                    .frame(height: 12)
                    .padding(.horizontal, 16)
            }
        }
    }

    private var columnas: [GridItem] {
        Array(
            repeating: GridItem(.flexible(), spacing: 8),
            count: tamanoTexto.isAccessibilitySize ? 2 : (diseno == .clasico ? 4 : 3)
        )
    }

    private var detentes: Set<PresentationDetent> {
        if seleccionSala != nil || tamanoTexto.isAccessibilitySize { return [.large] }
        return [.height(diseno == .clasico ? 585 : 220), .large]
    }
}

#Preview {
    Color.clear
        .sheet(isPresented: .constant(true)) {
            TemaSelectorView()
        }
}

private struct MitadDiagonalHorizonte: Shape {
    func path(in rect: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: rect.minX + rect.width * 0.57, y: rect.minY))
            p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
            p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            p.addLine(to: CGPoint(x: rect.minX + rect.width * 0.43, y: rect.maxY))
            p.closeSubpath()
        }
    }
}
