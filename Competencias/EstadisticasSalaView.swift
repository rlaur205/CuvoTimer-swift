import SwiftUI

private extension SalasOnlineViewModel {
    func estadoClasificacion(_ id: String) -> LocalizedStringKey? {
        guard let sala, let ronda = sala.ronda else { return nil }
        if presencia[id] != nil { return "Desconectado" }
        if !ronda.jugadores.contains(where: { $0.id == id }) {
            return sala.participantes.contains(where: { $0.id == id }) ? "Espectador" : "Desconectado"
        }
        return nil
    }
}

struct ContenedorSalaView: View {
    let ronda: RondaSala
    @ObservedObject var modelo: SalasOnlineViewModel
    let diseno: DisenoApp
    let salir: () -> Void

    private enum PestanaSala: CaseIterable {
        case cronometro, estadisticas, ajustes
    }

    @State private var pestanaSeleccionada: PestanaSala = .cronometro
    @State private var movimientoPestanas = MovimientoPestanas<PestanaSala>()
    @State private var temaSeleccionado: TemaTemporalSala?
    @State private var mostrarScramble = true
    @State private var esquemaSistema: ColorScheme?
    @State private var intentoActivo = false
    @State private var confirmarSalida = false
    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon
    @Environment(\.colorScheme) private var esquemaHeredado
    @Environment(\.layoutDirection) private var direccionLectura
    private var movimiento = Movimiento()
    private var estiloRetro: Bool { diseno == .retro }
    private var estiloHorizonte: Bool { diseno == .horizonte }
    private var estiloPlumon: Bool { diseno == .plumon }

    private var esquemaSala: ColorScheme {
        switch temaSeleccionado {
        case .claro: .light
        case .oscuro: .dark
        case .sistema: esquemaSistema ?? esquemaHeredado
        case .personalizado(let tema): tema.colorScheme
        case nil: esquemaHeredado
        }
    }

    private var temaSala: TemaApp {
        if diseno == .terminal { return PaletaTerminal(oscura: esquemaSala == .dark).tema }
        if diseno == .plano { return PaletaPlano(oscura: esquemaSala == .dark).tema }
        if diseno == .ticket { return PaletaTicket(oscura: esquemaSala == .dark).tema }
        if diseno == .arcade { return PaletaArcade(oscura: esquemaSala == .dark).tema }
        if diseno == .diario { return PaletaDiario(oscura: esquemaSala == .dark).tema }
        if case .personalizado(let seleccionado) = temaSeleccionado { return seleccionado }
        guard temaSeleccionado != nil else { return tema }
        return esquemaSala == .dark ? .oscuro : .claro
    }

    private var paletaSala: PaletaRetro {
        guard temaSeleccionado != nil else { return paleta }
        return PaletaRetro(oscura: esquemaSala == .dark)
    }

    private var horizonteSala: PaletaHorizonte {
        guard temaSeleccionado != nil else { return horizonte }
        return PaletaHorizonte(oscura: esquemaSala == .dark)
    }

    private var plumonSala: PaletaPlumon {
        guard temaSeleccionado != nil else { return plumon }
        return PaletaPlumon(oscura: esquemaSala == .dark)
    }

    var body: some View {
        ZStack {
            switch diseno {
            case .plano: FondoPlano(paleta: temaSala.paletaPlano, activo: intentoActivo).ignoresSafeArea()
            case .ticket: FondoTicket(paleta: temaSala.paletaTicket, activo: intentoActivo).ignoresSafeArea()
            case .arcade: FondoArcade(paleta: temaSala.paletaArcade).ignoresSafeArea()
            case .diario: FondoPapelDiario(paleta: temaSala.paletaDiario).ignoresSafeArea()
            default: Color.clear
            }
            if diseno == .clasico || estiloHorizonte {
                navegacionNativa
            } else {
                DockInferiorCuvo(anclaje: DockFlotanteCuvo<PestanaSala>.anclaje(para: diseno),
                                 oculto: intentoActivo, corriendo: intentoActivo) { reserva in
                    contenidoSala
                        .safeAreaPadding(.bottom, intentoActivo || reserva == 0 ? 0 : reserva + 6)
                } dock: {
                    if !intentoActivo {
                        DockFlotanteCuvo(diseno: diseno, opciones: opcionesDock, seleccion: pestanaSeleccionada,
                                         prefijo: "salas-tab", seleccionar: seleccionarPestana)
                            .transition(movimiento.transicion(RespuestaMovimiento.barraCronometro))
                    }
                }
                .animarMovimiento(.estructura, valor: intentoActivo, habilitado: !intentoActivo)
            }
        }
        .onChange(of: modelo.sala?.ronda?.torneo?.finished, initial: true) { _, finalizado in
            if finalizado == true {
                if diseno != .clasico { movimientoPestanas.seleccionar(.estadisticas, desde: pestanaSeleccionada) }
                pestanaSeleccionada = .estadisticas
            }
        }
        .statusBarHidden(intentoActivo)
        .background((estiloRetro ? paletaSala.fondo : (estiloHorizonte ? horizonteSala.fondo : (estiloPlumon ? plumonSala.fondo : temaSala.fondo))).ignoresSafeArea())
        .overlay {
            if confirmarSalida && diseno != .clasico {
                ConfirmacionSalidaSalaTematica(diseno: diseno, resultadoPendiente: modelo.resultadoPendiente) {
                    confirmarSalida = false
                } confirmar: {
                    confirmarSalida = false
                    salir()
                }
            }
        }
        .alert("¿Salir de la sala?", isPresented: Binding(
            get: { diseno == .clasico && confirmarSalida },
            set: { confirmarSalida = $0 }
        )) {
            Button("Quedarme", role: .cancel) {}
            Button("Salir", role: .destructive, action: salir)
        } message: {
            Text(modelo.resultadoPendiente ? "Tu tiempo seguirá pendiente para cuando vuelvas a esta sala." : "Saldrás de esta sala.")
        }
        .environment(\.coloresAmigos, !modelo.esTorneo)
        .aparienciaTerminal(temaSala)
        .environment(\.temaApp, temaSala)
        .environment(\.retro, paletaSala)
        .environment(\.horizonte, horizonteSala)
        .environment(\.plumon, plumonSala)
        .environment(\.colorScheme, esquemaSala)
        .preferredColorScheme(temaSeleccionado == nil ? nil : esquemaSala)
        .background(AparienciaSistemaSala(esquema: $esquemaSistema).frame(width: 0, height: 0))
    }

    private var cronometro: some View {
        let actual = modelo.sala?.ronda ?? ronda
        return CronometroSalaView(ronda: actual, modelo: modelo, diseno: diseno,
                                  mostrarScramble: modelo.esTorneo || mostrarScramble, salir: solicitarSalida) { intentoActivo = $0 }
            .id(actual.id + (actual.jugadores.contains { $0.id == modelo.jugadorLocalID && $0.resultadoEliminado } ? "-sin-resultado" : ""))
    }

    @ViewBuilder
    private var estadisticas: some View {
        if let sala = modelo.sala, let actual = sala.ronda, let torneo = actual.torneo {
            ClasificacionTorneoOnlineView(
                torneo: torneo, categoria: actual.categoria,
                nombre: { modelo.nombreVisible($0.name, id: $0.id) },
                repetir: sala.esAnfitrion ? { Task { await modelo.repetirTorneo() } } : nil,
                puedeRepetir: modelo.puedeRepetirTorneo, errorRepeticion: modelo.error, diseno: diseno, alSalir: solicitarSalida
            )
        } else {
            EstadisticasSalaView(modelo: modelo, diseno: diseno, salirSala: solicitarSalida)
                .id(modelo.sala?.ronda?.revisionModeracion)
        }
    }

    private var ajustes: some View {
        AjustesSalaView(codigo: modelo.sala?.codigo ?? "", diseno: diseno, modelo: modelo,
                        temaSeleccionado: $temaSeleccionado, mostrarScramble: $mostrarScramble,
                        salir: solicitarSalida)
            .transformEnvironment(\.disenoTorneoOnline) { temaTorneo in
                if estiloHorizonte && modelo.esTorneo { temaTorneo = .horizonte }
            }
    }

    private func solicitarSalida() {
        confirmarSalida = true
    }

    private var opcionesDock: [OpcionDock<PestanaSala>] {
        [
            OpcionDock(id: .cronometro, funcion: .cronometro, identificador: "salas-tab-cronometro"),
            OpcionDock(id: .estadisticas, funcion: .estadisticas, identificador: "salas-tab-estadisticas"),
            OpcionDock(id: .ajustes, funcion: .ajustes, identificador: "salas-tab-ajustes"),
        ]
    }

