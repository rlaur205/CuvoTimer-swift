import SwiftUI

struct CronometroCompetenciaView: View {
    @ObservedObject var simulador: SimuladorCompetencia
    let competencia: CompetenciaSimulada
    let ronda: RondaCompetencia
    let diseno: DisenoApp
    let cerrar: () -> Void
    let mostrarHistorial: () -> Void

    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon
    private var estiloRetro: Bool { diseno == .retro }
    private var estiloHorizonte: Bool { diseno == .horizonte }
    private var estiloPlumon: Bool { diseno == .plumon }
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var tipoDinamico
    @AppStorage(AjustesInicioCronometro.claveMantenerParaIniciar) private var mantener = AjustesInicioCronometro.mantenerPredeterminado
    @AppStorage(AjustesInicioCronometro.claveTiempoEspera) private var espera = AjustesInicioCronometro.esperaPredeterminada
    @AppStorage(AjustesInicioCronometro.claveColorListo) private var colorListo = AjustesInicioCronometro.colorPredeterminado
    @AppStorage(AjustesInicioCronometro.claveTamanoScramble) private var tamanoScramble = AjustesInicioCronometro.tamanoScramblePredeterminado
    @AppStorage(AjustesInicioCronometro.claveMostrarScramble) private var mostrarScramble = AjustesInicioCronometro.mostrarScramblePredeterminado
    @AppStorage(AjustesInicioCronometro.claveTamanoTimer) private var tamanoTimer = AjustesInicioCronometro.tamanoTimerPredeterminado
    @AppStorage(AjustesInicioCronometro.claveFuenteTimer) private var fuenteTimer = AjustesInicioCronometro.fuenteTimerPredeterminada
    @AppStorage(AjustesInicioCronometro.claveFuenteScramble) private var fuenteScramble = AjustesInicioCronometro.fuenteScramblePredeterminada

    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    @State private var mostrarDiagrama = false
    @State private var reintentos = 0

    private var intentoActivo: Bool { simulador.timerState.intentoActivo }
    private var configuracion: ConfiguracionCompetencia { competencia.configuracion }
    private var tipo: FormatoCompetencia { configuracion.formato }
    private var esFinal: Bool { ronda.indice == configuracion.cortes.count - 1 }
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
                if !intentoActivo && (tipoDinamico.isAccessibilitySize || espacio.size.height < 480) {
                    ScrollView {
                        pantalla.frame(minHeight: espacio.size.height)
                    }
                } else {
                    pantalla
                }
            }
        }
        .task(id: Carga(competencia: competencia.id, ronda: ronda.indice, intentos: ronda.intentos.count, reintento: reintentos)) {
            simulador.prepararScramble()
        }
    }

    @ViewBuilder
    private var pantalla: some View {
        if diseno == .diario || diseno == .arcade || diseno == .ticket || diseno == .plano {
            pantallaEditorial
        } else if diseno == .terminal {
            pantallaTerminal
        } else {
            pantallaClasica
        }
    }

    private var pantallaClasica: some View {
        VStack(spacing: estiloPlumon ? 12 : 14) {
            if !intentoActivo {
                encabezado
                scramble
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
    }

    private var pantallaEditorial: some View {
        let paleta = tema.paletaDiario
        return VStack(spacing: 8) {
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
                                    Text("\(indice + 1): \(intento.texto(largo: false))")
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
            .opacity(intentoActivo ? 0 : 1)
            .allowsHitTesting(!intentoActivo)
            .accessibilityHidden(intentoActivo)
            superficie
        }
        .animation(reducirMovimiento ? nil : .terminalFundido(0.18), value: intentoActivo)
        .overlay {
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
                                Text("\(indice + 1): " + tiempo.texto(largo: false))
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
            colorListo: colorListo.color,
            inspeccionForzada: true,
            avisosForzados: true
        ) { valor, color in
            VStack(spacing: 9) {
                Text(valor)
                    .font(fuenteTimer == .predeterminado && diseno == .plano
                        ? FuentePlano.titulo(AjustesInicioCronometro.tamanoTimerValido(tamanoTimer) * 1.10)
                        : fuenteTimer == .predeterminado && diseno == .ticket
                        ? FuenteTicket.titulo(AjustesInicioCronometro.tamanoTimerValido(tamanoTimer) * 1.18)
                        : fuenteTimer == .predeterminado && diseno == .arcade
                          ? FuenteArcade.pixel(AjustesInicioCronometro.tamanoTimerValido(tamanoTimer))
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
                if simulador.scrambleListo && !simulador.timerState.estaCorriendo {
                    Text(indicacion)
                        .font(estiloPlumon ? PlumonTipografia.etiqueta(.footnote, peso: .semibold) : .footnote.weight(.medium))
                        .foregroundStyle(estiloHorizonte ? horizonte.texto : (estiloPlumon ? plumon.secundario : texto.opacity(0.72)))
                        .padding(.horizontal, estiloHorizonte ? 12 : 0)
                        .padding(.vertical, estiloHorizonte ? 6 : 0)
                        .background {
                            if estiloHorizonte {
                                Capsule()
                                    .fill(horizonte.superficieTranslucida)
                                    .overlay {
                                        Capsule().strokeBorder(horizonte.borde.opacity(0.8), lineWidth: 1)
                                    }
                            }
                        }
                }
            }
            .padding(.horizontal, 16)
        }
        .frame(minHeight: tipoDinamico.isAccessibilitySize ? 210 : 150, maxHeight: .infinity)
        .background {
            if estiloRetro && !intentoActivo { Color.clear.cajaRetro(radio: 19) }
        }
        .layoutPriority(1)
    }

    private var indicacion: LocalizedStringKey {
        guard simulador.timerState.enInspeccion else { return "Toca para iniciar la inspección" }
        return mantener ? "Mantén para iniciar" : "Toca para iniciar"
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
                        Text(RondaCompetencia.textoIntento(tiempo, locale: locale))
                            .font(.subheadline.monospacedDigit().weight(.semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.64)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                    .modifier(SuperficieCompetencia(diseno: diseno))
                    .accessibilityElement(children: .combine)
                }
            }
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
            Text(RondaCompetencia.textoIntento(tiempo, locale: locale))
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
        ConfiguracionCompetencia.texto(valor, locale: diseno == .diario || diseno == .arcade || diseno == .ticket || diseno == .plano ? Locale(identifier: "en_US_POSIX") : locale)
    }

    private func textoScramble(_ mezcla: String) -> some View {
        let tamano = tamanoScramble.tamanoFuenteAjustado(para: configuracion.categoria)
        return Text(tema.esPlano ? tema.paletaPlano.mezcla(mezcla) : tema.esTicket ? tema.paletaTicket.mezcla(mezcla) : tema.esArcade ? tema.paletaArcade.mezcla(mezcla) : tema.esDiario ? tema.paletaDiario.mezcla(mezcla) : tema.esTerminal ? tema.paletaTerminal.mezcla(mezcla) : AttributedString(mezcla))
            .font(tema.esDiario || tema.esArcade || tema.esTicket || tema.esPlano ? TerminalFuente.negrita.font(tamano) : tema.esTerminal
                  ? fuenteScramble.fuenteTerminal(tamano: tamano)
                  : fuenteScramble.font(tamano: tamano, pesoPredeterminado: .semibold))
            .monospacedDigit()
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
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
