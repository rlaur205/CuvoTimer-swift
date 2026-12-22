import SwiftUI

struct ConfiguracionCompetenciaView<Cabecera: View>: View {
    let diseno: DisenoApp
    let iniciar: (ConfiguracionCompetencia) async -> Bool
    @ViewBuilder let cabecera: () -> Cabecera

    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon
    private var estiloRetro: Bool { diseno == .retro }
    private var estiloHorizonte: Bool { diseno == .horizonte }
    private var estiloPlumon: Bool { diseno == .plumon }
    @Environment(\.locale) private var locale
    @FocusState private var campo: String?
    @State private var categoria = "3x3"
    @State private var cantidad = 3
    @State private var cortes: [String: String] = [:]
    @State private var mostrarError = false

    private var nombres: [String] { ConfiguracionCompetencia.nombresRondas(cantidad) }
    private var metas: [(indice: Int, clave: String)] {
        nombres.indices.map { ($0, claveCorte($0)) }
    }
    private var formato: FormatoCompetencia { .para(categoria: categoria) }
    private var movimiento = Movimiento()

    var body: some View {
        Group {
            switch diseno {
            case .retro:
                PantallaRetro {
                    cabecera()
                    SeccionRetro(titulo: "Categoría", color: paleta.lavanda) { selectorCategoria }
                    SeccionRetro(titulo: "Rondas", color: paleta.amarillo) { selectorRondas }
                    SeccionRetro(titulo: "Metas en segundos", color: paleta.menta) { campos }
                    error
                    iniciarBoton.buttonStyle(BotonRetro(relleno: paleta.lima))
                }
                .animarMovimiento(.estructura, valor: mostrarError)
            case .horizonte:
                HorizontePantalla(alturaPaisaje: 120, sutil: true) {
                    cabecera()
                    HorizonteSeccion(titulo: "Categoría") { selectorCategoria }
                    HorizonteSeccion(titulo: "Rondas") { selectorRondas }
                    HorizonteSeccion(titulo: "Metas en segundos") { campos }
                    error
                    iniciarBoton.buttonStyle(BotonHorizonte(estilo: .primario))
                }
            case .plumon:
                PlumonPantalla {
                    cabecera()
                    PlumonSeccion(titulo: "Categoría", semilla: 1101) { selectorCategoriaPlumon }
                    PlumonSeccion(titulo: "Rondas", semilla: 1111) { selectorRondasPlumon }
                    PlumonSeccion(titulo: "Metas en segundos", semilla: 1121) { camposPlumon }
                    if mostrarError {
                        HStack(spacing: 6) {
                            PlumonTacheForma(semilla: 1139, grosor: 1.8)
                                .fill(plumon.rojo)
                                .frame(width: 11, height: 11)
                                .accessibilityHidden(true)
                            Text("Escribe una meta positiva por ronda con hasta dos decimales.")
                                .font(PlumonTipografia.etiqueta(.footnote, peso: .semibold))
                                .foregroundStyle(plumon.rojo)
                        }
                    }
                    iniciarBoton.buttonStyle(BotonPlumon(color: plumon.azul, semilla: 1141))
                }
                .foregroundStyle(plumon.tinta)
                .tint(plumon.azul)
            case .terminal:
                PantallaConCabeceraDesplazable(cabecera: cabecera) {
                    VStack(spacing: 12) {
                        seccionTerminal("Categoría") { selectorCategoriaTerminal }
                        seccionTerminal("Rondas") { rondasTerminal }
                        seccionTerminal("Metas en segundos") { campos }
                        error
                        iniciarBoton
                            .font(TerminalFuente.negrita.font(13))
                            .frame(minHeight: 48)
                            .background(tema.acento)
                            .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
                }
            case .plano:
                PantallaConCabeceraDesplazable(cabecera: cabecera) {
                    VStack(spacing: 14) {
                        SeccionAjustes(titulo: "Categoría", acento: tema.paletaPlano.cian) { selectorCategoriaTerminal.padding(10) }
                        SeccionAjustes(titulo: "Rondas", acento: tema.paletaPlano.amarillo) { rondasTerminal.padding(10) }
                        SeccionAjustes(titulo: "Metas en segundos", acento: tema.paletaPlano.esmeralda) { campos.padding(10) }
                        error
                        iniciarBoton.buttonStyle(BotonPlano())
                    }
                    .padding(16)
                }
            case .ticket:
                PantallaConCabeceraDesplazable(cabecera: cabecera) {
                    VStack(spacing: 14) {
                        SeccionAjustes(titulo: "Categoría", acento: tema.acento, tintaDiario: .cobalto) { selectorCategoriaTerminal.padding(10) }
                        SeccionAjustes(titulo: "Rondas", acento: tema.acento, tintaDiario: .ocre) { rondasTerminal.padding(10) }
                        SeccionAjustes(titulo: "Metas en segundos", acento: tema.acento, tintaDiario: .esmeralda) { campos.padding(10) }
                        error
                        iniciarBoton.buttonStyle(BotonTicket())
                    }
                    .padding(16)
                }
            case .arcade:
                PantallaConCabeceraDesplazable(cabecera: cabecera) {
                    VStack(spacing: 12) {
                        seccionArcade("Categoría", tinta: .cian) { selectorCategoriaTerminal }
                        seccionArcade("Rondas", tinta: .amarillo) { rondasArcade }
                        seccionArcade("Metas en segundos", tinta: .verde) { campos }
                        error
                        iniciarBoton.buttonStyle(BotonArcade(tinta: .amarillo, anchoCompleto: true))
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
                }
                .scrollIndicators(.hidden)
            case .diario:
                PantallaConCabeceraDesplazable(cabecera: cabecera) {
                    VStack(spacing: 12) {
                        seccionDiario("Categoría", tinta: .cobalto) { selectorCategoriaTerminal }
                        seccionDiario("Rondas", tinta: .ocre) { rondasDiario }
                        seccionDiario("Metas en segundos", tinta: .esmeralda) { campos }
                        error
                        iniciarBoton.buttonStyle(BotonDiario(tinta: .bermellon, relleno: true, anchoCompleto: true))
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
                }
                .scrollIndicators(.hidden)
            case .clasico:
                Form {
                    cabecera().filaCabeceraDesplazable()
                    Section("Categoría") { selectorCategoria.filaTema(tema) }
                    Section("Rondas") { selectorRondas.filaTema(tema) }
                    Section("Metas en segundos") { campos.filaTema(tema) }
                    if mostrarError {
                        Section { error.filaTema(tema) }
                    }
                    Section { iniciarBoton.accionPrincipal().filaTema(tema) }
                }
                .scrollContentBackground(.hidden)
                .background(tema.fondo)
            }
        }
        .animarMovimiento(.estructura, valor: cantidad, habilitado: diseno != .clasico)
        .animarMovimiento(.estructura, valor: mostrarError, habilitado: diseno != .clasico && diseno != .retro)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                if let campo, let indice = metas.firstIndex(where: { $0.clave == campo }), indice + 1 < metas.count {
                    Button("Siguiente") { self.campo = metas[indice + 1].clave }
                } else {
                    Button("Listo") { campo = nil }
                }
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .onChange(of: cantidad) {
            if let campo, !metas.contains(where: { $0.clave == campo }) { self.campo = nil }
        }
    }

    private func seccionTerminal<Contenido: View>(_ titulo: LocalizedStringKey, @ViewBuilder contenido: () -> Contenido) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            EncabezadoPanelTerminal(titulo: titulo, acento: tema.paletaTerminal.oro)
            VStack(alignment: .leading, spacing: 7, content: contenido)
                .padding(12)
        }
        .panelTerminal(tema.paletaTerminal)
    }

    private func seccionArcade<Contenido: View>(_ titulo: LocalizedStringKey, tinta: PaletaArcade.Tinta,
                                                @ViewBuilder contenido: () -> Contenido) -> some View {
        VStack(spacing: 8) {
            SelloArcade(titulo: titulo, tinta: tinta)
            VStack(alignment: .leading, spacing: 5, content: contenido)
                .padding(12)
                .panelDiarioOArcade(tema, profundo: true)
        }
    }

    private var rondasArcade: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 4) {
                ForEach(1...4, id: \.self) { numero in
                    Button("\(numero)") { cantidad = numero }
                        .buttonStyle(BotonArcade(tinta: .amarillo, relleno: cantidad == numero, anchoCompleto: true))
                        .accessibilityAddTraits(cantidad == numero ? .isSelected : [])
                }
            }
            .accessibilityIdentifier("competencia-rondas")
            Text(nombres.map { String(localized: String.LocalizationValue($0), locale: locale) }.joined(separator: " · "))
                .font(TerminalFuente.media.font(12))
                .foregroundStyle(tema.paletaArcade.secundario)
                .sustituirContenido(alCambiar: cantidad)
        }
    }

    private func seccionDiario<Contenido: View>(_ titulo: LocalizedStringKey, tinta: PaletaDiario.Tinta,
                                                @ViewBuilder contenido: () -> Contenido) -> some View {
        VStack(spacing: 8) {
            EncabezadoSeccionDiario(titulo: titulo, tinta: tinta)
            VStack(alignment: .leading, spacing: 5, content: contenido)
                .padding(12)
                .recorteDiario(tema.paletaDiario, radio: 8)
        }
    }

    private var rondasDiario: some View {
        let paleta = tema.paletaDiario
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 2) {
                ForEach(1...4, id: \.self) { numero in
                    Button { cantidad = numero } label: {
                        Text("\(numero)").font(FuenteDiario.negrita.font(15))
                            .foregroundStyle(cantidad == numero ? paleta.sobre(.bermellon) : paleta.texto)
                            .frame(maxWidth: .infinity, minHeight: 39)
                            .background(cantidad == numero ? paleta.acento(.bermellon) : paleta.superficie, in: RoundedRectangle(cornerRadius: 5))
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(cantidad == numero ? .isSelected : [])
                }
            }
            .padding(3)
            .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(paleta.borde) }
            .accessibilityIdentifier("competencia-rondas")
            Text(nombres.map { String(localized: String.LocalizationValue($0), locale: locale) }.joined(separator: " · "))
                .font(.system(size: 12))
                .foregroundStyle(paleta.secundario)
                .sustituirContenido(alCambiar: cantidad)
        }
    }

    private var rondasTerminal: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 0) {
                ForEach(1...4, id: \.self) { numero in
                    let activa = cantidad == numero
                    Button { cantidad = numero } label: {
                        Text("\(numero)")
                            .font(TerminalFuente.negrita.font(14))
                            .foregroundStyle(activa ? tema.acento : tema.paletaTerminal.secundario)
                            .frame(maxWidth: .infinity, minHeight: 37)
                            .background(activa ? tema.fondo : tema.superficie)
                            .overlay { Rectangle().strokeBorder(tema.paletaTerminal.divisor, lineWidth: 1) }
                            .overlay(alignment: .top) {
                                if activa { tema.acento.frame(height: 1) }
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(activa ? .isSelected : [])
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Cantidad de rondas")
            .accessibilityIdentifier("competencia-rondas")
            Text(nombres.map { String(localized: String.LocalizationValue($0), locale: locale) }.joined(separator: " · "))
                .font(TerminalFuente.media.font(11, relativa: .caption))
                .foregroundStyle(tema.paletaTerminal.secundario)
                .sustituirContenido(alCambiar: cantidad)
        }
    }

    private var selectorCategoriaTerminal: some View {
        VStack(spacing: 4) {
            HStack {
                Text("Categoría")
                Spacer(minLength: 8)
                Menu {
                    ForEach(ConfiguracionCompetencia.categorias, id: \.self) { opcion in
                        Button(opcion) { categoria = opcion }
                    }
                } label: {
                    HStack(spacing: 6) {
                        Text(categoria)
                        Image(systemName: "arrowtriangle.down.fill")
                            .font(.system(size: 8))
                            .accessibilityHidden(true)
                    }
                    .foregroundStyle(tema.acento)
                    .padding(.horizontal, 8)
                    .frame(minHeight: 30)
                }
                .accessibilityIdentifier("competencia-categoria")
            }
            LabeledContent("Formato", value: formato.rawValue)
                .foregroundStyle(tema.texto)
        }
        .font(diseno == .diario ? .system(size: 16) : TerminalFuente.media.font(16))
        .padding(.horizontal, 8)
    }

    private var selectorCategoria: some View {
        VStack(alignment: .leading, spacing: 6) {
            Picker("Categoría", selection: $categoria) {
                ForEach(ConfiguracionCompetencia.categorias, id: \.self) { Text($0).tag($0) }
            }
            .accessibilityIdentifier("competencia-categoria")
            LabeledContent("Formato", value: formato.rawValue)
                .font(.subheadline)
        }
    }

    private var selectorRondas: some View {
        VStack(alignment: .leading, spacing: 8) {
            Picker("Cantidad de rondas", selection: $cantidad) {
                ForEach(1...4, id: \.self) { numero in Text("\(numero)").tag(numero) }
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("competencia-rondas")
            Text(nombres.map { String(localized: String.LocalizationValue($0), locale: locale) }.joined(separator: " · "))
                .font(.footnote)
                .foregroundStyle(estiloRetro ? paleta.secundario : (estiloHorizonte ? horizonte.secundario : tema.texto.opacity(0.65)))
                .sustituirContenido(alCambiar: cantidad, habilitado: diseno != .clasico)
        }
    }

    private var campos: some View {
        ForEach(metas, id: \.clave) { indice, clave in
            let titulo = tituloCorte(indice)
            let entrada = bindingCorte(indice)
            HStack(spacing: 12) {
                Text(titulo)
                    .font(diseno == .terminal ? TerminalFuente.media.font(16) : .body)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                TextField(diseno == .diario || diseno == .arcade ? "0.00" : ConfiguracionCompetencia.texto(0, locale: locale), text: entrada)
                    .keyboardType(.decimalPad)
                    .font(diseno == .terminal ? TerminalFuente.media.font(16) : .body)
                    .multilineTextAlignment(.trailing)
                    .monospacedDigit()
                    .padding(.trailing, diseno == .terminal || diseno == .diario ? 8 : 0)
                    .frame(width: diseno == .diario || diseno == .arcade ? 110 : 88, height: diseno == .diario || diseno == .arcade ? 44 : diseno == .terminal ? 40 : nil)
                    .background(diseno == .terminal || diseno == .diario ? tema.fondo : .clear, in: RoundedRectangle(cornerRadius: diseno == .diario ? 6 : 0))
                    .overlay {
                        if diseno == .arcade { Rectangle().strokeBorder(tema.linea, lineWidth: 1.2) }
                        else if diseno == .diario { RoundedRectangle(cornerRadius: 6).strokeBorder(tema.linea.opacity(0.65), lineWidth: 1.2) }
                        else if diseno == .terminal { Rectangle().strokeBorder(tema.linea, lineWidth: 1) }
                    }
                    .focused($campo, equals: clave)
                    .accessibilityLabel(titulo)
                    .accessibilityIdentifier("competencia-corte-\(indice)")
            }
            .transition(movimiento.transicion(RespuestaMovimiento.elemento))
        }
    }

    @ViewBuilder
    private var error: some View {
        if mostrarError {
            Text("Escribe una meta positiva por ronda con hasta dos decimales.")
                .font(.footnote)
                .foregroundStyle(Color("DestructiveColor"))
        }
    }

    private var iniciarBoton: some View {
        Button {
            campo = nil
            let valores = nombres.indices.compactMap {
                ConfiguracionCompetencia.corte(desde: cortes[claveCorte($0), default: ""], locale: locale)
            }
            guard valores.count == cantidad,
                  let configuracion = ConfiguracionCompetencia(categoria: categoria, cortes: valores) else {
                mostrarError = true
                return
            }
            mostrarError = false
            Task { _ = await iniciar(configuracion) }
        } label: {
            if diseno == .diario || diseno == .arcade {
                Text("Iniciar competencia").textCase(.uppercase).tracking(0.8)
            } else if diseno == .terminal {
                Text("Iniciar competencia")
                    .textCase(.uppercase)
                    .tracking(0.8)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .foregroundStyle(tema.textoSobreAcento)
                    .contentShape(Rectangle())
            } else {
                Label("Iniciar competencia", systemImage: "play.fill")
                    .frame(maxWidth: .infinity)
                    .foregroundStyle(estiloRetro ? paleta.tinta : (estiloHorizonte ? horizonte.textoSobreAcento : (estiloPlumon ? plumon.azul : tema.textoSobreAcento)))
            }
        }
        .accessibilityIdentifier("competencia-iniciar")
    }

    // MARK: - Vistas Plumón

    private var selectorCategoriaPlumon: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Text("Categoría")
                    .font(PlumonTipografia.etiqueta(.subheadline, peso: .semibold))
                Spacer(minLength: 8)
                Picker("Categoría", selection: $categoria) {
                    ForEach(ConfiguracionCompetencia.categorias, id: \.self) { Text($0).tag($0) }
                }
                .labelsHidden()
                .tint(plumon.azul)
                .accessibilityIdentifier("competencia-categoria")
            }
            .frame(minHeight: 36)

            PlumonDivisorTrazo(semilla: 1103, grosor: 2.0, corto: false)

            HStack(spacing: 10) {
                Text("Formato")
                    .font(PlumonTipografia.etiqueta(.subheadline, peso: .semibold))
                Spacer(minLength: 8)
                VStack(spacing: 2) {
                    Text(formato.rawValue)
                        .font(PlumonTipografia.cifra(.subheadline, peso: .bold))
                        .foregroundStyle(plumon.tinta)
                    PlumonSubrayadoForma(semilla: 1105, grosor: 2.2)
                        .fill(plumon.azul)
                        .frame(width: 30, height: 3)
                        .accessibilityHidden(true)
                }
            }
            .frame(minHeight: 32)
            .accessibilityElement(children: .combine)
        }
    }

    private var selectorRondasPlumon: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                ForEach(1...4, id: \.self) { numero in
                    let activo = cantidad == numero
                    Button {
                        cantidad = numero
                    } label: {
                        VStack(spacing: 2) {
                            Text("\(numero)")
                                .font(PlumonTipografia.cifra(.subheadline, peso: activo ? .heavy : .semibold))
                                .monospacedDigit()
                                .foregroundStyle(activo ? plumon.azul : plumon.tinta)
                            if activo {
                                PlumonSubrayadoForma(semilla: 1110 &+ numero, grosor: 2.0)
                                    .fill(plumon.azul)
                                    .frame(width: 18, height: 3)
                                    .accessibilityHidden(true)
                            }
                        }
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(plumon.fondo, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                        .overlay {
                            PlumonCajaForma(
                                semilla: 1112 &+ numero * 19,
                                grosor: activo ? 2.8 : 1.9,
                                radio: 11,
                                irregularidad: 1.9
                            )
                            .fill(activo ? plumon.azul : plumon.trazoMedio)
                            .allowsHitTesting(false)
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(numero)")
                    .accessibilityAddTraits(activo ? .isSelected : [])
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("competencia-rondas")

            PlumonDivisorTrazo(semilla: 1119, grosor: 2.0, corto: false)

            Text(nombres.map { String(localized: String.LocalizationValue($0), locale: locale) }.joined(separator: " · "))
                .font(PlumonTipografia.etiqueta(.footnote, peso: .medium))
                .foregroundStyle(plumon.secundario)
                .fixedSize(horizontal: false, vertical: true)
                .sustituirContenido(alCambiar: cantidad)
        }
    }

    private var camposPlumon: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(metas, id: \.clave) { indice, clave in
                if indice > 0 {
                    PlumonDivisorTrazo(semilla: 1123 &+ indice * 19, grosor: 2.0, corto: false)
                }
                let titulo = tituloCorte(indice)
                let entrada = bindingCorte(indice)
                let enfocado = campo == clave
                HStack(spacing: 12) {
                    Text(titulo)
                        .font(PlumonTipografia.etiqueta(.subheadline, peso: .semibold))
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 8)
                    HStack(spacing: 5) {
                        TextField(ConfiguracionCompetencia.texto(0, locale: locale), text: entrada)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .monospacedDigit()
                            .font(PlumonTipografia.cifra(.subheadline, peso: .bold))
                            .foregroundStyle(plumon.tinta)
                            .tint(plumon.azul)
                            .padding(.horizontal, 10)
                            .frame(width: 96, height: 42)
                            .background(plumon.fondo, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                            .overlay {
                                PlumonCajaForma(
                                    semilla: 1130 &+ indice * 23,
                                    grosor: enfocado ? 2.8 : 2.0,
                                    radio: 11,
                                    irregularidad: 1.9
                                )
                                .fill(enfocado ? plumon.azul : plumon.trazoMedio)
                                .allowsHitTesting(false)
                            }
                            .focused($campo, equals: clave)
                            .accessibilityLabel(titulo)
                            .accessibilityIdentifier("competencia-corte-\(indice)")

                        Text("s")
                            .font(PlumonTipografia.etiqueta(.caption, peso: .semibold))
                            .foregroundStyle(plumon.secundario)
                    }
                }
                .frame(minHeight: 44)
                .transition(movimiento.transicion(RespuestaMovimiento.elemento))
            }
        }
    }

    private func claveCorte(_ indice: Int) -> String {
        indice + 1 < cantidad ? nombres[indice + 1] : ""
    }

    private func tituloCorte(_ indice: Int) -> LocalizedStringKey {
        guard indice + 1 < cantidad else { return "Para ganar la final" }
        switch nombres[indice + 1] {
        case "Segunda ronda": return "Para pasar a la segunda ronda"
        case "Semifinal": return "Para pasar a la semifinal"
        default: return "Para pasar a la final"
        }
    }

    private func bindingCorte(_ indice: Int) -> Binding<String> {
        let clave = claveCorte(indice)
        return Binding(
            get: { cortes[clave, default: ""] },
            set: {
                cortes[clave] = $0
                mostrarError = false
            }
        )
    }
}