    @ViewBuilder
    private var navegacionNativa: some View {
        let seleccionSegura = Binding<PestanaSala>(
            get: { pestanaSeleccionada },
            set: { nueva in
                guard !intentoActivo else { return }
                pestanaSeleccionada = nueva
            }
        )
        let seleccion = MovimientoPestanas.seleccion(seleccionSegura, movimiento: $movimientoPestanas)
        if estiloHorizonte {
            DockHorizonte(seleccion: seleccion, opciones: opcionesDock, paleta: horizonteSala,
                          pantalla: pantallaNativa)
        } else {
            DockClasico(seleccion: seleccion, opciones: opcionesDock, tema: temaSala, pantalla: pantallaNativa)
                .accentColor(temaSala.acento)
        }
    }

    @ViewBuilder
    private func pantallaNativa(_ pestana: PestanaSala) -> some View {
        Group {
            switch pestana {
            case .cronometro:
                cronometro
                    .toolbar(intentoActivo ? .hidden : .visible, for: .tabBar)
            case .estadisticas:
                estadisticas
            case .ajustes:
                ajustes
            }
        }
        .background { fondoPestanaNativa }
        .entradaPestana(pestana, movimiento: movimientoPestanas)
    }

    @ViewBuilder
    private var fondoPestanaNativa: some View {
        if estiloHorizonte {
            HorizontePaisajeView(modo: .completo(atenuado: intentoActivo), oscuraOverride: esquemaSala == .dark)
                .ignoresSafeArea()
        } else {
            PaletaSalaClasica(tema: temaSala).fondo.ignoresSafeArea()
        }
    }

    private var contenidoSala: some View {
        ZStack {
            cronometro
                .opacity(pestanaSeleccionada == .cronometro ? 1 : 0)
                .allowsHitTesting(pestanaSeleccionada == .cronometro)
                .accessibilityHidden(pestanaSeleccionada != .cronometro)
            if pestanaSeleccionada == .estadisticas {
                estadisticas.transition(transicionPestanaSala)
            }
            if pestanaSeleccionada == .ajustes {
                ajustes.transition(transicionPestanaSala)
            }
        }
        .animarMovimiento(.navegacion, valor: pestanaSeleccionada)
        .frame(maxHeight: .infinity)
    }

    private var transicionPestanaSala: AnyTransition {
        let entrada = movimientoPestanas.entrada(para: pestanaSeleccionada)
        return movimiento.transicion(entrada?.intercambio(direccionLectura: direccionLectura) ?? .opacity)
    }

    private func seleccionarPestana(_ nueva: PestanaSala) {
        guard nueva != pestanaSeleccionada, !intentoActivo else { return }
        movimientoPestanas.seleccionar(nueva, desde: pestanaSeleccionada)
        pestanaSeleccionada = nueva
    }
}

private struct EstadisticasSalaView: View {
    private var movimiento = Movimiento()
    @ObservedObject var modelo: SalasOnlineViewModel
    let diseno: DisenoApp
    let salirSala: () -> Void

    @State private var jugadorSeleccionado: String?
    @State private var ordenarPorPuntos = true
    @State private var soloRondaActual = false
    @State private var historialesRecientes: [String: (solves: Int, categoria: String, resultados: [ResultadoHistorialSala])] = [:]
    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon
    private var estiloRetro: Bool { diseno == .retro }
    private var estiloHorizonte: Bool { diseno == .horizonte }
    private var estiloPlumon: Bool { diseno == .plumon }

    private var jugadores: [JugadorRonda] {
        guard let ronda = modelo.sala?.ronda else { return [] }
        if soloRondaActual { return ordenarPorPuntos ? ronda.jugadoresPorPuntos : ronda.jugadoresPorMedia }
        return ronda.clasificacionOrdenada(porPuntos: ordenarPorPuntos)
    }

    private var texto: Color { estiloRetro ? paleta.texto : (estiloHorizonte ? horizonte.texto : (estiloPlumon ? plumon.tinta : tema.texto)) }

    var body: some View {
        if diseno == .clasico {
            contenido.fondoSalaClasica(tema)
        } else {
            contenido
        }
    }

    private var contenido: some View {
        VStack(spacing: 0) {
            if let id = jugadorSeleccionado, let jugador = modelo.sala?.ronda?.clasificacion.first(where: { $0.id == id }) {
                DetalleJugadorSalaView(jugador: jugador, numeroRonda: modelo.sala?.ronda?.numero ?? 1,
                                       modelo: modelo, diseno: diseno, cabecera: { cabeceraDesplazable })
                    .id(id)
                    .transition(diseno == .clasico ? .opacity : movimiento.transicion(RespuestaMovimiento.elemento))
            } else {
                lista.transition(diseno == .clasico ? .opacity : movimiento.transicion(RespuestaMovimiento.elemento))
            }
        }
        .animarMovimiento(.navegacion, valor: jugadorSeleccionado, habilitado: diseno != .clasico)
        .padding(.horizontal, 16)
        .frame(maxWidth: 650)
        .frame(maxWidth: .infinity)
        .foregroundStyle(texto)
    }

    @ViewBuilder private var cabeceraDesplazable: some View {
        if diseno == .clasico {
            let detalle = jugadorSeleccionado != nil
            CabeceraNativaDesplazable(titulo: Text(detalle ? "Jugador" : "Estadísticas"),
                                          alineacion: detalle ? .leading : .trailing) {
                if detalle {
                    BotonCabeceraClasica(titulo: "Volver", icono: "chevron.left") { jugadorSeleccionado = nil }
                        .accessibilityIdentifier("salas-estadisticas-volver")
                } else {
                    BotonCabeceraClasica(titulo: "Salir de la sala", icono: "xmark", accion: salirSala)
                        .accessibilityIdentifier("salas-salir")
                }
            }
        } else if diseno == .retro || estiloHorizonte || estiloPlumon {
            encabezado
        } else {
            cabeceraTematica.padding(.horizontal, -16)
        }
    }

    @ViewBuilder private var cabeceraTematica: some View {
        if diseno == .plano {
            CabeceraPlano(titulo: jugadorSeleccionado == nil ? "Estadísticas" : "Jugador",
                          volver: jugadorSeleccionado == nil ? nil : { jugadorSeleccionado = nil }, herramientasSolidas: true) {
                if jugadorSeleccionado == nil {
                    HerramientaPlano(titulo: "Salir de la sala", icono: "xmark", color: tema.paletaPlano.coral, fondoSolido: true, accion: salirSala)
                }
            }
        } else if diseno == .ticket {
            CabeceraTicket(titulo: jugadorSeleccionado == nil ? "Estadísticas" : "Jugador",
                           volver: jugadorSeleccionado == nil ? nil : { jugadorSeleccionado = nil }) {
                if jugadorSeleccionado == nil {
                    BotonIconoTicket(titulo: "Salir de la sala", icono: "xmark", accion: salirSala)
                }
            }
        } else if diseno == .arcade {
            CabeceraArcade(titulo: jugadorSeleccionado == nil ? "Estadísticas" : "Jugador",
                          volver: jugadorSeleccionado == nil ? nil : { jugadorSeleccionado = nil }) {
                if jugadorSeleccionado == nil {
                    ArcadePulsador(titulo: "Salir de la sala", icono: "xmark", tinta: .rojo, accion: salirSala)
                }
            }
        } else if diseno == .diario {
            CabeceraDiario(titulo: jugadorSeleccionado == nil ? "Estadísticas" : "Jugador",
                          volver: jugadorSeleccionado == nil ? nil : { jugadorSeleccionado = nil },
                          iconoVolver: "chevron.left") {
                if jugadorSeleccionado == nil {
                    SelloDiario(titulo: "Salir de la sala", icono: "xmark", tinta: .bermellon, rellenoPapel: true, neutral: true, accion: salirSala)
                        .accessibilityIdentifier("salas-salir")
                }
            }
            .padding(.bottom, 14)
        } else if diseno == .terminal {
            let detalle = jugadorSeleccionado != nil
            PestanaTerminal(titulo: Text(detalle ? "Jugador" : "Estadísticas"),
                            volver: detalle ? { jugadorSeleccionado = nil } : nil) {
                if !detalle {
                    BotonTerminal("Salir de la sala", icono: "xmark", color: tema.texto, accion: salirSala)
                        .accessibilityIdentifier("salas-salir")
                }
            }
        }
    }

