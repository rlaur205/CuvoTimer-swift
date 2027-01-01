import SwiftUI

struct HistorialCompetenciasView: View {
    let historial: [CompetenciaSimulada]
    let diseno: DisenoApp
    let repetir: (ConfiguracionCompetencia) async -> Bool
    let eliminar: (UUID) -> Void
    let cerrar: () -> Void

    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var retro
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon
    @Environment(\.colorScheme) private var esquema
    @Environment(\.locale) private var locale
    @State private var porEliminar: UUID?

    var body: some View {
        List {
            cabecera
                .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 6, trailing: 0))
            if historial.isEmpty {
                vacio
                    .listRowInsets(EdgeInsets(top: 16, leading: 20, bottom: 16, trailing: 20))
            } else {
                ForEach(Array(historial.enumerated()), id: \.element.id) { indice, competencia in
                    entrada(competencia, separador: indice > 0 && diseno == .plumon)
                        .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                }
            }
        }
        .listStyle(.plain)
        .environment(\.defaultMinListRowHeight, 0)
        .navigationLinkIndicatorVisibility(.hidden)
        .scrollContentBackground(.hidden)
        .background { fondo }
        .foregroundStyle(texto)
        .toolbar(.hidden, for: .navigationBar)
        .alert("¿Eliminar competencia?", isPresented: .init(
            get: { diseno != .terminal && porEliminar != nil },
            set: { if diseno != .terminal && !$0 { porEliminar = nil } }
        ), presenting: porEliminar) { id in
            Button("Eliminar", role: .destructive) { eliminar(id) }
            Button("Cancelar", role: .cancel) {}
        } message: { _ in
            Text("Se eliminará esta competencia del historial.")
        }
        .hojaTerminal(presentada: .init(
            get: { diseno == .terminal && porEliminar != nil },
            set: { if diseno == .terminal && !$0 { porEliminar = nil } }
        ), tema: tema) {
            if let id = porEliminar {
                DialogoTerminal(titulo: "Eliminar competencia", mensaje: "¿Eliminar esta competencia del historial?",
                                 accion: "Eliminar", destructiva: true, superficie: true) {
                    porEliminar = nil
                } confirmar: {
                    eliminar(id)
                    porEliminar = nil
                }
            }
        }
    }

    @ViewBuilder
    private var fondo: some View {
        Group {
            switch diseno {
            case .arcade: FondoArcade(paleta: tema.paletaArcade)
            case .diario: FondoPapelDiario(paleta: tema.paletaDiario)
            case .horizonte: HorizontePaisajeView(modo: .completo(atenuado: false))
            case .plano: FondoPlano(paleta: tema.paletaPlano)
            case .ticket: FondoTicket(paleta: tema.paletaTicket)
            case .retro: retro.fondo
            case .plumon: plumon.fondo
            default: tema.fondo
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    private var texto: Color {
        switch diseno {
        case .retro: retro.texto
        case .horizonte: horizonte.texto
        case .plumon: plumon.tinta
        default: tema.texto
        }
    }

    private var secundario: Color {
        switch diseno {
        case .retro: retro.secundario
        case .horizonte: horizonte.secundario
        case .plumon: plumon.secundario
        case .terminal: tema.paletaTerminal.secundario
        case .diario: tema.paletaDiario.secundario
        case .arcade: tema.paletaArcade.secundario
        case .ticket: tema.paletaTicket.secundario
        case .plano: tema.paletaPlano.secundario
        case .clasico: tema.texto.opacity(0.72)
        }
    }

    @ViewBuilder
    private var cabecera: some View {
        Group {
            switch diseno {
            case .arcade:
                CabeceraArcade(titulo: "Historial", volver: cerrar, margenSuperior: 4) {}
            case .ticket:
                CabeceraTicket(titulo: "Historial", volver: cerrar, margenSuperior: 4) {}
            case .plano:
                CabeceraPlano(titulo: "Historial", volver: cerrar, margenSuperior: 4) {}
            case .diario:
                CabeceraDiario(titulo: "Historial", volver: cerrar, iconoVolver: "chevron.left", tintaVolver: .cobalto) {}
            case .terminal:
                PestanaTerminal(titulo: Text("Historial"), volver: cerrar) {}
            default:
                HStack(spacing: 10) {
                    volver
                    if diseno == .plumon {
                        PlumonLineaForma(semilla: 17, grosor: 3.4, vertical: true)
                            .fill(plumon.azul)
                            .frame(width: 5, height: 24)
                            .accessibilityHidden(true)
                    }
                    Text("Historial")
                        .font(fuenteCabecera)
                        .accessibilityAddTraits(.isHeader)
                    Spacer(minLength: 0)
                }
                .frame(minHeight: 56)
                .padding(.horizontal, 16)
            }
        }
        .foregroundStyle(texto)
        .listRowSeparator(.hidden)
        .listRowBackground(Color.clear)
    }

    @ViewBuilder
    private var volver: some View {
        switch diseno {
        case .retro:
            IconoBotonRetro(titulo: "Volver", icono: "chevron.left", relleno: retro.amarillo, accion: cerrar)
        case .horizonte:
            IconoBotonHorizonte(titulo: "Volver", icono: "chevron.left", accion: cerrar)
        case .plumon:
            IconoBotonPlumon(titulo: "Volver", icono: "chevron.left", colorAcento: plumon.azul, semilla: 1401, accion: cerrar)
        default:
            BotonCabeceraClasica(titulo: "Volver", icono: "chevron.left", accion: cerrar)
                .labelStyle(.iconOnly)
                .font(.title3.weight(.medium))
                .buttonStyle(.borderless)
                .fondoControlesCabecera()
        }
    }

    private var fuenteCabecera: Font {
        switch diseno {
        case .retro: .system(.title2, weight: .black)
        case .horizonte: HorizonteTipografia.titulo(.title2, peso: .bold)
        case .plumon: PlumonTipografia.titulo(.title2, peso: .bold)
        default: .title2.bold()
        }
    }

    @ViewBuilder
    private var vacio: some View {
        Group {
            switch diseno {
            case .retro:
                VacioRetro(icono: "trophy", titulo: "Sin competencias", mensaje: "Inicia una competencia para verla aquí.")
            case .horizonte:
                VacioHorizonte(icono: "trophy", titulo: "Sin competencias", mensaje: "Inicia una competencia para verla aquí.")
            case .plumon:
                VacioPlumon(icono: "trophy", titulo: "Sin competencias", mensaje: "Inicia una competencia para verla aquí.", semilla: 1401)
            case .terminal:
                VacioTerminal(icono: "trophy", titulo: "Sin competencias", descripcion: "Inicia una competencia para verla aquí.")
            default:
                ContentUnavailableView("Sin competencias", systemImage: "trophy",
                                       description: Text("Inicia una competencia para verla aquí."))
            }
        }
        .listRowSeparator(.hidden)
        .listRowBackground(Color.clear)
    }

    private func entrada(_ competencia: CompetenciaSimulada, separador: Bool) -> some View {
        VStack(spacing: 8) {
            if separador {
                PlumonDivisorCorto(semilla: semillaPlumonEstable(competencia.id, salto: 41))
            }
            NavigationLink {
                DetalleCompetenciaView(
                    competencia: competencia, diseno: diseno, fecha: competencia.fecha.formatted(formatoFecha),
                    texto: texto, secundario: diseno == .terminal && esquema == .dark ? colorPlano(0xADB6C5) : secundario,
                    fondo: fondo, estado: estadoDetalle(competencia), repetir: repetir
                )
                .environment(\.temaApp, tema)
                .environment(\.colorScheme, esquema)
                .environment(\.retro, retro)
                .environment(\.horizonte, horizonte)
                .environment(\.plumon, plumon)
            } label: {
                fila(competencia)
            }
            .buttonStyle(.plain)
        }
        .accessibilityIdentifier("competencia-historial-fila")
        .listRowSeparator(.hidden)
        .listRowBackground(Color.clear)
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button("Eliminar", systemImage: "trash") { porEliminar = competencia.id }
                .tint(.red)
                .accessibilityIdentifier("competencia-historial-borrar")
        }
    }

    private var formatoFecha: Date.FormatStyle {
        var componentes = Locale.Components(locale: locale)
        componentes.hourCycle = .zeroToTwentyThree
        return Date.FormatStyle().year(.twoDigits).month(.twoDigits).day(.twoDigits)
            .hour(.twoDigits(amPM: .omitted)).minute(.twoDigits).locale(Locale(components: componentes))
    }

    private func fila(_ competencia: CompetenciaSimulada) -> some View {
        HStack(spacing: 5) {
            VStack(alignment: .leading, spacing: diseno == .ticket ? 1 : 4) {
                HStack(alignment: .center, spacing: 8) {
                    Text(competencia.configuracion.categoria)
                        .font(fuenteCategoria)
                        .layoutPriority(1)
                    Spacer(minLength: 0)
                    estado(competencia)
                }
                if diseno == .ticket {
                    PerforacionTicket(color: tema.paletaTicket.borde.opacity(0.65))
                        .frame(height: 5)
                        .accessibilityHidden(true)
                }
                HStack(spacing: 8) {
                    Text(competencia.fecha, format: formatoFecha)
                        .monospacedDigit()
                        .layoutPriority(1)
                    Spacer(minLength: 0)
                    Text(rondasTexto(competencia.rondas.count))
                }
                .font(fuenteDatos)
                .foregroundStyle(secundario)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .frame(minHeight: 58)
            .modifier(MarcoFilaHistorial(diseno: diseno, tema: tema))
            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(secundario)
                .frame(width: 13)
                .accessibilityHidden(true)
        }
        .foregroundStyle(texto)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private var fuenteCategoria: Font {
        switch diseno {
        case .terminal: TerminalFuente.negrita.font(16)
        case .horizonte: HorizonteTipografia.titulo(.headline, peso: .bold)
        case .plumon: PlumonTipografia.titulo(.headline, peso: .bold)
        case .diario: FuenteDiario.negrita.font(17)
        case .arcade: FuenteArcade.pixel(12)
        case .ticket: FuenteTicket.titulo(17)
        case .plano: FuentePlano.titulo(17)
        default: .headline.bold()
        }
    }

    private var fuenteDatos: Font {
        switch diseno {
        case .terminal: TerminalFuente.media.font(12)
        case .retro: .system(.caption, design: .monospaced)
        case .plumon: PlumonTipografia.etiqueta(.caption, peso: .medium)
        default: .caption
        }
    }

    @ViewBuilder
    private func estadoDetalle(_ competencia: CompetenciaSimulada) -> some View {
        if competencia.resultado == .campeon {
            SelloCampeonDetalle(diseno: diseno, tema: tema)
        } else {
            estado(competencia)
        }
    }

    @ViewBuilder
    private func estado(_ competencia: CompetenciaSimulada) -> some View {
        let titulo = estadoTexto(competencia)
        let color = tintaEstado(competencia.resultado)
        let tonoSello: UInt32 = switch competencia.resultado {
        case .campeon: 0xBDEBCB
        case .finalista: 0xFFE3A0
        case .eliminado: 0xFFD2CC
        case nil: 0xDCE8FF
        }
        let relleno = colorPlano(tonoSello)
        let tintaOscura = colorPlano(0x16202C)
        switch diseno {
        case .plumon:
            MarcaEstadoCompetenciaPlumon(estado: .desde(competencia.resultado),
                                         semilla: semillaPlumonEstable(competencia.id, salto: 43))
        case .retro:
            SelloRetro(texto: Text(titulo), color: colorEstadoRetro(competencia.resultado, paleta: retro))
        case .arcade:
            let tinta: PaletaArcade.Tinta = switch competencia.resultado {
            case .campeon: .verde
            case .eliminado: .rojo
            case .finalista: .amarillo
            case nil: .cian
            }
            let paleta = tema.paletaArcade
            let sello = colorPlano(tinta == .verde ? 0xB7F391 : tinta == .rojo ? 0xFFD0D2 : 0xFFE58E)
            Text(titulo)
                .textCase(.uppercase)
                .font(FuenteArcade.pixel(10))
                .foregroundStyle(tintaOscura)
                .padding(.horizontal, 8).padding(.vertical, 5)
                .marcoArcade(paleta, fondo: sello, borde: paleta.sombra, paso: 2.5, doble: false)
        case .ticket:
            Text(titulo)
                .textCase(.uppercase)
                .font(FuenteTicket.titulo(14))
                .foregroundStyle(tintaOscura)
                .padding(.horizontal, 8).padding(.vertical, 4)
                .marcoTicket(tema.paletaTicket, corte: .esquinas, fondo: relleno, borde: color, mordida: 3, sombra: false)
        case .plano:
            Text(titulo)
                .textCase(.uppercase)
                .font(FuentePlano.titulo(13))
                .foregroundStyle(tintaOscura)
                .padding(.horizontal, 7).padding(.vertical, 4)
                .placaPlano(tema.paletaPlano, fondo: relleno, borde: color, corte: 4, grosor: 1)
        case .diario:
            Text(titulo)
                .font(.caption.bold())
                .foregroundStyle(tintaOscura)
                .padding(.horizontal, 7).padding(.vertical, 4)
                .background(relleno, in: RoundedRectangle(cornerRadius: 4))
        case .terminal:
            Text(titulo)
                .font(TerminalFuente.negrita.font(12))
                .foregroundStyle(tintaOscura)
                .padding(.horizontal, 7).padding(.vertical, 4)
                .background(relleno)
                .overlay { Rectangle().strokeBorder(color.opacity(0.65), lineWidth: 1) }
        case .clasico:
            let oscura = tema.colorScheme == .dark
            let tintaClasica: Color = switch competencia.resultado {
            case .campeon: oscura ? colorPlano(0x6CD995) : colorPlano(0x146134)
            case .finalista: oscura ? colorPlano(0xFFC878) : colorPlano(0x8A5200)
            case .eliminado: oscura ? colorPlano(0xFF8086) : colorPlano(0xB4232C)
            case nil: oscura ? tema.acento : tema.estilo(.resumen).acento
            }
            let base = UIColor(tema.superficie)
            let acentoUI = UIColor(tintaClasica)
            var br: CGFloat = 0, bg: CGFloat = 0, bb: CGFloat = 0
            var ar: CGFloat = 0, ag: CGFloat = 0, ab: CGFloat = 0
            let proporcion: CGFloat = oscura ? 0.24 : 0.16
            let fondoClasico: Color = (base.getRed(&br, green: &bg, blue: &bb, alpha: nil) && acentoUI.getRed(&ar, green: &ag, blue: &ab, alpha: nil))
                ? Color(red: Double(br + (ar - br) * proporcion), green: Double(bg + (ag - bg) * proporcion), blue: Double(bb + (ab - bb) * proporcion))
                : tintaClasica.opacity(oscura ? 0.24 : 0.16)
            Text(titulo)
                .font(.caption.bold())
                .foregroundStyle(tintaClasica)
                .padding(.horizontal, 8).padding(.vertical, 4)
                .background(fondoClasico, in: Capsule())
                .overlay { Capsule().strokeBorder(tintaClasica.opacity(oscura ? 0.48 : 0.36), lineWidth: 1) }
        case .horizonte:
            Text(titulo)
                .font(.caption.bold())
                .foregroundStyle(tintaOscura)
                .padding(.horizontal, 8).padding(.vertical, 4)
                .background(relleno, in: Capsule())
        }
    }

    private func tintaEstado(_ resultado: ResultadoCompetencia?) -> Color {
        switch diseno {
        case .terminal:
            let paleta = tema.paletaTerminal
            return switch resultado {
            case .campeon: paleta.oscura ? paleta.verde : colorPlano(0x2E6B30)
            case .eliminado: paleta.oscura ? paleta.rojo : colorPlano(0x9C352E)
            case .finalista: paleta.oscura ? paleta.oro : colorPlano(0x845500)
            case nil: secundario
            }
        case .diario:
            return tema.paletaDiario.acento(resultado == .campeon ? .esmeralda : resultado == .finalista ? .ocre : resultado == nil ? .petroleo : .bermellon)
        case .ticket:
            return tema.paletaTicket.tinta(resultado == .campeon ? .teal : resultado == .finalista ? .oro : resultado == nil ? .indigo : .coral)
        case .plano:
            let paleta = tema.paletaPlano
            return switch resultado {
            case .campeon: paleta.esmeralda
            case .eliminado: paleta.coral
            case .finalista: paleta.oscura ? paleta.amarillo : colorPlano(0x845500)
            case nil: secundario
            }
        case .horizonte:
            return colorEstadoHorizonte(resultado, paleta: horizonte)
        default:
            return switch resultado {
            case .campeon: colorPlano(esquema == .dark ? 0x81D99A : 0x176C36)
            case .eliminado: colorPlano(esquema == .dark ? 0xFFB4AB : 0x9C241C)
            case .finalista: colorPlano(esquema == .dark ? 0xFFC878 : 0x845500)
            case nil: secundario
            }
        }
    }
}

private struct MarcoFilaHistorial: ViewModifier {
    let diseno: DisenoApp
    let tema: TemaApp

    @ViewBuilder
    func body(content: Content) -> some View {
        switch diseno {
        case .arcade:
            let paleta = tema.paletaArcade
            content.marcoArcade(paleta, fondo: paleta.profunda, paso: 4.5, doble: false, sombra: CGSize(width: 1.5, height: 2.5))
        case .ticket:
            content.marcoTicket(tema.paletaTicket, corte: .lateral(0.5), radio: 10, mordida: 4)
        case .plano:
            content.placaPlano(tema.paletaPlano, corte: 8)
        case .diario:
            content.recorteDiario(tema.paletaDiario, radio: 6)
        case .retro:
            content.cajaRetro(radio: 12, desplazamiento: 2)
        case .horizonte:
            content.superficieHorizonte(radio: 12)
        case .terminal:
            content.panelTerminal(tema.paletaTerminal)
        case .plumon:
            content
        case .clasico:
            content.background(tema.superficie, in: RoundedRectangle(cornerRadius: 12))
        }
    }
}

// MARK: - Detalle

private struct SelloCampeonDetalle: View {
    let diseno: DisenoApp
    let tema: TemaApp

    @Environment(\.colorScheme) private var esquema
    @Environment(\.retro) private var retro

    private var oscuro: Bool { esquema == .dark }

    private var colores: (fondo: Color, texto: Color) {
        if diseno == .clasico {
            let tinta = colorPlano(oscuro ? 0x8CE6A8 : 0x146134)
            let base = UIColor(tema.superficie)
            let acentoUI = UIColor(tinta)
            var br: CGFloat = 0, bg: CGFloat = 0, bb: CGFloat = 0
            var ar: CGFloat = 0, ag: CGFloat = 0, ab: CGFloat = 0
            let proporcion: CGFloat = oscuro ? 0.24 : 0.16
            let fondo: Color = (base.getRed(&br, green: &bg, blue: &bb, alpha: nil) && acentoUI.getRed(&ar, green: &ag, blue: &ab, alpha: nil))
                ? Color(red: Double(br + (ar - br) * proporcion), green: Double(bg + (ag - bg) * proporcion), blue: Double(bb + (ab - bb) * proporcion))
                : tinta.opacity(oscuro ? 0.24 : 0.16)
            return (fondo, tinta)
        }
        let valores: (UInt32, UInt32) = switch (diseno, oscuro) {
        case (.clasico, false): (0xDBF0E2, 0x16482E)
        case (.clasico, true): (0x214937, 0xC5F8D4)
        case (.horizonte, false): (0xDDEFE7, 0x214D41)
        case (.horizonte, true): (0x24504D, 0xC7FFF0)
        case (.plumon, false): (0xF1FAF3, 0x195638)
        case (.plumon, true): (0x172C23, 0x9AF6B2)
        case (.terminal, false): (0xD8E9D8, 0x235734)
        case (.terminal, true): (0x273E2D, 0xC8F3A7)
        case (.diario, false): (0x146449, 0xFFFFFF)
        case (.diario, true): (0x83DAAB, 0x143D2B)
        case (.arcade, false): (0xAAE66C, 0x142E1D)
        case (.arcade, true): (0x75FF87, 0x142E1D)
        case (.ticket, false): (0x146558, 0xFFFFFF)
        case (.ticket, true): (0xA7C7B8, 0x192B25)
        case (.plano, false): (0xD0EFEB, 0x0D5149)
        case (.plano, true): (0x12423F, 0xA8F7EC)
        case (.retro, _): (0xD9F369, 0x1D2520)
        }
        return (colorPlano(valores.0), colorPlano(valores.1))
    }

    @ViewBuilder
    var body: some View {
        let (fondo, texto) = colores
        switch diseno {
        case .retro:
            SelloRetro(texto: Text("Campeón"), color: retro.lima, destacado: true)
        case .plumon:
            HStack(spacing: 5) {
                PlumonEstrellaForma(semilla: 44, grosor: 1.8)
                    .fill(colorPlano(oscuro ? 0xFFD06B : 0x8A540E))
                    .frame(width: 13, height: 13)
                    .accessibilityHidden(true)
                Text("Campeón")
                    .font(PlumonTipografia.etiqueta(.caption, peso: .heavy))
                    .foregroundStyle(texto)
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 5)
            .background(fondo, in: Capsule())
            .overlay {
                PlumonCirculoForma(semilla: 46, grosor: 2, vueltasExtra: 0.08)
                    .fill(texto)
                    .accessibilityHidden(true)
            }
        case .arcade:
            Text("Campeón")
                .textCase(.uppercase)
                .font(FuenteArcade.pixel(10))
                .foregroundStyle(texto)
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .marcoArcade(tema.paletaArcade, fondo: fondo, borde: tema.paletaArcade.sombra, paso: 2.5, doble: false)
        case .ticket:
            Text("Campeón")
                .textCase(.uppercase)
                .font(FuenteTicket.titulo(13))
                .tracking(0.5)
                .foregroundStyle(texto)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .marcoTicket(tema.paletaTicket, corte: .esquinas, fondo: fondo,
                             borde: tema.paletaTicket.borde, mordida: 3, sombra: false)
        case .plano:
            Text("Campeón")
                .textCase(.uppercase)
                .font(FuentePlano.titulo(12))
                .tracking(0.5)
                .foregroundStyle(texto)
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .placaPlano(tema.paletaPlano, fondo: fondo, borde: texto, corte: 5, grosor: 1)
        case .terminal:
            Text("Campeón")
                .font(TerminalFuente.negrita.font(12))
                .foregroundStyle(texto)
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(fondo)
                .overlay { Rectangle().strokeBorder(texto.opacity(0.7)) }
        case .diario:
            Text("Campeón")
                .font(.caption.bold())
                .foregroundStyle(texto)
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(fondo, in: RoundedRectangle(cornerRadius: 4))
        case .clasico, .horizonte:
            Text("Campeón")
                .font(.caption.bold())
                .foregroundStyle(texto)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(fondo, in: Capsule())
        }
    }
}

private struct ArteFichaCompetencia {
    let diseno: DisenoApp
    let oscuro: Bool
    let tema: TemaApp

    var compacto: Bool { diseno == .terminal || diseno == .diario || diseno == .ticket || diseno == .plumon }
    var tresColumnas: Bool { diseno == .arcade || diseno == .horizonte || diseno == .plano }

    func tinta(_ indice: Int = 0) -> Color {
        if diseno == .clasico {
            return tema.estilo(BloqueTema.allCases[indice % BloqueTema.allCases.count]).acento
        }
        let colores: [UInt32] = switch (diseno, oscuro) {
        case (.clasico, false): [0x245FBD, 0x6547A9, 0x197153]
        case (.clasico, true): [0x92BEFF, 0xC5ADFF, 0x7EDBBC]
        case (.retro, _): [0xF7A56D, 0xD9CEFF, 0xD9F369, 0xA8E7CB]
        case (.horizonte, false): [0x884630, 0x67488B, 0x385D76]
        case (.horizonte, true): [0xFFBC91, 0xD9B7FF, 0x9ED9FF]
        case (.plumon, false): [0x1B5FD9, 0xC62424, 0x15803D]
        case (.plumon, true): [0x60A5FA, 0xFF5C5C, 0x4ADE80]
        case (.terminal, false): [0xA626A4, 0x01729F, 0x347535]
        case (.terminal, true): [0xC678DD, 0x56B6C2, 0x98C379]
        case (.diario, false): [0x1E56C5, 0xA62A1E, 0x147D54]
        case (.diario, true): [0x6EA8FF, 0xFF6B5B, 0x45D49B]
        case (.arcade, false): [0x2549B5, 0x09677F, 0xAB2028]
        case (.arcade, true): [0x829BFF, 0x68DAF8, 0xFF6975]
        case (.ticket, false): [0x2E44C8, 0x0B8E69, 0xB96B08]
        case (.ticket, true): [0x7B8FFF, 0x2EE6A6, 0xFFB830]
        case (.plano, false): [0x0E56D8, 0x047857, 0x9D3448]
        case (.plano, true): [0x38E8FF, 0x3CE89E, 0xFF6B7A]
        }
        return colorPlano(colores[indice % colores.count])
    }
    func coloresResumen(_ indice: Int) -> (fondo: Color, texto: Color) {
        if diseno == .clasico {
            let estilo = tema.estilo(BloqueTema.allCases[indice % BloqueTema.allCases.count])
            return (estilo.superficie, estilo.acento)
        }
        let tonos: [(UInt32, UInt32)] = switch (diseno, oscuro) {
        case (.retro, false): [(0xA8E7CB, 0x1D2520), (0xFFAA98, 0x1D2520), (0xFFFBF0, 0x1D2520), (0xFFFBF0, 0x1D2520)]
        case (.retro, true): [(0xA8E7CB, 0x1D2520), (0xEBA08F, 0x1D2520), (0x191919, 0xF6F0DD), (0x191919, 0xF6F0DD)]
        case (.horizonte, false): [(0xFAF0E5, 0x673B47), (0xF9EBF0, 0x792D55), (0xEFE6FC, 0x523478), (0xFFF9F2, 0x50394F)]
        case (.horizonte, true): [(0x22274C, 0xC9D4FF), (0x3A203C, 0xF6C2D5), (0x302553, 0xE2C9FF), (0x191D38, 0xC9CAEA)]
        case (.plumon, false): [(0xFFFFFF, 0x15803D), (0xFFFFFF, 0xB72222), (0xFFFFFF, 0x1B5FD9), (0xFFFFFF, 0x785200)]
        case (.plumon, true): [(0x0D0D0D, 0x4ADE80), (0x0D0D0D, 0xFF7676), (0x0D0D0D, 0x77AEFF), (0x0D0D0D, 0xFFD43B)]
        case (.terminal, false): [(0xF8F8FA, 0x346931), (0xF8F8FA, 0x9A268B), (0xF8F8FA, 0x145EB0), (0xF8F8FA, 0x795000)]
        case (.terminal, true): [(0x21252B, 0xA9D485), (0x21252B, 0xE8A0EB), (0x21252B, 0x81C9F2), (0x21252B, 0xE5C07B)]
        case (.diario, false): [(0xD6F4E7, 0x126D49), (0xFCE0DC, 0xA62A1E), (0xDCE8FF, 0x1E56C5), (0xFFEFC4, 0x704800)]
        case (.diario, true): [(0x173428, 0x45D49B), (0x3C201D, 0xFF8174), (0x1B2B44, 0x87B7FF), (0x3A2D15, 0xFFC247)]
        case (.arcade, false): [(0xEAF5FF, 0x146137), (0xEAF5FF, 0xAB2028), (0xEAF5FF, 0x1F47B7), (0xEAF5FF, 0x674600)]
        case (.arcade, true): [(0x101B3F, 0x9AFB79), (0x241529, 0xFF8792), (0x101B3F, 0x8DB6FF), (0x101B3F, 0xFFDA61)]
        case (.ticket, false): [(0xFFFFFF, 0x0B8E69), (0xFFFFFF, 0xE63956), (0xFFFFFF, 0x2E44C8), (0xFFFFFF, 0xD9820B)]
        case (.ticket, true): [(0x1B1826, 0x2EE6A6), (0x1B1826, 0xFF5C7A), (0x1B1826, 0x7B8FFF), (0x1B1826, 0xFFB830)]
        case (.plano, false): [(0xF7FBFF, 0x047857), (0xF7FBFF, 0xB4213E), (0xF7FBFF, 0x0E56D8), (0xF7FBFF, 0x875100)]
        case (.plano, true): [(0x0D3475, 0x6EE7B7), (0x0D3475, 0xFF9AA5), (0x0D3475, 0x38E8FF), (0x0D3475, 0xFFD84D)]
        case (.clasico, false): [(0xE5F7EF, 0x176347), (0xFFECEE, 0x9B3042), (0xE4F2FF, 0x1C5483), (0xF8FCFF, 0x35546B)]
        case (.clasico, true): [(0x14342B, 0xA6EAD0), (0x391D2A, 0xFFC0CA), (0x142F49, 0xB1DBFF), (0x131F29, 0xCEE3F4)]
        }
        let (fondo, texto) = tonos[indice % tonos.count]
        return (colorPlano(fondo), colorPlano(texto))
    }

    func fondoRonda(_ indice: Int) -> Color {
        if diseno == .clasico {
            return [tema.superficie, tema.estilo(.resumen).superficie, tema.estilo(.promedios).superficie][indice % 3]
        }
        let tonos: [UInt32] = switch (diseno, oscuro) {
        case (.clasico, false): [0xFAFDFF, 0xE6F2FF, 0xE4F7EE]
        case (.clasico, true): [0x101A23, 0x162B40, 0x15332F]
        case (.retro, false): [0xFFFBEE, 0xFFFBEE, 0xFFFBEE]
        case (.retro, true): [0x191919, 0x191919, 0x191919]
        case (.horizonte, false): [0xFFF9F3, 0xF4EFFB, 0xF0EAF9]
        case (.horizonte, true): [0x1A1C38, 0x222347, 0x29254A]
        case (.plumon, false): [0xFFFFFF, 0xFFFFFF, 0xFFFFFF]
        case (.plumon, true): [0x0D0D0D, 0x0D0D0D, 0x0D0D0D]
        case (.terminal, false): [0xF8F8FA, 0xF8F8FA, 0xF8F8FA]
        case (.terminal, true): [0x21252B, 0x21252B, 0x21252B]
        case (.diario, false): [0xF7F4E8, 0xFAF0E5, 0xF2F5E9]
        case (.diario, true): [0x28251F, 0x30231F, 0x242B22]
        case (.arcade, false): [0xDFECFF, 0xE3F5FC, 0xFFE2E3]
        case (.arcade, true): [0x151F42, 0x102C42, 0x321820]
        case (.ticket, false): [0xFFFFFF, 0xFFFFFF, 0xFFFFFF]
        case (.ticket, true): [0x1B1826, 0x1B1826, 0x1B1826]
        case (.plano, false): [0xF8FCFF, 0xEDF6FF, 0xE6F1FF]
        case (.plano, true): [0x11305B, 0x153966, 0x194272]
        }
        return colorPlano(tonos[indice % tonos.count])
    }

    func fondoPromedioMeta(_ indice: Int) -> Color {
        switch diseno {
        case .arcade: colorPlano(oscuro ? 0x202D55 : 0xF3F8FF)
        case .terminal: colorPlano(oscuro ? 0x252E3D : 0xEDF3FC)
        case .plumon: colorPlano(oscuro ? 0x101722 : 0xF4F9FF)
        default: fondoRonda(indice)
        }
    }

    func bordeRonda(_ acento: Color) -> Color {
        switch diseno {
        case .clasico: tema.linea
        case .horizonte: colorPlano(oscuro ? 0x575286 : 0xCABADC)
        case .ticket: colorPlano(oscuro ? 0x3E3854 : 0x7D9C92)
        case .terminal: colorPlano(oscuro ? 0x49515D : 0xC3C7CC)
        case .plano: colorPlano(oscuro ? 0x669AEB : 0x3567B4)
        default: acento
        }
    }

    func fondoPanel(_ acento: Color) -> Color {
        let indice = (0..<3).first { tintaRonda($0) == acento } ?? 0
        return fondoRonda(indice)
    }

    var fondoIntento: Color {
        if diseno == .clasico { return tema.fondo }
        let hex: UInt32 = switch (diseno, oscuro) {
        case (.clasico, false): 0xE4EAF3
        case (.clasico, true): 0x293444
        case (.retro, false): 0xFFF8E1
        case (.retro, true): 0x242429
        case (.horizonte, false): 0xF7E5D9
        case (.horizonte, true): 0x2C2B4B
        case (.plumon, false): 0xFFFFFF
        case (.plumon, true): 0x0D0D0D
        case (.terminal, false): 0xFAFAFA
        case (.terminal, true): 0x282C34
        case (.diario, false): 0xF7F5EE
        case (.diario, true): 0x25211D
        case (.arcade, false): 0xEDF6FF
        case (.arcade, true): 0x111C39
        case (.ticket, false): 0xF8F4E9
        case (.ticket, true): 0x24273A
        case (.plano, false): 0xF7FBFF
        case (.plano, true): 0x071838
        }
        return colorPlano(hex)
    }

    func tintaRonda(_ indice: Int) -> Color {
        tinta(diseno == .retro ? indice + 1 : indice)
    }

}

private struct PanelFichaCompetencia: ViewModifier {
    let diseno: DisenoApp
    let tema: TemaApp
    let tinta: Color
    var intensidad: Double = 0
    var activo = true

    @Environment(\.retro) private var retro
    @Environment(\.plumon) private var plumon
    @Environment(\.horizonte) private var horizonte
    @ViewBuilder
    func body(content: Content) -> some View {
        if !activo {
            content
        } else {
            let arte = ArteFichaCompetencia(diseno: diseno, oscuro: tema.colorScheme == .dark, tema: tema)
            let color = arte.fondoPanel(tinta)
            let borde = arte.bordeRonda(tinta)
            switch diseno {
            case .clasico:
                content.background(color, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(tema.linea.opacity(0.65), lineWidth: 1)
                            .allowsHitTesting(false)
                    }
            case .retro:
                content
                    .foregroundStyle(intensidad >= 0.9 ? retro.tinta : retro.texto)
                    .cajaRetro(intensidad >= 0.9 ? tinta : retro.papel, radio: 10, desplazamiento: 2)
            case .horizonte:
                let forma = RoundedRectangle(cornerRadius: 13)
                content.background {
                    forma.fill(intensidad == 0.14 ? color : horizonte.superficieSolida)
                }
                .overlay { forma.strokeBorder(horizonte.borde).allowsHitTesting(false) }
            case .plumon:
                content.background(plumon.fondo, in: RoundedRectangle(cornerRadius: 9))
                    .marcoPlumon(color: plumon.tinta, semilla: 1432, grosor: 1.6, radio: 9)
            case .terminal:
                let paleta = tema.paletaTerminal
                content.background(paleta.superficie)
                    .overlay { Rectangle().strokeBorder(paleta.borde).allowsHitTesting(false) }
            case .diario:
                content.background(color, in: RoundedRectangle(cornerRadius: 5))
                    .recorteDiario(tema.paletaDiario, radio: 5, sombra: 2)
            case .arcade:
                content.marcoArcade(tema.paletaArcade, fondo: color,
                                 borde: tinta, paso: 4, doble: false, sombra: CGSize(width: 2, height: 2))
            case .ticket:
                content.marcoTicket(tema.paletaTicket, corte: .lateral(0.5), fondo: color, borde: borde, radio: 8, mordida: 4)
            case .plano:
                content.placaPlano(tema.paletaPlano, fondo: color, borde: borde, corte: 8)
            }
        }
    }
}

private extension View {
    @ViewBuilder
    func modifierControlFicha(diseno: DisenoApp, tema: TemaApp, tinte: Color, volver: Bool) -> some View {
        if diseno == .clasico {
            if #available(iOS 26, *) {
                if volver {
                    glassEffect(.regular.interactive(), in: .circle)
                } else {
                    glassEffect(.regular.interactive(), in: .capsule)
                }
            } else {
                background(.regularMaterial, in: Capsule())
            }
        } else if diseno == .arcade {
            let paleta = tema.paletaArcade
            let fondo = volver ? paleta.tinta(.azul) : colorPlano(0xA9DDFF)
            foregroundStyle(volver ? .white : paleta.textoSobreClaro)
                .marcoArcade(paleta, fondo: fondo, borde: paleta.borde, paso: 4, doble: false,
                             sombra: CGSize(width: 2, height: 2))
        } else if diseno == .ticket {
            let paleta = tema.paletaTicket
            let indigo = colorPlano(paleta.oscura ? 0x414C77 : 0x405094)
            let fondo = volver ? indigo : paleta.tinta(.oro)
            foregroundStyle(volver ? .white : colorPlano(0x121A2B))
                .marcoTicket(paleta, corte: .lateral(0.5), fondo: fondo, borde: fondo, radio: 7, mordida: 4)
        } else {
            modifier(PanelFichaCompetencia(diseno: diseno, tema: tema, tinta: tinte,
                                          intensidad: diseno == .retro ? 1 : volver ? 0.13 : 0.24))
        }
    }
}

private struct DetalleCompetenciaView<Fondo: View, Estado: View>: View {
    let competencia: CompetenciaSimulada
    let diseno: DisenoApp
    let fecha: String
    let texto: Color
    let secundario: Color
    let fondo: Fondo
    let estado: Estado
    let repetir: (ConfiguracionCompetencia) async -> Bool

    @Environment(\.dismiss) private var cerrar
    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var retro
    @Environment(\.dynamicTypeSize) private var tipoDinamico
    @Environment(\.colorScheme) private var esquema
    @State private var repitiendo = false
    @State private var errorRepetir = false

    private let localeNumerico = Locale(identifier: "en_US_POSIX")
    private var arte: ArteFichaCompetencia { ArteFichaCompetencia(diseno: diseno, oscuro: esquema == .dark, tema: tema) }
    private var formato: FormatoCompetencia { competencia.configuracion.formato }

    var body: some View {
        VStack(spacing: 0) {
            cabecera
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    ficha
                    VStack(alignment: .leading, spacing: 8) {
                        tituloSeccion("Promedios por ronda", sello: retro.lavanda)
                        promedios
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        tituloSeccion("Resumen", sello: retro.lima)
                        resumenTematico
                    }
                    ForEach(competencia.rondas) { ronda in
                        tarjetaRonda(ronda)
                    }
                }
                .frame(maxWidth: 580)
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 24)
                .frame(maxWidth: .infinity)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .background { fondo }
        .foregroundStyle(texto)
        .tint(diseno == .clasico ? tema.acento : texto)
        .toolbar(.hidden, for: .navigationBar)
        .alert("No se pudo cargar la configuración.", isPresented: $errorRepetir) {
            Button("Aceptar", role: .cancel) {}
        }
    }

    private var cabecera: some View {
        VStack(spacing: 7) {
            if #available(iOS 26, *), diseno == .clasico {
                GlassEffectContainer(spacing: 10) { accionesCabecera }
            } else {
                accionesCabecera
            }
            if diseno == .diario {
                RegistroDiario(paleta: tema.paletaDiario)
            } else {
                Rectangle().fill(reglaSolida).frame(height: 1)
                    .accessibilityHidden(true)
            }
        }
        .frame(maxWidth: 580)
        .padding(.horizontal, 16)
        .padding(.top, 6)
        .frame(maxWidth: .infinity)
    }

    private var accionesCabecera: some View {
        HStack(spacing: 9) {
            Button { cerrar() } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 17, weight: .semibold))
                    .frame(width: 44, height: 44)
                    .contentShape(Circle())
                    .modifierControlFicha(diseno: diseno, tema: tema, tinte: arte.tinta(1), volver: true)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Volver")

            tituloCabecera
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("competencia-detalle-titulo")
                .frame(maxWidth: .infinity, alignment: .leading)

            Button(action: repetirConfiguracion) {
                Text("Repetir")
                    .font(diseno == .terminal ? TerminalFuente.negrita.font(13) : .subheadline.weight(.semibold))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 11)
                    .frame(minHeight: 44)
                    .contentShape(Capsule())
                    .modifierControlFicha(diseno: diseno, tema: tema, tinte: arte.tinta(), volver: false)
            }
            .buttonStyle(.plain)
            .disabled(repitiendo)
        }
    }

    @ViewBuilder
    private var tituloCabecera: some View {
        let compacta: Font? = switch diseno {
        case .retro: .system(size: 17, weight: .black)
        case .horizonte: HorizonteTipografia.titulo(.headline, peso: .bold)
        case .terminal: TerminalFuente.negrita.font(14)
        case .diario: FuenteDiario.negrita.font(17)
        default: nil
        }
        if let compacta, !tipoDinamico.isAccessibilitySize {
            ViewThatFits(in: .horizontal) {
                Text("Detalle de competencia").font(compacta).fixedSize(horizontal: true, vertical: false)
                Text("Detalle de competencia").font(fuenteTitulo)
            }
        } else {
            Text("Detalle de competencia").font(fuenteTitulo)
        }
    }

    @ViewBuilder
    private var ficha: some View {
        if diseno == .ticket {
            let paleta = tema.paletaTicket
            let anchoTalon: CGFloat = 48
            contenidoFicha
                .padding(.leading, anchoTalon + 12)
                .padding(.trailing, 12)
                .padding(.vertical, 13)
                .background {
                    GeometryReader { espacio in
                        Color.clear.marcoTicket(paleta,
                            corte: .talon(anchoTalon / max(espacio.size.width, 1)),
                            radio: 10, mordida: 4,
                            franjas: [(.izquierda(anchoTalon), paleta.hero)])
                    }
                }
                .overlay(alignment: .leading) {
                    IconoPuzzle(categoria: competencia.configuracion.categoria, size: 22)
                        .foregroundStyle(.white)
                        .frame(width: anchoTalon)
                        .accessibilityHidden(true)
                        .allowsHitTesting(false)
                }
        } else {
            contenidoFicha
                .padding(.horizontal, 14)
                .padding(.vertical, 13)
                .modifier(PanelFichaCompetencia(diseno: diseno, tema: tema, tinta: arte.tinta(), intensidad: 0.14))
        }
    }

    private var contenidoFicha: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .center, spacing: 12) {
                datos.fixedSize(horizontal: true, vertical: false)
                Spacer(minLength: 0)
                estado.fixedSize(horizontal: true, vertical: false)
            }
            VStack(alignment: .leading, spacing: 8) {
                datos
                estado
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var datos: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text("\(competencia.configuracion.categoria) · \(formato.rawValue)")
                .font(diseno == .arcade ? FuenteArcade.pixel(15) : fuenteTitulo)
            Text(fecha)
                .font(.footnote)
                .foregroundStyle(secundario)
        }
    }

    private var fuenteTitulo: Font {
        switch diseno {
        case .retro: .system(.title3, weight: .black)
        case .horizonte: HorizonteTipografia.titulo(.title3, peso: .bold)
        case .plumon: PlumonTipografia.titulo(.title3, peso: .bold)
        case .terminal: TerminalFuente.negrita.font(17)
        case .diario: FuenteDiario.negrita.font(20)
        case .arcade: FuenteArcade.pixel(12)
        case .ticket: FuenteTicket.titulo(20)
        case .plano: FuentePlano.titulo(20)
        case .clasico: .title3.bold()
        }
    }

    private var fuenteSeccion: Font {
        switch diseno {
        case .arcade: FuenteArcade.pixel(12)
        case .terminal: TerminalFuente.negrita.font(15)
        case .ticket: FuenteTicket.titulo(17)
        case .plano: FuentePlano.titulo(17)
        case .horizonte: HorizonteTipografia.titulo(.headline, peso: .bold)
        case .diario: FuenteDiario.negrita.font(17)
        case .plumon: PlumonTipografia.titulo(.headline, peso: .bold)
        default: .headline
        }
    }

    private var fuenteCifra: Font {
        switch diseno {
        case .terminal: TerminalFuente.negrita.font(19)
        case .retro, .arcade: .system(.title3, design: .monospaced, weight: .bold)
        case .horizonte: HorizonteTipografia.titulo(.title3, peso: .bold)
        case .plumon: PlumonTipografia.cifra(.title3, peso: .bold)
        case .diario: FuenteDiario.negrita.font(20)
        case .ticket: FuenteTicket.titulo(21)
        case .plano: FuentePlano.titulo(20)
        case .clasico: .title3.weight(.semibold)
        }
    }

    private func cifra(_ valor: String) -> some View {
        Text(valor).font(fuenteCifra).monospacedDigit()
            .lineLimit(1).minimumScaleFactor(0.76)
    }

    @ViewBuilder
    private func tituloSeccion(_ titulo: LocalizedStringKey, sello: Color? = nil) -> some View {
        if diseno == .retro, let sello {
            SelloRetro(texto: Text(titulo), color: sello, destacado: true)
                .textCase(.uppercase)
                .accessibilityAddTraits(.isHeader)
        } else {
            Text(titulo).font(fuenteSeccion).accessibilityAddTraits(.isHeader)
        }
    }

    private func promedio(_ ronda: RondaCompetencia) -> String {
        FormatoVisualTiempo.compacto.aplicar(ronda.promedio(formato: formato).texto(locale: localeNumerico))
    }

    @ViewBuilder
    private var promedios: some View {
        let rondas = competencia.rondas
        if arte.compacto {
            VStack(spacing: diseno == .ticket ? 6 : 0) {
                ForEach(rondas) { ronda in
                    let color = arte.tinta(ronda.indice)
                    HStack(spacing: 9) {
                        marcaSeccion(color)
                        Text(LocalizedStringKey(nombreRonda(competencia, indice: ronda.indice)))
                            .font(diseno == .terminal ? TerminalFuente.media.font(13) : .subheadline.weight(.medium))
                            .frame(maxWidth: .infinity, alignment: .leading)
                        cifra(promedio(ronda))
                        marcaMeta(ronda)
                    }
                    .padding(.horizontal, 10)
                    .frame(minHeight: 38)
                    .background(diseno == .ticket ? .clear : arte.fondoRonda(ronda.indice))
                    .modifier(PanelFichaCompetencia(diseno: diseno, tema: tema, tinta: color, intensidad: 0.14, activo: diseno == .ticket))
                    if ronda.id != rondas.last?.id && diseno != .ticket {
                        separador(color)
                    }
                }
            }
            .modifier(PanelFichaCompetencia(diseno: diseno, tema: tema, tinta: arte.tinta(), activo: diseno != .ticket))
        } else {
            let columnas = tipoDinamico.isAccessibilitySize ? 1 : arte.tresColumnas && rondas.count == 3 ? 3 : 2
            ForEach(Array(stride(from: 0, to: rondas.count, by: columnas)), id: \.self) { inicio in
                HStack(spacing: 8) {
                    ForEach(rondas[inicio..<min(inicio + columnas, rondas.count)]) { ronda in
                        tarjetaPromedio(ronda)
                    }
                }
            }
        }
    }

    private func tarjetaPromedio(_ ronda: RondaCompetencia) -> some View {
        let color = arte.tintaRonda(ronda.indice)
        return VStack(alignment: .leading, spacing: 4) {
            Text(LocalizedStringKey(nombreRonda(competencia, indice: ronda.indice)))
                .font(.caption.weight(.semibold))
                .padding(.horizontal, diseno == .retro ? 5 : 0)
                .padding(.vertical, diseno == .retro ? 2 : 0)
                .foregroundStyle(diseno == .retro ? colorPlano(0x1D2520) : texto)
                .background(diseno == .retro ? color : .clear, in: RoundedRectangle(cornerRadius: 4))
            HStack(spacing: 3) {
                cifra(promedio(ronda))
                Spacer(minLength: 0)
                marcaMeta(ronda)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 7)
        .frame(maxWidth: .infinity, minHeight: arte.tresColumnas ? 61 : 51, alignment: .leading)
        .modifier(PanelFichaCompetencia(diseno: diseno, tema: tema, tinta: color, intensidad: 0.14))
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func marcaMeta(_ ronda: RondaCompetencia) -> some View {
        if competencia.clasifica(ronda: ronda) {
            Image(systemName: "checkmark")
                .font(.caption.bold())
                .foregroundStyle(diseno == .retro && !arte.oscuro ? colorPlano(0x175139) : tintaMeta)
                .accessibilityLabel("Cumple la meta")
        }
    }

    private func separador(_ color: Color) -> some View {
        Rectangle().fill(reglaSolida).frame(height: 1)
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private func marcaSeccion(_ color: Color) -> some View {
        switch diseno {
        case .terminal:
            Image(systemName: "chevron.right").font(.caption2.bold()).foregroundStyle(color)
                .accessibilityHidden(true)
        case .plumon:
            PlumonLineaForma(semilla: 27, grosor: 3, vertical: true)
                .fill(color).frame(width: 5, height: 16).accessibilityHidden(true)
        case .diario, .ticket:
            Rectangle().fill(color).frame(width: 4, height: 15).accessibilityHidden(true)
        default:
            EmptyView()
        }
    }

    private var resumenTematico: some View {
        let marcas: [(LocalizedStringKey, String)] = [
            ("Mejor tiempo", competencia.mejorTiempo.map { tiempo(RondaCompetencia.textoIntento($0, locale: localeNumerico)) } ?? "—"),
            ("Peor tiempo", competencia.peorTiempo.map { tiempo(RondaCompetencia.textoIntento($0, locale: localeNumerico)) } ?? "—"),
            (formato == .ao5 ? "Mejor Ao5" : "Mejor Mo3", competencia.mejorPromedio.map {
                tiempo(ConfiguracionCompetencia.texto($0, locale: localeNumerico))
            } ?? "—"),
            ("DNF", "\(competencia.cantidadDNF)")
        ]
        let agrupado = [.plumon, .terminal, .diario].contains(diseno)
        let columnas = tipoDinamico.isAccessibilitySize || diseno == .terminal ? 1 : 2
        return VStack(spacing: agrupado ? 0 : 8) {
            ForEach(Array(stride(from: 0, to: marcas.count, by: columnas)), id: \.self) { inicio in
                if agrupado && inicio > 0 {
                    lineaResumen
                }
                HStack(spacing: agrupado ? 0 : 8) {
                    ForEach(inicio..<min(inicio + columnas, marcas.count), id: \.self) { indice in
                        if agrupado && indice > inicio {
                            Rectangle().fill(reglaSolida).frame(width: 1)
                                .accessibilityHidden(true)
                        }
                        marcaResumen(marcas[indice].0, valor: marcas[indice].1, indice: indice)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
            }
        }
        .modifier(PanelFichaCompetencia(diseno: diseno, tema: tema, tinta: arte.tinta(), activo: agrupado))
    }

    @ViewBuilder
    private var lineaResumen: some View {
        if diseno == .plumon {
            reglaPlumon(arte.tinta(), semilla: 51)
        } else {
            separador(arte.tinta())
        }
    }

    @ViewBuilder
    private func marcaResumen(_ titulo: LocalizedStringKey, valor: String, indice: Int) -> some View {
        let (fondo, tinta) = arte.coloresResumen(indice)
        if diseno == .terminal {
            HStack(spacing: 8) {
                marcaSeccion(tinta)
                Text(titulo).font(TerminalFuente.media.font(12))
                Spacer(minLength: 5)
                cifra(valor).foregroundStyle(tinta)
            }
            .padding(.horizontal, 10)
            .frame(minHeight: 31)
            .background(fondo)
            .accessibilityElement(children: .combine)
        } else if diseno == .diario {
            VStack(alignment: .leading, spacing: 0) {
                Text(titulo).font(.caption.weight(.semibold))
                    .foregroundStyle(esquema == .dark ? colorPlano(0x171310) : .white)
                    .padding(.horizontal, 9).padding(.vertical, 4)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(tinta)
                cifra(valor).foregroundStyle(tinta)
                    .padding(.horizontal, 9).padding(.vertical, 5)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .background(fondo)
            .accessibilityElement(children: .combine)
        } else {
            let contenido = VStack(alignment: .leading, spacing: 3) {
                Text(titulo).font(diseno == .retro ? .system(.caption, design: .monospaced, weight: .semibold) : .caption.weight(.medium))
                cifra(valor)
                if diseno == .ticket {
                    Capsule().fill(tinta).frame(width: 22, height: 3).accessibilityHidden(true)
                } else if diseno == .plumon {
                    PlumonSubrayadoForma(semilla: 52 + indice, grosor: 2.3)
                        .fill(tinta)
                        .frame(width: 28, height: 4)
                        .accessibilityHidden(true)
                }
            }
            .foregroundStyle(diseno == .ticket ? texto : tinta)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .accessibilityElement(children: .combine)

            switch diseno {
            case .retro:
                contenido.cajaRetro(fondo, radio: 8, desplazamiento: 3, grosor: 1.7,
                                   borde: arte.oscuro && indice >= 2 ? retro.linea : retro.tinta)
            case .horizonte:
                contenido.background {
                    RoundedRectangle(cornerRadius: 11)
                        .fill(fondo)
                }
                .overlay { RoundedRectangle(cornerRadius: 11).strokeBorder(arte.bordeRonda(tinta)).allowsHitTesting(false) }
            case .plumon:
                contenido.background(fondo)
            case .arcade:
                contenido.marcoArcade(tema.paletaArcade, fondo: fondo, borde: tinta, paso: 3, doble: false,
                                      sombra: CGSize(width: 2, height: 2))
            case .ticket:
                contenido.marcoTicket(tema.paletaTicket, corte: .lateral(0.5), fondo: fondo,
                                      borde: arte.bordeRonda(tinta), radio: 6, mordida: 4)
            case .plano:
                contenido.placaPlano(tema.paletaPlano, fondo: fondo, borde: tinta, corte: 7)
            case .clasico:
                contenido.background(fondo, in: RoundedRectangle(cornerRadius: 9))
            default:
                contenido
            }
        }
    }

    private func tiempo(_ valor: String) -> String {
        FormatoVisualTiempo.compacto.aplicar(valor)
    }

    private var reglaSolida: Color { diseno == .clasico ? tema.linea : colorPlano(esquema == .dark ? 0x3C424C : 0xCBD0D7) }

    private var tintaMeta: Color {
        esquema == .dark ? Color(red: 0.55, green: 0.86, blue: 0.66) : Color(red: 0.12, green: 0.40, blue: 0.25)
    }

    private func tarjetaRonda(_ ronda: RondaCompetencia) -> some View {
        let descartes = ronda.descartes(formato: formato)
        let meta = corteEn(competencia.configuracion, indice: ronda.indice)
        let color = arte.tintaRonda(ronda.indice)
        let titulo = LocalizedStringKey(nombreRonda(competencia, indice: ronda.indice))
        let primeraRondaRetro = diseno == .retro && ronda.indice == 0
        let tintaMeta: Color? = primeraRondaRetro ? .white : nil
        return VStack(alignment: .leading, spacing: 8) {
            encabezadoRonda(titulo, color: color)
            HStack(alignment: .top, spacing: 16) {
                datoRonda("Promedio", valor: promedio(ronda), tinta: tintaMeta)
                datoRonda("Meta", valor: meta.map {
                    FormatoVisualTiempo.compacto.aplicar(ConfiguracionCompetencia.texto($0, locale: localeNumerico))
                } ?? "—", tinta: tintaMeta)
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 7)
            .background {
                if diseno == .retro {
                    let fondo = primeraRondaRetro
                        ? colorPlano(0x2664B5)
                        : fondoMetaRonda(color)
                    Color.clear.cajaRetro(fondo, radio: 7, desplazamiento: 2, grosor: 1.5)
                } else {
                    Color.clear.placaDatoTorneo(diseno, tema: tema,
                        fondo: arte.fondoPromedioMeta(ronda.indice), borde: arte.bordeRonda(color))
                }
            }
            if diseno == .ticket {
                PerforacionTicket(color: esquema == .dark ? color : tema.paletaTicket.borde)
            }
            if ronda.intentos.isEmpty {
                Text("Sin intentos registrados")
                    .font(.footnote)
                    .foregroundStyle(secundario)
            } else {
                VStack(spacing: diseno == .retro ? 7 : 0) {
                    ForEach(Array(ronda.intentos.enumerated()), id: \.element.id) { indice, intento in
                        if diseno != .retro {
                            reglaIntento(color, indice: indice)
                        }
                        let fila = IntentoHistorialCompetencia(
                            intento: intento, indice: indice, descartado: descartes.contains(intento.id),
                            valor: FormatoVisualTiempo.compacto.aplicar(RondaCompetencia.textoIntento(intento, locale: localeNumerico)),
                            texto: texto, secundario: secundario, arte: arte, acento: color
                        )
                        if diseno == .retro {
                            fila.padding(.horizontal, 9)
                                .cajaRetro(indice.isMultiple(of: 2) ? fondoMetaRonda(color) : retro.papel,
                                          radio: 6, desplazamiento: 2, grosor: 1.5)
                        } else {
                            fila
                        }
                    }
                }
            }
        }
        .padding(12)
        .modifier(PanelFichaCompetencia(diseno: diseno, tema: tema, tinta: color, intensidad: 0.055))
        .accessibilityIdentifier("competencia-detalle-ronda-\(ronda.indice)")
    }

    @ViewBuilder
    private func encabezadoRonda(_ titulo: LocalizedStringKey, color: Color) -> some View {
        switch diseno {
        case .retro:
            tituloSeccion(titulo, sello: color)
        case .arcade:
            tituloSeccion(titulo).foregroundStyle(esquema == .dark ? color : texto)
                .padding(.leading, 6)
                .overlay(alignment: .leading) { Rectangle().fill(color).frame(width: 3) }
        default:
            HStack(spacing: 6) {
                marcaSeccion(color)
                tituloSeccion(titulo)
            }
        }
    }

    private func fondoMetaRonda(_ color: Color) -> Color {
        if diseno == .arcade && color == arte.tintaRonda(0) {
            return arte.fondoIntento
        }
        if diseno == .terminal { return tema.paletaTerminal.elevada }
        if diseno == .plumon { return tema.texto.opacity(0.06) }

        if diseno == .retro {
            return esquema == .dark ? colorPlano(0x252427) : colorPlano(0xF3EFDC)
        } else {
            return color.opacity(diseno == .clasico ? 0.12 : 0.17)
        }
    }

    @ViewBuilder
    private func reglaIntento(_ color: Color, indice: Int) -> some View {
        switch diseno {
        case .clasico:
            Divider().overlay(reglaSolida).accessibilityHidden(true)
        case .plumon:
            reglaPlumon(color, semilla: 110 + indice)
        case .ticket:
            separador(tema.paletaTicket.borde)
        default:
            separador(color)
        }
    }

    private func reglaPlumon(_ color: Color, semilla: Int) -> some View {
        PlumonLineaForma(semilla: semilla, grosor: 1.2, curvatura: 0.55)
            .fill(color)
            .frame(height: 2)
            .accessibilityHidden(true)
    }

    private func datoRonda(_ titulo: LocalizedStringKey, valor: String, tinta: Color? = nil) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(titulo).font(diseno == .retro ? .system(.caption, design: .monospaced, weight: .semibold) : .caption).foregroundStyle(tinta ?? secundario)
            cifra(valor).foregroundStyle(tinta ?? texto)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private func repetirConfiguracion() {
        repitiendo = true
        Task {
            errorRepetir = !(await repetir(competencia.configuracion))
            repitiendo = false
        }
    }
}

private struct IntentoHistorialCompetencia: View {
    let intento: Tiempo
    let indice: Int
    let descartado: Bool
    let valor: String
    let texto: Color
    let secundario: Color
    let arte: ArteFichaCompetencia
    let acento: Color

    private var terminal: Bool { arte.diseno == .terminal }
    private var tintaFlecha: Color {
        guard expandido else { return secundario }
        return arte.diseno == .retro && !arte.oscuro ? texto : acento
    }

    @State private var expandido = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button { expandido.toggle() } label: {
                HStack(spacing: 10) {
                    Text("Intento \(indice + 1)")
                    Spacer(minLength: 4)
                    Text(valor).font(terminal ? TerminalFuente.negrita.font(16) : arte.diseno == .retro ? .system(.subheadline, design: .monospaced, weight: .semibold) : .body.weight(.semibold))
                        .monospacedDigit().strikethrough(descartado)
                        .foregroundStyle(descartado ? secundario : texto)
                    Image(systemName: expandido ? "chevron.up" : "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(tintaFlecha)
                        .accessibilityHidden(true)
                }
                .font(terminal ? TerminalFuente.media.font(13) : .subheadline)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint(expandido ? Text("Ocultar detalle") : Text("Ver detalle del intento"))
            .accessibilityValue(descartado ? Text("Descartado") : Text(""))
            if expandido {
                ContenidoIntentoHistorial(intento: intento, arte: arte, acento: acento, texto: texto, secundario: secundario)
            }
        }
    }
}

private struct ContenidoIntentoHistorial: View {
    let intento: Tiempo
    let arte: ArteFichaCompetencia
    let acento: Color
    let texto: Color
    let secundario: Color

    @Environment(\.temaApp) private var tema
    @Environment(\.locale) private var locale

    private var diseno: DisenoApp { arte.diseno }

    private var tintaPanel: Color {
        switch (diseno, arte.oscuro) {
        case (.horizonte, true): colorPlano(0xE0C4FF)
        default: acento
        }
    }

    private var tintaPenalizacion: Color {
        switch intento.penalizacion {
        case .ninguna: secundario
        case .masDos: colorPlano(arte.oscuro ? 0xFFD181 : 0x80530D)
        case .dnf: colorPlano(arte.oscuro ? 0xFFB0B0 : 0xA02637)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            let penalizacion = String(localized: String.LocalizationValue(intento.penalizacion.titulo), locale: locale)
            Text("Penalización: \(penalizacion)")
                .font(diseno == .terminal ? TerminalFuente.media.font(12, relativa: .footnote) : .footnote)
                .foregroundStyle(tintaPenalizacion)

            VStack(alignment: .leading, spacing: 4) {
                etiquetaMezcla
                Text(mezcla)
                    .font(diseno == .terminal ? TerminalFuente.seminegrita.font(15) : .body.monospaced().weight(.medium))
                    .foregroundStyle(texto)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.horizontal, diseno == .diario ? 13 : 11)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .modifier(SuperficieIntentoHistorial(arte: arte, tema: tema, acento: tintaPanel))
        .padding(.bottom, diseno == .retro ? 10 : 8)
        .accessibilityIdentifier("competencia-intento-expandido")
    }

    private var mezcla: AttributedString {
        let cadena = intento.scramble.isEmpty ? "—" : intento.scramble
        guard [.arcade, .ticket, .terminal, .diario, .plano].contains(diseno) else { return AttributedString(cadena) }

        var texto = AttributedString(cadena)
        var fin = cadena.startIndex
        while let inicio = cadena[fin...].firstIndex(where: { !$0.isWhitespace }) {
            fin = cadena[inicio...].firstIndex(where: \.isWhitespace) ?? cadena.endIndex
            let giro = cadena[inicio..<fin]
            if let rango = Range(inicio..<fin, in: texto), let tinta = tintaMezcla(giro) {
                texto[rango].foregroundColor = tinta
            }
        }
        return texto
    }

    private func tintaMezcla(_ giro: Substring) -> Color? {
        let cara = giro.first?.uppercased()
        let n = arte.oscuro
        let hex: UInt32
        switch diseno {
        case .arcade:
            switch cara {
            case "U", "D": hex = n ? 0x93F77D : 0x146137
            case "R", "L": hex = n ? 0x9ABFFF : 0x1F47B7
            case "F", "B": hex = n ? 0xFF7E85 : 0xAB2028
            default: return nil
            }
        case .terminal:
            if giro.contains("2") { hex = n ? 0xE5C07B : 0x875B00 }
            else if giro.contains("'") || giro.contains("′") { hex = n ? 0xC678DD : 0xA626A4 }
            else { return nil }
        case .diario:
            switch cara {
            case "R", "L": hex = n ? 0x6EA8FF : 0x1E56C5
            case "U", "D": hex = n ? 0xFF6B5B : 0xA62A1E
            case "F", "B": hex = n ? 0x45D49B : 0x147D54
            default: return nil
            }
        case .plano:
            switch cara {
            case "U", "D": hex = n ? 0xFFD84D : 0x8D4C00
            case "R", "L": hex = n ? 0x38E8FF : 0x0369A1
            case "F": hex = n ? 0xFF6B7A : 0xBC183B
            case "B": hex = n ? 0x3CE89E : 0x047857
            default: return nil
            }
        case .ticket:
            switch cara {
            case "U", "D": hex = n ? 0xFFB830 : 0x805615
            case "R": hex = n ? 0xFF788E : 0xB72440
            case "L": hex = n ? 0x2EE6A6 : 0x20715B
            case "F": hex = n ? 0xA2AEFF : 0x2E44C8
            case "B": hex = n ? 0xC084FC : 0x7334C1
            default: return nil
            }
        default: return nil
        }
        return colorPlano(hex)
    }

    @ViewBuilder
    private var etiquetaMezcla: some View {
        let etiqueta = Text("Mezcla")
        switch diseno {
        case .retro:
            etiqueta.font(.system(.caption, design: .monospaced, weight: .bold))
                .foregroundStyle(colorPlano(0x1D2520))
                .padding(.horizontal, 5)
                .padding(.vertical, 2)
                .background(acento, in: RoundedRectangle(cornerRadius: 3))
        case .plumon:
            etiqueta.font(PlumonTipografia.etiqueta(.caption, peso: .bold))
                .foregroundStyle(acento)
                .padding(.horizontal, 4)
                .padding(.bottom, 3)
                .background(acento.opacity(arte.oscuro ? 0.22 : 0.14), in: RoundedRectangle(cornerRadius: 2))
                .overlay(alignment: .bottom) {
                    PlumonSubrayadoForma(semilla: 181, grosor: 2)
                        .fill(acento)
                        .frame(height: 3)
                        .accessibilityHidden(true)
                }
        case .terminal:
            HStack(spacing: 5) {
                Image(systemName: "chevron.right")
                    .font(.system(size: 9, weight: .semibold))
                    .accessibilityHidden(true)
                etiqueta.font(TerminalFuente.negrita.font(12, relativa: .caption))
            }
            .foregroundStyle(acento)
        case .arcade:
            HStack(spacing: 5) {
                Rectangle().fill(acento).frame(width: 5, height: 5).accessibilityHidden(true)
                etiqueta.font(.caption.weight(.semibold))
            }
            .foregroundStyle(acento)
        case .plano:
            HStack(spacing: 5) {
                FormaCotaIntento()
                    .stroke(acento, lineWidth: 1)
                    .frame(width: 16, height: 8)
                    .accessibilityHidden(true)
                etiqueta.font(FuentePlano.titulo(13))
            }
            .foregroundStyle(colorPlano(arte.oscuro ? 0xFFD84D : 0x8D4C00))
        default:
            etiqueta.font(.caption.weight(.semibold))
                .foregroundStyle(diseno == .clasico ? texto : tintaPanel)
        }
    }
}

private struct FormaCotaIntento: Shape {
    func path(in rect: CGRect) -> Path {
        let y = rect.midY
        let radio = min(3.0, rect.width / 4)
        return Path { trazo in
            trazo.move(to: CGPoint(x: rect.minX, y: y))
            trazo.addLine(to: CGPoint(x: rect.maxX, y: y))
            for (x, direccion) in [(rect.minX, 1.0), (rect.maxX, -1.0)] {
                trazo.move(to: CGPoint(x: x + radio * direccion, y: y - radio))
                trazo.addLine(to: CGPoint(x: x, y: y))
                trazo.addLine(to: CGPoint(x: x + radio * direccion, y: y + radio))
            }
        }
    }
}

private struct SuperficieIntentoHistorial: ViewModifier {
    let arte: ArteFichaCompetencia
    let tema: TemaApp
    let acento: Color

    @ViewBuilder
    func body(content: Content) -> some View {
        let fondo = arte.fondoIntento
        switch arte.diseno {
        case .clasico:
            content.background(fondo, in: RoundedRectangle(cornerRadius: 9))
        case .retro:
            content.cajaRetro(fondo, radio: 6, desplazamiento: 2, grosor: 1.5)
        case .horizonte:
            let forma = RoundedRectangle(cornerRadius: 8)
            content.background {
                forma.fill(fondo)
            }
            .overlay { forma.strokeBorder(arte.bordeRonda(acento)).allowsHitTesting(false) }
        case .plumon:
            content.background(fondo, in: RoundedRectangle(cornerRadius: 7))
        case .terminal:
            content.background(fondo)
                .overlay(alignment: .leading) { Rectangle().fill(acento).frame(width: 2).allowsHitTesting(false) }
        case .diario:
            content.recorteDiario(tema.paletaDiario, radio: 3, sombra: 0, fondo: fondo)
                .overlay(alignment: .leading) { Rectangle().fill(acento).frame(width: 3).allowsHitTesting(false) }
        case .arcade:
            content.marcoArcade(tema.paletaArcade, fondo: fondo, borde: acento, paso: 3, doble: false,
                                 sombra: CGSize(width: 1, height: 1))
        case .ticket:
            content.marcoTicket(tema.paletaTicket, corte: .esquinas, fondo: fondo,
                                borde: acento.opacity(0.58), radio: 6, mordida: 3.5, sombra: false)
        case .plano:
            content.placaPlano(tema.paletaPlano, fondo: fondo, borde: acento.opacity(0.68), corte: 6, grosor: 1)
        }
    }
}

// MARK: - Ayudas compartidas

private func estadoTexto(_ competencia: CompetenciaSimulada) -> LocalizedStringKey {
    guard let resultado = competencia.resultado else { return "En curso" }
    switch resultado {
    case .campeon:
        return "Campeón"
    case .finalista:
        return "Finalista"
    case .eliminado(let ronda):
        return "Eliminado en ronda \(ronda + 1)"
    }
}

private func rondasTexto(_ cantidad: Int) -> LocalizedStringKey {
    cantidad == 1 ? "1 ronda" : "\(cantidad) rondas"
}

private func nombreRonda(_ competencia: CompetenciaSimulada, indice: Int) -> String {
    let nombres = ConfiguracionCompetencia.nombresRondas(competencia.configuracion.cortes.count)
    guard nombres.indices.contains(indice) else { return "Ronda \(indice + 1)" }
    return nombres[indice]
}

private func corteEn(_ configuracion: ConfiguracionCompetencia, indice: Int) -> Int? {
    guard configuracion.cortes.indices.contains(indice) else { return nil }
    return configuracion.cortes[indice]
}

private func colorEstadoRetro(_ resultado: ResultadoCompetencia?, paleta: PaletaRetro) -> Color {
    switch resultado {
    case .campeon: paleta.lima
    case .finalista: paleta.amarillo
    case .eliminado: paleta.coral
    case nil: paleta.secundario
    }
}

private func colorEstadoHorizonte(_ resultado: ResultadoCompetencia?, paleta: PaletaHorizonte) -> Color {
    switch resultado {
    case .campeon: paleta.positivo
    case .finalista: paleta.advertencia
    case .eliminado: paleta.peligro
    case nil: paleta.secundario
    }
}
