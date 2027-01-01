import SwiftUI

struct CronometroCompetenciaView: View {
    @ObservedObject var simulador: SimuladorCompetencia
    let competencia: CompetenciaSimulada
    let ronda: RondaCompetencia
    let diseno: DisenoApp
    let cerrar: () -> Void
    let mostrarHistorial: () -> Void

    @Environment(\.temaApp) private var tema
    @Environment(\.self) private var entorno
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon
    private var estiloRetro: Bool { diseno == .retro }
    private var estiloHorizonte: Bool { diseno == .horizonte }
    private var estiloPlumon: Bool { diseno == .plumon }
    private let localeTiempo = Locale(identifier: "en_US_POSIX")
    @Environment(\.locale) private var localeApp
    @Environment(\.dynamicTypeSize) private var tipoDinamico
    @ScaledMetric(relativeTo: .title3) private var tamanoTituloSalida = 21.5
    @ScaledMetric(relativeTo: .footnote) private var tamanoRotuloSalida = 15.6
    @ScaledMetric(relativeTo: .subheadline) private var tamanoDatoSalida = 18.0
    @AppStorage(AjustesInicioCronometro.claveMantenerParaIniciar) private var mantener = AjustesInicioCronometro.mantenerPredeterminado
    @AppStorage(AjustesInicioCronometro.claveTiempoEspera) private var espera = AjustesInicioCronometro.esperaPredeterminada
    @AppStorage(AjustesInicioCronometro.claveTamanoScramble) private var tamanoScramble = AjustesInicioCronometro.tamanoScramblePredeterminado
    @AppStorage(AjustesInicioCronometro.claveMostrarScramble) private var mostrarScramble = AjustesInicioCronometro.mostrarScramblePredeterminado
    @AppStorage(AjustesInicioCronometro.claveTamanoTimer) private var tamanoTimer = AjustesInicioCronometro.tamanoTimerPredeterminado
    @AppStorage(AjustesInicioCronometro.claveFuenteTimer) private var fuenteTimer = AjustesInicioCronometro.fuenteTimerPredeterminada
    @AppStorage(AjustesInicioCronometro.claveFuenteScramble) private var fuenteScramble = AjustesInicioCronometro.fuenteScramblePredeterminada

    @State private var mostrarDiagrama = false
    @State private var reintentos = 0
    @State private var alturaCajaCronometro: CGFloat = 0
    private var movimiento = Movimiento()

    private var intentoActivo: Bool { simulador.timerState.intentoActivo }
    private var configuracion: ConfiguracionCompetencia { competencia.configuracion }
    private var tipo: FormatoCompetencia { configuracion.formato }
    private var numeroIntento: Int { min(ronda.intentos.count + 1, tipo.cantidadIntentos) }
    private var mostrarResultados: Bool { !intentoActivo && !ronda.intentos.isEmpty }
    private let alturaResultados: CGFloat = 54
    private var fondo: Color {
        switch diseno {
        case .clasico, .terminal, .diario, .arcade, .ticket, .plano: tema.fondo
        case .retro: paleta.fondo
        case .horizonte: horizonte.fondo
        case .plumon: plumon.fondo
        }
    }
    private var texto: Color {
        switch diseno {
        case .clasico, .terminal, .diario, .arcade, .ticket, .plano: tema.texto
        case .retro: paleta.texto
        case .horizonte: horizonte.texto
        case .plumon: plumon.tinta
        }
    }

    var body: some View {
        GeometryReader { espacio in
            ZStack {
                if diseno == .plano { FondoPlano(paleta: tema.paletaPlano, activo: intentoActivo).ignoresSafeArea() }
                if estiloHorizonte {
                    HorizontePaisajeView(modo: .completo(atenuado: intentoActivo))
                }
                if tipoDinamico >= .xxxLarge || espacio.size.height < 620 {
                    ScrollView {
                        pantalla(alturaDesplazable: espacio.size.height).frame(minHeight: espacio.size.height)
                    }
                    .scrollDisabled(intentoActivo)
                    .scrollBounceBehavior(.basedOnSize)
                } else {
                    pantalla()
                }
                if diseno == .diario || diseno == .arcade || diseno == .ticket || diseno == .plano {
                    diagramaEditorial
                }
            }
        }
        .task(id: Carga(competencia: competencia.id, ronda: ronda.indice, intentos: ronda.intentos.count, reintento: reintentos)) {
            simulador.prepararScramble()
        }
    }