    private var encabezado: some View {
        HStack(spacing: 10) {
            if jugadorSeleccionado != nil {
                if estiloPlumon {
                    IconoBotonPlumon(titulo: "Volver", icono: "chevron.left", colorAcento: plumon.tinta, semilla: 1801) {
                        jugadorSeleccionado = nil
                    }
                    .accessibilityIdentifier("salas-estadisticas-volver")
                } else {
                    Button {
                        jugadorSeleccionado = nil
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.headline)
                            .frame(width: 44, height: 44)
                            .background(estiloRetro ? paleta.amarillo : (estiloHorizonte ? horizonte.superficieTranslucida : tema.superficie),
                                        in: RoundedRectangle(cornerRadius: estiloRetro ? 9 : 14))
                            .foregroundStyle(estiloRetro ? paleta.tinta : texto)
                            .overlay {
                                if estiloRetro { RoundedRectangle(cornerRadius: 9).strokeBorder(paleta.linea, lineWidth: 1.5) }
                                else if estiloHorizonte { RoundedRectangle(cornerRadius: 14).strokeBorder(horizonte.borde, lineWidth: 1) }
                            }
                    }
                    .accessibilityLabel("Volver")
                    .accessibilityIdentifier("salas-estadisticas-volver")
                }
            }
            if estiloPlumon {
                HStack(spacing: 8) {
                    PlumonLineaForma(semilla: 17, grosor: 3.2, vertical: true)
                        .fill(plumon.azul)
                        .frame(width: 5, height: 24)
                        .accessibilityHidden(true)
                    Text(jugadorSeleccionado == nil ? "Estadísticas" : "Jugador")
                        .font(PlumonTipografia.titulo(.title3, peso: .bold))
                }
            } else {
                Text(jugadorSeleccionado == nil ? "Estadísticas" : "Jugador")
                    .font(estiloHorizonte ? HorizonteTipografia.titulo(.title3, peso: .bold) : .system(size: 22, weight: .bold))
            }
            Spacer()
            if jugadorSeleccionado == nil {
                if estiloPlumon {
                    IconoBotonPlumon(titulo: "Salir de la sala", icono: "xmark", colorAcento: plumon.tinta, semilla: 1803, accion: salirSala)
                        .accessibilityIdentifier("salas-salir")
                } else {
                    Button(action: salirSala) {
                        Image(systemName: "xmark")
                            .font(.headline)
                            .frame(width: 44, height: 44)
                            .background(estiloRetro ? paleta.amarillo : (estiloHorizonte ? horizonte.superficieTranslucida : tema.superficie),
                                        in: RoundedRectangle(cornerRadius: estiloRetro ? 9 : 14))
                            .foregroundStyle(estiloRetro ? paleta.tinta : texto)
                            .overlay {
                                if estiloRetro { RoundedRectangle(cornerRadius: 9).strokeBorder(paleta.linea, lineWidth: 1.5) }
                                else if estiloHorizonte { RoundedRectangle(cornerRadius: 14).strokeBorder(horizonte.borde, lineWidth: 1) }
                            }
                    }
                    .accessibilityLabel("Salir de la sala")
                    .accessibilityIdentifier("salas-salir")
                }
            }
        }
        .padding(.vertical, 10)
    }

    private var tituloClasificacion: some View {
        let fuente: Font = switch diseno {
        case .arcade: FuenteArcade.pixel(13)
        case .plano: FuentePlano.titulo(20)
        case .ticket: FuenteTicket.titulo(21)
        case .diario: FuenteDiario.negrita.font(21)
        case .terminal: TerminalFuente.negrita.font(19)
        case .plumon: PlumonTipografia.titulo(.title3, peso: .bold)
        case .horizonte: HorizonteTipografia.titulo(.title3, peso: .bold)
        default: .title3.bold()
        }
        return VStack(alignment: .leading, spacing: 3) {
            Text("Clasificación de la sala").font(fuente)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("salas-estadisticas-clasificacion")
            if estiloPlumon {
                PlumonSubrayadoForma(semilla: 1812, grosor: 2.2)
                    .fill(plumon.azul).frame(width: 68, height: 3).accessibilityHidden(true)
            }
        }
    }

    private var controlOrden: some View {
        let titulo: LocalizedStringKey = ordenarPorPuntos ? "Orden: Puntos" : "Orden: Media"
        return botonClasificacion(titulo) { ordenarPorPuntos.toggle() }
            .accessibilityIdentifier("salas-estadisticas-orden")
    }

    private var controlAlcance: some View {
        let titulo: LocalizedStringKey = soloRondaActual ? "En esta ronda" : "Toda la sala"
        return botonClasificacion(titulo) { soloRondaActual.toggle() }
            .accessibilityIdentifier("salas-estadisticas-alcance")
    }

    private func botonClasificacion(_ titulo: LocalizedStringKey, accion: @escaping () -> Void) -> some View {
        let oscuro = tema.colorScheme == .dark
        let boton = Button(action: accion) {
            Text(titulo).lineLimit(1).minimumScaleFactor(0.75).frame(maxWidth: .infinity)
        }
        return Group {
            switch diseno {
            case .arcade: boton.buttonStyle(BotonArcade(tinta: .cian, relleno: false, anchoCompleto: true))
            case .plano: boton.buttonStyle(AccionSalaPlano(destacado: false))
            case .ticket: boton.buttonStyle(BotonTicket(tinta: .indigo, relleno: false))
            case .diario: boton.buttonStyle(BotonDiario())
            case .terminal:
                boton.font(TerminalFuente.media.font(13))
                    .padding(.horizontal, 12).frame(minHeight: 44)
                    .panelTerminal(tema.paletaTerminal).buttonStyle(.plain)
            case .plumon: boton.buttonStyle(BotonPlumon(color: plumon.azul, semilla: 1813))
            case .horizonte: boton.buttonStyle(BotonHorizonte(estilo: .secundario))
            case .retro: boton.buttonStyle(BotonRetro())
            case .clasico:
                boton.font(.subheadline.weight(.semibold))
                    .foregroundStyle(PaletaSalaClasica(tema: tema).tintaAcento)
                    .padding(.horizontal, 12)
                    .frame(minHeight: 42)
                    .background(PaletaSalaClasica(tema: tema).campo, in: Capsule())
                    .overlay {
                        Capsule().strokeBorder(PaletaSalaClasica(tema: tema).borde, lineWidth: 1)
                    }
                    .shadow(color: Color.black.opacity(oscuro ? 0.25 : 0.05), radius: 4, y: 1)
                    .buttonStyle(.plain)
            }
        }
    }

    private var lista: some View {
        let jugadores = jugadores
        return PantallaConCabeceraDesplazable {
            cabeceraDesplazable
        } contenido: {
            VStack(alignment: .leading, spacing: estiloPlumon ? 10 : 14) {
                VStack(alignment: .leading, spacing: 8) {
                    tituloClasificacion
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 10) {
                            controlAlcance.frame(maxWidth: .infinity)
                            controlOrden.frame(maxWidth: .infinity)
                        }
                        VStack(alignment: .leading, spacing: 8) {
                            controlAlcance.frame(maxWidth: .infinity)
                            controlOrden.frame(maxWidth: .infinity)
                        }
                    }
                }
                .padding(.top, 4)
                ForEach(Array(jugadores.enumerated()), id: \.element.id) { posicion, jugador in
                    Button {
                        jugadorSeleccionado = jugador.id
                    } label: {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 10) {
                                if diseno == .arcade {
                                    EtiquetaArcade(titulo: Text("\(posicion + 1)"), tinta: posicion == 0 ? .amarillo : .cian, tamano: 17)
                                } else if diseno == .diario {
                                    let papel = tema.paletaDiario
                                    Text("\(posicion + 1)")
                                        .font(FuenteDiario.negrita.font(18))
                                        .frame(width: 40, height: 40)
                                        .foregroundStyle(posicion == 0 ? papel.sobre(.ocre) : papel.texto)
                                        .background(posicion == 0 ? papel.acento(.ocre) : papel.superficie, in: RoundedRectangle(cornerRadius: 6))
                                        .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(papel.borde, lineWidth: 1.5) }
                                } else if diseno == .terminal {
                                    Text("\(posicion + 1)")
                                        .font(TerminalFuente.negrita.font(17))
                                        .frame(width: 40, height: 40)
                                        .foregroundStyle(tema.acento)
                                        .background(tema.fondo)
                                        .overlay { Rectangle().strokeBorder(posicion == 0 ? tema.paletaTerminal.oro : tema.linea) }
                                } else if diseno == .ticket {
                                    let ticket = tema.paletaTicket
                                    let tintaBadge: PaletaTicket.Tinta = posicion == 0 ? .oro : .indigo
                                    Text("\(posicion + 1)")
                                        .font(FuenteTicket.titulo(16))
                                        .frame(width: 33, height: 33)
                                        .foregroundStyle(ticket.sobre(tintaBadge))
                                        .background(ticket.tinta(tintaBadge), in: RoundedRectangle(cornerRadius: 8))
                                } else if diseno == .plano {
                                    let plano = tema.paletaPlano
                                    Text("\(posicion + 1)")
                                        .font(FuentePlano.titulo(16))
                                        .frame(width: 33, height: 33)
                                        .foregroundStyle(posicion == 0 ? (tema.colorScheme == .dark ? Color(red: 0x09 / 255, green: 0x16 / 255, blue: 0x2E / 255) : Color.white) : plano.cian)
                                        .background(posicion == 0 ? plano.amarillo : plano.cian.opacity(0.14), in: RoundedRectangle(cornerRadius: 6))
                                        .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(posicion == 0 ? plano.amarillo : plano.borde, lineWidth: 1.4) }
                                } else if estiloPlumon {
                                    Text("\(posicion + 1)")
                                        .font(PlumonTipografia.cifra(.subheadline, peso: .heavy))
                                        .monospacedDigit()
                                        .foregroundStyle(posicion == 0 ? plumon.azul : plumon.secundario)
                                        .frame(width: 30, height: 30)
                                        .overlay {
                                            if posicion == 0 {
                                                PlumonCirculoForma(semilla: 1815, grosor: 2.2, vueltasExtra: 0.08)
                                                    .fill(plumon.azul)
                                                    .allowsHitTesting(false)
                                            }
                                        }
                                } else {
                                    Text("\(posicion + 1)")
                                        .font(.subheadline.monospacedDigit().weight(.black))
                                        .frame(width: 33, height: 33)
                                        .background(estiloRetro ? (posicion == 0 ? paleta.amarillo : paleta.menta) : (estiloHorizonte ? horizonte.acento.opacity(0.14) : tema.acento.opacity(0.12)),
                                                    in: RoundedRectangle(cornerRadius: estiloRetro ? 6 : 10))
                                        .foregroundStyle(estiloRetro ? paleta.tinta : (estiloHorizonte ? horizonte.acento : tema.acento))
                                        .overlay {
                                            if estiloRetro { RoundedRectangle(cornerRadius: 6).strokeBorder(paleta.linea, lineWidth: 1.2) }
                                        }
                                }
                            VStack(alignment: .leading, spacing: 4) {
                                HStack(spacing: 4) {
                                    Text(modelo.nombreVisible(jugador.nombre, id: jugador.id))
                                        .lineLimit(1)
                                        .truncationMode(.middle)
                                    if jugador.id == modelo.jugadorLocalID {
                                        HStack(spacing: 4) {
                                            Text(verbatim: "·").accessibilityHidden(true)
                                            Text("Tú")
                                        }
                                        .fixedSize()
                                    }
                                }
                                .font(diseno == .arcade ? FuenteArcade.pixel(15) : diseno == .diario ? FuenteDiario.negrita.font(18) : diseno == .terminal ? TerminalFuente.negrita.font(16)
                                      : estiloPlumon ? PlumonTipografia.etiqueta(.subheadline, peso: .bold) : .subheadline.bold())
                                .fixedSize(horizontal: false, vertical: true)
                                .accessibilityElement(children: .combine)
                                HStack(spacing: 5) {
                                    contadorSolves(jugador.solves)
                                    Text("·")
                                    Group {
                                        if jugador.puntos == 1 {
                                            Text("1 punto")
                                        } else {
                                            Text("\(jugador.puntos) puntos")
                                        }
                                    }
                                    .accessibilityIdentifier("salas-estadisticas-puntos")
                                }
                                .font(estiloPlumon ? PlumonTipografia.etiqueta(.caption, peso: .medium) : .caption)
                                .foregroundStyle(estiloPlumon ? plumon.secundario : texto.opacity(0.7))
                                if let estado = modelo.estadoClasificacion(jugador.id) {
                                    Text(estado)
                                        .font(.caption)
                                        .foregroundStyle(estiloPlumon ? plumon.secundario : texto.opacity(0.7))
                                }
                            }
                            Spacer(minLength: 4)
                            VStack(alignment: .trailing, spacing: 2) {
                                Text("Media")
                                    .font(diseno == .terminal ? TerminalFuente.media.font(11) : estiloPlumon ? PlumonTipografia.etiqueta(.caption2, peso: .semibold) : .caption2.weight(.semibold))
                                    .foregroundStyle(estiloPlumon ? plumon.secundario : texto.opacity(0.65))
                                Text(FormatoVisualTiempo.compacto.aplicar(tiempoSala(jugador.mediaEnMilisegundos)))
                                    .font(diseno == .terminal ? TerminalFuente.seminegrita.cifras(16) : estiloPlumon ? PlumonTipografia.cifra(.headline, peso: .heavy) : .subheadline.monospacedDigit().weight(.heavy))
                                    .monospacedDigit()
                                    .foregroundStyle(
                                        estiloRetro ? texto
                                        : diseno == .diario ? tema.paletaDiario.acento(.cobalto)
                                        : diseno == .arcade ? (tema.colorScheme == .dark ? tema.paletaArcade.tinta(.amarillo) : Color(red: 0xA6 / 255, green: 0x46 / 255, blue: 0x00 / 255))
                                        : diseno == .ticket ? tema.paletaTicket.tinta(.coral)
                                        : diseno == .plano ? tema.paletaPlano.cian
                                        : estiloHorizonte ? horizonte.acento
                                        : estiloPlumon ? plumon.azul
                                        : tema.acento
                                    )
                            }
                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(estiloPlumon ? plumon.terciario : texto.opacity(0.5))
                            }
                            if diseno == .ticket {
                                Canvas { ctx, size in
                                    var path = Path()
                                    path.move(to: CGPoint(x: 0, y: size.height / 2))
                                    path.addLine(to: CGPoint(x: size.width, y: size.height / 2))
                                    ctx.stroke(path, with: .color(tema.paletaTicket.borde.opacity(0.45)), style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                                }
                                .frame(height: 1)
                                .accessibilityHidden(true)
                            } else if diseno == .plano {
                                Rectangle().fill(tema.paletaPlano.borde.opacity(0.55)).frame(height: 0.8).accessibilityHidden(true)
                            }
                            resultadosRecientes(jugador)
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity)
                        .background {
                            Color.clear.tarjetaEstadisticasSala(diseno: diseno,
                                semilla: semillaPlumonEstable(jugador.id, salto: 31),
                                acento: posicion == 0 ? .oro : .lavanda)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("salas-estadisticas-jugador-\(jugador.id)")
                    .task(id: "\(jugador.id)-\(jugador.solves)-\(modelo.sala?.ronda?.categoria ?? "3x3")-\(jugador.resultadosRecientes?.count ?? -1)-\(modelo.desconectada)") {
                        guard (jugador.resultadosRecientes?.count ?? 0) < min(5, jugador.solves) else { return }
                        do {
                            let categoria = modelo.sala?.ronda?.categoria ?? "3x3"
                            let resultados = try await modelo.cargarHistorialReciente(jugadorID: jugador.id, cantidad: 5, categoria: categoria)
                            guard !Task.isCancelled else { return }
                            historialesRecientes[jugador.id] = (jugador.solves, categoria, resultados)
                        } catch {
                            // La tarjeta conserva los resultados disponibles en el estado de la sala.
                        }
                    }
                }
            }
            .padding(.vertical, 10)
            .animarMovimiento(.estructura, valor: jugadores.map(\.id), habilitado: diseno != .clasico)
        }
    }

    @ViewBuilder
    private func resultadosRecientes(_ jugador: JugadorRonda) -> some View {
        let recuperados = historialesRecientes[jugador.id]
        let snapshot = jugador.resultadosRecientes ?? []
        let categoria = modelo.sala?.ronda?.categoria ?? "3x3"
        let resultados = recuperados?.solves == jugador.solves && recuperados?.categoria == categoria && (recuperados?.resultados.count ?? 0) > snapshot.count
            ? recuperados?.resultados ?? snapshot : snapshot
        let recientes = Array(resultados.filter { $0.categoria == categoria }.prefix(5).reversed())
        let tieneUltimoAnterior = recientes.isEmpty && jugador.solves > 0 &&
            (jugador.ultimoEnMilisegundos != nil || jugador.ultimoEsDNF)

        VStack(alignment: .leading, spacing: 7) {
            Text("Últimos tiempos")
                .font(estiloPlumon ? PlumonTipografia.etiqueta(.caption2, peso: .semibold) : .caption2.weight(.semibold))
                .foregroundStyle(estiloPlumon ? plumon.secundario : texto.opacity(0.65))

            if recientes.isEmpty && !tieneUltimoAnterior {
                Text("Aún no hay tiempos")
                    .font(diseno == .terminal ? TerminalFuente.media.font(14) : .caption)
                    .foregroundStyle(texto.opacity(0.65))
                    .frame(minHeight: 34, alignment: .leading)
            } else {
                HStack(spacing: diseno == .terminal ? 4 : 5) {
                    if tieneUltimoAnterior {
                        fichaTiempo(jugador.ultimoEsDNF ? "DNF" : FormatoVisualTiempo.compacto.aplicar(tiempoSala(jugador.ultimoEnMilisegundos)), reciente: true)
                    } else {
                        ForEach(Array(recientes.enumerated()), id: \.element.id) { indice, resultado in
                            fichaTiempo(FormatoVisualTiempo.compacto.aplicar(tiempoResultadoSala(resultado)),
                                        reciente: indice == recientes.count - 1)
                        }
                    }
                    ForEach(0..<max(0, 5 - (tieneUltimoAnterior ? 1 : recientes.count)), id: \.self) { _ in
                        Color.clear.frame(maxWidth: .infinity, minHeight: 34)
                            .accessibilityHidden(true)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func fichaTiempo(_ valor: String, reciente: Bool) -> some View {
        let oscuro = tema.colorScheme == .dark
        let esDNF = valor == "DNF"
        let acento: AcentoSalaAmigos = esDNF ? .coral : valor.hasSuffix("+2") ? .oro : reciente ? .menta : .azul
        let rellenoBase = diseno.usaAcentosAmigosPropios ? acento.relleno(diseno, oscuro: oscuro) : nil
        if esDNF {
            let fondoDNF: Color = switch diseno {
            case .retro: oscuro ? Color(red: 0x3D / 255, green: 0x18 / 255, blue: 0x14 / 255) : Color(red: 0xFF / 255, green: 0xD7 / 255, blue: 0xD0 / 255)
            case .horizonte: oscuro ? Color(red: 0x3E / 255, green: 0x1A / 255, blue: 0x2A / 255) : Color(red: 0xFC / 255, green: 0xE0 / 255, blue: 0xE6 / 255)
            case .plumon: oscuro ? Color(red: 0x3B / 255, green: 0x14 / 255, blue: 0x18 / 255) : Color(red: 0xFF / 255, green: 0xE3 / 255, blue: 0xE3 / 255)
            case .terminal: oscuro ? Color(red: 0x3B / 255, green: 0x1D / 255, blue: 0x22 / 255) : Color(red: 0xFC / 255, green: 0xE4 / 255, blue: 0xE4 / 255)
            case .diario: tema.paletaDiario.suave(.bermellon)
            case .arcade: tema.paletaArcade.suave(.rojo)
            case .ticket: tema.paletaTicket.suave(.coral)
            case .plano: oscuro ? Color(red: 0x3E / 255, green: 0x19 / 255, blue: 0x1B / 255) : Color(red: 0xFD / 255, green: 0xE5 / 255, blue: 0xE4 / 255)
            case .clasico: PaletaSalaClasica(tema: tema).peligro.opacity(oscuro ? 0.24 : 0.13)
            }
            let tintaDNF: Color = switch diseno {
            case .retro: oscuro ? Color(red: 0xFF / 255, green: 0x8A / 255, blue: 0x7A / 255) : Color(red: 0xA8 / 255, green: 0x20 / 255, blue: 0x12 / 255)
            case .horizonte: horizonte.peligro
            case .plumon: plumon.rojo
            case .terminal: tema.paletaTerminal.rojo
            case .diario: tema.paletaDiario.acento(.bermellon)
            case .arcade: tema.paletaArcade.tinta(.rojo)
            case .ticket: tema.paletaTicket.tinta(.coral)
            case .plano: tema.paletaPlano.coral
            case .clasico: PaletaSalaClasica(tema: tema).peligro
            }
            let bordeDNF: Color = switch diseno {
            case .retro: oscuro ? tintaDNF.opacity(0.75) : paleta.linea
            case .horizonte: oscuro ? tintaDNF.opacity(0.5) : Color(red: 0xD8 / 255, green: 0x8A / 255, blue: 0x9A / 255)
            default: tintaDNF.opacity(diseno == .arcade || diseno == .terminal || diseno == .plano ? 1.0 : 0.72)
            }
            if estiloPlumon {
                VStack(spacing: 2) {
                    Text(valor)
                        .font(PlumonTipografia.cifra(.caption, peso: .heavy))
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .foregroundStyle(tintaDNF)
                    PlumonSubrayadoForma(semilla: 1821, grosor: 1.9)
                        .fill(tintaDNF)
                        .frame(width: 24, height: 3)
                        .accessibilityHidden(true)
                }
                .frame(maxWidth: .infinity, minHeight: 34)
                .background(fondoDNF, in: RoundedRectangle(cornerRadius: 7))
            } else {
                let radio: CGFloat = diseno == .terminal || diseno == .arcade ? 0 : diseno == .retro || diseno == .diario || diseno == .plano ? 6 : 9
                Text(valor)
                    .font(diseno == .terminal ? TerminalFuente.negrita.font(12) : .caption.monospacedDigit().weight(.heavy))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .frame(maxWidth: .infinity, minHeight: 34)
                    .foregroundStyle(tintaDNF)
                    .background(fondoDNF, in: RoundedRectangle(cornerRadius: radio))
                    .overlay {
                        RoundedRectangle(cornerRadius: radio).strokeBorder(bordeDNF, lineWidth: diseno == .arcade ? 1.5 : 1.0)
                    }
            }
        } else if estiloPlumon {
            VStack(spacing: 2) {
                Text(valor)
                    .font(PlumonTipografia.cifra(.caption, peso: reciente ? .heavy : .semibold))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .foregroundStyle(plumon.tinta)
                if reciente {
                    PlumonSubrayadoForma(semilla: 1823, grosor: 1.9)
                        .fill(plumon.azul)
                        .frame(width: 24, height: 3)
                        .accessibilityHidden(true)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 34)
            .background(rellenoBase ?? .clear, in: RoundedRectangle(cornerRadius: 7))
        } else if diseno == .terminal {
            let paleta = tema.paletaTerminal
            Text(valor)
                .font((reciente ? TerminalFuente.negrita : .media).font(12))
                .foregroundStyle(paleta.texto)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .padding(.horizontal, 2)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity)
                .background(rellenoBase ?? paleta.fondo)
                .overlay { Rectangle().strokeBorder(reciente ? paleta.azul : paleta.borde) }
        } else {
            Text(valor)
                .font(.caption.monospacedDigit().weight(reciente ? .heavy : .semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity, minHeight: 34)
                .foregroundStyle(estiloRetro && reciente ? paleta.tinta : (estiloHorizonte && reciente ? AcentoSalaAmigos.menta.tinta : texto))
                .background {
                    RoundedRectangle(cornerRadius: estiloRetro ? 6 : 9)
                        .fill(rellenoBase ?? (estiloRetro ? (reciente ? paleta.lima : paleta.papel) : (estiloHorizonte ? (reciente ? (AcentoSalaAmigos.menta.relleno(diseno, oscuro: false, destacado: true) ?? horizonte.acento) : (AcentoSalaAmigos.azul.relleno(diseno, oscuro: horizonte.oscura) ?? horizonte.superficie)) : tema.acento.opacity(reciente ? 0.17 : 0.06))))
                }
                .overlay {
                    if estiloRetro {
                        RoundedRectangle(cornerRadius: 6).strokeBorder(paleta.linea, lineWidth: reciente ? 1.2 : 0.8)
                    } else if estiloHorizonte && !reciente {
                        RoundedRectangle(cornerRadius: 9).strokeBorder(horizonte.borde, lineWidth: 0.8)
                    }
                }
        }
    }
}

private struct DetalleJugadorSalaView<Cabecera: View>: View {
    let jugador: JugadorRonda
    let numeroRonda: Int
    @ObservedObject var modelo: SalasOnlineViewModel
    let diseno: DisenoApp
    @ViewBuilder let cabecera: () -> Cabecera

    @State private var historial: [ResultadoHistorialSala] = []
    @State private var cargando = true
    @State private var error = false
    @State private var reintento = 0
    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon
    private var estiloRetro: Bool { diseno == .retro }
    private var estiloHorizonte: Bool { diseno == .horizonte }
    private var estiloPlumon: Bool { diseno == .plumon }

    private var texto: Color { estiloRetro ? paleta.texto : (estiloHorizonte ? horizonte.texto : (estiloPlumon ? plumon.tinta : tema.texto)) }
    @ScaledMetric(relativeTo: .caption) private var anchoMinimoMetrica: CGFloat = 90

    private var validos: [Int] { historial.filter { $0.categoria == categoriaActual }.compactMap(\.milisegundos) }
    private var categoriaActual: String { modelo.sala?.ronda?.categoria ?? "3x3" }
    private var tiemposCategoria: [Tiempo] {
        historial.reversed().filter { $0.categoria == categoriaActual }.map { resultado in
            Tiempo(tiempo: Double(resultado.milisegundos ?? 0) / 1000, scramble: "", fecha: Date(),
                   categoria: resultado.categoria, penalizacion: resultado.milisegundos == nil ? .dnf : .ninguna)
        }
    }

    var body: some View {
        PantallaConCabeceraDesplazable(cabecera: cabecera) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 12) {
                    if diseno == .terminal {
                        GlifoTerminal(sistema: "person.crop.circle", tamano: 24)
                            .foregroundStyle(tema.acento)
                            .frame(width: 48, height: 48)
                            .background(tema.fondo)
                            .overlay { Rectangle().strokeBorder(tema.acento) }
                            .accessibilityHidden(true)
                    } else if estiloPlumon {
                        Image(systemName: "person.crop.circle")
                            .font(.system(size: 19, weight: .semibold))
                            .foregroundStyle(plumon.azul)
                            .frame(width: 42, height: 42)
                            .background(plumon.azul.opacity(plumon.oscura ? 0.12 : 0.14), in: RoundedRectangle(cornerRadius: 12))
                            .accessibilityHidden(true)
                    } else {
                        Image(systemName: "person.crop.circle")
                            .font(.system(size: 22, weight: .semibold))
                            .frame(width: 46, height: 46)
                            .background(estiloRetro ? paleta.lavanda : (estiloHorizonte ? horizonte.acento.opacity(0.14) : tema.acento.opacity(0.12)),
                                        in: RoundedRectangle(cornerRadius: estiloRetro ? 9 : 14))
                            .foregroundStyle(estiloRetro ? paleta.tinta : (estiloHorizonte ? horizonte.acento : tema.acento))
                            .overlay {
                                if estiloRetro { RoundedRectangle(cornerRadius: 9).strokeBorder(paleta.linea, lineWidth: 1.3) }
                            }
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text(modelo.nombreVisible(jugador.nombre, id: jugador.id))
                            .font(fuenteNombreDetalle)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("salas-estadisticas-detalle")
                        if let estado = modelo.estadoClasificacion(jugador.id) {
                            Text(estado)
                                .font(.caption)
                                .foregroundStyle(estiloPlumon ? plumon.secundario : texto.opacity(0.7))
                        }
                        let puntos = jugador.puntos == 1 ? Text("1 punto") : Text("\(jugador.puntos) puntos")
                        Text("\(contadorSolves(jugador.solves)) · \(puntos)")
                            .font(diseno == .terminal ? TerminalFuente.media.font(14) : estiloPlumon ? PlumonTipografia.etiqueta(.subheadline, peso: .medium) : .subheadline)
                            .foregroundStyle(estiloPlumon ? plumon.secundario : texto.opacity(0.76))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(18)
                .frame(maxWidth: .infinity)
                .background {
                    if estiloPlumon {
                        papelDetallePlumon(semilla: 1831, acento: .lavanda)
                    } else {
                        Color.clear.tarjetaEstadisticasSala(diseno: diseno, semilla: 1831, acento: .lavanda)
                    }
                }

                if estiloPlumon {
                    bloqueMetricasPlumon
                        .redacted(reason: cargando ? .placeholder : [])
                } else {
                    metricasPrincipales
                        .redacted(reason: cargando ? .placeholder : [])

                    HStack(spacing: 8) {
                        cifra("Mo3", valor: EstiloVisual.promedio(mo3(tiempos: tiemposCategoria)), color: paleta.menta, id: "salas-estadisticas-mo3")
                        cifra("Ao5", valor: EstiloVisual.promedio(avg(tiempos: tiemposCategoria, cantidad: 5)), color: paleta.lavanda, id: "salas-estadisticas-ao5")
                    }
                    .redacted(reason: cargando ? .placeholder : [])
                }

                VStack(alignment: .leading, spacing: 12) {
                    if diseno == .plano {
                        CotaPlano(titulo: "Historial")
                    } else {
                        Text("Historial")
                            .font(diseno == .terminal ? TerminalFuente.negrita.font(20)
                                  : estiloPlumon ? PlumonTipografia.titulo(.headline, peso: .bold) : .system(size: 20, weight: .bold))
                    }
                    if cargando {
                        ProgressView("Cargando")
                            .tint(estiloPlumon ? plumon.azul : nil)
                            .frame(maxWidth: .infinity, minHeight: 80)
                    } else if error {
                        VStack(spacing: 10) {
                            Text("No se pudo cargar el historial.")
                                .font(estiloPlumon ? PlumonTipografia.etiqueta(.subheadline, peso: .regular) : .subheadline)
                            if estiloPlumon {
                                Button("Reintentar") { reintento += 1 }
                                    .buttonStyle(BotonPlumon(color: plumon.azul, semilla: 1853))
                            } else {
                                Button("Reintentar") { reintento += 1 }
                            }
                        }
                        .frame(maxWidth: .infinity, minHeight: 80)
                    } else if historial.isEmpty {
                        if diseno == .terminal {
                            Text("Aún no hay resultados.")
                                .font(TerminalFuente.media.font(14))
                                .foregroundStyle(tema.paletaTerminal.secundario)
                        } else {
                            Text("Aún no hay tiempos")
                                .font(estiloPlumon ? PlumonTipografia.etiqueta(.subheadline, peso: .regular) : .subheadline)
                                .foregroundStyle(estiloPlumon ? plumon.secundario : texto.opacity(0.7))
                                .frame(maxWidth: .infinity, minHeight: 80)
                        }
                    } else {
                        LazyVStack(spacing: 12) {
                            ForEach(historial) { resultado in
                                let esDNF = resultado.milisegundos == nil
                                HStack {
                                    VStack(alignment: .leading) {
                                        Text("Solve \(resultado.numeroRonda)")
                                            .font(diseno == .terminal ? TerminalFuente.media.font(15) : estiloPlumon ? PlumonTipografia.etiqueta(.subheadline, peso: .semibold) : .subheadline.weight(.semibold))
                                            .lineLimit(1)
                                        let subtitulo = resultado.explicacionDNF.map { "\(resultado.categoria) · \($0)" } ?? resultado.categoria
                                        Text(subtitulo)
                                            .font(diseno == .terminal ? TerminalFuente.media.font(12) : .caption)
                                            .foregroundStyle(estiloPlumon ? plumon.secundario : texto.opacity(0.7))
                                            .lineLimit(1)
                                    }
                                    Spacer()
                                    if estiloPlumon {
                                        VStack(alignment: .trailing, spacing: 1) {
                                            Text(tiempoResultadoSala(resultado))
                                                .lineLimit(1).fixedSize(horizontal: true, vertical: false)
                                                .font(PlumonTipografia.cifra(.subheadline, peso: .bold))
                                                .monospacedDigit()
                                                .foregroundStyle(esDNF ? plumon.rojo : plumon.tinta)
                                            if esDNF {
                                                PlumonSubrayadoForma(semilla: 1871 &+ resultado.numeroRonda, grosor: 1.8)
                                                    .fill(plumon.rojo)
                                                    .frame(width: 24, height: 3)
                                                    .accessibilityHidden(true)
                                            }
                                        }
                                    } else {
                                        Text(tiempoResultadoSala(resultado))
                                            .lineLimit(1).fixedSize(horizontal: true, vertical: false)
                                            .font(diseno == .terminal ? TerminalFuente.seminegrita.cifras(15) : .subheadline.monospacedDigit().weight(.bold))
                                    }
                                }
                                .padding(.horizontal, 16)
                                .padding(.vertical, 12)
                                .background {
                                    let semilla = 1860 &+ resultado.numeroRonda * 13
                                    if estiloPlumon {
                                        papelDetallePlumon(semilla: semilla, radio: 13)
                                    } else {
                                        Color.clear.tarjetaEstadisticasSala(diseno: diseno, semilla: semilla)
                                    }
                                }
                                .accessibilityElement(children: .combine)
                                .accessibilityIdentifier("salas-historial-ronda-\(resultado.numeroRonda)")
                            }
                        }
                    }
                }
            }
            .padding(.bottom, 8)
        }
        .task(id: "\(jugador.id)-\(jugador.solves)-\(jugador.edicionResultado?.revision ?? 0)-\(numeroRonda)-\(reintento)") {
            cargando = true
            error = false
            do {
                let resultados = try await modelo.cargarHistorialCompleto(jugadorID: jugador.id)
                guard !Task.isCancelled else { return }
                historial = resultados
                cargando = false
            } catch {
                guard !Task.isCancelled else { return }
                self.error = true
                cargando = false
            }
        }
    }

    private var fuenteNombreDetalle: Font {
        switch diseno {
        case .arcade: FuenteArcade.pixel(17)
        case .plano: FuentePlano.titulo(21)
        case .ticket: FuenteTicket.titulo(24)
        case .diario: FuenteDiario.negrita.font(23)
        case .terminal: TerminalFuente.negrita.font(22)
        case .plumon: PlumonTipografia.titulo(.title3, peso: .bold)
        case .horizonte: HorizonteTipografia.titulo(.title3, peso: .bold)
        default: .title3.bold()
        }
    }

    private var metricasPrincipales: some View {
        let media = cifra("Media", valor: tiempoSala(jugador.mediaEnMilisegundos), color: paleta.lima, id: "salas-estadisticas-media")
        let mejor = cifra("Mejor", valor: tiempoSala(validos.min()), color: paleta.menta, id: "salas-estadisticas-mejor")
        let peor = cifra("Peor", valor: tiempoSala(validos.max()), color: paleta.amarillo, id: "salas-estadisticas-peor")
        let ultimo = cifra("Último", valor: jugador.ultimoEsDNF ? "DNF" : tiempoSala(jugador.ultimoEnMilisegundos), color: paleta.lavanda, id: "salas-estadisticas-ultimo")
        let minimo = anchoMinimoMetrica * (diseno == .arcade ? 1.20 : 1)
        return ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                media.frame(minWidth: minimo)
                mejor.frame(minWidth: minimo)
                peor.frame(minWidth: minimo)
                ultimo.frame(minWidth: minimo)
            }
            VStack(spacing: 8) {
                HStack(spacing: 8) {
                    media
                    mejor
                }
                HStack(spacing: 8) {
                    peor
                    ultimo
                }
            }
        }
    }

    private var bloqueMetricasPlumon: some View {
        let valorMedia = tiempoSala(jugador.mediaEnMilisegundos)
        let valorMejor = tiempoSala(validos.min())
        let valorPeor = tiempoSala(validos.max())
        let valorUltimo = jugador.ultimoEsDNF ? "DNF" : tiempoSala(jugador.ultimoEnMilisegundos)
        let valorMo3 = EstiloVisual.promedio(mo3(tiempos: tiemposCategoria))
        let valorAo5 = EstiloVisual.promedio(avg(tiempos: tiemposCategoria, cantidad: 5))

        let media = celdaPlumon("Media", valor: valorMedia, color: valorMedia == "—" ? plumon.terciario : plumon.azul, subrayar: valorMedia != "—", id: "salas-estadisticas-media", semilla: 1844)
        let mejor = celdaPlumon("Mejor", valor: valorMejor, color: valorMejor == "—" ? plumon.terciario : plumon.verde, subrayar: false, id: "salas-estadisticas-mejor", semilla: 1846)
        let peor = celdaPlumon("Peor", valor: valorPeor, color: valorPeor == "—" ? plumon.terciario : plumon.rojo, subrayar: valorPeor != "—", id: "salas-estadisticas-peor", semilla: 1848)
        let ultimo = celdaPlumon("Último", valor: valorUltimo, color: jugador.ultimoEsDNF ? plumon.rojo : (valorUltimo == "—" ? plumon.terciario : plumon.tinta), subrayar: jugador.ultimoEsDNF, id: "salas-estadisticas-ultimo", semilla: 1850)
        let minimo = anchoMinimoMetrica + 10
        return VStack(spacing: 0) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 0) {
                    media.frame(minWidth: minimo)
                    divisorVerticalPlumon(semilla: 1845)
                    mejor.frame(minWidth: minimo)
                    divisorVerticalPlumon(semilla: 1847)
                    peor.frame(minWidth: minimo)
                    divisorVerticalPlumon(semilla: 1849)
                    ultimo.frame(minWidth: minimo)
                }
                VStack(spacing: 0) {
                    HStack(spacing: 0) {
                        media
                        divisorVerticalPlumon(semilla: 1845)
                        mejor
                    }
                    PlumonDivisorTrazo(semilla: 1847, grosor: 1.8, corto: false)
                        .padding(.horizontal, 8)
                    HStack(spacing: 0) {
                        peor
                        divisorVerticalPlumon(semilla: 1849)
                        ultimo
                    }
                }
            }

            PlumonDivisorTrazo(semilla: 1843, grosor: 1.8, corto: false)
                .padding(.horizontal, 8)

            HStack(spacing: 0) {
                celdaPlumon("Mo3", valor: valorMo3, color: valorMo3 == "DNF" ? plumon.rojo : (valorMo3 == "—" ? plumon.terciario : plumon.tinta), subrayar: false, id: "salas-estadisticas-mo3", semilla: 1852)
                divisorVerticalPlumon(semilla: 1854)
                celdaPlumon("Ao5", valor: valorAo5, color: valorAo5 == "DNF" ? plumon.rojo : (valorAo5 == "—" ? plumon.terciario : plumon.tinta), subrayar: false, id: "salas-estadisticas-ao5", semilla: 1855)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 8)
        .background { papelDetallePlumon(semilla: 1841, acento: .azul) }
    }

    private func papelDetallePlumon(semilla: Int, radio: CGFloat = 16, acento: AcentoSalaAmigos? = nil) -> some View {
        let oscuro = tema.colorScheme == .dark || plumon.oscura
        let bordeOsc = oscuro ? acento?.bordeOscuro(diseno) : nil
        return RoundedRectangle(cornerRadius: radio).fill(acento?.relleno(diseno, oscuro: oscuro) ?? plumon.fondo)
            .bordePlumon(color: bordeOsc ?? plumon.tinta, semilla: semilla, grosor: 3, radio: radio, irregularidad: 1.5)
            .padding(5)
    }

    private func divisorVerticalPlumon(semilla: Int) -> some View {
        PlumonLineaForma(semilla: semilla, grosor: 1.6, vertical: true, curvatura: 1.8)
            .fill(plumon.trazoSuave)
            .frame(width: 7)
            .padding(.vertical, 6)
            .accessibilityHidden(true)
    }

    private func celdaPlumon(_ titulo: LocalizedStringKey, valor: String, color: Color, subrayar: Bool, id: String, semilla: Int) -> some View {
        VStack(spacing: 3) {
            Text(titulo)
                .font(PlumonTipografia.etiqueta(.subheadline, peso: .semibold))
                .foregroundStyle(plumon.secundario)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(valor)
                .font(PlumonTipografia.cifra(.title3, peso: .heavy))
                .monospacedDigit()
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.65)
                .accessibilityIdentifier(id)
            if subrayar {
                PlumonSubrayadoForma(semilla: semilla, grosor: 1.9)
                    .fill(color)
                    .frame(width: 24, height: 3)
                    .accessibilityHidden(true)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 64)
        .padding(.horizontal, 4)
    }

    @ViewBuilder
    private func cifra(_ titulo: LocalizedStringKey, valor: String, color: Color, id: String) -> some View {
        let acento: AcentoSalaAmigos = switch id {
        case "salas-estadisticas-mejor", "salas-estadisticas-mo3": .menta
        case "salas-estadisticas-peor": .oro
        case "salas-estadisticas-ultimo", "salas-estadisticas-ao5": .lavanda
        default: .azul
        }
        let rellenoAmigos = acento.relleno(diseno, oscuro: tema.colorScheme == .dark)
        if diseno == .terminal {
            let paleta = tema.paletaTerminal
            VStack(spacing: 5) {
                Text(titulo)
                    .font(TerminalFuente.media.font(12))
                    .foregroundStyle(paleta.secundario)
                    .lineLimit(1)
                Text(valor)
                    .font(TerminalFuente.negrita.font(18))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .accessibilityIdentifier(id)
            }
            .frame(maxWidth: .infinity, minHeight: 65)
            .panelTerminal(paleta, fondo: rellenoAmigos)
        } else if diseno == .clasico {
            let colores = PaletaSalaClasica(tema: tema)
            VStack(spacing: 5) {
                Text(titulo).font(.subheadline.weight(.medium)).foregroundStyle(colores.secundario)
                Text(valor).font(.title3.monospacedDigit().weight(.bold))
                    .foregroundStyle(valor == "DNF" ? colores.peligro : tema.texto)
                    .accessibilityIdentifier(id)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity, minHeight: 66)
            .superficieSalaClasica(tema, radio: 12)
        } else if diseno == .diario {
            let papel = tema.paletaDiario
            let forma = RoundedRectangle(cornerRadius: 6)
            VStack(spacing: 6) {
                Text(titulo).font(.system(size: 14, weight: .semibold))
                Text(valor)
                    .font(FuenteDiario.negrita.font(20).monospacedDigit())
                    .accessibilityIdentifier(id)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .foregroundStyle(papel.texto)
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity, minHeight: 66)
            .background(rellenoAmigos ?? papel.superficie, in: forma)
            .overlay { forma.strokeBorder(papel.borde, lineWidth: 1.5).allowsHitTesting(false) }
        } else if diseno == .ticket {
            let ticket = tema.paletaTicket
            VStack(spacing: 6) {
                Text(titulo)
                    .font(FuenteTicket.titulo(14))
                    .foregroundStyle(ticket.secundario)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Text(valor)
                    .font(FuenteTicket.titulo(21).monospacedDigit())
                    .foregroundStyle(ticket.tinta(.coral))
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                    .accessibilityIdentifier(id)
            }
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity, minHeight: 65)
            .marcoTicket(ticket, corte: .lateral(0.5), fondo: rellenoAmigos, radio: 9, mordida: 3.5)
        } else if diseno == .arcade || diseno == .plano {
            let arcade = tema.paletaArcade
            let plano = tema.paletaPlano
            VStack(spacing: 6) {
                Text(titulo)
                    .font(diseno == .plano ? FuentePlano.cuerpo(14) : .subheadline.weight(.semibold))
                    .foregroundStyle(tema.texto.opacity(0.75))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(valor)
                    .font(diseno == .plano ? TerminalFuente.negrita.cifras(20) : FuenteArcade.pixel(16))
                    .foregroundStyle(diseno == .plano ? plano.cian : arcade.tinta(.cian))
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                    .accessibilityIdentifier(id)
            }
            .padding(.horizontal, 6)
            .frame(maxWidth: .infinity, minHeight: 65)
            .background {
                if diseno == .plano {
                    Color.clear.placaPlano(plano, fondo: rellenoAmigos ?? plano.superficie, corte: 6)
                } else {
                    Color.clear.marcoArcade(arcade, fondo: rellenoAmigos ?? arcade.profunda, paso: 3, doble: false)
                }
            }
        } else {
            VStack(spacing: 6) {
                Text(titulo).font(.subheadline.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.75)
                Text(valor).font(.title3.monospacedDigit().weight(.bold)).lineLimit(1).minimumScaleFactor(0.65)
                    .accessibilityIdentifier(id)
            }
            .frame(maxWidth: .infinity, minHeight: 65)
            .foregroundStyle(estiloRetro ? paleta.tinta : texto)
            .background {
                if estiloRetro {
                    Color.clear.cajaRetro(color, radio: 10, desplazamiento: 3)
                } else {
                    let forma = RoundedRectangle(cornerRadius: diseno == .clasico ? 10 : 14)
                    let acento: AcentoSalaAmigos = switch id {
                    case "salas-estadisticas-mejor", "salas-estadisticas-mo3": .menta
                    case "salas-estadisticas-peor": .oro
                    case "salas-estadisticas-ultimo", "salas-estadisticas-ao5": .lavanda
                    default: .azul
                    }
                    let relleno = acento.relleno(diseno, oscuro: horizonte.oscura)
                    forma.fill(estiloHorizonte ? (relleno ?? horizonte.superficie) : tema.superficie)
                        .overlay {
                            if estiloHorizonte { forma.strokeBorder(horizonte.borde) }
                            else if diseno == .clasico { forma.strokeBorder(tema.linea.opacity(0.28)) }
                        }
                }
            }
        }
    }
}

