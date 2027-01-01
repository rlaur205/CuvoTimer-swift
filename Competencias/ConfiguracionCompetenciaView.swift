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
                PantallaRetro(margenSuperior: 2, separacion: 14) {
                    cabecera()
                    SeccionRetro(titulo: "Categoría", color: paleta.lavanda, tituloDestacado: true, rellenoVertical: 11) { selectorCategoria }
                    SeccionRetro(titulo: "Rondas", color: paleta.amarillo, tituloDestacado: true, rellenoVertical: 11) { selectorRondas }
                    SeccionRetro(titulo: "Metas en segundos", color: paleta.menta, tituloDestacado: true, rellenoVertical: 11) { campos }
                    error
                    iniciarBoton.buttonStyle(BotonRetro(relleno: paleta.lima))
                }
                .animarMovimiento(.estructura, valor: mostrarError)
            case .horizonte:
                HorizontePantalla(alturaPaisaje: 120, sutil: true) {
                    cabecera()
                    HorizonteSeccion(titulo: "Categoría", borde: horizonte.borde.opacity(0.85)) { selectorCategoria }
                    HorizonteSeccion(titulo: "Rondas", borde: horizonte.borde.opacity(0.85)) { selectorRondas }
                    HorizonteSeccion(titulo: "Metas en segundos", borde: horizonte.borde.opacity(0.85)) { campos }
                    error
                    iniciarBoton.buttonStyle(BotonHorizonte(estilo: .primario))
                }
            case .plumon:
                PlumonPantalla(margenSuperior: 2, separacion: 14) {
                    cabecera()
                    PlumonSeccion(titulo: "Categoría", semilla: 1101, paddingInterno: 8, intensidadMarco: 0.6) { selectorCategoriaPlumon }
                    PlumonSeccion(titulo: "Rondas", semilla: 1111, paddingInterno: 8, intensidadMarco: 0.6) { selectorRondasPlumon }
                    PlumonSeccion(titulo: "Metas en segundos", semilla: 1121, paddingInterno: 8, intensidadMarco: 0.6) { camposPlumon }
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
                        seccionTerminal("Categoría") { selectorCategoria }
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
                        SeccionAjustes(titulo: "Categoría", acento: tema.paletaPlano.cian) { selectorCategoria.padding(10) }
                        SeccionAjustes(titulo: "Rondas", acento: tema.paletaPlano.amarillo) { selectorRondasTematico.padding(8) }
                        SeccionAjustes(titulo: "Metas en segundos", acento: tema.paletaPlano.esmeralda) { campos.padding(10) }
                        error
                        iniciarBoton.buttonStyle(BotonPlano())
                    }
                    .padding(16)
                }
            case .ticket:
                PantallaConCabeceraDesplazable(cabecera: cabecera) {
                    VStack(spacing: 12) {
                        SeccionAjustes(titulo: "Categoría", acento: tema.acento, separacion: 8, tintaDiario: .cobalto) { selectorCategoria.padding(10) }
                        SeccionAjustes(titulo: "Rondas", acento: tema.acento, separacion: 8, tintaDiario: .ocre) { selectorRondasTematico.padding(8) }
                        SeccionAjustes(titulo: "Metas en segundos", acento: tema.acento, separacion: 8, tintaDiario: .esmeralda) { campos.padding(10) }
                        error
                        iniciarBoton.buttonStyle(BotonTicket())
                    }
                    .padding(16)
                }
            case .arcade:
                PantallaConCabeceraDesplazable(cabecera: cabecera) {
                    VStack(spacing: 12) {
                        seccionArcade("Categoría", tinta: .cian) { selectorCategoria }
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
                        seccionDiario("Categoría", tinta: .cobalto) { selectorCategoria }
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
                    Section("Metas en segundos") {
                        campos
                            .listRowInsets(EdgeInsets(top: 3, leading: 16, bottom: 3, trailing: 16))
                            .filaTema(tema)
                    }
                    if mostrarError {
                        Section { error.filaTema(tema) }
                    }
                    Section { iniciarBoton.accionPrincipal().filaTema(tema) }
                }
                .scrollContentBackground(.hidden)
                .listSectionSpacing(9)
                .contentMargins(.top, 0, for: .scrollContent)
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
            SelloArcade(titulo: titulo, tinta: tinta, fondoFormulario: colorSelloArcade(tinta))
            VStack(alignment: .leading, spacing: 5, content: contenido)
                .padding(12)
                .marcoArcade(tema.paletaArcade, paso: 5.5, doble: true, sombra: CGSize(width: 2, height: 4))
        }
    }

    private func colorSelloArcade(_ tinta: PaletaArcade.Tinta) -> Color {
        let paleta = tema.paletaArcade
        switch tinta {
        case .cian: return paleta.tinta(.cian)
        case .verde: return paleta.tinta(.verde)
        default: return paleta.acento
        }
    }

    private var rondasArcade: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 4) {
                ForEach(1...4, id: \.self) { numero in
                    Button("\(numero)") { cantidad = numero }
                        .buttonStyle(BotonArcade(tinta: .amarillo, relleno: cantidad == numero, anchoCompleto: true, tamanoTexto: 17.5))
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
            EncabezadoSeccionDiario(titulo: titulo, tinta: tinta, mostrarReglas: false)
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
                        Text("\(numero)").font(FuenteDiario.negrita.font(16.5))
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
                            .font(TerminalFuente.negrita.font(16.1))
                            .foregroundStyle(activa ? tema.acento : tema.texto)
                            .frame(maxWidth: .infinity, minHeight: 37)
                            .background {
                                tema.superficie
                                if activa { tema.acento.opacity(tema.colorScheme == .dark ? 0.19 : 0.12) }
                            }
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
                .foregroundStyle(tema.texto.opacity(0.82))
                .sustituirContenido(alCambiar: cantidad)
        }
    }

    private var menuCategoria: some View {
        Menu {
            ForEach(ConfiguracionCompetencia.categorias, id: \.self) { opcion in
                Button(opcion) { categoria = opcion }
            }
        } label: {
            contenidoBotonCategoria
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Categoría")
        .accessibilityValue(categoria)
        .accessibilityIdentifier("competencia-categoria")
    }

    @ViewBuilder
    private var contenidoBotonCategoria: some View {
        let oscura = tema.colorScheme == .dark
        switch diseno {
        case .retro:
            HStack(spacing: 12) {
                IconoPuzzle(categoria: categoria, size: 25, multiplicadorTrazo: 1.4)
                    .foregroundStyle(paleta.tinta)
                    .frame(width: 42, height: 42)
                    .background(paleta.lavanda, in: RoundedRectangle(cornerRadius: 8))
                    .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(paleta.linea, lineWidth: 1.6) }
                Text(categoria)
                    .font(.system(size: 19, weight: .bold, design: .monospaced))
                    .foregroundStyle(paleta.texto)
                    .lineLimit(1)
                Spacer(minLength: 8)
                Image(systemName: "arrowtriangle.down.fill")
                    .font(.system(size: 10))
                    .foregroundStyle(paleta.texto)
                    .padding(.trailing, 4)
                    .accessibilityHidden(true)
            }
            .padding(7)
            .frame(maxWidth: .infinity, alignment: .leading)
            .cajaRetro(paleta.papel, relieve: true, radio: 10, desplazamiento: 2.5, grosor: 1.6)
            .padding(.trailing, 2.5)
            .padding(.bottom, 3)
        case .horizonte:
            HStack(spacing: 12) {
                IconoPuzzle(categoria: categoria, size: 25, multiplicadorTrazo: 1.4)
                    .foregroundStyle(horizonte.acento)
                    .frame(width: 42, height: 42)
                    .background(horizonte.acento.opacity(horizonte.oscura ? 0.22 : 0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay { RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(horizonte.acento.opacity(horizonte.oscura ? 0.45 : 0.30), lineWidth: 1) }
                Text(categoria)
                    .font(.system(size: 19, weight: .bold))
                    .foregroundStyle(horizonte.texto)
                    .lineLimit(1)
                Spacer(minLength: 8)
                Image(systemName: "chevron.down")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(horizonte.acento)
                    .padding(.trailing, 6)
                    .accessibilityHidden(true)
            }
            .padding(7)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(horizonte.acento.opacity(horizonte.oscura ? 0.14 : 0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(horizonte.acento.opacity(horizonte.oscura ? 0.42 : 0.28), lineWidth: 1)
            }
        case .plumon:
            HStack(spacing: 12) {
                IconoPuzzle(categoria: categoria, size: 25, multiplicadorTrazo: 1.4)
                    .foregroundStyle(plumon.azul)
                    .frame(width: 42, height: 42)
                    .background(plumon.azul.opacity(plumon.oscura ? 0.18 : 0.09), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay {
                        PlumonCajaForma(semilla: 1105, grosor: 2.0, radio: 10, irregularidad: 1.6)
                            .fill(plumon.azul)
                            .allowsHitTesting(false)
                    }
                Text(categoria)
                    .font(.system(size: 19, weight: .heavy, design: .rounded))
                    .foregroundStyle(plumon.tinta)
                    .lineLimit(1)
                Spacer(minLength: 8)
                Image(systemName: "chevron.down")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(plumon.azul)
                    .padding(.trailing, 6)
                    .accessibilityHidden(true)
            }
            .padding(7)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(plumon.fondo, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay {
                PlumonCajaForma(semilla: 1107, grosor: 2.4, radio: 12, irregularidad: 1.8)
                    .fill(plumon.azul)
                    .allowsHitTesting(false)
            }
        case .terminal:
            let p = tema.paletaTerminal
            HStack(spacing: 12) {
                IconoPuzzle(categoria: categoria, size: 24, multiplicadorTrazo: 1.35)
                    .foregroundStyle(tema.acento)
                    .frame(width: 40, height: 40)
                    .background(tema.acento.opacity(oscura ? 0.18 : 0.10))
                    .overlay { Rectangle().strokeBorder(tema.acento.opacity(0.55), lineWidth: 1) }
                Text(categoria)
                    .font(TerminalFuente.negrita.font(18.5))
                    .foregroundStyle(tema.texto)
                    .lineLimit(1)
                Spacer(minLength: 8)
                Image(systemName: "arrowtriangle.down.fill")
                    .font(.system(size: 9))
                    .foregroundStyle(tema.acento)
                    .padding(.trailing, 6)
                    .accessibilityHidden(true)
            }
            .padding(.leading, 10)
            .padding(.trailing, 8)
            .padding(.vertical, 7)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(tema.fondo)
            .overlay { Rectangle().strokeBorder(p.borde, lineWidth: 1) }
            .overlay(alignment: .leading) { tema.acento.frame(width: 3).allowsHitTesting(false) }
        case .diario:
            let p = tema.paletaDiario
            let cobalto = p.acento(.cobalto)
            HStack(spacing: 12) {
                IconoPuzzle(categoria: categoria, size: 25, multiplicadorTrazo: 1.4)
                    .foregroundStyle(p.sobre(.cobalto))
                    .frame(width: 42, height: 42)
                    .background(cobalto, in: RoundedRectangle(cornerRadius: 4))
                Text(categoria)
                    .font(FuenteDiario.negrita.font(19))
                    .foregroundStyle(p.texto)
                    .lineLimit(1)
                Spacer(minLength: 8)
                Image(systemName: "arrowtriangle.down.fill")
                    .font(.system(size: 9.5))
                    .foregroundStyle(cobalto)
                    .padding(.trailing, 6)
                    .accessibilityHidden(true)
            }
            .padding(.leading, 9)
            .padding(.trailing, 8)
            .padding(.vertical, 7)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(p.fondo, in: RoundedRectangle(cornerRadius: 6))
            .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(cobalto.opacity(0.55), lineWidth: 1.2) }
            .overlay(alignment: .leading) {
                cobalto.frame(width: 3)
                    .clipShape(UnevenRoundedRectangle(topLeadingRadius: 6, bottomLeadingRadius: 6))
                    .allowsHitTesting(false)
            }
        case .arcade:
            let p = tema.paletaArcade
            let cian = p.tinta(.cian)
            let iconoColor: Color = p.oscura ? p.textoSobreClaro : .white
            HStack(spacing: 12) {
                IconoPuzzle(categoria: categoria, size: 25, multiplicadorTrazo: 1.45)
                    .foregroundStyle(iconoColor)
                    .frame(width: 42, height: 42)
                    .marcoArcade(p, fondo: cian, borde: p.sombra, paso: 2.5, doble: false, sombra: .zero)
                Text(categoria)
                    .font(FuenteArcade.pixel(17.5))
                    .foregroundStyle(p.oscura ? p.acento : cian)
                    .lineLimit(1)
                Spacer(minLength: 8)
                Image(systemName: "arrowtriangle.down.fill")
                    .font(.system(size: 10))
                    .foregroundStyle(p.oscura ? p.acento : cian)
                    .padding(.trailing, 6)
                    .accessibilityHidden(true)
            }
            .padding(7)
            .frame(maxWidth: .infinity, alignment: .leading)
            .marcoArcade(p, fondo: p.profunda, borde: cian, paso: 3.5, doble: false, sombra: .zero)
        case .ticket:
            let p = tema.paletaTicket
            let indigo = p.tinta(.indigo)
            let forma = FormaBoleto(radio: 7, mordida: 4.5, corte: .sencillo)
            HStack(spacing: 0) {
                IconoPuzzle(categoria: categoria, size: 25, multiplicadorTrazo: 1.4)
                    .foregroundStyle(p.sobre(.indigo))
                    .frame(width: 52, height: 54)
                    .background(indigo)
                Rectangle()
                    .fill(.clear)
                    .frame(width: 1, height: 42)
                    .overlay {
                        Path { c in c.move(to: .init(x: 0.5, y: 0)); c.addLine(to: .init(x: 0.5, y: 42)) }
                            .stroke(p.borde.opacity(0.65), style: StrokeStyle(lineWidth: 1.2, dash: [3, 3]))
                    }
                HStack(spacing: 8) {
                    Text(categoria)
                        .font(FuenteTicket.titulo(20))
                        .foregroundStyle(p.texto)
                        .lineLimit(1)
                    Spacer(minLength: 8)
                    Image(systemName: "arrowtriangle.down.fill")
                        .font(.system(size: 9.5))
                        .foregroundStyle(indigo)
                        .accessibilityHidden(true)
                }
                .padding(.horizontal, 14)
            }
            .frame(maxWidth: .infinity, minHeight: 54, alignment: .leading)
            .background(p.talon)
            .clipShape(forma)
            .overlay { forma.stroke(p.borde, lineWidth: 1.2).allowsHitTesting(false) }
        case .plano:
            let p = tema.paletaPlano
            HStack(spacing: 12) {
                IconoPuzzle(categoria: categoria, size: 25, multiplicadorTrazo: 1.4)
                    .foregroundStyle(p.cian)
                    .frame(width: 42, height: 42)
                    .placaPlano(p, fondo: p.cian.opacity(oscura ? 0.20 : 0.14), borde: p.cian, corte: 4, grosor: 1.3)
                Text(categoria)
                    .font(FuentePlano.titulo(19))
                    .foregroundStyle(p.texto)
                    .lineLimit(1)
                Spacer(minLength: 8)
                Image(systemName: "arrowtriangle.down.fill")
                    .font(.system(size: 9.5))
                    .foregroundStyle(p.cian)
                    .padding(.trailing, 6)
                    .accessibilityHidden(true)
            }
            .padding(7)
            .frame(maxWidth: .infinity, alignment: .leading)
            .placaPlano(p, fondo: p.profunda, borde: p.cian, corte: 6, grosor: 1.4)
        case .clasico:
            HStack(spacing: 12) {
                IconoPuzzle(categoria: categoria, size: 24, multiplicadorTrazo: 1.35)
                    .foregroundStyle(tema.acento)
                    .frame(width: 40, height: 40)
                    .background(tema.acento.opacity(oscura ? 0.22 : 0.13), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                Text(categoria)
                    .font(.system(size: 18.5, weight: .semibold))
                    .foregroundStyle(tema.texto)
                    .lineLimit(1)
                Spacer(minLength: 8)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(tema.acento)
                    .padding(.trailing, 6)
                    .accessibilityHidden(true)
            }
            .padding(7)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(tema.acento.opacity(oscura ? 0.14 : 0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(tema.acento.opacity(oscura ? 0.28 : 0.22), lineWidth: 1)
            }
        }
    }

    private var selectorCategoria: some View {
        VStack(alignment: .leading, spacing: 10) {
            menuCategoria
            LabeledContent("Formato", value: formato.rawValue)
                .font(fuenteCategoria)
                .foregroundStyle(estiloRetro ? paleta.texto : estiloHorizonte ? horizonte.texto : tema.texto)
                .padding(.horizontal, 2)
        }
        .padding(.vertical, diseno == .clasico ? 5 : 2)
        .padding(.horizontal, diseno == .clasico || estiloRetro || estiloHorizonte ? 0 : 2)
    }

    private var fuenteCategoria: Font {
        switch diseno {
        case .terminal, .arcade, .ticket, .plano: TerminalFuente.media.font(16)
        case .diario: .system(size: 16)
        default: .subheadline
        }
    }

    @ViewBuilder
    private var selectorRondas: some View {
        if estiloRetro || estiloHorizonte {
            selectorRondasTematico
        } else {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 0) {
                    ForEach(1...4, id: \.self) { numero in
                        let activo = cantidad == numero
                        Button { cantidad = numero } label: {
                            Text("\(numero)")
                                .font(.system(size: 17.25, weight: activo ? .semibold : .medium))
                                .monospacedDigit()
                                .foregroundStyle(tema.texto)
                                .frame(maxWidth: .infinity, minHeight: 34)
                                .background {
                                    if activo {
                                        Capsule()
                                            .fill(tema.colorScheme == .dark ? tema.texto.opacity(0.24) : (diseno == .clasico ? tema.superficie : Color.white))
                                            .shadow(color: .black.opacity(tema.colorScheme == .dark ? 0.22 : 0.08), radius: 2, y: 1)
                                    }
                                }
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(activo ? .isSelected : [])
                    }
                }
                .padding(2)
                .background(tema.texto.opacity(0.08), in: Capsule())
                .accessibilityElement(children: .contain)
                .accessibilityLabel("Cantidad de rondas")
                .accessibilityIdentifier("competencia-rondas")
                resumenRondas
            }
        }
    }

    private var resumenRondas: some View {
        Text(nombres.map { String(localized: String.LocalizationValue($0), locale: locale) }.joined(separator: " · "))
            .font(.footnote)
            .foregroundStyle(estiloRetro ? paleta.secundario : (estiloHorizonte ? horizonte.secundario : tema.texto.opacity(0.74)))
            .sustituirContenido(alCambiar: cantidad, habilitado: diseno != .clasico)
    }

    private var selectorRondasTematico: some View {
        VStack(alignment: .leading, spacing: 6) {
            Group {
                switch diseno {
                case .plano:
                    filaRondasTematicas
                        .padding(3)
                        .placaPlano(tema.paletaPlano, fondo: tema.paletaPlano.profunda, corte: 6)
                case .ticket:
                    rielRondasTicket
                case .horizonte:
                    filaRondasTematicas
                        .padding(3)
                        .background(horizonte.texto.opacity(0.08), in: Capsule())
                default:
                    filaRondasTematicas
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Cantidad de rondas")
            .accessibilityIdentifier("competencia-rondas")
            resumenRondas
        }
    }

    private var filaRondasTematicas: some View {
        HStack(spacing: estiloRetro ? 6 : 0) {
            ForEach(1...4, id: \.self) { numero in
                let activo = cantidad == numero
                Button { cantidad = numero } label: {
                    segmentoRonda(numero, activo: activo)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(activo ? .isSelected : [])
            }
        }
    }

    private var rielRondasTicket: some View {
        let p = tema.paletaTicket
        let forma = FormaBoleto(radio: 6, mordida: 4, corte: .rifa(4))
        return filaRondasTematicas
            .padding(.horizontal, 4)
            .background(p.superficie)
            .clipShape(forma)
            .background {
                forma.fill(p.sombra).offset(x: 1, y: 2)
            }
            .overlay {
                GeometryReader { proxy in
                    Path { camino in
                        let ancho = max(0, proxy.size.width - 8)
                        for indice in 1..<4 {
                            let x = 4 + ancho * CGFloat(indice) / 4
                            camino.move(to: CGPoint(x: x, y: 7))
                            camino.addLine(to: CGPoint(x: x, y: proxy.size.height - 7))
                        }
                    }
                    .stroke(p.borde.opacity(0.55), style: StrokeStyle(lineWidth: 1, dash: [2.5, 2.5]))
                }
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
            .overlay { forma.stroke(p.borde, lineWidth: 1.1).allowsHitTesting(false) }
    }

    @ViewBuilder
    private func segmentoRonda(_ numero: Int, activo: Bool) -> some View {
        switch diseno {
        case .retro:
            let forma = RoundedRectangle(cornerRadius: 6)
            Text("\(numero)").font(.system(size: 18, weight: .semibold, design: .monospaced))
                .foregroundStyle(activo ? paleta.tinta : paleta.texto)
                .frame(maxWidth: .infinity, minHeight: 32)
                .background(activo ? paleta.lima : paleta.papel, in: forma)
                .overlay { forma.strokeBorder(paleta.linea, lineWidth: activo ? 1.4 : 1) }
                .frame(minHeight: 40)
                .contentShape(Rectangle())
        case .ticket:
            let p = tema.paletaTicket
            Text("\(numero)").font(FuenteTicket.titulo(17.9))
                .foregroundStyle(activo ? p.sobre(.coral) : p.texto)
                .frame(maxWidth: .infinity, minHeight: 40)
                .background(alignment: .center) {
                    if activo {
                        Rectangle().fill(p.tinta(.coral))
                            .padding(.leading, numero == 1 ? -4 : 0)
                            .padding(.trailing, numero == 4 ? -4 : 0)
                    }
                }
                .contentShape(Rectangle())
        case .plano:
            let p = tema.paletaPlano
            Text("\(numero)").font(FuentePlano.titulo(16.8))
                .foregroundStyle(activo ? p.sobre(p.cian) : p.texto)
                .frame(maxWidth: .infinity, minHeight: 38)
                .background {
                    if activo {
                        ChaflanPlano(corte: 4).fill(p.cian)
                    }
                }
                .contentShape(Rectangle())
        default:
            Text("\(numero)").font(.system(size: 18, weight: activo ? .bold : .medium))
                .foregroundStyle(activo ? horizonte.textoSobreAcento : horizonte.texto)
                .frame(maxWidth: .infinity, minHeight: 37)
                .background(activo ? horizonte.acento : .clear, in: Capsule())
                .contentShape(Rectangle())
        }
    }

    private var campos: some View {
        VStack(spacing: 0) {
            ForEach(metas, id: \.clave) { indice, clave in
                if indice > 0 && !estiloRetro { divisorMeta }
                let titulo = tituloCorte(indice)
                HStack(spacing: 10) {
                    Text(titulo)
                        .font(diseno == .terminal ? TerminalFuente.media.font(15) : .body)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    campoMeta(indice, clave: clave, titulo: titulo)
                }
                .frame(minHeight: estiloHorizonte || diseno == .clasico ? 41 : estiloRetro ? 44 : 47)
                .transition(movimiento.transicion(RespuestaMovimiento.elemento))
            }
        }
    }

    @ViewBuilder
    private var divisorMeta: some View {
        switch diseno {
        case .ticket:
            PerforacionTicket(color: tema.paletaTicket.borde.opacity(0.55))
        case .plano:
            Rectangle().fill(tema.paletaPlano.bordeSuave).frame(height: 1)
                .accessibilityHidden(true)
        default:
            Rectangle().fill((estiloHorizonte ? horizonte.borde : tema.linea).opacity(0.8)).frame(height: 1)
                .accessibilityHidden(true)
        }
    }

    private var tintaMetas: Color {
        switch diseno {
        case .retro: paleta.secundario
        case .horizonte: horizonte.texto
        case .plumon: plumon.secundario
        case .arcade: tema.paletaArcade.secundario
        case .plano: tema.paletaPlano.secundario
        case .ticket: tema.paletaTicket.secundario
        case .terminal, .diario, .clasico: tema.texto.opacity(0.74)
        }
    }

    private func campoMeta(_ indice: Int, clave: String, titulo: LocalizedStringKey) -> some View {
        TextField("", text: bindingCorte(indice), prompt: Text(ConfiguracionCompetencia.texto(0, locale: locale)).foregroundColor(tintaMetas))
            .keyboardType(.decimalPad)
            .font(diseno == .terminal ? TerminalFuente.media.font(15) : .body)
            .multilineTextAlignment(.trailing)
            .monospacedDigit()
            .padding(.horizontal, 8)
            .frame(width: diseno == .terminal ? 76 : 96)
            .frame(minHeight: 40)
            .background { fondoCampoMeta.allowsHitTesting(false) }
            .focused($campo, equals: clave)
            .accessibilityLabel(titulo)
            .accessibilityIdentifier("competencia-corte-\(indice)")
    }

    @ViewBuilder
    private var fondoCampoMeta: some View {
        switch diseno {
        case .arcade:
            let p = tema.paletaArcade
            Color.clear.marcoArcade(p, fondo: p.profunda, paso: 3, grosor: 1.2)
        case .plano:
            let p = tema.paletaPlano
            Color.clear.placaPlano(p, fondo: p.profunda, corte: 5, grosor: 1.2)
        case .ticket:
            let p = tema.paletaTicket
            let forma = FormaBoleto(radio: 6, mordida: 3)
            forma.fill(p.talon).overlay { forma.stroke(p.borde, lineWidth: 1) }
        case .terminal, .diario:
            let forma = RoundedRectangle(cornerRadius: diseno == .diario ? 6 : 0)
            forma.fill(tema.fondo).overlay { forma.strokeBorder(tema.linea, lineWidth: 1) }
        default:
            Color.clear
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
            if diseno == .ticket || diseno == .plano {
                Text("Iniciar competencia")
                    .textCase(.uppercase)
                    .frame(maxWidth: .infinity)
            } else if diseno == .diario {
                Text("Iniciar competencia")
                    .font(TerminalFuente.negrita.font(13))
                    .textCase(.uppercase)
                    .tracking(0.8)
            } else if diseno == .arcade {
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
        VStack(alignment: .leading, spacing: 8) {
            menuCategoria

            PlumonDivisorTrazo(semilla: 1103, grosor: 2.0, corto: false)

            HStack(spacing: 10) {
                Text("Formato")
                    .font(PlumonTipografia.etiqueta(.subheadline, peso: .semibold))
                Spacer(minLength: 8)
                Text(formato.rawValue)
                    .font(PlumonTipografia.cifra(.subheadline, peso: .bold))
                    .foregroundStyle(plumon.tinta)
            }
            .frame(minHeight: 30)
            .padding(.horizontal, 2)
            .accessibilityElement(children: .combine)
        }
    }

    private var selectorRondasPlumon: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 8) {
                ForEach(1...4, id: \.self) { numero in
                    let activo = cantidad == numero
                    Button {
                        cantidad = numero
                    } label: {
                        VStack(spacing: 2) {
                            Text("\(numero)")
                                .font(.system(size: 16.5, weight: activo ? .heavy : .semibold, design: .rounded))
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
        VStack(alignment: .leading, spacing: 2) {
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
                    TextField("", text: entrada, prompt: Text(ConfiguracionCompetencia.texto(0, locale: locale)).foregroundColor(tintaMetas))
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .monospacedDigit()
                        .font(PlumonTipografia.cifra(.subheadline, peso: .bold))
                        .foregroundStyle(plumon.tinta)
                        .tint(plumon.azul)
                        .padding(.horizontal, 10)
                        .frame(width: 96, height: 39)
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
                }
                .frame(minHeight: 42)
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