    private func pantalla(alturaDesplazable: CGFloat? = nil) -> some View {
        VStack(spacing: 8) {
            if !intentoActivo {
                cabeceraSalida.frame(minHeight: 44)
                VStack(alignment: .leading, spacing: 0) {
                    fichaSalida
                    mezclaDeRonda
                }
            }
            if let alturaDesplazable {
                cronometro(compensacionVertical: intentoActivo ? 0 : -260 * 0.05)
                    .frame(height: intentoActivo ? alturaDesplazable : 260)
            } else {
                cronometro(compensacionVertical: intentoActivo ? 0 : -alturaCajaCronometro * 0.05)
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { alturaCajaCronometro = $0 }
            }
            if mostrarResultados {
                resultados.frame(height: alturaDesplazable == nil ? alturaResultados : nil)
            }
        }
        .padding(.horizontal, intentoActivo ? 0 : 16)
        .padding(.top, intentoActivo ? 0 : 4)
        .padding(.bottom, intentoActivo ? 0 : 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    private var mezclaDeRonda: some View {
        let altura: CGFloat = tipoDinamico >= .xxxLarge ? 116 : 68
        let altoMaximo: CGFloat = tipoDinamico >= .xxxLarge ? 140 : 104
        let mezclaVisible = competencia.scramblePendiente ?? (competencia.rondaListaParaConfirmar ? ronda.intentos.last?.scramble : nil)
        if let mezcla = mezclaVisible, mostrarScramble {
            separadorSalida
            ViewThatFits(in: .vertical) {
                textoScramble(mezcla, paraSalida: true)
                    .fixedSize(horizontal: false, vertical: true)
                ScrollView {
                    textoScramble(mezcla, paraSalida: true)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxHeight: altoMaximo - 20)
            }
            .foregroundStyle(estiloRetro && paleta.oscura ? paleta.tinta : (tema.esArcade && tema.colorScheme == .dark ? .white : texto))
            .textSelection(.enabled)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: altura)
            .background { arteMezclaSalida }
        } else if !competencia.rondaListaParaConfirmar && (mostrarScramble || simulador.errorScramble) {
            separadorSalida
            Group {
                if simulador.errorScramble {
                    Button("Reintentar scramble") { reintentos += 1 }
                        .buttonStyle(.bordered)
                        .foregroundStyle(estiloRetro && paleta.oscura ? paleta.tinta : texto)
                } else {
                    ProgressView("Preparando mezcla…")
                        .foregroundStyle(estiloRetro && paleta.oscura ? paleta.tinta : texto)
                }
            }
            .frame(maxWidth: .infinity, minHeight: altura)
            .background { arteMezclaSalida }
        }
        if simulador.intentoPendiente != nil && !simulador.guardando {
            if diseno == .clasico {
                Button("Reintentar guardado", action: simulador.reintentarGuardado)
                    .buttonStyle(.borderedProminent)
                    .foregroundStyle(tema.textoSobreAcento)
            } else {
                Button("Reintentar guardado", action: simulador.reintentarGuardado)
                    .buttonStyle(.borderedProminent)
            }
        }
    }

    @ViewBuilder
    private var cabeceraSalida: some View {
        if diseno != .clasico {
            HStack(spacing: 8) {
                pausarSalida
                tituloRondaCabecera
                HStack(spacing: 6) {
                    controlSalida(.historial, accion: mostrarHistorial)
                    controlDiagramaSalida
                }
            }
        } else if #available(iOS 26, *) {
            GlassEffectContainer(spacing: 6) {
                cabeceraClasicaSalida
            }
        } else {
            cabeceraClasicaSalida
        }
    }

    private var cabeceraClasicaSalida: some View {
        HStack(spacing: 8) {
            pausarSalida.fondoControlesCabecera()
            tituloRondaCabecera
            HStack(spacing: 0) {
                controlSalida(.historial, accion: mostrarHistorial)
                controlDiagramaSalida
            }
            .fondoControlesCabecera()
        }
        .labelStyle(.iconOnly)
        .buttonStyle(.borderless)
    }

    private func nombreRondaCabecera(_ nombre: String) -> String {
        let esIngles = localeApp.language.languageCode?.identifier == "en"
        switch nombre {
        case "Primera ronda": return esIngles ? "1st Round" : "1era Ronda"
        case "Segunda ronda": return esIngles ? "2nd Round" : "2da Ronda"
        case "Semifinal": return "Semifinal"
        case "Final": return "Final"
        default: return String(localized: String.LocalizationValue(nombre))
        }
    }

    private var tituloRondaCabecera: some View {
        Text(nombreRondaCabecera(configuracion.nombresRondas[ronda.indice]))
            .font(tituloSalida)
            .foregroundStyle(texto)
            .lineLimit(1)
            .minimumScaleFactor(0.72)
            .padding(.horizontal, 4)
            .frame(maxWidth: .infinity, minHeight: 44)
            .accessibilityAddTraits(.isHeader)
    }

    private var pausarSalida: some View {
        controlSalida(.pausar, accion: cerrar)
            .accessibilityIdentifier("pausar-competencia")
    }

    private var separadorSalida: some View {
        Group {
            if tema.esDiario {
                RegistroDiario(paleta: tema.paletaDiario, mostrarLinea: false)
                    .padding(.horizontal, 6)
            } else {
                Color.clear
            }
        }
        .frame(height: tema.esDiario ? 16 : 8)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private var controlDiagramaSalida: some View {
        let boton = controlSalida(.diagrama) { mostrarDiagrama = true }
            .disabled(competencia.scramblePendiente == nil)
        if tema.esDiario || tema.esArcade || tema.esTicket || tema.esPlano {
            boton
        } else {
            boton.popover(isPresented: $mostrarDiagrama, arrowEdge: .top) {
                if let mezcla = competencia.scramblePendiente {
                    let contenido = VStack(spacing: 12) {
                        textoScramble(mezcla)
                        ImagenScrambleView(scramble: mezcla, categoria: configuracion.categoria)
                            .frame(width: 240, height: 166)
                    }
                    .padding(16)
                    .foregroundStyle(diseno == .clasico ? tema.texto : texto)
                    .presentationCompactAdaptation(.popover)
                    if #available(iOS 16.4, *), diseno == .clasico {
                        contenido.presentationBackground(tema.superficie)
                    } else if diseno == .clasico {
                        contenido.background(tema.superficie)
                    } else {
                        contenido
                    }
                }
            }
        }
    }

    private enum AccionSalida: Int {
        case pausar, historial, diagrama
        var titulo: LocalizedStringKey {
            switch self {
            case .pausar: "Pausar"
            case .historial: "Historial"
            case .diagrama: "Ver mezcla y diagrama"
            }
        }
        var icono: String {
            switch self {
            case .pausar: "xmark"
            case .historial: "clock.arrow.circlepath"
            case .diagrama: "cube.transparent"
            }
        }
    }