private func tiempoResultadoSala(_ resultado: ResultadoHistorialSala) -> String {
    guard let milisegundos = resultado.milisegundos else { return "DNF" }
    return tiempoSala(milisegundos) + (resultado.tieneMasDos ? " +2" : "")
}

private func tiempoSala(_ milisegundos: Int?) -> String {
    milisegundos.map { String(formatoTiempo(Double($0) / 1000).dropLast()) } ?? "—"
}

private func contadorSolves(_ cantidad: Int) -> Text {
    cantidad == 1 ? Text("\(cantidad) solve") : Text("\(cantidad) solves")
}

private extension View {
    func tarjetaEstadisticasSala(diseno: DisenoApp, semilla: Int = 1811, acento: AcentoSalaAmigos? = nil) -> some View {
        modifier(TarjetaEstadisticasSala(diseno: diseno, semilla: semilla, acento: acento))
    }
}

private struct TarjetaEstadisticasSala: ViewModifier {
    let diseno: DisenoApp
    let semilla: Int
    let acento: AcentoSalaAmigos?
    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon

    @ViewBuilder
    func body(content: Content) -> some View {
        let retro = diseno == .retro
        let esHorizonte = diseno == .horizonte
        let esPlumon = diseno == .plumon
        let oscuro = tema.colorScheme == .dark || (retro && paleta.oscura) || (esHorizonte && horizonte.oscura) || (esPlumon && plumon.oscura)
        let usaAcentos = diseno.usaAcentosAmigosPropios || (retro && oscuro)
        let relleno = usaAcentos ? acento?.relleno(diseno, oscuro: oscuro) : nil
        let bordeOsc = oscuro ? acento?.bordeOscuro(diseno) : nil
        if diseno == .clasico {
            let fondo = acento == .oro ? PaletaSalaClasica(tema: tema).realce : PaletaSalaClasica(tema: tema).panel
            content
                .background(fondo, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .shadow(color: Color.black.opacity(oscuro ? 0.28 : 0.07), radius: 6, y: 2)
                .overlay {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(PaletaSalaClasica(tema: tema).borde, lineWidth: 1)
                        .allowsHitTesting(false)
                }
        } else if esHorizonte {
            let esOro = acento == .oro
            let fondo: Color = horizonte.oscura
                ? (relleno ?? horizonte.superficieSolida).opacity(0.92)
                : (esOro ? Color(red: 0xFC / 255, green: 0xE7 / 255, blue: 0xD6 / 255).opacity(0.92) : Color(red: 0xEF / 255, green: 0xE6 / 255, blue: 0xF8 / 255).opacity(0.92))
            let bordeInf = esOro
                ? Color(red: 0xD9 / 255, green: 0xA7 / 255, blue: 0x88 / 255).opacity(0.75)
                : Color(red: 0xB8 / 255, green: 0xA2 / 255, blue: 0xD6 / 255).opacity(0.8)
            let brilloOsc = bordeOsc ?? (esOro ? horizonte.dorado : horizonte.cielo)
            content
                .background(fondo, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                colors: horizonte.oscura
                                    ? [brilloOsc.opacity(0.55), brilloOsc.opacity(0.18)]
                                    : [Color.white.opacity(0.65), bordeInf],
                                startPoint: .top, endPoint: .bottom
                            ),
                            lineWidth: 1
                        )
                        .allowsHitTesting(false)
                }
        } else {
            let sombraRetro = retro && oscuro ? (acento?.sombraRetroOscura() ?? paleta.sombra) : paleta.sombra
            let desplazamientoRetro: CGFloat = 3
            content
                .background {
                    if diseno == .diario, let bordeOsc {
                        RoundedRectangle(cornerRadius: 8).fill(relleno ?? tema.paletaDiario.superficie)
                            .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(bordeOsc.opacity(0.72), lineWidth: 1.4).allowsHitTesting(false) }
                    } else if diseno == .ticket, let bordeOsc {
                        Color.clear.marcoTicket(tema.paletaTicket, corte: .lateral(0.5),
                                                fondo: relleno ?? tema.paletaTicket.superficie,
                                                borde: bordeOsc.opacity(0.72), radio: 14)
                    } else if diseno == .plano, let bordeOsc {
                        Color.clear.placaPlano(tema.paletaPlano, fondo: relleno ?? tema.paletaPlano.superficie,
                                               borde: bordeOsc.opacity(0.78), corte: 7)
                    } else if diseno == .diario, let relleno {
                        Color.clear.recorteDiario(tema.paletaDiario, radio: 8, fondo: relleno)
                    } else if diseno == .arcade, let bordeOsc {
                        Color.clear.marcoArcade(tema.paletaArcade, fondo: relleno ?? tema.paletaArcade.superficie,
                                                borde: bordeOsc, paso: 5, doble: true, sombra: CGSize(width: 2, height: 4))
                    } else if diseno == .arcade || diseno == .ticket || diseno == .plano || diseno == .diario {
                        Color.clear.panelDiarioOArcade(tema, fondo: relleno)
                    } else {
                        RoundedRectangle(cornerRadius: diseno == .terminal ? 0 : retro ? 12 : (esPlumon ? 18 : 20), style: .continuous)
                            .fill(relleno ?? (retro ? paleta.papel : (esHorizonte ? horizonte.superficie : (esPlumon ? plumon.fondo : tema.superficie))))
                            .shadow(color: retro ? sombraRetro : ((esHorizonte || esPlumon || diseno == .terminal) ? .clear : tema.linea.opacity(0.08)),
                                    radius: retro ? 0 : 8, x: retro ? desplazamientoRetro : 0, y: retro ? desplazamientoRetro : 4)
                    }
                }
                .overlay {
                    if esPlumon {
                        PlumonMarcoSeccionForma(semilla: semilla, grosor: 3.4, radio: 18)
                            .fill(bordeOsc ?? plumon.tinta)
                            .allowsHitTesting(false)
                    } else if diseno != .arcade && diseno != .ticket && diseno != .plano && diseno != .diario {
                        RoundedRectangle(cornerRadius: diseno == .terminal ? 0 : retro ? 12 : 20)
                            .strokeBorder(
                                diseno == .terminal ? (bordeOsc.map { $0.opacity(0.68) } ?? tema.linea)
                                    : retro ? (bordeOsc ?? paleta.linea)
                                    : (esHorizonte ? horizonte.borde : tema.linea.opacity(0.3)),
                                lineWidth: retro ? (oscuro ? 1.8 : 1.6) : 1
                            )
                    }
                }
        }
    }
}
