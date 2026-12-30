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
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var tipoDinamico
    @ScaledMetric(relativeTo: .title3) private var tamanoTituloSalida = 20.0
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
    private var movimiento = Movimiento()

    private var intentoActivo: Bool { simulador.timerState.intentoActivo }
    private var configuracion: ConfiguracionCompetencia { competencia.configuracion }
    private var tipo: FormatoCompetencia { configuracion.formato }
    private var esFinal: Bool { ronda.indice == configuracion.cortes.count - 1 }
    private var primeraSalida: Bool { ronda.indice == 0 && ronda.intentos.isEmpty && simulador.intentoPendiente == nil }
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
                if tipoDinamico.isAccessibilitySize || espacio.size.height < 480 {
                    ScrollView {
                        pantalla.frame(minHeight: espacio.size.height)
                    }
                    .scrollBounceBehavior(.basedOnSize)
                } else {
                    pantalla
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

    @ViewBuilder
    private var pantalla: some View {
        if primeraSalida {
            pantallaPrimeraSalida
        } else if diseno == .diario || diseno == .arcade || diseno == .ticket || diseno == .plano {
            pantallaEditorial
        } else if diseno == .terminal {
            pantallaTerminal
        } else {
            pantallaClasica
        }
    }

    private var pantallaPrimeraSalida: some View {
        VStack(spacing: 8) {
            if !intentoActivo {
                cabeceraSalida.frame(minHeight: 44)
                VStack(alignment: .leading, spacing: 0) {
                    fichaSalida
                    if let mezcla = competencia.scramblePendiente {
                        if mostrarScramble {
                            separadorSalida
                            textoScramble(mezcla, paraSalida: true)
                                .foregroundStyle(tema.esArcade && tema.colorScheme == .dark ? .white : texto)
                                .textSelection(.enabled)
                                .padding(.horizontal, 22)
                                .padding(.vertical, 11)
                                .frame(maxWidth: .infinity, minHeight: 68)
                                .background { arteMezclaSalida }
                        }
                    } else {
                        separadorSalida
                        scramble
                    }
                }
            }
            superficie
        }
        .padding(.horizontal, intentoActivo ? 0 : 16)
        .padding(.top, intentoActivo ? 0 : 4)
        .padding(.bottom, intentoActivo ? 0 : 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    private var cabeceraSalida: some View {
        if diseno != .clasico {
            HStack(spacing: 6) {
                pausarSalida
                Spacer()
                controlSalida(.historial, accion: mostrarHistorial)
                controlDiagramaSalida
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
        HStack(spacing: 6) {
            pausarSalida.fondoControlesCabecera()
            Spacer()
            HStack(spacing: 0) {
                controlSalida(.historial, accion: mostrarHistorial)
                controlDiagramaSalida
            }
            .fondoControlesCabecera()
        }
        .labelStyle(.iconOnly)
        .buttonStyle(.borderless)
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
        .frame(height: 16)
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
                    VStack(spacing: 12) {
                        textoScramble(mezcla)
                        ImagenScrambleView(scramble: mezcla, categoria: configuracion.categoria)
                            .frame(width: 240, height: 166)
                    }
                    .padding(16)
                    .presentationCompactAdaptation(.popover)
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
        let localeMeta = locale.language.languageCode?.identifier == "es" ? Locale(identifier: "es_ES") : locale
        return VStack(alignment: .leading, spacing: 8) {
            Text(LocalizedStringKey(configuracion.nombresRondas[ronda.indice]))
                .font(tituloSalida)
                .fixedSize(horizontal: false, vertical: true)
                .frame(minHeight: 26.4, alignment: .leading)
                .accessibilityAddTraits(.isHeader)
                .overlay(alignment: .bottomLeading) {
                    if estiloPlumon {
                        PlumonSubrayadoForma(semilla: 1213, grosor: 1.8)
                            .fill(plumon.azul).frame(width: 54.4, height: 2)
                            .accessibilityHidden(true)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 5.6)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background { arteFichaSalida(titulo: true) }

            VStack(alignment: .leading, spacing: 3.2) {
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text("\(configuracion.categoria) · \(tipo.rawValue)")
                    Spacer(minLength: 0)
                    Text("Meta")
                }
                .font(tema.esTerminal ? TerminalFuente.media.font(15.6, relativa: .footnote) : .system(size: tamanoRotuloSalida))
                .frame(minHeight: 20.8)
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text("Intento \(1)/\(tipo.cantidadIntentos)")
                        .font(letraDatoSalida(meta: false))
                        .foregroundStyle(tintaIntentoSalida)
                        .accessibilityIdentifier("competencia-numero-intento")
                    Spacer(minLength: 0)
                    Text(ConfiguracionCompetencia.texto(configuracion.cortes[ronda.indice], locale: localeMeta))
                        .font(letraDatoSalida(meta: true))
                        .foregroundStyle(tintaAcentoFicha)
                }
                .frame(minHeight: 24)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background { arteFichaSalida(titulo: false) }
        }
        .foregroundStyle(texto)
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
        case .terminal, .arcade: TerminalFuente.negrita.font(20)
        case .diario: FuenteDiario.negrita.font(19)
        case .plano: FuentePlano.titulo(20)
        case .ticket: FuenteTicket.titulo(20)
        case .horizonte: .system(size: tamanoTituloSalida, weight: .bold, design: .serif)
        case .plumon: .system(size: tamanoTituloSalida, weight: .bold, design: .rounded)
        case .clasico, .retro: .system(size: tamanoTituloSalida, weight: .bold)
        }
    }

    private var coloresFichaSalida: (titulo: Color, datos: Color) {
        let valores: (UInt32, UInt32, UInt32, UInt32) = switch diseno {
        // Título y datos en claro, luego título y datos en oscuro.
        case .clasico: (0xDCEBF5, 0xF1F7FB, 0x182A37, 0x171E24)
        case .retro: (0xDDD0F3, 0xFFF2CB, 0x352B49, 0x2B3021)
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
        case .clasico, .horizonte:
            fichaLisaSalida(fondo, radio: 10)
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

    private func panelTerminalSalida(_ fondo: Color, linea: CGFloat) -> some View {
        Rectangle().fill(fondo)
            .overlay {
                Canvas { contexto, tamano in
                    let tramas = Path { ruta in
                        for y in stride(from: CGFloat(4), to: tamano.height, by: 5) {
                            ruta.move(to: CGPoint(x: 0, y: y))
                            ruta.addLine(to: CGPoint(x: tamano.width, y: y))
                        }
                    }
                    contexto.stroke(tramas, with: .color(acentoPanelSalida.opacity(0.13)), lineWidth: 0.65)
                }
                Rectangle().strokeBorder(tema.linea)
            }
            .overlay(alignment: .top) {
                Rectangle().fill(acentoPanelSalida.opacity(0.68)).frame(height: linea)
            }
    }

    private func placaFichaPlano(_ fondo: Color, corte: CGFloat, trama: Double) -> some View {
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
                    contexto.stroke(rayado, with: .color(paleta.cian.opacity(trama)), lineWidth: 0.9)
                }
                .clipShape(forma)
                forma.strokeBorder(paleta.borde, lineWidth: 1.2)
                forma.inset(by: 3).strokeBorder(paleta.borde.opacity(0.26), lineWidth: 0.85)
            }
    }

    private var tintaAcentoFicha: Color {
        switch diseno {
        case .arcade, .ticket, .diario, .terminal: colorSalida(tema.colorScheme == .dark ? 0xFFD277 : 0x774812)
        case .plano: colorSalida(tema.colorScheme == .dark ? 0x7DDDFB : 0x1C527B)
        case .retro: colorSalida(tema.colorScheme == .dark ? 0xD9EF9E : 0x3D561D)
        default: acentoPanelSalida
        }
    }

    private var tintaIntentoSalida: Color {
        switch diseno {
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
        case .retro: (0xE4EDC4, 0x273A24, 0x496623, 0xC3E479)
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
        colorSalida(tema.colorScheme == .dark ? coloresMezclaSalida.oscuro : coloresMezclaSalida.claro)
    }

    private var acentoPanelSalida: Color {
        colorSalida(tema.colorScheme == .dark ? coloresMezclaSalida.bordeOscuro : coloresMezclaSalida.bordeClaro)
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
        case .clasico, .horizonte:
            fichaLisaSalida(fondoMezclaSalida, radio: 12)
        }
    }

    private var pantallaClasica: some View {
        VStack(spacing: estiloPlumon ? 12 : 14) {
            if !intentoActivo {
                encabezado.transition(movimiento.transicion(RespuestaMovimiento.elemento))
                scramble.animarMovimiento(.contenido, valor: competencia.scramblePendiente != nil, habilitado: diseno != .clasico)
            }
            superficie
            if !intentoActivo {
                if let meta = competencia.metaUltimoIntento { objetivo(meta) }
                if !ronda.intentos.isEmpty { intentos }
            }
        }
        .padding(.horizontal, intentoActivo ? 0 : 18)
        .padding(.vertical, intentoActivo ? 0 : 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .animarMovimiento(.estructura, valor: intentoActivo, habilitado: diseno != .clasico && !intentoActivo)
    }

    private var pantallaEditorial: some View {
        let paleta = tema.paletaDiario
        return VStack(spacing: 8) {
            if !intentoActivo {
                VStack(spacing: 8) {
                    if diseno == .plano {
                        let p = tema.paletaPlano
                        CabeceraPlano(titulo: LocalizedStringKey(configuracion.nombresRondas[ronda.indice]),
                                      subtitulo: Text("\(configuracion.categoria) · \(tipo.rawValue)")) {
                            EtiquetaPlano(titulo: "\(min(ronda.intentos.count + 1, tipo.cantidadIntentos))/\(tipo.cantidadIntentos)", color: p.amarillo)
                            HerramientaPlano(titulo: "Historial", icono: "clock.arrow.circlepath", color: p.amarillo, accion: mostrarHistorial)
                            HerramientaPlano(titulo: "Ver mezcla y diagrama", icono: "cube.transparent") { mostrarDiagrama = true }
                                .disabled(competencia.scramblePendiente == nil)
                            HerramientaPlano(titulo: "Pausar", icono: "xmark", color: p.coral, accion: cerrar)
                                .accessibilityIdentifier("pausar-competencia")
                        }
                    } else if diseno == .ticket {
                        CabeceraTicket(titulo: LocalizedStringKey(configuracion.nombresRondas[ronda.indice]),
                                       subtitulo: Text("\(configuracion.categoria) · \(tipo.rawValue)")) {
                            Text("\(min(ronda.intentos.count + 1, tipo.cantidadIntentos))/\(tipo.cantidadIntentos)")
                                .font(FuenteTicket.titulo(15)).foregroundStyle(tema.acento)
                            BotonIconoTicket(titulo: "Historial", icono: "clock.arrow.circlepath", tinta: .oro, accion: mostrarHistorial)
                            BotonIconoTicket(titulo: "Ver mezcla y diagrama", icono: "cube.transparent", tinta: .indigo) { mostrarDiagrama = true }
                                .disabled(competencia.scramblePendiente == nil)
                            BotonIconoTicket(titulo: "Pausar", icono: "xmark", accion: cerrar)
                                .accessibilityIdentifier("pausar-competencia")
                        }
                    } else if diseno == .arcade {
                        CabeceraArcade(titulo: LocalizedStringKey(configuracion.nombresRondas[ronda.indice]),
                                      subtitulo: Text("\(configuracion.categoria) · \(tipo.rawValue)")) {
                            EtiquetaArcade(titulo: Text("\(min(ronda.intentos.count + 1, tipo.cantidadIntentos))/\(tipo.cantidadIntentos)"), tinta: .amarillo)
                            ArcadePulsador(titulo: "Historial", icono: "clock.arrow.circlepath", tinta: .amarillo, accion: mostrarHistorial)
                            ArcadePulsador(titulo: "Ver mezcla y diagrama", icono: "cube.transparent", tinta: .cian) { mostrarDiagrama = true }
                                .disabled(competencia.scramblePendiente == nil)
                            ArcadePulsador(titulo: "Pausar", icono: "xmark", tinta: .rojo, accion: cerrar)
                                .accessibilityIdentifier("pausar-competencia")
                        }
                    } else {
                        CabeceraDiario(titulo: LocalizedStringKey(configuracion.nombresRondas[ronda.indice]),
                                      subtitulo: Text("\(configuracion.categoria) · \(tipo.rawValue)")) {
                            Text("\(min(ronda.intentos.count + 1, tipo.cantidadIntentos))/\(tipo.cantidadIntentos)")
                                .font(TerminalFuente.negrita.font(11))
                                .foregroundStyle(paleta.sobre(.ocre))
                                .padding(6)
                                .background(paleta.acento(.ocre), in: RoundedRectangle(cornerRadius: 4))
                            SelloDiario(titulo: "Historial", icono: "clock.arrow.circlepath", tinta: .ocre, accion: mostrarHistorial)
                            SelloDiario(titulo: "Ver mezcla y diagrama", icono: "cube.transparent", tinta: .cobalto) { mostrarDiagrama = true }
                                .disabled(competencia.scramblePendiente == nil)
                            SelloDiario(titulo: "Pausar", icono: "xmark", tinta: .bermellon, accion: cerrar)
                                .accessibilityIdentifier("pausar-competencia")
                        }
                    }
                    VStack(spacing: 8) {
                        HStack(spacing: 6) {
                            Text("Meta").textCase(.uppercase)
                                .font(TerminalFuente.negrita.font(10.5)).foregroundStyle(paleta.secundario)
                            Text(segundos(configuracion.cortes[ronda.indice]))
                                .font(diseno == .arcade ? TerminalFuente.negrita.font(15) : FuenteDiario.negrita.font(15))
                                .foregroundStyle(diseno == .arcade ? tema.paletaArcade.tinta(.amarillo) : paleta.acento(.ocre))
                            Spacer(minLength: 4)
                            if let meta = competencia.metaUltimoIntento { metaDiario(meta) }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .panelDiarioOArcade(tema, profundo: true)
                        if !ronda.intentos.isEmpty {
                            ScrollView(.horizontal) {
                                HStack(spacing: 6) {
                                    ForEach(Array(ronda.intentos.enumerated()), id: \.element.id) { indice, intento in
                                        Text("\(indice + 1): \(intento.texto(largo: false, formato: .compacto))")
                                            .font(FuenteDiario.negrita.font(13))
                                            .foregroundStyle(intento.penalizacion == .dnf ? paleta.acento(.bermellon)
                                                             : intento.penalizacion == .masDos ? paleta.acento(.ocre) : paleta.texto)
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 6)
                                            .panelDiarioOArcade(tema, profundo: true)
                                    }
                                }
                            }
                            .scrollIndicators(.hidden)
                        }
                        if mostrarScramble || simulador.intentoPendiente != nil { scramble }
                    }
                    .padding(.horizontal, 16)
                }
            }
            superficie
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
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

    private func metaDiario(_ meta: MetaUltimoIntento) -> some View {
        let paleta = tema.paletaDiario
        let texto: LocalizedStringKey
        let tinta: PaletaDiario.Tinta
        switch meta {
        case .asegurada:
            texto = "Meta asegurada"
            tinta = .esmeralda
        case .inalcanzable:
            texto = "Meta inalcanzable"
            tinta = .bermellon
        case .tiempo(let limite):
            texto = "Necesitas \(segundos(limite)) o menos"
            tinta = .cobalto
        }
        return Text(texto)
            .font(TerminalFuente.negrita.font(10.5))
            .padding(.horizontal, 7)
            .padding(.vertical, 5)
            .foregroundStyle(paleta.sobre(tinta))
            .background(paleta.acento(tinta), in: RoundedRectangle(cornerRadius: 4))
    }

    private var pantallaTerminal: some View {
        let paleta = tema.paletaTerminal
        return VStack(spacing: 0) {
            if !intentoActivo {
                PestanaTerminal(titulo: Text(LocalizedStringKey(configuracion.nombresRondas[ronda.indice])),
                                subtitulo: "\(configuracion.categoria) · \(tipo.rawValue)",
                                insignia: "\(min(ronda.intentos.count + 1, tipo.cantidadIntentos))/\(tipo.cantidadIntentos)") {
                    BotonTerminal("Historial", icono: "clock.arrow.circlepath", color: paleta.oro, accion: mostrarHistorial)
                    BotonTerminal("Ver scramble y diagrama", icono: "cube.transparent") { mostrarDiagrama = true }
                        .disabled(competencia.scramblePendiente == nil)
                    Button("Pausar", action: cerrar)
                        .buttonStyle(.plain)
                        .font(TerminalFuente.media.font(12))
                        .padding(.horizontal, 14)
                        .frame(minHeight: 46)
                        .overlay(alignment: .leading) { paleta.borde.frame(width: 1) }
                        .accessibilityIdentifier("pausar-competencia")
                }
                HStack(spacing: 6) {
                    Text("Meta")
                        .textCase(.uppercase)
                        .font(TerminalFuente.media.font(10.5))
                        .foregroundStyle(paleta.secundario)
                    Text(segundos(configuracion.cortes[ronda.indice]))
                        .font(TerminalFuente.negrita.cifras(13))
                        .foregroundStyle(paleta.oro)
                    Spacer(minLength: 4)
                    if let meta = competencia.metaUltimoIntento {
                        etiquetaMetaTerminal(meta)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(paleta.superficie)
                paleta.borde.frame(height: 1)
                if !ronda.intentos.isEmpty {
                    ScrollView(.horizontal) {
                        HStack(spacing: 0) {
                            ForEach(Array(ronda.intentos.enumerated()), id: \.element.id) { indice, tiempo in
                                if indice > 0 { paleta.divisor.frame(width: 1, height: 34) }
                                Text("\(indice + 1): " + tiempo.texto(largo: false, formato: .compacto))
                                    .font(TerminalFuente.seminegrita.font(12))
                                    .foregroundStyle(tiempo.penalizacion == .dnf ? paleta.rojo
                                                     : tiempo.penalizacion == .masDos ? paleta.oro : paleta.texto)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                            }
                        }
                    }
                    .scrollIndicators(.hidden)
                    .background(paleta.superficie)
                    paleta.borde.frame(height: 1)
                }
                if mostrarScramble || simulador.intentoPendiente != nil {
                    scramble
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                }
            }
            superficie
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .panelAncladoTerminal(visible: mostrarDiagrama && !intentoActivo, cerrar: { mostrarDiagrama = false }) {
            if let mezcla = competencia.scramblePendiente {
                VStack(spacing: 8) {
                    if !mostrarScramble { textoScramble(mezcla) }
                    ImagenScrambleView(scramble: mezcla, categoria: configuracion.categoria)
                        .frame(width: 246, height: 176)
                }
                .padding(15)
                .panelTerminal(paleta)
                .padding(.top, 47)
            }
        }
    }

    private func etiquetaMetaTerminal(_ meta: MetaUltimoIntento) -> some View {
        let paleta = tema.paletaTerminal
        let etiqueta: Text
        switch meta {
        case .asegurada: etiqueta = Text("Meta asegurada").foregroundColor(paleta.verde)
        case .inalcanzable: etiqueta = Text("Meta inalcanzable").foregroundColor(paleta.rojo)
        case .tiempo(let valor): etiqueta = Text("Necesitas \(segundos(valor)) o menos").foregroundColor(paleta.azul)
        }
        return etiqueta.font(TerminalFuente.seminegrita.font(11.5)).lineLimit(1)
    }

    private var encabezado: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                accion("Pausar competencia", icono: "xmark", color: paleta.amarillo, semillaPlumon: 1201, hacer: cerrar)
                    .accessibilityIdentifier("pausar-competencia")
                Spacer()
                accion("Historial de competencias", icono: "clock.arrow.circlepath", color: paleta.lavanda, semillaPlumon: 1203, hacer: mostrarHistorial)
                accion("Ver scramble y diagrama", icono: "cube.transparent", color: paleta.amarillo, semillaPlumon: 1205, acentoPlumon: plumon.azul) { mostrarDiagrama = true }
                    .disabled(competencia.scramblePendiente == nil)
                    .popover(isPresented: $mostrarDiagrama, arrowEdge: .top) {
                        if let mezcla = competencia.scramblePendiente {
                            VStack(spacing: 12) {
                                textoScramble(mezcla)
                                    .foregroundStyle(estiloPlumon ? plumon.tinta : texto)
                                if estiloPlumon {
                                    PlumonDivisorTrazo(semilla: 1207, grosor: 1.9, corto: false)
                                }
                                ImagenScrambleView(scramble: mezcla, categoria: configuracion.categoria)
                                    .frame(width: 240, height: 166)
                            }
                            .padding(16)
                            .frame(idealWidth: 295, maxWidth: 310)
                            .presentationBackground(estiloRetro ? paleta.papel : (estiloHorizonte ? horizonte.superficie : (estiloPlumon ? plumon.fondo : tema.superficie)))
                            .presentationCompactAdaptation(.popover)
                        }
                    }
            }

            if estiloPlumon {
                HStack(alignment: .center, spacing: 10) {
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 6) {
                            Text(LocalizedStringKey(configuracion.nombresRondas[ronda.indice]))
                                .font(PlumonTipografia.titulo(.title3, peso: .bold))
                                .foregroundStyle(plumon.tinta)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                                .accessibilityAddTraits(.isHeader)
                            if esFinal {
                                PlumonEstrellaForma(semilla: 1212, grosor: 1.7)
                                    .fill(plumon.amarillo)
                                    .frame(width: 14, height: 14)
                                    .accessibilityHidden(true)
                            }
                        }
                        PlumonSubrayadoForma(semilla: 1213, grosor: 2.6)
                            .fill(plumon.azul)
                            .frame(width: 74, height: 4)
                            .accessibilityHidden(true)
                        HStack(spacing: 6) {
                            Text("\(configuracion.categoria) · \(tipo.rawValue)")
                                .font(PlumonTipografia.etiqueta(.caption, peso: .semibold))
                                .foregroundStyle(plumon.secundario)
                            Text("·")
                                .foregroundStyle(plumon.terciario)
                                .accessibilityHidden(true)
                            Text("Intento \(min(ronda.intentos.count + 1, tipo.cantidadIntentos))/\(tipo.cantidadIntentos)")
                                .font(PlumonTipografia.cifra(.subheadline, peso: .bold))
                                .monospacedDigit()
                                .foregroundStyle(plumon.tinta)
                                .accessibilityIdentifier("competencia-numero-intento")
                        }
                        .padding(.top, 2)
                    }
                    Spacer(minLength: 4)
                    PlumonLineaForma(semilla: 1215, grosor: 1.9, vertical: true, curvatura: 2.0)
                        .fill(plumon.trazoMedio)
                        .frame(width: 9)
                        .padding(.vertical, 2)
                        .accessibilityHidden(true)
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(esFinal ? LocalizedStringKey("Meta de victoria") : "Meta")
                            .font(PlumonTipografia.etiqueta(.caption2, peso: .bold))
                            .foregroundStyle(plumon.secundario)
                        Text(segundos(configuracion.cortes[ronda.indice]))
                            .font(PlumonTipografia.cifra(.title3, peso: .heavy))
                            .monospacedDigit()
                            .foregroundStyle(plumon.tinta)
                    }
                    .padding(.leading, 4)
                }
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 14)
                .padding(.vertical, 11)
                .background(plumon.fondo, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .marcoPlumon(color: plumon.tinta, semilla: 1211, grosor: 3.4, radio: 16)
            } else {
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(LocalizedStringKey(configuracion.nombresRondas[ronda.indice]))
                            .font(estiloHorizonte ? HorizonteTipografia.titulo(.title2, peso: .bold) : .title2.bold())
                            .accessibilityAddTraits(.isHeader)
                        Text("\(configuracion.categoria) · \(tipo.rawValue)")
                            .font(.subheadline.monospaced())
                            .foregroundStyle(estiloHorizonte ? horizonte.secundario : texto)
                        Text("Intento \(min(ronda.intentos.count + 1, tipo.cantidadIntentos))/\(tipo.cantidadIntentos)")
                            .font(.subheadline.monospacedDigit().weight(.semibold))
                            .accessibilityIdentifier("competencia-numero-intento")
                    }
                    Spacer(minLength: 4)
                    VStack(alignment: .trailing, spacing: 3) {
                        Text(esFinal ? LocalizedStringKey("Meta de victoria") : "Meta")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(estiloHorizonte ? horizonte.secundario : texto)
                        Text(segundos(configuracion.cortes[ronda.indice]))
                            .font(estiloHorizonte ? HorizonteTipografia.cifra(.headline, peso: .bold) : .headline.monospacedDigit())
                            .monospacedDigit()
                    }
                }
                .padding(11)
                .modifier(SuperficieCompetencia(diseno: diseno))
            }
        }
    }

    @ViewBuilder
    private var scramble: some View {
        if let mezcla = competencia.scramblePendiente {
            if mostrarScramble {
                Group {
                    if (estiloHorizonte || estiloPlumon) && mezcla.count > 100 {
                        ViewThatFits(in: .vertical) {
                            textoScramble(mezcla).fixedSize(horizontal: false, vertical: true)
                            ScrollView {
                                textoScramble(mezcla).padding(.trailing, 14)
                            }
                            .frame(height: 100)
                            .scrollIndicators(.visible)
                        }
                        .fixedSize(horizontal: false, vertical: true)
                    } else {
                        textoScramble(mezcla)
                    }
                }
                .foregroundStyle(estiloPlumon ? plumon.tinta : texto)
                .textSelection(.enabled)
                .padding(.horizontal, estiloPlumon ? 16 : (estiloHorizonte || diseno == .diario || diseno == .arcade || diseno == .ticket || diseno == .plano ? 12 : 0))
                .padding(.vertical, estiloPlumon || diseno == .diario || diseno == .arcade || diseno == .ticket || diseno == .plano ? 12 : (estiloHorizonte ? 9 : 0))
                .frame(maxWidth: .infinity)
                .background {
                    if diseno == .arcade || diseno == .ticket || diseno == .plano { Color.clear.panelDiarioOArcade(tema, profundo: true) }
                    else if diseno == .diario {
                        BordeRasgadoDiario().fill(tema.superficie).overlay { BordeRasgadoDiario().stroke(tema.linea) }
                    } else if estiloHorizonte {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(horizonte.superficieTranslucida)
                            .overlay {
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .strokeBorder(horizonte.borde.opacity(0.8), lineWidth: 1)
                            }
                    } else if estiloPlumon {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(plumon.fondo)
                    }
                }
                .overlay {
                    if estiloPlumon {
                        PlumonMarcoSeccionForma(semilla: 1221, grosor: 3.4, radio: 16)
                            .fill(plumon.tinta)
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    }
                }
            }
            if simulador.intentoPendiente != nil {
                if estiloPlumon {
                    Button("Reintentar guardado", action: simulador.reintentarGuardado)
                        .buttonStyle(BotonPlumon(color: plumon.azul, semilla: 1225))
                } else {
                    Button("Reintentar guardado", action: simulador.reintentarGuardado)
                        .buttonStyle(.borderedProminent)
                }
            }
        } else if !competencia.rondaListaParaConfirmar {
            if simulador.errorScramble {
                if estiloPlumon {
                    Button("Reintentar scramble") { reintentos += 1 }
                        .buttonStyle(BotonPlumon(color: plumon.azul, semilla: 1227))
                } else {
                    Button("Reintentar scramble") { reintentos += 1 }
                        .buttonStyle(.bordered)
                }
            } else {
                ProgressView("Preparando mezcla…")
                    .font(estiloPlumon ? PlumonTipografia.etiqueta(.subheadline, peso: .medium) : .subheadline)
                    .tint(estiloPlumon ? plumon.azul : nil)
            }
        }
    }

    private var superficie: some View {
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
                      ? FuenteArcade.pixel(AjustesInicioCronometro.tamanoTimerValido(tamanoTimer) * (primeraSalida && !intentoActivo ? 0.9 : 1))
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
        }
        .frame(minHeight: tipoDinamico.isAccessibilitySize ? 210 : 150, maxHeight: .infinity)
        .background {
            if estiloRetro && !intentoActivo { Color.clear.cajaRetro(radio: 19) }
        }
        .layoutPriority(1)
    }

    @ViewBuilder
    private var intentos: some View {
        if estiloPlumon {
            intentosPlumon
        } else {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: tipoDinamico.isAccessibilitySize ? 2 : tipo.cantidadIntentos), spacing: 8) {
                ForEach(Array(ronda.intentos.enumerated()), id: \.element.id) { indice, tiempo in
                    VStack(spacing: 2) {
                        Text("\(indice + 1)").font(.caption)
                        Text(FormatoVisualTiempo.compacto.aplicar(RondaCompetencia.textoIntento(tiempo, locale: locale)))
                            .font(.subheadline.monospacedDigit().weight(.semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.64)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                    .modifier(SuperficieCompetencia(diseno: diseno))
                    .accessibilityElement(children: .combine)
                    .transition(estiloRetro ? movimiento.transicion(RespuestaMovimiento.elemento) : .opacity)
                }
            }
            .animarMovimiento(.estructura, valor: ronda.intentos.map(\.id), habilitado: diseno != .clasico)
        }
    }

    @ViewBuilder
    private var intentosPlumon: some View {
        let mejorId = ronda.intentos.count >= 2 ? mejorTiempo(tiempos: ronda.intentos)?.id : nil
        Group {
            if tipoDinamico.isAccessibilitySize {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 2), spacing: 8) {
                    ForEach(Array(ronda.intentos.enumerated()), id: \.element.id) { indice, tiempo in
                        celdaIntentoPlumon(indice: indice, tiempo: tiempo, esMejor: tiempo.id == mejorId)
                    }
                }
            } else {
                HStack(spacing: 0) {
                    ForEach(Array(ronda.intentos.enumerated()), id: \.element.id) { indice, tiempo in
                        if indice > 0 {
                            PlumonLineaForma(semilla: 1233 &+ indice * 7, grosor: 1.6, vertical: true, curvatura: 1.6)
                                .fill(plumon.trazoSuave)
                                .frame(width: 7)
                                .padding(.vertical, 6)
                                .accessibilityHidden(true)
                        }
                        celdaIntentoPlumon(indice: indice, tiempo: tiempo, esMejor: tiempo.id == mejorId)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background(plumon.fondo, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .marcoPlumon(color: plumon.tinta, semilla: 1231, grosor: 3.2, radio: 16)
    }

    private func celdaIntentoPlumon(indice: Int, tiempo: Tiempo, esMejor: Bool) -> some View {
        let esDNF = tiempo.penalizacion == .dnf
        let esMasDos = tiempo.penalizacion == .masDos
        let colorValor: Color = esDNF ? plumon.rojo : (esMasDos ? plumon.amarilloTexto : (esMejor ? plumon.verde : plumon.tinta))

        return VStack(spacing: 2) {
            Text("\(indice + 1)")
                .font(PlumonTipografia.etiqueta(.caption2, peso: .bold))
                .foregroundStyle(plumon.secundario)
            Text(FormatoVisualTiempo.compacto.aplicar(RondaCompetencia.textoIntento(tiempo, locale: locale)))
                .font(PlumonTipografia.cifra(.subheadline, peso: .bold))
                .monospacedDigit()
                .foregroundStyle(colorValor)
                .lineLimit(1)
                .minimumScaleFactor(0.64)
            if esDNF || esMasDos {
                PlumonSubrayadoForma(semilla: 1250 &+ indice, grosor: 1.9)
                    .fill(esDNF ? plumon.rojo : plumon.amarillo)
                    .frame(width: 22, height: 3)
                    .accessibilityHidden(true)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func objetivo(_ meta: MetaUltimoIntento) -> some View {
        if estiloPlumon {
            switch meta {
            case .asegurada:
                VStack(spacing: 2) {
                    HStack(spacing: 5) {
                        PlumonCheckForma(semilla: 1241, grosor: 2.3)
                            .fill(plumon.verde)
                            .frame(width: 14, height: 14)
                            .accessibilityHidden(true)
                        Text(esFinal ? LocalizedStringKey("Victoria asegurada") : "Pase asegurado")
                            .font(PlumonTipografia.etiqueta(.footnote, peso: .bold))
                            .foregroundStyle(plumon.verde)
                    }
                    PlumonSubrayadoForma(semilla: 1242, grosor: 2.2)
                        .fill(plumon.verde)
                        .frame(width: 84, height: 3)
                        .accessibilityHidden(true)
                }
            case .inalcanzable:
                HStack(spacing: 5) {
                    PlumonTacheForma(semilla: 1243, grosor: 1.9)
                        .fill(plumon.rojo)
                        .frame(width: 11, height: 11)
                        .accessibilityHidden(true)
                    Text("La meta está fuera de alcance")
                        .font(PlumonTipografia.etiqueta(.footnote, peso: .bold))
                        .foregroundStyle(plumon.rojo)
                }
            case .tiempo(let limite):
                VStack(spacing: 2) {
                    Text(esFinal ? LocalizedStringKey("\(segundos(limite)) o menos para ganar") : "\(segundos(limite)) o menos para clasificar")
                        .font(PlumonTipografia.etiqueta(.footnote, peso: .bold))
                        .foregroundStyle(plumon.tinta)
                    PlumonSubrayadoForma(semilla: 1245, grosor: 2.2)
                        .fill(plumon.azul)
                        .frame(width: 84, height: 3)
                        .accessibilityHidden(true)
                }
            }
        } else {
            switch meta {
            case .asegurada:
                Text(esFinal ? LocalizedStringKey("Victoria asegurada") : "Pase asegurado")
                    .font(.footnote.weight(.semibold))
            case .inalcanzable:
                Text("La meta está fuera de alcance")
                    .font(.footnote.weight(.semibold))
            case .tiempo(let limite):
                Text(esFinal ? LocalizedStringKey("\(segundos(limite)) o menos para ganar") : "\(segundos(limite)) o menos para clasificar")
                    .font(.footnote.weight(.semibold))
            }
        }
    }

    private func segundos(_ valor: Int) -> String {
        let formato = diseno == .diario || diseno == .arcade || diseno == .ticket || diseno == .plano
            ? Locale(identifier: "en_US_POSIX") : locale
        return ConfiguracionCompetencia.texto(valor, locale: formato)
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
                    contenido[tramo.range].foregroundColor = tintaLegibleSalida(tinta, sobre: fondo)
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

    private func tintaLegibleSalida(_ color: Color, sobre fondo: Color.Resolved) -> Color {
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
            else if linea.count + 1 + movimiento.count <= 27 { linea += " " + movimiento }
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

private struct SuperficieCompetencia: ViewModifier {
    let diseno: DisenoApp
    @Environment(\.temaApp) private var tema

    func body(content: Content) -> some View {
        switch diseno {
        case .retro:
            content.cajaRetro(relieve: false, radio: 12)
        case .horizonte:
            content.superficieHorizonte(translucida: true, radio: 13)
        case .terminal:
            content.panelTerminal(tema.paletaTerminal)
        case .clasico, .plumon, .diario, .arcade, .ticket, .plano:
            content.background(tema.superficie, in: RoundedRectangle(cornerRadius: 12))
        }
    }
}