    private func controlSalida(_ tipo: AccionSalida, accion hacer: @escaping () -> Void) -> some View {
        Group {
            switch diseno {
            case .arcade:
                ArcadePulsador(titulo: tipo.titulo, icono: tipo.icono, tinta: [.rojo, .amarillo, .cian][tipo.rawValue], accion: hacer)
            case .ticket:
                BotonIconoTicket(titulo: tipo.titulo, icono: tipo.icono, tinta: [.coral, .oro, .indigo][tipo.rawValue], accion: hacer)
            case .plano:
                HerramientaPlano(titulo: tipo.titulo, icono: tipo.icono,
                    color: [tema.paletaPlano.coral, tema.paletaPlano.amarillo, tema.paletaPlano.cian][tipo.rawValue],
                    fondoSolido: true, accion: hacer)
            case .diario:
                SelloDiario(titulo: tipo.titulo, icono: tipo.icono, tinta: [.bermellon, .ocre, .cobalto][tipo.rawValue], accion: hacer)
            case .terminal:
                BotonTerminal(tipo.titulo, icono: tipo.icono,
                    color: [tema.paletaTerminal.rojo, tema.paletaTerminal.oro, tema.paletaTerminal.azul][tipo.rawValue],
                    altura: 44, accion: hacer)
                    .background(tema.paletaTerminal.superficie)
            case .clasico:
                BotonCabeceraClasica(titulo: tipo.titulo, icono: tipo.icono, accion: hacer)
            case .horizonte:
                IconoBotonHorizonte(titulo: tipo.titulo, icono: tipo.icono, colorAcento: horizonte.acento,
                                    colorBorde: horizonte.borde, accion: hacer)
            case .retro, .plumon:
                accion(tipo.titulo, icono: tipo.icono, color: tipo == .historial ? paleta.lavanda : paleta.amarillo,
                    semillaPlumon: 1201 + tipo.rawValue * 2, acentoPlumon: tipo == .pausar ? nil : plumon.azul, hacer: hacer)
            }
        }
        .frame(width: diseno == .clasico ? nil : 44, height: 44)
    }

