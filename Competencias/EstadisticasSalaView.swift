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
    @State private var animarSeleccionPlumon = false
    @State private var intentoActivo = false
    @State private var confirmarSalida = false
    @State private var confirmarSalidaConAlerta = false
    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon
    @Environment(\.colorScheme) private var esquemaHeredado
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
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
        Group {
            if diseno == .diario || diseno == .arcade || diseno == .ticket || diseno == .plano {
                ZStack(alignment: .bottom) {
                    if diseno == .plano { FondoPlano(paleta: temaSala.paletaPlano, activo: intentoActivo).ignoresSafeArea() }
                    else if diseno == .ticket { FondoTicket(paleta: temaSala.paletaTicket, activo: intentoActivo).ignoresSafeArea() }
                    else if diseno == .arcade { FondoArcade(paleta: temaSala.paletaArcade).ignoresSafeArea() }
                    else { FondoPapelDiario(paleta: temaSala.paletaDiario).ignoresSafeArea() }
                    ZStack {
                        cronometro
                            .opacity(pestanaSeleccionada == .cronometro ? 1 : 0)
                            .allowsHitTesting(pestanaSeleccionada == .cronometro)
                            .accessibilityHidden(pestanaSeleccionada != .cronometro)
                        if pestanaSeleccionada == .estadisticas { estadisticas }
                        if pestanaSeleccionada == .ajustes { ajustes }
                    }
                    .padding(.bottom, intentoActivo ? 0 : 70)
                    if !intentoActivo || pestanaSeleccionada != .cronometro {
                        barraEditorial
                    }
                }
            } else if estiloRetro || estiloHorizonte || estiloPlumon || diseno == .terminal {
                VStack(spacing: 0) {
                    ZStack {
                        cronometro
                            .opacity(pestanaSeleccionada == .cronometro ? 1 : 0)
                            .allowsHitTesting(pestanaSeleccionada == .cronometro)
                            .accessibilityHidden(pestanaSeleccionada != .cronometro)
                        if pestanaSeleccionada == .estadisticas {
                            estadisticas
                        }
                        if pestanaSeleccionada == .ajustes {
                            ajustes
                        }
                    }
                    if !intentoActivo {
                        if diseno == .terminal {
                            barraTerminal
                        } else if estiloPlumon {
                            barraPlumon
                        } else {
                            barraRetro
                        }
                    }
                }
            } else {
                TabView(selection: $pestanaSeleccionada) {
                    cronometro
                        .toolbar(intentoActivo ? .hidden : .visible, for: .tabBar)
                        .tabItem {
                            Image(systemName: "stopwatch.fill")
                                .accessibilityLabel("Cronómetro")
                                .accessibilityIdentifier("salas-tab-cronometro")
                        }
                        .tag(PestanaSala.cronometro)
                    estadisticas
                        .tabItem {
                            Image(systemName: "chart.bar.fill")
                                .accessibilityLabel("Estadísticas")
                                .accessibilityIdentifier("salas-tab-estadisticas")
                        }
                        .tag(PestanaSala.estadisticas)
                    ajustes
                        .tabItem {
                            Image(systemName: "gearshape.fill")
                                .accessibilityLabel("Ajustes")
                                .accessibilityIdentifier("salas-tab-ajustes")
                        }
                        .tag(PestanaSala.ajustes)
                }
                .tint(temaSala.acento)
            }
        }
        .statusBarHidden(intentoActivo)
        .background((estiloRetro ? paletaSala.fondo : (estiloHorizonte ? horizonteSala.fondo : (estiloPlumon ? plumonSala.fondo : temaSala.fondo))).ignoresSafeArea())
        .overlay {
            if confirmarSalida && diseno == .plano {
                DialogoPlano(titulo: "¿Salir de la sala?",
                             detalle: Text(modelo.resultadoPendiente ? "Hay un tiempo pendiente de envío." : "Saldrás de esta sala."),
                             aceptar: "Salir", cancelarTitulo: "Quedarme", estiloSala: true) {
                    confirmarSalida = false
                } confirmar: {
                    confirmarSalida = false
                    salir()
                }
            } else if confirmarSalida && diseno == .ticket {
                DialogoTicket(titulo: "¿Salir de la sala?",
                              detalle: Text(modelo.resultadoPendiente ? "Hay un tiempo pendiente de envío." : "Saldrás de esta sala."),
                              aceptar: "Salir") {
                    confirmarSalida = false
                } confirmar: {
                    confirmarSalida = false
                    salir()
                }
            } else if confirmarSalida && diseno == .arcade {
                DialogoArcade(titulo: "¿Salir de la sala?",
                              detalle: Text(modelo.resultadoPendiente ? "Hay un tiempo pendiente de envío." : "Saldrás de esta sala."),
                              confirmarTitulo: "Salir") {
                    confirmarSalida = false
                } confirmar: {
                    confirmarSalida = false
                    salir()
                }
            } else if confirmarSalida && diseno == .diario {
                ConfirmacionSalidaSalaDiario(resultadoPendiente: modelo.resultadoPendiente) {
                    confirmarSalida = false
                } confirmar: {
                    confirmarSalida = false
                    salir()
                }
            } else if confirmarSalida {
                ConfirmacionSalidaSalaTerminal(resultadoPendiente: modelo.resultadoPendiente) {
                    confirmarSalida = false
                } confirmar: {
                    confirmarSalida = false
                    salir()
                }
            }
        }
        .alert("¿Salir de la sala?", isPresented: $confirmarSalidaConAlerta) {
            Button("Cancelar", role: .cancel) {}
            Button("Salir", role: .destructive, action: salir)
        } message: {
            Text(modelo.resultadoPendiente ? "Hay un tiempo pendiente de envío." : "Saldrás de esta sala.")
        }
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
        CronometroSalaView(ronda: ronda, modelo: modelo, diseno: diseno,
                           mostrarScramble: mostrarScramble, salir: solicitarSalida) { intentoActivo = $0 }
            .id(ronda.id)
    }

    private var estadisticas: some View {
        EstadisticasSalaView(modelo: modelo, diseno: diseno) {
            pestanaSeleccionada = .cronometro
        }
    }

    private var ajustes: some View {
        AjustesSalaView(codigo: modelo.sala?.codigo ?? "", diseno: diseno, modelo: modelo,
                        temaSeleccionado: $temaSeleccionado, mostrarScramble: $mostrarScramble,
                        salir: solicitarSalida)
    }

    private func solicitarSalida() {
        switch diseno {
        case .terminal, .diario, .arcade, .ticket, .plano:
            confirmarSalida = true
        default:
            confirmarSalidaConAlerta = true
        }
    }

    @ViewBuilder
    private var barraEditorial: some View {
        if diseno == .plano {
            let p = temaSala.paletaPlano
            HStack(spacing: 0) {
                pestanaPlano(.cronometro, titulo: "Cronómetro", icono: "stopwatch", color: p.cian)
                pestanaPlano(.estadisticas, titulo: "Estadísticas", icono: "chart.bar.xaxis", color: p.esmeralda)
                pestanaPlano(.ajustes, titulo: "Ajustes", icono: "gearshape", color: p.lila)
            }
            .padding(.horizontal, 8).padding(.vertical, 6).frame(height: 60)
            .placaPlano(p, corte: 10, grosor: 1.6)
            .padding(.horizontal, 16).padding(.bottom, 8)
        } else if diseno == .ticket {
            DockTicket(opciones: [
                (.cronometro, "Cronómetro", "stopwatch", "stopwatch.fill", .indigo),
                (.estadisticas, "Estadísticas", "chart.bar.xaxis", "chart.bar.fill", .coral),
                (.ajustes, "Ajustes", "slider.horizontal.3", "slider.horizontal.3", .teal),
            ], seleccion: pestanaSeleccionada, prefijo: "salas-tab") { pestanaSeleccionada = $0 }
                .padding(.horizontal, 14)
                .padding(.bottom, 8)
        } else {
            barraDiarioArcade
        }
    }

    private func pestanaPlano(_ pestana: PestanaSala, titulo: LocalizedStringKey, icono: String, color: Color) -> some View {
        let p = temaSala.paletaPlano
        let activa = pestanaSeleccionada == pestana
        return Button { pestanaSeleccionada = pestana } label: {
            GlifoTerminal(sistema: icono, tamano: 22)
                .foregroundStyle(activa ? p.sobre(color) : p.secundario)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(activa ? color : .clear, in: ChaflanPlano(corte: 6))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(titulo)
        .accessibilityAddTraits(activa ? .isSelected : [])
        .accessibilityIdentifier("salas-tab-\(pestana)")
    }

    private var barraDiarioArcade: some View {
        let paleta = temaSala.paletaDiario
        let arcade = temaSala.paletaArcade
        let opciones: [(PestanaSala, LocalizedStringKey, String)] = [
            (.cronometro, "Cronómetro", "stopwatch"),
            (.estadisticas, "Estadísticas", "chart.bar.xaxis"),
            (.ajustes, "Ajustes", "slider.horizontal.3")
        ]
        return HStack(spacing: 0) {
            ForEach(opciones.indices, id: \.self) { indice in
                let (pestana, titulo, icono) = opciones[indice]
                let activa = pestanaSeleccionada == pestana
                Button {
                    pestanaSeleccionada = pestana
                } label: {
                    GlifoTerminal(sistema: icono, tamano: 22)
                        .foregroundStyle(activa ? (diseno == .arcade ? arcade.sobre(.rojo) : paleta.sobre(.bermellon)) : temaSala.texto)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background {
                            if activa && diseno == .arcade {
                                BrilloArcade(paleta: arcade, color: arcade.tinta(.rojo)).frame(width: 44, height: 42)
                            } else if activa {
                                RoundedRectangle(cornerRadius: 6).fill(paleta.acento(.bermellon))
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(titulo)
                .accessibilityAddTraits(activa ? .isSelected : [])
                .accessibilityIdentifier("salas-tab-\(pestana)")
            }
        }
        .padding(4)
        .panelDiarioOArcade(temaSala)
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
    }

    private var barraTerminal: some View {
        let paleta = temaSala.paletaTerminal
        let opciones: [(PestanaSala, LocalizedStringKey, String)] = [
            (.cronometro, "Cronómetro", "stopwatch"),
            (.estadisticas, "Estadísticas", "chart.bar.xaxis"),
            (.ajustes, "Ajustes", "slider.horizontal.3")
        ]
        return BarraTerminal(paleta: paleta, proyectaSombra: false) {
            ForEach(opciones.indices, id: \.self) { indice in
                let (pestana, titulo, icono) = opciones[indice]
                BotonPestanaTerminal(titulo: titulo, icono: icono, activa: pestanaSeleccionada == pestana, paleta: paleta) {
                    pestanaSeleccionada = pestana
                }
                .accessibilityIdentifier("salas-tab-\(pestana)")
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
    }

    private var barraRetro: some View {
        HStack(spacing: 6) {
            pestana("Cronómetro", icono: "stopwatch.fill", seleccionada: pestanaSeleccionada == .cronometro, id: "salas-tab-cronometro") {
                pestanaSeleccionada = .cronometro
            }
            pestana("Estadísticas", icono: "chart.bar.fill", seleccionada: pestanaSeleccionada == .estadisticas, id: "salas-tab-estadisticas") {
                pestanaSeleccionada = .estadisticas
            }
            pestana("Ajustes", icono: "gearshape.fill", seleccionada: pestanaSeleccionada == .ajustes, id: "salas-tab-ajustes") {
                pestanaSeleccionada = .ajustes
            }
        }
        .padding(6)
        .background {
            RoundedRectangle(cornerRadius: estiloRetro ? 12 : (estiloHorizonte ? 24 : 18))
                .fill(estiloRetro ? paletaSala.papel : (estiloHorizonte ? horizonteSala.superficieTranslucida : temaSala.superficie))
                .shadow(color: estiloRetro ? paletaSala.sombra : (estiloHorizonte ? Color.black.opacity(horizonteSala.oscura ? 0.35 : 0.1) : temaSala.linea.opacity(0.08)), radius: estiloRetro ? 0 : 8, x: estiloRetro ? 2 : 0, y: estiloRetro ? 3 : 2)
        }
        .overlay {
            RoundedRectangle(cornerRadius: estiloRetro ? 12 : (estiloHorizonte ? 24 : 18))
                .strokeBorder(estiloRetro ? paletaSala.linea : (estiloHorizonte ? horizonteSala.borde : temaSala.linea.opacity(0.3)), lineWidth: estiloRetro ? 1.5 : 1)
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
    }

    private func pestana(_ titulo: LocalizedStringKey, icono: String, seleccionada: Bool, id: String, accion: @escaping () -> Void) -> some View {
        Button(action: accion) {
            Image(systemName: icono)
                .font(.system(size: estiloHorizonte ? 20 : 23, weight: .bold))
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(Rectangle())
                .foregroundStyle(seleccionada ? (estiloRetro ? paletaSala.tinta : (estiloHorizonte ? horizonteSala.textoSobreAcento : temaSala.textoSobreAcento)) : (estiloRetro ? paletaSala.texto : (estiloHorizonte ? horizonteSala.texto : temaSala.texto)))
                .background(seleccionada ? (estiloRetro ? paletaSala.lima : (estiloHorizonte ? horizonteSala.acento : temaSala.acento)) : .clear,
                            in: RoundedRectangle(cornerRadius: estiloRetro ? 8 : (estiloHorizonte ? 19 : 13)))
                .overlay {
                    if estiloRetro && seleccionada {
                        RoundedRectangle(cornerRadius: 8).strokeBorder(paletaSala.linea, lineWidth: 1.2)
                    }
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(titulo))
        .accessibilityIdentifier(id)
        .accessibilityAddTraits(seleccionada ? .isSelected : [])
    }

    private var barraPlumon: some View {
        let opciones: [(PestanaSala, LocalizedStringKey, String, String)] = [
            (.cronometro, "Cronómetro", "stopwatch", "salas-tab-cronometro"),
            (.estadisticas, "Estadísticas", "chart.bar", "salas-tab-estadisticas"),
            (.ajustes, "Ajustes", "gearshape", "salas-tab-ajustes")
        ]
        return HStack(spacing: 2) {
            ForEach(Array(opciones.enumerated()), id: \.offset) { idx, item in
                let (opcion, titulo, icono, id) = item
                let elegida = pestanaSeleccionada == opcion
                Button {
                    guard opcion != pestanaSeleccionada else { return }
                    animarSeleccionPlumon = true
                    pestanaSeleccionada = opcion
                } label: {
                    ZStack {
                        if elegida {
                            CirculoPestanaPlumon(
                                semilla: 1610 + idx,
                                color: plumonSala.azul,
                                animarAlAparecer: animarSeleccionPlumon,
                                reducirMovimiento: reducirMovimiento
                            )
                        }
                        Image(systemName: icono)
                            .font(.system(size: 19, weight: elegida ? .bold : .semibold))
                            .foregroundStyle(elegida ? plumonSala.azul : plumonSala.tinta.opacity(0.82))
                    }
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(titulo))
                .accessibilityIdentifier(id)
                .accessibilityAddTraits(elegida ? .isSelected : [])
            }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 4)
        .background(plumonSala.fondo, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .marcoPlumon(color: plumonSala.tinta, semilla: 1601, grosor: 3.4, radio: 26)
        .padding(.horizontal, 18)
        .padding(.top, 4)
        .padding(.bottom, 8)
    }
}

private struct EstadisticasSalaView: View {
    @ObservedObject var modelo: SalasOnlineViewModel
    let diseno: DisenoApp
    let volverAlCronometro: () -> Void

    @State private var jugadorSeleccionado: String?
    @State private var ordenarPorPuntos = true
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
        return ronda.clasificacionOrdenada(porPuntos: ordenarPorPuntos)
    }

    private var texto: Color { estiloRetro ? paleta.texto : (estiloHorizonte ? horizonte.texto : (estiloPlumon ? plumon.tinta : tema.texto)) }

    var body: some View {
        VStack(spacing: 0) {
            if diseno != .terminal && diseno != .diario && diseno != .arcade && diseno != .ticket && diseno != .plano { encabezado }
            if let id = jugadorSeleccionado, let jugador = jugadores.first(where: { $0.id == id }) {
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
                CabeceraPlano(titulo: jugadorSeleccionado == nil ? "Estadísticas" : "Jugador") {
                    HerramientaPlano(titulo: jugadorSeleccionado == nil ? "Volver al cronómetro" : "Volver",
                                     icono: jugadorSeleccionado == nil ? "xmark" : "chevron.left", color: tema.paletaPlano.coral) {
                        if jugadorSeleccionado == nil { volverAlCronometro() } else { jugadorSeleccionado = nil }
                    }
                }
            } else if diseno == .ticket {
                CabeceraTicket(titulo: "Estadísticas") {
                    BotonIconoTicket(titulo: "Volver al cronómetro", icono: "xmark", accion: volverAlCronometro)
                }
            } else if diseno == .arcade {
                CabeceraArcade(titulo: jugadorSeleccionado == nil ? "Estadísticas" : "Jugador",
                              volver: jugadorSeleccionado == nil ? nil : { jugadorSeleccionado = nil }) {
                    if jugadorSeleccionado == nil {
                        ArcadePulsador(titulo: "Volver al cronómetro", icono: "xmark", tinta: .rojo, accion: volverAlCronometro)
                    }
                }
            } else if diseno == .diario {
                CabeceraDiario(titulo: jugadorSeleccionado == nil ? "Estadísticas" : "Jugador",
                              volver: jugadorSeleccionado == nil ? nil : { jugadorSeleccionado = nil },
                              iconoVolver: "chevron.left") {
                    if jugadorSeleccionado == nil {
                        SelloDiario(titulo: "Volver al cronómetro", icono: "xmark", tinta: .bermellon, rellenoPapel: true, neutral: true, accion: volverAlCronometro)
                            .accessibilityIdentifier("salas-salir")
                    }
                }
                .padding(.bottom, 14)
            } else if diseno == .terminal {
                let detalle = jugadorSeleccionado != nil
                PestanaTerminal(titulo: Text(detalle ? "Jugador" : "Estadísticas"),
                                volver: detalle ? { jugadorSeleccionado = nil } : nil) {
                    if !detalle {
                        BotonTerminal("Volver al cronómetro", icono: "xmark", color: tema.texto, accion: volverAlCronometro)
                            .accessibilityIdentifier("salas-salir")
                    }
                }
            }
        }
        .frame(maxWidth: 650)
        .frame(maxWidth: .infinity)
        .background {
            if estiloHorizonte {
                HorizontePaisajeView(modo: .sutil(altura: 110))
            }
        }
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
                    .font(estiloHorizonte ? HorizonteTipografia.titulo(.title3, peso: .bold) : .headline.weight(.bold))
            }
            Spacer()
            if estiloPlumon {
                IconoBotonPlumon(titulo: "Volver al cronómetro", icono: "xmark", colorAcento: plumon.tinta, semilla: 1803, accion: volverAlCronometro)
                    .accessibilityIdentifier("salas-salir")
            } else {
                Button(action: volverAlCronometro) {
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
                .accessibilityLabel("Volver al cronómetro")
                .accessibilityIdentifier("salas-salir")
            }
        }
        .padding(.vertical, 10)
    }

    private var lista: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: estiloPlumon ? 10 : 14) {
                HStack(spacing: 10) {
                    if !estiloPlumon && diseno != .terminal && diseno != .diario && diseno != .arcade && diseno != .ticket && diseno != .plano {
                        Image(systemName: "chart.bar.fill")
                            .font(.headline)
                            .frame(width: 40, height: 40)
                            .foregroundStyle(estiloRetro ? paleta.tinta : (estiloHorizonte ? horizonte.acento : tema.acento))
                            .background(estiloRetro ? paleta.lavanda : (estiloHorizonte ? horizonte.acento.opacity(0.14) : tema.acento.opacity(0.12)),
                                        in: RoundedRectangle(cornerRadius: estiloRetro ? 8 : 12))
                            .overlay {
                                if estiloRetro { RoundedRectangle(cornerRadius: 8).strokeBorder(paleta.linea, lineWidth: 1.4) }
                            }
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Clasificación")
                            .font(diseno == .ticket ? FuenteTicket.titulo(22) : diseno == .arcade ? FuenteArcade.pixel(16) : diseno == .diario ? FuenteDiario.negrita.font(22) : diseno == .terminal ? TerminalFuente.negrita.font(20) : estiloPlumon ? PlumonTipografia.titulo(.title3, peso: .bold) : .title3.bold())
                            .accessibilityIdentifier("salas-estadisticas-clasificacion")
                        if estiloPlumon {
                            PlumonSubrayadoForma(semilla: 1812, grosor: 2.2)
                                .fill(plumon.azul)
                                .frame(width: 68, height: 3)
                                .accessibilityHidden(true)
                        }
                    }
                    Spacer()
                    if diseno == .arcade {
                        Button(ordenarPorPuntos ? "Orden: Puntos" : "Orden: Media") { ordenarPorPuntos.toggle() }
                            .buttonStyle(BotonRectangularArcade(anchoCompleto: false, alto: 36))
                            .accessibilityIdentifier("salas-estadisticas-orden")
                    } else if diseno == .diario {
                        Button(ordenarPorPuntos ? "Orden: Puntos" : "Orden: Media") { ordenarPorPuntos.toggle() }
                            .buttonStyle(BotonDiario())
                            .accessibilityIdentifier("salas-estadisticas-orden")
                    } else if diseno == .terminal {
                        Button { ordenarPorPuntos.toggle() } label: {
                            Text(ordenarPorPuntos ? "Orden: Puntos" : "Orden: Media")
                                .font(TerminalFuente.media.font(14))
                                .foregroundStyle(tema.paletaTerminal.secundario)
                                .padding(.horizontal, 14)
                                .frame(minHeight: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("salas-estadisticas-orden")
                    } else {
                        Menu {
                            Button("Puntos") { ordenarPorPuntos = true }
                            Button("Media") { ordenarPorPuntos = false }
                        } label: {
                            if estiloPlumon {
                                Label(ordenarPorPuntos ? "Puntos" : "Media", systemImage: "chevron.up.chevron.down")
                                    .font(PlumonTipografia.etiqueta(.caption, peso: .bold))
                                    .foregroundStyle(plumon.azul)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(plumon.fondo, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                                    .overlay {
                                        PlumonCajaForma(semilla: 1813, grosor: 2.0, radio: 10, irregularidad: 1.8)
                                            .fill(plumon.azul)
                                            .allowsHitTesting(false)
                                    }
                            } else {
                                Label(ordenarPorPuntos ? "Puntos" : "Media", systemImage: "chevron.up.chevron.down")
                                    .font(.caption.weight(.bold))
                            }
                        }
                        .accessibilityIdentifier("salas-estadisticas-orden")
                    }
                }
                ForEach(Array(jugadores.enumerated()), id: \.element.id) { posicion, jugador in
                    if estiloPlumon {
                        PlumonDivisorTrazo(semilla: semillaPlumonEstable(jugador.id, salto: 31), grosor: 1.8, corto: false)
                    }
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
                                ((diseno == .terminal || diseno == .diario || diseno == .arcade) && jugador.id == modelo.jugadorLocalID
                                 ? Text("\(Text(modelo.nombreVisible(jugador.nombre, id: jugador.id))) · \(Text("Tú"))") : Text(modelo.nombreVisible(jugador.nombre, id: jugador.id)))
                                    .font(diseno == .arcade ? FuenteArcade.pixel(15) : diseno == .diario ? FuenteDiario.negrita.font(18) : diseno == .terminal ? TerminalFuente.negrita.font(16)
                                          : estiloPlumon ? PlumonTipografia.etiqueta(.subheadline, peso: .bold) : .subheadline.bold())
                                    .lineLimit(diseno == .terminal ? 2 : 1)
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
                                    .font(estiloPlumon ? PlumonTipografia.etiqueta(.caption2, peso: .semibold) : .caption2.weight(.semibold))
                                    .foregroundStyle(estiloPlumon ? plumon.secundario : texto.opacity(0.65))
                                Text(tiempoSala(jugador.mediaEnMilisegundos))
                                    .font(estiloPlumon ? PlumonTipografia.cifra(.headline, peso: .heavy) : .subheadline.monospacedDigit().weight(.heavy))
                                    .monospacedDigit()
                                    .foregroundStyle(estiloRetro ? texto : (estiloHorizonte ? horizonte.acento : (estiloPlumon ? plumon.azul : tema.acento)))
                            }
                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(estiloPlumon ? plumon.terciario : texto.opacity(0.5))
                            }
                            resultadosRecientes(jugador)
                        }
                        .padding(diseno == .terminal || diseno == .diario || diseno == .arcade ? 16 : estiloPlumon ? 6 : 12)
                        .frame(maxWidth: .infinity)
                        .background {
                            if diseno == .diario || diseno == .arcade || diseno == .ticket || diseno == .plano {
                                Color.clear.panelDiarioOArcade(tema)
                            } else if diseno == .terminal {
                                tema.superficie
                            } else if !estiloPlumon {
                                RoundedRectangle(cornerRadius: estiloRetro ? 9 : 14)
                                    .fill(estiloRetro ? (paleta.oscura ? paleta.fondo : paleta.amarillo.opacity(0.13)) : (estiloHorizonte ? horizonte.superficieSecundaria.opacity(0.55) : tema.acento.opacity(0.045)))
                            }
                        }
                        .overlay {
                            if diseno == .terminal {
                                Rectangle().strokeBorder(tema.linea, lineWidth: 1)
                            } else if !estiloPlumon && diseno != .diario && diseno != .arcade {
                                RoundedRectangle(cornerRadius: estiloRetro ? 9 : 14)
                                    .strokeBorder(estiloRetro ? paleta.linea : (estiloHorizonte ? horizonte.borde : tema.linea.opacity(0.18)), lineWidth: estiloRetro ? 1.2 : 0.8)
                            }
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
            .padding(diseno == .terminal || diseno == .diario || diseno == .arcade ? 0 : 14)
            .padding(.top, diseno == .terminal || diseno == .diario || diseno == .arcade ? 10 : 0)
            .background {
                if diseno != .terminal && diseno != .diario && diseno != .arcade {
                    Color.clear.tarjetaEstadisticasSala(diseno: diseno)
                }
            }
            .padding(.bottom, 8)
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
                Text(diseno == .terminal || diseno == .diario || diseno == .arcade ? "—" : "Aún no hay tiempos")
                    .font(diseno == .terminal ? TerminalFuente.media.font(14) : .caption)
                    .foregroundStyle(texto.opacity(0.65))
                    .frame(minHeight: 34, alignment: .leading)
            } else {
                HStack(spacing: diseno == .terminal ? 4 : 5) {
                    if tieneUltimoAnterior {
                        fichaTiempo(jugador.ultimoEsDNF ? "DNF" : tiempoSala(jugador.ultimoEnMilisegundos), reciente: true)
                    } else {
                        ForEach(Array(recientes.enumerated()), id: \.element.id) { indice, resultado in
                            fichaTiempo(tiempoResultadoSala(resultado),
                                        reciente: indice == recientes.count - 1)
                        }
                    }
                    if diseno != .terminal {
                        ForEach(0..<max(0, 5 - (tieneUltimoAnterior ? 1 : recientes.count)), id: \.self) { _ in
                            Color.clear.frame(maxWidth: .infinity, minHeight: 34)
                                .accessibilityHidden(true)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func fichaTiempo(_ valor: String, reciente: Bool) -> some View {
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
                .background(paleta.fondo)
                .overlay { Rectangle().strokeBorder(reciente ? paleta.azul : paleta.borde) }
        } else {
            Text(valor)
                .font(.caption.monospacedDigit().weight(reciente ? .heavy : .semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity, minHeight: 34)
                .foregroundStyle(estiloRetro && reciente ? paleta.tinta : (estiloHorizonte && reciente ? horizonte.textoSobreAcento : texto))
                .background {
                    RoundedRectangle(cornerRadius: estiloRetro ? 6 : 9)
                        .fill(estiloRetro ? (reciente ? paleta.lima : paleta.papel) : (estiloHorizonte ? (reciente ? horizonte.acento : horizonte.superficie) : tema.acento.opacity(reciente ? 0.17 : 0.06)))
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
                    } else {
                        Image(systemName: "person.fill")
                            .font(.title3.bold())
                            .frame(width: 46, height: 46)
                            .background(estiloRetro ? paleta.lavanda : (estiloHorizonte ? horizonte.acento.opacity(0.14) : (estiloPlumon ? plumon.fondo : tema.acento.opacity(0.12))),
                                        in: RoundedRectangle(cornerRadius: estiloRetro ? 9 : (estiloPlumon ? 12 : 14)))
                            .foregroundStyle(estiloRetro ? paleta.tinta : (estiloHorizonte ? horizonte.acento : (estiloPlumon ? plumon.azul : tema.acento)))
                            .overlay {
                                if estiloRetro { RoundedRectangle(cornerRadius: 9).strokeBorder(paleta.linea, lineWidth: 1.3) }
                                else if estiloPlumon { PlumonCajaForma(semilla: 1833, grosor: 2.4, radio: 12, irregularidad: 1.8).fill(plumon.azul) }
                            }
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text(modelo.nombreVisible(jugador.nombre, id: jugador.id))
                            .font(diseno == .terminal ? TerminalFuente.negrita.font(22) : estiloPlumon ? PlumonTipografia.titulo(.title3, peso: .bold) : .title3.bold())
                            .lineLimit(1)
                            .accessibilityIdentifier("salas-estadisticas-detalle")
                        if let estado = modelo.estadoClasificacion(jugador.id) {
                            Text(estado)
                                .font(.caption)
                                .foregroundStyle(estiloPlumon ? plumon.secundario : texto.opacity(0.7))
                        }
                        if diseno == .terminal {
                            HStack(spacing: 5) {
                                contadorSolves(jugador.solves)
                                Text("·")
                                Text("\(jugador.puntos) puntos")
                            }
                            .font(TerminalFuente.media.font(14))
                            .foregroundStyle(tema.paletaTerminal.secundario)
                        } else {
                            contadorSolves(jugador.solves)
                                .font(estiloPlumon ? PlumonTipografia.etiqueta(.caption, peso: .semibold) : .caption.weight(.medium))
                                .foregroundStyle(estiloPlumon ? plumon.secundario : texto.opacity(0.7))
                        }
                    }
                    Spacer()
                }
                .padding(diseno == .terminal ? 18 : 14)
                .frame(maxWidth: .infinity)
                .tarjetaEstadisticasSala(diseno: diseno, semilla: 1831)

                if estiloPlumon {
                    bloqueMetricasPlumon
                        .redacted(reason: cargando ? .placeholder : [])
                } else {
                    HStack(spacing: 8) {
                        cifra("Media", valor: tiempoSala(jugador.mediaEnMilisegundos), color: paleta.lima, id: "salas-estadisticas-media")
                        cifra("Mejor", valor: tiempoSala(validos.min()), color: paleta.menta, id: "salas-estadisticas-mejor")
                        cifra("Peor", valor: tiempoSala(validos.max()), color: paleta.amarillo, id: "salas-estadisticas-peor")
                        cifra("Último", valor: jugador.ultimoEsDNF ? "DNF" : tiempoSala(jugador.ultimoEnMilisegundos), color: paleta.lavanda, id: "salas-estadisticas-ultimo")
                    }
                    .redacted(reason: cargando ? .placeholder : [])

                    HStack(spacing: 8) {
                        cifra("Mo3", valor: EstiloVisual.promedio(mo3(tiempos: tiemposCategoria)), color: paleta.menta, id: "salas-estadisticas-mo3")
                        cifra("Ao5", valor: EstiloVisual.promedio(avg(tiempos: tiemposCategoria, cantidad: 5)), color: paleta.lavanda, id: "salas-estadisticas-ao5")
                    }
                    .redacted(reason: cargando ? .placeholder : [])
                }

                VStack(alignment: .leading, spacing: 10) {
                    if diseno == .terminal {
                        Text("Historial").font(TerminalFuente.negrita.font(20))
                    } else {
                        Label("Historial", systemImage: "clock.arrow.circlepath")
                            .font(estiloPlumon ? PlumonTipografia.titulo(.headline, peso: .bold) : .headline)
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
                        LazyVStack(spacing: estiloPlumon ? 0 : 6) {
                            ForEach(Array(historial.enumerated()), id: \.element.id) { idx, resultado in
                                if estiloPlumon && idx > 0 {
                                    PlumonDivisorTrazo(semilla: 1860 &+ resultado.numeroRonda * 13, grosor: 1.5, corto: false)
                                }
                                let esDNF = resultado.milisegundos == nil
                                HStack {
                                    VStack(alignment: .leading) {
                                        Text("Solve \(resultado.numeroRonda)")
                                            .font(estiloPlumon ? PlumonTipografia.etiqueta(.subheadline, peso: .semibold) : .subheadline.weight(.semibold))
                                        if diseno == .terminal || resultado.categoria != categoriaActual {
                                            Text(resultado.categoria)
                                                .font(.caption)
                                                .foregroundStyle(estiloPlumon ? plumon.secundario : texto.opacity(0.7))
                                        }
                                        if let motivo = resultado.explicacionDNF {
                                            Text(motivo)
                                                .font(.caption)
                                                .foregroundStyle(estiloPlumon ? plumon.secundario : texto.opacity(0.7))
                                        } else if let base = resultado.milisegundosBase {
                                            Text("Base: \(tiempoSala(base))")
                                                .font(.caption)
                                                .foregroundStyle(estiloPlumon ? plumon.secundario : texto.opacity(0.7))
                                        }
                                    }
                                    Spacer()
                                    if estiloPlumon {
                                        VStack(alignment: .trailing, spacing: 1) {
                                            Text(tiempoResultadoSala(resultado))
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
                                            .font(.subheadline.monospacedDigit().weight(.bold))
                                    }
                                }
                                .padding(.horizontal, estiloPlumon ? 4 : 12)
                                .frame(minHeight: 40)
                                .background {
                                    if !estiloPlumon {
                                        RoundedRectangle(cornerRadius: estiloRetro ? 7 : 10)
                                            .fill(estiloRetro ? (paleta.oscura ? paleta.fondo : paleta.menta.opacity(0.2)) : (estiloHorizonte ? horizonte.superficieSecundaria.opacity(0.55) : tema.acento.opacity(0.045)))
                                    }
                                }
                                .overlay {
                                    if estiloRetro { RoundedRectangle(cornerRadius: 7).strokeBorder(paleta.linea, lineWidth: 1) }
                                    else if estiloHorizonte { RoundedRectangle(cornerRadius: 10).strokeBorder(horizonte.borde, lineWidth: 0.8) }
                                }
                                .accessibilityElement(children: .combine)
                                .accessibilityIdentifier("salas-historial-ronda-\(resultado.numeroRonda)")
                            }
                        }
                    }
                }
                .padding(14)
                .background {
                    if diseno != .terminal {
                        Color.clear.tarjetaEstadisticasSala(diseno: diseno, semilla: 1851)
                    }
                }
            }
            .padding(.bottom, 8)
        }
        .task(id: "\(jugador.id)-\(jugador.solves)-\(numeroRonda)-\(reintento)") {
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

    private var bloqueMetricasPlumon: some View {
        let valorMedia = tiempoSala(jugador.mediaEnMilisegundos)
        let valorMejor = tiempoSala(validos.min())
        let valorPeor = tiempoSala(validos.max())
        let valorUltimo = jugador.ultimoEsDNF ? "DNF" : tiempoSala(jugador.ultimoEnMilisegundos)
        let valorMo3 = EstiloVisual.promedio(mo3(tiempos: tiemposCategoria))
        let valorAo5 = EstiloVisual.promedio(avg(tiempos: tiemposCategoria, cantidad: 5))

        return VStack(spacing: 0) {
            HStack(spacing: 0) {
                celdaPlumon("Media", valor: valorMedia, color: valorMedia == "—" ? plumon.terciario : plumon.azul, subrayar: valorMedia != "—", id: "salas-estadisticas-media", semilla: 1844)
                divisorVerticalPlumon(semilla: 1845)
                celdaPlumon("Mejor", valor: valorMejor, color: valorMejor == "—" ? plumon.terciario : plumon.verde, subrayar: false, id: "salas-estadisticas-mejor", semilla: 1846)
                divisorVerticalPlumon(semilla: 1847)
                celdaPlumon("Peor", valor: valorPeor, color: valorPeor == "—" ? plumon.terciario : plumon.rojo, subrayar: valorPeor != "—", id: "salas-estadisticas-peor", semilla: 1848)
                divisorVerticalPlumon(semilla: 1849)
                celdaPlumon("Último", valor: valorUltimo, color: jugador.ultimoEsDNF ? plumon.rojo : (valorUltimo == "—" ? plumon.terciario : plumon.tinta), subrayar: jugador.ultimoEsDNF, id: "salas-estadisticas-ultimo", semilla: 1850)
            }
            .fixedSize(horizontal: false, vertical: true)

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
        .background(plumon.fondo, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .marcoPlumon(color: plumon.tinta, semilla: 1841, grosor: 3.4, radio: 18)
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
                .font(PlumonTipografia.etiqueta(.caption2, peso: .bold))
                .foregroundStyle(plumon.secundario)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(valor)
                .font(PlumonTipografia.cifra(.subheadline, peso: .heavy))
                .monospacedDigit()
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.55)
                .accessibilityIdentifier(id)
            if subrayar {
                PlumonSubrayadoForma(semilla: semilla, grosor: 1.9)
                    .fill(color)
                    .frame(width: 24, height: 3)
                    .accessibilityHidden(true)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 54)
        .padding(.horizontal, 4)
    }

    @ViewBuilder
    private func cifra(_ titulo: LocalizedStringKey, valor: String, color: Color, id: String) -> some View {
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
            .panelTerminal(paleta)
        } else {
            VStack(spacing: 6) {
                Text(titulo).font(.caption2.weight(.bold)).lineLimit(1).minimumScaleFactor(0.7)
                Text(valor).font(.caption.monospacedDigit().weight(.black)).lineLimit(1).minimumScaleFactor(0.6)
                    .accessibilityIdentifier(id)
            }
            .frame(maxWidth: .infinity, minHeight: 65)
            .foregroundStyle(estiloRetro ? paleta.tinta : texto)
            .background(estiloRetro ? color : (estiloHorizonte ? horizonte.superficie : tema.superficie),
                        in: RoundedRectangle(cornerRadius: estiloRetro ? 9 : 14))
            .overlay {
                RoundedRectangle(cornerRadius: estiloRetro ? 9 : 14)
                    .strokeBorder(estiloRetro ? paleta.linea : (estiloHorizonte ? horizonte.borde : tema.linea.opacity(0.25)), lineWidth: estiloRetro ? 1.3 : 1)
            }
        }
    }
}

private func tiempoResultadoSala(_ resultado: ResultadoHistorialSala) -> String {
    guard let milisegundos = resultado.milisegundos else { return "DNF" }
    return tiempoSala(milisegundos) + (resultado.milisegundosBase == nil ? "" : " +2")
}

private func tiempoSala(_ milisegundos: Int?) -> String {
    milisegundos.map { String(formatoTiempo(Double($0) / 1000).dropLast()) } ?? "—"
}

private func contadorSolves(_ cantidad: Int) -> Text {
    cantidad == 1 ? Text("\(cantidad) solve") : Text("\(cantidad) solves")
}

private extension View {
    func tarjetaEstadisticasSala(diseno: DisenoApp, semilla: Int = 1811) -> some View {
        modifier(TarjetaEstadisticasSala(diseno: diseno, semilla: semilla))
    }
}

private struct TarjetaEstadisticasSala: ViewModifier {
    let diseno: DisenoApp
    let semilla: Int
    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon

    func body(content: Content) -> some View {
        let retro = diseno == .retro
        let esHorizonte = diseno == .horizonte
        let esPlumon = diseno == .plumon
        content
            .background {
                if diseno == .arcade || diseno == .ticket || diseno == .plano { Color.clear.panelDiarioOArcade(tema) } else {
                RoundedRectangle(cornerRadius: diseno == .terminal ? 0 : retro ? 12 : (esPlumon ? 18 : 20), style: .continuous)
                    .fill(retro ? paleta.papel : (esHorizonte ? horizonte.superficie : (esPlumon ? plumon.fondo : tema.superficie)))
                    .shadow(color: retro ? paleta.sombra : ((esHorizonte || esPlumon || diseno == .terminal) ? .clear : tema.linea.opacity(0.08)),
                            radius: retro ? 0 : 8, x: retro ? 3 : 0, y: retro ? 3 : 4)
                }
            }
            .overlay {
                if esPlumon {
                    PlumonMarcoSeccionForma(semilla: semilla, grosor: 3.4, radio: 18)
                        .fill(plumon.tinta)
                        .allowsHitTesting(false)
                } else if diseno != .arcade && diseno != .ticket && diseno != .plano {
                    RoundedRectangle(cornerRadius: diseno == .terminal ? 0 : retro ? 12 : 20)
                        .strokeBorder(diseno == .terminal ? tema.linea : retro ? paleta.linea : (esHorizonte ? horizonte.borde : tema.linea.opacity(0.3)), lineWidth: retro ? 1.6 : 1)
                }
            }
    }
}
