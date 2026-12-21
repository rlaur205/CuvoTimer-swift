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

    private enum PestanaSala {
        case cronometro, estadisticas, ajustes
    }

    @State private var pestanaSeleccionada: PestanaSala = .cronometro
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
            } else if [.plano, .ticket, .arcade, .diario, .terminal, .plumon].contains(diseno) {
                contenidoSala
                    .safeAreaPadding(.bottom, intentoActivo ? 0 : diseno == .plano && !modelo.esTorneo ? BarraPlano<PestanaSala>.altura + 9 : 82)
                    .overlay(alignment: .bottom) {
                        if !intentoActivo { dockFlotante }
                    }
            } else {
                contenidoSala
                    .safeAreaInset(edge: .bottom, spacing: 0) {
                        if !intentoActivo { dockFlotante }
                    }
            }
        }
        .onChange(of: modelo.sala?.ronda?.torneo?.finished, initial: true) { _, finalizado in
            if finalizado == true { pestanaSeleccionada = .estadisticas }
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
            let vista = ClasificacionTorneoOnlineView(
                torneo: torneo, categoria: actual.categoria,
                nombre: { modelo.nombreVisible($0.name, id: $0.id) },
                repetir: sala.esAnfitrion ? { Task { await modelo.repetirTorneo() } } : nil,
                puedeRepetir: modelo.puedeRepetirTorneo, errorRepeticion: modelo.error, diseno: diseno
            )
            if diseno.arteTorneoOnline {
                vista
                    .safeAreaInset(edge: .top, spacing: 0) {
                        cabeceraEstadisticasTorneo
                    }
            } else {
                NavigationStack {
                    vista.toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Salir de la sala", systemImage: "xmark", action: solicitarSalida).labelStyle(.iconOnly)
                        }
                    }
                }
            }
        } else {
            EstadisticasSalaView(modelo: modelo, diseno: diseno, salirSala: solicitarSalida)
                .id(modelo.sala?.ronda?.revisionModeracion)
        }
    }

    @ViewBuilder
    private var cabeceraEstadisticasTorneo: some View {
        switch diseno {
        case .terminal:
            PestanaTerminal(titulo: Text("Torneo online")) {
                BotonTerminal("Salir de la sala", icono: "xmark", accion: solicitarSalida)
            }
        case .diario:
            CabeceraDiario(titulo: "Torneo online", volver: solicitarSalida, tituloVolver: "Salir de la sala", iconoVolver: "xmark") {}
                .padding(.horizontal, 16)
        case .arcade:
            CabeceraArcade(titulo: "Torneo online") {
                ArcadePulsador(titulo: "Salir de la sala", icono: "xmark", tinta: .rojo, accion: solicitarSalida)
            }
        case .ticket:
            CabeceraTicket(titulo: "Torneo online") {
                BotonIconoTicket(titulo: "Salir de la sala", icono: "xmark", accion: solicitarSalida)
            }
        case .plano:
            CabeceraPlano(titulo: "Torneo online") {
                HerramientaPlano(titulo: "Salir de la sala", icono: "xmark", color: temaSala.paletaPlano.coral,
                                fondoSolido: true, accion: solicitarSalida)
            }
        default:
            Text("Torneo online")
                .font(.system(size: 17, weight: .semibold, design: diseno.fuenteTituloTorneo))
                .padding(.horizontal, 54)
                .frame(maxWidth: .infinity, minHeight: 50)
                .foregroundStyle(estiloHorizonte ? horizonteSala.texto : estiloPlumon ? plumonSala.tinta : paletaSala.texto)
                .accessibilityAddTraits(.isHeader)
                .overlay(alignment: .leading) {
                    Group {
                        if estiloHorizonte {
                            IconoBotonHorizonte(titulo: "Salir de la sala", icono: "xmark", accion: solicitarSalida)
                        } else if estiloPlumon {
                            IconoBotonPlumon(titulo: "Salir de la sala", icono: "xmark", semilla: 419, accion: solicitarSalida)
                        } else {
                            IconoBotonRetro(titulo: "Salir de la sala", icono: "xmark",
                                            relleno: paletaSala.coral, accion: solicitarSalida)
                        }
                    }
                    .padding(.leading, 16)
                }
                .background(estiloHorizonte || estiloPlumon ? .clear : paletaSala.fondo)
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

    private var navegacionNativa: some View {
        TabView(selection: $pestanaSeleccionada) {
            cronometro
                .background { fondoPestanaNativa }
                .toolbar(intentoActivo ? .hidden : .automatic, for: .tabBar)
                .tabItem { Image(systemName: "stopwatch.fill").accessibilityLabel("Cronómetro") }
                .tag(PestanaSala.cronometro)
            estadisticas
                .background { fondoPestanaNativa }
                .tabItem { Image(systemName: "chart.bar").accessibilityLabel("Estadísticas") }
                .tag(PestanaSala.estadisticas)
            ajustes
                .background { fondoPestanaNativa }
                .tabItem { Image(systemName: "gearshape").accessibilityLabel("Ajustes") }
                .tag(PestanaSala.ajustes)
        }
        .tint(estiloHorizonte ? horizonteSala.acento : temaSala.acento)
        .toolbarColorScheme(esquemaSala, for: .tabBar)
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
            if pestanaSeleccionada == .estadisticas { estadisticas }
            if pestanaSeleccionada == .ajustes { ajustes }
        }
        .frame(maxHeight: .infinity)
    }

    @ViewBuilder
    private var dockFlotante: some View {
        let seleccionar: (PestanaSala) -> Void = { pestanaSeleccionada = $0 }
        switch diseno {
        case .retro:
            BarraRetro(opciones: [
                (.cronometro, "Cronómetro", "stopwatch"),
                (.estadisticas, "Estadísticas", "chart.bar.xaxis"),
                (.ajustes, "Ajustes", "slider.horizontal.3"),
            ], pestana: pestanaSeleccionada, prefijo: "salas-tab", seleccionar: seleccionar)
                .padding(.bottom, 8)
        case .plano:
            let p = temaSala.paletaPlano
            BarraPlano(opciones: [
                (.cronometro, "Cronómetro", "stopwatch", "stopwatch.fill", p.cian),
                (.estadisticas, "Estadísticas", "chart.bar.xaxis", "chart.bar.fill", p.esmeralda),
                (.ajustes, "Ajustes", "gearshape", "gearshape.fill", p.lila),
            ], seleccion: pestanaSeleccionada, prefijo: "salas-tab", seleccionar: seleccionar)
        case .ticket:
            DockTicket(opciones: [
                (.cronometro, "Cronómetro", "stopwatch", "stopwatch.fill", .coral),
                (.estadisticas, "Estadísticas", "chart.bar.xaxis", "chart.bar.fill", .teal),
                (.ajustes, "Ajustes", "gearshape", "gearshape.fill", .violeta),
            ], seleccion: pestanaSeleccionada, prefijo: "salas-tab", seleccionar: seleccionar)
        case .arcade:
            BarraArcade(opciones: [
                (.cronometro, "Cronómetro", "stopwatch", "stopwatch.fill", .rojo),
                (.estadisticas, "Estadísticas", "chart.bar.xaxis", "chart.bar.fill", .amarillo),
                (.ajustes, "Ajustes", "gearshape", "gearshape.fill", .magenta),
            ], pestana: pestanaSeleccionada, prefijo: "salas-tab", seleccionar: seleccionar)
        case .diario:
            BarraDiario(opciones: [
                (.cronometro, "Cronómetro", "stopwatch", .bermellon),
                (.estadisticas, "Estadísticas", "chart.bar.xaxis", .esmeralda),
                (.ajustes, "Ajustes", "gearshape", .ciruela),
            ], pestana: pestanaSeleccionada, prefijo: "salas-tab", seleccionar: seleccionar)
        case .terminal: barraTerminal
        case .plumon: barraPlumon
        case .clasico, .horizonte: EmptyView()
        }
    }

    private var barraTerminal: some View {
        let paleta = temaSala.paletaTerminal
        let opciones: [(PestanaSala, LocalizedStringKey, String)] = [
            (.cronometro, "Cronómetro", "stopwatch"),
            (.estadisticas, "Estadísticas", "chart.bar.xaxis"),
            (.ajustes, "Ajustes", "slider.horizontal.3")
        ]
        return BarraTerminal(paleta: paleta, indiceActivo: opciones.firstIndex { $0.0 == pestanaSeleccionada }, cantidadOpciones: opciones.count) {
            ForEach(opciones.indices, id: \.self) { indice in
                let (pestana, titulo, icono) = opciones[indice]
                BotonPestanaTerminal(titulo: titulo, icono: icono, activa: pestanaSeleccionada == pestana, paleta: paleta, usaIndicadorCompartido: true) {
                    pestanaSeleccionada = pestana
                }
                .accessibilityIdentifier("salas-tab-\(pestana)")
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 10)
    }

    private var barraPlumon: some View {
        BarraPlumon(opciones: [
            (.cronometro, "Cronómetro", "stopwatch", "salas-tab-cronometro"),
            (.estadisticas, "Estadísticas", "chart.bar", "salas-tab-estadisticas"),
            (.ajustes, "Ajustes", "gearshape", "salas-tab-ajustes"),
        ], pestana: pestanaSeleccionada) { pestanaSeleccionada = $0 }
            .padding(.bottom, 8)
    }
}

private struct EstadisticasSalaView: View {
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
            NavigationStack {
                contenido
                    .fondoSalaClasica(tema)
                    .barraSuperiorSalaClasica(tema)
                    .navigationTitle(jugadorSeleccionado == nil ? "Estadísticas" : "Jugador")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        if jugadorSeleccionado != nil {
                            ToolbarItem(placement: .topBarLeading) {
                                Button("Volver", systemImage: "chevron.left") { jugadorSeleccionado = nil }
                                    .labelStyle(.iconOnly)
                                    .accessibilityIdentifier("salas-estadisticas-volver")
                            }
                        } else {
                            ToolbarItem(placement: .topBarTrailing) {
                                Button("Salir de la sala", systemImage: "xmark", action: salirSala)
                                    .labelStyle(.iconOnly)
                                    .accessibilityIdentifier("salas-salir")
                            }
                        }
                    }
            }
        } else {
            contenido
        }
    }

    private var contenido: some View {
        VStack(spacing: 0) {
            if diseno == .retro || estiloHorizonte || estiloPlumon { encabezado }
            if let id = jugadorSeleccionado, let jugador = modelo.sala?.ronda?.clasificacion.first(where: { $0.id == id }) {
                DetalleJugadorSalaView(jugador: jugador, numeroRonda: modelo.sala?.ronda?.numero ?? 1,
                                       modelo: modelo, diseno: diseno)
                    .id(id)
            } else {
                lista
            }
        }
        .padding(.horizontal, 16)
        .safeAreaInset(edge: .top, spacing: 0) {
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
        .frame(maxWidth: 650)
        .frame(maxWidth: .infinity)
        .foregroundStyle(texto)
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
        let boton = Button(action: accion) {
            if diseno == .plano {
                Text(titulo).lineLimit(1).minimumScaleFactor(0.75).frame(maxWidth: .infinity)
            } else {
                Text(titulo)
            }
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
            case .clasico: boton.buttonSalaNativo()
            }
        }
    }

    private var lista: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: estiloPlumon ? 10 : 14) {
                VStack(alignment: .leading, spacing: 8) {
                    tituloClasificacion
                    if diseno == .plano {
                        HStack(spacing: 10) {
                            controlAlcance.frame(maxWidth: .infinity)
                            controlOrden.frame(maxWidth: .infinity)
                        }
                    } else {
                        ViewThatFits(in: .horizontal) {
                            HStack(spacing: 12) {
                                controlAlcance.fixedSize(horizontal: true, vertical: false)
                                controlOrden.fixedSize(horizontal: true, vertical: false)
                            }
                            VStack(alignment: .leading, spacing: 8) {
                                controlAlcance
                                controlOrden
                            }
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
                                    .foregroundStyle(estiloRetro ? texto : (estiloHorizonte ? horizonte.acento : (estiloPlumon ? plumon.azul : tema.acento)))
                            }
                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(estiloPlumon ? plumon.terciario : texto.opacity(0.5))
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
        let acento: AcentoSalaAmigos = valor == "DNF" ? .coral : valor.hasSuffix("+2") ? .oro : reciente ? .menta : .azul
        let relleno = diseno.usaAcentosAmigosPropios ? acento.relleno(diseno, oscuro: tema.colorScheme == .dark) : nil
        if estiloPlumon {
            let esDNF = valor == "DNF"
            VStack(spacing: 2) {
                Text(valor)
                    .font(PlumonTipografia.cifra(.caption, peso: reciente ? .heavy : .semibold))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .foregroundStyle(esDNF ? plumon.rojo : plumon.tinta)
                if esDNF || reciente {
                    PlumonSubrayadoForma(semilla: esDNF ? 1821 : 1823, grosor: 1.9)
                        .fill(esDNF ? plumon.rojo : plumon.azul)
                        .frame(width: 24, height: 3)
                        .accessibilityHidden(true)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 30)
            .background(relleno ?? .clear, in: RoundedRectangle(cornerRadius: 7))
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
                .background(relleno ?? paleta.fondo)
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
                        .fill(relleno ?? (estiloRetro ? (reciente ? paleta.lima : paleta.papel) : (estiloHorizonte ? (reciente ? (AcentoSalaAmigos.menta.relleno(diseno, oscuro: false, destacado: true) ?? horizonte.acento) : (AcentoSalaAmigos.azul.relleno(diseno, oscuro: horizonte.oscura) ?? horizonte.superficie)) : tema.acento.opacity(reciente ? 0.17 : 0.06))))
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

private struct DetalleJugadorSalaView: View {
    let jugador: JugadorRonda
    let numeroRonda: Int
    @ObservedObject var modelo: SalasOnlineViewModel
    let diseno: DisenoApp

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
        ScrollView {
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
        RoundedRectangle(cornerRadius: radio).fill(acento?.relleno(diseno, oscuro: tema.colorScheme == .dark) ?? plumon.fondo)
            .bordePlumon(color: plumon.tinta, semilla: semilla, grosor: 3, radio: radio, irregularidad: 1.5)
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
        let relleno = diseno.usaAcentosAmigosPropios ? acento?.relleno(diseno, oscuro: tema.colorScheme == .dark) : nil
        if diseno == .clasico {
            content.superficieSalaClasica(tema, radio: 18)
        } else {
            content
                .background {
                    if diseno == .diario, let relleno {
                        Color.clear.recorteDiario(tema.paletaDiario, radio: 8, fondo: relleno)
                    } else if diseno == .arcade || diseno == .ticket || diseno == .plano || diseno == .diario { Color.clear.panelDiarioOArcade(tema, fondo: relleno) } else {
                    RoundedRectangle(cornerRadius: diseno == .terminal ? 0 : retro ? 12 : (esPlumon ? 18 : 20), style: .continuous)
                        .fill(relleno ?? (retro ? paleta.papel : (esHorizonte ? horizonte.superficie : (esPlumon ? plumon.fondo : tema.superficie))))
                        .shadow(color: retro ? paleta.sombra : ((esHorizonte || esPlumon || diseno == .terminal) ? .clear : tema.linea.opacity(0.08)),
                                radius: retro ? 0 : 8, x: retro ? 3 : 0, y: retro ? 3 : 4)
                    }
                }
                .overlay {
                    if esPlumon {
                        PlumonMarcoSeccionForma(semilla: semilla, grosor: 3.4, radio: 18)
                            .fill(plumon.tinta)
                            .allowsHitTesting(false)
                    } else if diseno != .arcade && diseno != .ticket && diseno != .plano && diseno != .diario {
                        RoundedRectangle(cornerRadius: diseno == .terminal ? 0 : retro ? 12 : 20)
                            .strokeBorder(diseno == .terminal ? tema.linea : retro ? paleta.linea : (esHorizonte ? horizonte.borde : tema.linea.opacity(0.3)), lineWidth: retro ? 1.6 : 1)
                    }
                }
        }
    }
}