    private var fichaSalida: some View {
        VStack(alignment: .leading, spacing: 3.2) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text("\(configuracion.categoria) · \(tipo.rawValue)")
                Spacer(minLength: 0)
                Text("Meta")
            }
            .font(tema.esTerminal ? TerminalFuente.media.font(15.6, relativa: .footnote) : .system(size: tamanoRotuloSalida))
            .frame(minHeight: 20.8)
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text("Intento \(numeroIntento)/\(tipo.cantidadIntentos)")
                    .font(letraDatoSalida(meta: false))
                    .foregroundStyle(tintaIntentoSalida)
                    .accessibilityIdentifier("competencia-numero-intento")
                Spacer(minLength: 0)
                Text(ConfiguracionCompetencia.texto(configuracion.cortes[ronda.indice], locale: localeTiempo))
                    .font(letraDatoSalida(meta: true))
                    .foregroundStyle(tintaAcentoFicha)
            }
            .frame(minHeight: 24)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background { arteFichaSalida(titulo: false) }
        .foregroundStyle(estiloRetro && paleta.oscura ? paleta.tinta : texto)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func letraDatoSalida(meta: Bool) -> Font {
        if tema.esTerminal {
            return (meta ? TerminalFuente.negrita : .seminegrita).font(18, relativa: .subheadline)
        }
        return .system(size: tamanoDatoSalida, weight: meta ? .bold : .semibold).monospacedDigit()
    }

    private var tituloSalida: Font {
        switch diseno {
        case .terminal, .arcade: TerminalFuente.negrita.font(20.5)
        case .diario: FuenteDiario.negrita.font(21)
        case .plano: FuentePlano.titulo(21.5)
        case .ticket: FuenteTicket.titulo(23)
        case .horizonte: .system(size: tamanoTituloSalida, weight: .bold, design: .serif)
        case .plumon: .system(size: tamanoTituloSalida, weight: .bold, design: .rounded)
        case .clasico, .retro: .system(size: tamanoTituloSalida, weight: .bold)
        }
    }

    private var coloresFichaSalida: (titulo: Color, datos: Color) {
        if diseno == .clasico {
            return (tema.estilo(.resumen).superficie, tema.superficie)
        }
        if diseno == .horizonte {
            return (horizonte.superficieTranslucida, horizonte.superficieTranslucida)
        }
        let valores: (UInt32, UInt32, UInt32, UInt32) = switch diseno {
        // Título y datos en claro, luego título y datos en oscuro.
        case .clasico: (0xDCEBF5, 0xF1F7FB, 0x182A37, 0x171E24)
        case .retro: (0xDDD0F3, 0xFFF2CB, 0x1C1C1C, 0xFFD269)
        case .horizonte: (0xF6E3D4, 0xFFFBF7, 0x292244, 0x171C3D)
        case .plumon: (0xDDE9FF, 0xFFF5D9, 0x162945, 0x292519)
        case .terminal: (0xDCE5EE, 0xEEF2F4, 0x29384A, 0x222C37)
        case .diario: (0xF6DDC7, 0xFCF0D9, 0x402C23, 0x32291E)
        case .arcade: (0xE1DBFF, 0xFFF0BC, 0x262260, 0x1B2852)
        case .ticket: (0xF8DBE3, 0xFFF2E1, 0x3D293E, 0x322836)
        case .plano: (0xCFE4FA, 0xECF5FE, 0x153867, 0x102A48)
        }
        return tema.colorScheme == .dark
            ? (colorSalida(valores.2), colorSalida(valores.3))
            : (colorSalida(valores.0), colorSalida(valores.1))
    }

    @ViewBuilder
    private func arteFichaSalida(titulo: Bool) -> some View {
        let colores = coloresFichaSalida
        let fondo = titulo ? colores.titulo : colores.datos
        let forma = RoundedRectangle(cornerRadius: 10)
        switch diseno {
        case .clasico:
            fichaLisaSalida(fondo, radio: 10)
        case .horizonte:
            VStack(spacing: 0) {
                HorizonteFranjaHorizonte(grosor: 2)
                Spacer(minLength: 0)
            }
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .superficieHorizonte(translucida: true, radio: 10)
        case .retro:
            Color.clear.cajaRetro(fondo, radio: 9, desplazamiento: 3, grosor: 1.6)
        case .plumon:
            forma.fill(fondo)
                .overlay {
                    forma.fill(LinearGradient(colors: [.clear, plumon.fondo.opacity(0.36), .clear], startPoint: .topLeading, endPoint: .bottomTrailing))
                }
                .marcoPlumon(color: titulo ? acentoPanelSalida : plumon.tinta, semilla: titulo ? 1241 : 1251, grosor: 1.9, radio: 10)
        case .terminal:
            panelTerminalSalida(fondo, linea: titulo ? 3 : 2)
        case .diario:
            Color.clear.recorteDiario(tema.paletaDiario, radio: 5, doble: true, sombra: 3, fondo: fondo)
        case .arcade:
            Color.clear.marcoArcade(tema.paletaArcade, fondo: fondo, paso: titulo ? 4 : 3, doble: true,
                                    sombra: CGSize(width: 2, height: 3))
        case .ticket:
            Color.clear.marcoTicket(tema.paletaTicket, corte: .lateral(0.5), fondo: fondo,
                                    radio: 8, mordida: titulo ? 4 : 3,
                                    franjas: titulo ? [(.superior(3), tema.paletaTicket.tinta(.coral).opacity(0.68))] : [])
                .overlay(alignment: .bottom) {
                    if !titulo {
                        PerforacionTicket(color: tema.paletaTicket.tinta(.coral).opacity(0.5))
                            .padding(.horizontal, 14)
                            .padding(.bottom, 4)
                    }
                }
        case .plano:
            placaFichaPlano(fondo, corte: titulo ? 9 : 6, trama: titulo ? 0.19 : 0.12)
        }
    }

    private func fichaLisaSalida(_ fondo: Color, radio: CGFloat) -> some View {
        let forma = RoundedRectangle(cornerRadius: radio)
        let borde = estiloHorizonte ? horizonte.borde : tema.linea
        return forma.fill(fondo).overlay { forma.strokeBorder(borde, lineWidth: 1) }
    }

    private func panelTerminalSalida(_ fondo: Color, linea: CGFloat, tinta: Color? = nil) -> some View {
        let acento = tinta ?? acentoPanelSalida
        return Rectangle().fill(fondo)
            .overlay {
                Canvas { contexto, tamano in
                    let tramas = Path { ruta in
                        for y in stride(from: CGFloat(4), to: tamano.height, by: 5) {
                            ruta.move(to: CGPoint(x: 0, y: y))
                            ruta.addLine(to: CGPoint(x: tamano.width, y: y))
                        }
                    }
                    contexto.stroke(tramas, with: .color(acento.opacity(0.13)), lineWidth: 0.65)
                }
                Rectangle().strokeBorder(tema.linea)
            }
            .overlay(alignment: .top) {
                Rectangle().fill(acento.opacity(0.68)).frame(height: linea)
            }
    }

    private func placaFichaPlano(_ fondo: Color, corte: CGFloat, trama: Double, tinta: Color? = nil) -> some View {
        let forma = ChaflanPlano(corte: corte)
        let paleta = tema.paletaPlano
        return forma.fill(fondo)
            .overlay {
                Canvas { contexto, tamano in
                    let rayado = Path { ruta in
                        for x in stride(from: -tamano.height, to: tamano.width + tamano.height, by: 8) {
                            ruta.move(to: CGPoint(x: x, y: tamano.height))
                            ruta.addLine(to: CGPoint(x: x + tamano.height, y: 0))
                        }
                    }
                    contexto.stroke(rayado, with: .color((tinta ?? paleta.cian).opacity(trama)), lineWidth: 0.9)
                }
                .clipShape(forma)
                forma.strokeBorder(tinta ?? paleta.borde, lineWidth: 1.2)
                forma.inset(by: 3).strokeBorder(paleta.borde.opacity(0.26), lineWidth: 0.85)
            }
    }

    private var tintaAcentoFicha: Color {
        switch diseno {
        case .horizonte: horizonte.acento
        case .arcade, .ticket, .diario, .terminal: colorSalida(tema.colorScheme == .dark ? 0xFFD277 : 0x774812)
        case .plano: colorSalida(tema.colorScheme == .dark ? 0x7DDDFB : 0x1C527B)
        case .retro: paleta.oscura ? paleta.tinta : colorSalida(0x3D561D)
        default: acentoPanelSalida
        }
    }

    private var tintaIntentoSalida: Color {
        switch diseno {
        case .horizonte: horizonte.lavanda
        case .arcade: colorSalida(tema.colorScheme == .dark ? 0xFFD93B : 0x805500)
        case .diario: acentoPanelSalida
        case .ticket: colorSalida(tema.colorScheme == .dark ? 0xFF93AC : 0x8D2845)
        case .plano: colorSalida(tema.colorScheme == .dark ? 0xFFD27D : 0x76491C)
        default: tintaAcentoFicha
        }
    }

    private var coloresMezclaSalida: (claro: UInt32, oscuro: UInt32, bordeClaro: UInt32, bordeOscuro: UInt32) {
        switch diseno {
        case .clasico: (0xE7F2F6, 0x152A36, 0x225D73, 0x76C5DE)
        case .retro: (0xE4EDC4, 0xA8E7CB, 0x496623, 0x9AE6C0)
        case .horizonte: (0xEEE6F4, 0x282242, 0x824460, 0xF0A7CA)
        case .plumon: (0xEAF2FF, 0x172A42, 0x23589A, 0x93BAFF)
        case .terminal: (0xE1F1E7, 0x122C28, 0x396A53, 0x89D5AA)
        case .diario: (0xF9EACD, 0x37291D, 0x815829, 0xE0B06C)
        case .arcade: (0xA8DFFF, 0x182C58, 0x72DEFB, 0x70D9FF)
        case .ticket: (0xE1EFE6, 0x21382F, 0x366556, 0x98D0B3)
        case .plano: (0xDFEDF8, 0x18324C, 0x2B5E82, 0x8CCBFE)
        }
    }

    private var fondoMezclaSalida: Color {
        if diseno == .clasico { return tema.estilo(.promedios).superficie }
        return colorSalida(tema.colorScheme == .dark ? coloresMezclaSalida.oscuro : coloresMezclaSalida.claro)
    }

    private var acentoPanelSalida: Color {
        if diseno == .clasico { return tema.colorScheme == .dark ? tema.acento : tema.estilo(.resumen).acento }
        return colorSalida(tema.colorScheme == .dark ? coloresMezclaSalida.bordeOscuro : coloresMezclaSalida.bordeClaro)
    }

    private func colorSalida(_ hex: UInt32) -> Color {
        Color(.sRGB, red: Double((hex >> 16) & 255) / 255, green: Double((hex >> 8) & 255) / 255,
            blue: Double(hex & 255) / 255, opacity: 1)
    }

    @ViewBuilder
    private var arteMezclaSalida: some View {
        switch diseno {
        case .arcade:
            Color.clear.panelDiarioOArcade(tema, profundo: true, fondo: fondoMezclaSalida)
        case .plano:
            placaFichaPlano(fondoMezclaSalida, corte: 6, trama: 0.10)
        case .ticket:
            Color.clear.marcoTicket(tema.paletaTicket, corte: .recibo(doble: true), fondo: fondoMezclaSalida, borde: acentoPanelSalida)
        case .diario:
            BordeRasgadoDiario().fill(fondoMezclaSalida)
                .overlay { BordeRasgadoDiario().stroke(acentoPanelSalida) }
        case .plumon:
            let forma = RoundedRectangle(cornerRadius: 12)
            forma.fill(fondoMezclaSalida)
                .overlay {
                    forma.fill(LinearGradient(colors: [.clear, plumon.fondo.opacity(0.36), .clear], startPoint: .topLeading, endPoint: .bottomTrailing))
                }
                .marcoPlumon(color: acentoPanelSalida, semilla: 1221, grosor: 2.8, radio: 12)
        case .retro:
            Color.clear.cajaRetro(fondoMezclaSalida, radio: 12, desplazamiento: 3)
        case .terminal:
            panelTerminalSalida(fondoMezclaSalida, linea: 2)
        case .horizonte:
            Color.clear.superficieHorizonte(translucida: true, radio: 10)
        case .clasico:
            fichaLisaSalida(fondoMezclaSalida, radio: 12)
        }
    }

    @ViewBuilder
    private var diagramaEditorial: some View {
        if mostrarDiagrama, let mezcla = competencia.scramblePendiente {
            ZStack {
                Color.black.opacity(0.55).ignoresSafeArea()
                    .onTapGesture { mostrarDiagrama = false }
                VStack(alignment: .leading, spacing: 12) {
                    Text("Mezcla · \(configuracion.categoria)").font(.title3.bold())
                    textoScramble(mezcla)
                    ImagenScrambleView(scramble: mezcla, categoria: configuracion.categoria)
                        .frame(height: 210)
                    Button("Cerrar") { mostrarDiagrama = false }
                        .buttonStyle(BotonDiario())
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
                .padding(20)
                .frame(maxWidth: 320)
                .panelDiarioOArcade(tema)
                .padding(.horizontal, 24)
                .accessibilityAddTraits(.isModal)
            }
        }
    }

    private func cronometro(compensacionVertical: CGFloat) -> some View {
        SuperficieCronometro(
            vm: simulador,
            mantenerParaIniciar: mantener,
            tiempoEspera: AjustesInicioCronometro.esperaValida(espera),
            inspeccionForzada: true,
            // El relleno mantiene interactiva la superficie sobre los fondos texturizados.
            fondoTactil: fondo.opacity(0.04)
        ) { valor, color in
            Text(valor)
                .font(fuenteTimer == .predeterminado && diseno == .plano
                    ? FuentePlano.titulo(AjustesInicioCronometro.tamanoTimerValido(tamanoTimer) * 1.10)
                    : fuenteTimer == .predeterminado && diseno == .ticket
                    ? FuenteTicket.titulo(AjustesInicioCronometro.tamanoTimerValido(tamanoTimer) * 1.18)
                    : fuenteTimer == .predeterminado && diseno == .arcade
                      ? FuenteArcade.pixel(AjustesInicioCronometro.tamanoTimerValido(tamanoTimer) * (!intentoActivo ? 0.9 : 1))
                      : fuenteTimer == .predeterminado && diseno == .diario
                      ? FuenteDiario.negrita.font(AjustesInicioCronometro.tamanoTimerValido(tamanoTimer))
                      : fuenteTimer == .predeterminado && diseno == .terminal
                      ? TerminalFuente.negrita.cifras(AjustesInicioCronometro.tamanoTimerValido(tamanoTimer))
                      : fuenteTimer == .predeterminado && estiloRetro
                    ? .system(size: AjustesInicioCronometro.tamanoTimerValido(tamanoTimer), weight: .black, design: .monospaced)
                    : (estiloHorizonte
                       ? HorizonteTipografia.digito(tamano: AjustesInicioCronometro.tamanoTimerValido(tamanoTimer), fuente: fuenteTimer)
                       : (estiloPlumon
                          ? PlumonTipografia.digito(tamano: AjustesInicioCronometro.tamanoTimerValido(tamanoTimer), fuente: fuenteTimer)
                          : fuenteTimer.font(tamano: AjustesInicioCronometro.tamanoTimerValido(tamanoTimer), pesoPredeterminado: .bold))))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.45)
                .foregroundStyle(color ?? texto)
                .accessibilityIdentifier("competencia-digitos")
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 16)
                .offset(y: compensacionVertical)
        }
        .frame(minHeight: tipoDinamico.isAccessibilitySize ? 210 : 150, maxHeight: .infinity)
        .background {
            if estiloRetro && !intentoActivo {
                Color.clear.cajaRetro(radio: 19)
            }
        }
        .layoutPriority(1)
    }

    private var resultados: some View {
        let mejor = ronda.intentos.count > 1 ? mejorTiempo(tiempos: ronda.intentos)?.id : nil
        return Group {
            if estiloHorizonte && tipoDinamico < .xxxLarge {
                barraResultadosHorizonte(mejor: mejor)
            } else {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6),
                                                count: tipoDinamico >= .xxxLarge ? 2 : tipo.cantidadIntentos),
                                 spacing: 6) {
                    ForEach(Array(ronda.intentos.enumerated()), id: \.element.id) { indice, tiempo in
                        celdaResultado(indice, tiempo: tiempo, esMejor: tiempo.id == mejor)
                    }
                }
            }
        }
        .animarMovimiento(.estructura, valor: ronda.intentos.map(\.id), habilitado: diseno != .clasico)
    }

    private func barraResultadosHorizonte(mejor: UUID?) -> some View {
        HStack(spacing: 0) {
            ForEach(Array(ronda.intentos.enumerated()), id: \.element.id) { indice, tiempo in
                if indice > 0 {
                    HorizonteSeparador(vertical: true)
                        .padding(.vertical, 8)
                }
                let esMejor = tiempo.id == mejor
                let colorTiempo: Color = switch tiempo.penalizacion {
                case .dnf: horizonte.peligro
                case .masDos: horizonte.advertencia
                case .ninguna: esMejor ? horizonte.positivo : horizonte.texto
                }
                let colorIndice: Color = (tiempo.penalizacion != .ninguna || esMejor) ? colorTiempo : horizonte.secundario
                VStack(spacing: 1) {
                    Text("\(indice + 1)")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(colorIndice)
                    Text(FormatoVisualTiempo.compacto.aplicar(RondaCompetencia.textoIntento(tiempo, locale: localeTiempo)))
                        .font(.system(.subheadline, design: .serif).weight(esMejor ? .bold : .semibold))
                        .monospacedDigit()
                        .foregroundStyle(colorTiempo)
                        .lineLimit(1)
                        .minimumScaleFactor(0.55)
                }
                .padding(.horizontal, 4)
                .padding(.vertical, 6)
                .frame(maxWidth: .infinity, minHeight: 52)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("competencia-resultado-\(indice + 1)")
            }
        }
        .superficieHorizonte(translucida: true, radio: 10)
    }

    private var acentosResultado: [Color] {
        switch diseno {
        case .clasico: BloqueTema.allCases.map { tema.estilo($0).acento }
        case .retro: [paleta.lavanda, paleta.amarillo, paleta.menta]
        case .horizonte: [horizonte.rosa, horizonte.lavanda, horizonte.cielo]
        case .plumon: [plumon.azul, plumon.rojo, plumon.amarilloTexto]
        case .terminal: [tema.paletaTerminal.cian, tema.paletaTerminal.oro, tema.paletaTerminal.purpura]
        case .diario: [.cobalto, .bermellon, .ocre].map(tema.paletaDiario.acento)
        case .arcade: [.cian, .magenta, .amarillo].map(tema.paletaArcade.tinta)
        case .ticket: [.coral, .indigo, .oro].map(tema.paletaTicket.tinta)
        case .plano: [tema.paletaPlano.cian, tema.paletaPlano.amarillo, tema.paletaPlano.lila]
        }
    }

    private func fondoResultado(acento: Color, esSemantico: Bool, indice: Int) -> Color {
        let oscura = tema.colorScheme == .dark
        if estiloRetro {
            let base = (oscura ? Color(.sRGB, red: 0.11, green: 0.11, blue: 0.11, opacity: 1) : paleta.papel).resolve(in: entorno)
            let tinta = acento.resolve(in: entorno)
            let intensidad: Float = oscura ? 0.88 : 0.66
            return Color(.sRGB, red: Double(base.red + (tinta.red - base.red) * intensidad),
                         green: Double(base.green + (tinta.green - base.green) * intensidad),
                         blue: Double(base.blue + (tinta.blue - base.blue) * intensidad), opacity: 1)
        }
        guard esSemantico else {
            return fondoDatoTorneo(diseno, tema: tema, oscuro: oscura, indice: indice)
        }
        let baseColor: Color = switch diseno {
        case .clasico: tema.superficie
        case .horizonte: horizonte.superficieSolida
        case .plumon: plumon.fondo
        case .terminal: tema.paletaTerminal.superficie
        case .diario: tema.paletaDiario.superficie
        case .arcade: tema.paletaArcade.superficie
        case .ticket: tema.paletaTicket.superficie
        case .plano: tema.paletaPlano.superficie
        case .retro: paleta.papel
        }
        let base = baseColor.resolve(in: entorno)
        let tinta = acento.resolve(in: entorno)
        let intensidad: Float = oscura ? 0.21 : 0.14
        return Color(.sRGB, red: Double(base.red + (tinta.red - base.red) * intensidad),
                     green: Double(base.green + (tinta.green - base.green) * intensidad),
                     blue: Double(base.blue + (tinta.blue - base.blue) * intensidad), opacity: 1)
    }

    private var tintasResultado: (mejor: Color, masDos: Color, dnf: Color) {
        switch diseno {
        case .retro: (paleta.menta, paleta.amarillo, paleta.coral)
        case .horizonte: (horizonte.positivo, horizonte.advertencia, horizonte.peligro)
        case .plumon: (plumon.verde, plumon.amarilloTexto, plumon.rojo)
        case .terminal: (tema.paletaTerminal.verde, tema.paletaTerminal.oro, tema.paletaTerminal.rojo)
        case .diario: (tema.paletaDiario.acento(.esmeralda), tema.paletaDiario.acento(.ocre), tema.paletaDiario.acento(.bermellon))
        case .arcade: (tema.paletaArcade.tinta(.verde), tema.paletaArcade.tinta(.amarillo), tema.paletaArcade.tinta(.rojo))
        case .ticket: (tema.paletaTicket.tinta(.teal), tema.paletaTicket.tinta(.oro), tema.paletaTicket.tinta(.coral))
        case .plano: (tema.paletaPlano.esmeralda, tema.paletaPlano.amarillo, tema.paletaPlano.coral)
        case .clasico: (.green, .orange, .red)
        }
    }

    private func letraResultado(_ esMejor: Bool) -> Font {
        switch diseno {
        case .terminal, .arcade: esMejor ? TerminalFuente.negrita.cifras(16) : TerminalFuente.seminegrita.font(16)
        case .diario: FuenteDiario.negrita.font(16)
        case .ticket: FuenteTicket.titulo(17)
        case .plano: FuentePlano.titulo(17)
        case .horizonte: .system(.subheadline, design: .serif).weight(esMejor ? .bold : .semibold)
        case .plumon: PlumonTipografia.cifra(.subheadline, peso: esMejor ? .bold : .semibold)
        default: .subheadline.weight(esMejor ? .bold : .semibold)
        }
    }

    private func celdaResultado(_ indice: Int, tiempo: Tiempo, esMejor: Bool) -> some View {
        let tintas = tintasResultado
        let acentos = acentosResultado
        let estiloClasico = diseno == .clasico ? tema.estilo(.resumen) : nil
        let acento: Color = estiloClasico?.acento ?? {
            switch tiempo.penalizacion {
            case .dnf: return tintas.dnf
            case .masDos: return tintas.masDos
            case .ninguna: return esMejor ? tintas.mejor : acentos[indice % acentos.count]
            }
        }()
        let esSemantico = tiempo.penalizacion != .ninguna || esMejor
        let relleno = estiloClasico?.superficie ?? fondoResultado(acento: acento, esSemantico: esSemantico, indice: indice)
        let contraste = relleno.resolve(in: entorno)
        let tinta = (diseno == .clasico || (tiempo.penalizacion == .ninguna && !esMejor)) ? texto : acento

        return VStack(spacing: 2) {
            HStack(spacing: 3) {
                if diseno == .terminal {
                    Text("›").accessibilityHidden(true)
                }
                Text("\(indice + 1)")
            }
            .font(diseno == .terminal ? TerminalFuente.negrita.font(11) : .caption2.weight(.bold))
            .foregroundStyle(tintaLegible(acento, sobre: contraste))
            detalleResultado(tintaLegible(acento, sobre: contraste))
                .frame(height: 3)
                .accessibilityHidden(true)
            Text(FormatoVisualTiempo.compacto.aplicar(RondaCompetencia.textoIntento(tiempo, locale: localeTiempo)))
                .font(letraResultado(esMejor))
                .monospacedDigit()
                .foregroundStyle(tintaLegible(tinta, sobre: contraste))
                .lineLimit(1)
                .minimumScaleFactor(0.55)
        }
        .padding(.horizontal, 4)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, minHeight: 52)
        .background { arteResultado(relleno, acento: acento, indice: indice) }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("competencia-resultado-\(indice + 1)")
    }

    @ViewBuilder
    private func detalleResultado(_ acento: Color) -> some View {
        switch diseno {
        case .plumon:
            PlumonSubrayadoForma(semilla: 1233, grosor: 1.7).fill(acento).frame(width: 28)
        case .ticket:
            PerforacionTicket(color: acento.opacity(0.75)).padding(.horizontal, 7)
        case .arcade:
            HStack(spacing: 2) {
                ForEach([0, 1, 2], id: \.self) { _ in Rectangle().fill(acento).frame(width: 3, height: 3) }
            }
        case .diario:
            HStack(spacing: 2) {
                ForEach([PaletaDiario.Tinta.bermellon, .ocre, .esmeralda, .cobalto], id: \.self) {
                    Rectangle().fill(tema.paletaDiario.acento($0)).frame(width: 5, height: 2)
                }
            }
        case .plano:
            Path { linea in
                linea.move(to: CGPoint(x: 0, y: 0))
                linea.addLine(to: CGPoint(x: 0, y: 3))
                linea.addLine(to: CGPoint(x: 24, y: 3))
                linea.addLine(to: CGPoint(x: 24, y: 0))
            }
            .stroke(acento, lineWidth: 1).frame(width: 24)
        default:
            Capsule().fill(acento.opacity(0.76)).frame(width: 22, height: 2)
        }
    }

    @ViewBuilder
    private func arteResultado(_ relleno: Color, acento: Color, indice: Int) -> some View {
        let forma = RoundedRectangle(cornerRadius: 9)
        switch diseno {
        case .clasico:
            forma.fill(relleno).overlay { forma.strokeBorder(acento.opacity(0.44)) }
        case .retro:
            Color.clear.cajaRetro(relleno, radio: 7, desplazamiento: 2, grosor: 1.4)
        case .horizonte:
            forma.fill(relleno)
                .overlay { forma.strokeBorder(acento.opacity(0.53)) }
        case .plumon:
            forma.fill(relleno)
                .marcoPlumon(color: acento, semilla: 1240 &+ indice * 13, grosor: 1.8, radio: 9)
        case .terminal:
            panelTerminalSalida(relleno, linea: 2, tinta: acento)
        case .diario:
            BordeRasgadoDiario().fill(relleno)
                .overlay { BordeRasgadoDiario().stroke(acento.opacity(0.7)) }
        case .arcade:
            Color.clear.marcoArcade(tema.paletaArcade, fondo: relleno, borde: acento, paso: 3,
                                    sombra: CGSize(width: 1, height: 2), grosor: 1.5)
        case .ticket:
            Color.clear.marcoTicket(tema.paletaTicket, corte: .lateral(0.42), fondo: relleno, borde: acento,
                                    radio: 6, mordida: 3)
        case .plano:
            placaFichaPlano(relleno, corte: 5, trama: 0, tinta: acento)
        }
    }

    private func textoScramble(_ mezcla: String, paraSalida: Bool = false) -> some View {
        let tamanoPreferido = tamanoScramble.tamanoFuenteAjustado(para: configuracion.categoria)
        let tamano = paraSalida ? tamanoPreferido * 17 / 19 : tamanoPreferido
        var contenido = AttributedString()
        for (indice, linea) in (paraSalida ? lineasSalida(mezcla) : [mezcla]).enumerated() {
            if indice > 0 { contenido += AttributedString("\n") }
            contenido += tema.esPlano ? tema.paletaPlano.mezcla(linea) : tema.esTicket ? tema.paletaTicket.mezcla(linea) : tema.esArcade ? tema.paletaArcade.mezcla(linea) : tema.esDiario ? tema.paletaDiario.mezcla(linea) : tema.esTerminal ? tema.paletaTerminal.mezcla(linea) : AttributedString(linea)
        }
        if paraSalida {
            let fondo = fondoMezclaSalida.resolve(in: entorno)
            for tramo in contenido.runs {
                if let tinta = tramo.foregroundColor {
                    contenido[tramo.range].foregroundColor = tintaLegible(tinta, sobre: fondo)
                }
            }
        }
        return Text(contenido)
            .font(tema.esDiario || tema.esArcade || tema.esTicket || tema.esPlano ? TerminalFuente.negrita.font(tamano) : tema.esTerminal
                  ? fuenteScramble.fuenteTerminal(tamano: tamano)
                  : fuenteScramble.font(tamano: tamano, pesoPredeterminado: .semibold))
            .monospacedDigit()
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func tintaLegible(_ color: Color, sobre fondo: Color.Resolved) -> Color {
        func luz(_ tinta: Color.Resolved) -> Float {
            0.2126 * tinta.linearRed + 0.7152 * tinta.linearGreen + 0.0722 * tinta.linearBlue
        }
        let original = color.resolve(in: entorno)
        let luzFondo = luz(fondo)
        let extremo: Float = luzFondo < 0.18 ? 1 : 0
        for paso in 0...20 {
            let proporcion = Float(paso) / 20
            let candidata = Color(.sRGB,
                red: Double(original.red + (extremo - original.red) * proporcion),
                green: Double(original.green + (extremo - original.green) * proporcion),
                blue: Double(original.blue + (extremo - original.blue) * proporcion))
            let luzTinta = luz(candidata.resolve(in: entorno))
            if (max(luzTinta, luzFondo) + 0.05) / (min(luzTinta, luzFondo) + 0.05) >= 4.5 {
                return paso == 0 ? color : candidata
            }
        }
        return luzFondo < 0.18 ? .white : .black
    }

    private func lineasSalida(_ mezcla: String) -> [String] {
        var lineas: [String] = []
        var linea = ""
        for movimiento in mezcla.split(whereSeparator: \.isWhitespace) {
            if linea.isEmpty { linea = String(movimiento) }
            else if linea.count + 1 + movimiento.count <= 30 { linea += " " + movimiento }
            else {
                lineas.append(linea)
                linea = String(movimiento)
            }
        }
        if !linea.isEmpty { lineas.append(linea) }
        return lineas
    }

    @ViewBuilder
    private func accion(_ titulo: LocalizedStringKey, icono: String, color: Color, semillaPlumon: Int = 1201, acentoPlumon: Color? = nil, hacer: @escaping () -> Void) -> some View {
        switch diseno {
        case .retro:
            IconoBotonRetro(titulo: titulo, icono: icono, relleno: color, accion: hacer)
        case .horizonte:
            IconoBotonHorizonte(titulo: titulo, icono: icono, accion: hacer)
        case .plumon:
            IconoBotonPlumon(titulo: titulo, icono: icono, colorAcento: acentoPlumon ?? plumon.tinta, semilla: semillaPlumon, accion: hacer)
        case .terminal:
            BotonTerminal(titulo, icono: icono, accion: hacer)
        case .clasico, .diario, .arcade, .ticket, .plano:
            Button(titulo, systemImage: icono, action: hacer)
                .labelStyle(.iconOnly)
                .buttonStyle(.bordered)
                .buttonBorderShape(.circle)
                .frame(minWidth: 44, minHeight: 44)
        }
    }

    private struct Carga: Equatable {
        let competencia: UUID
        let ronda: Int
        let intentos: Int
        let reintento: Int
    }
}
