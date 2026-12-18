import SwiftUI

@MainActor
private final class CronometroSala: ObservableObject, FuenteSuperficieCronometro {
    @Published private(set) var timerState = TimerState()
    @Published private(set) var resultadoCronometro: Tiempo?

    private let scramble: String
    private let categoria: String
    private let puedeParticipar: Bool
    private let inspeccion: Bool
    private let alPrepararIntento: () -> Bool
    private let alInspeccionar: () -> Void
    private let alResolver: () -> Void
    private let alTerminar: (Int?, Bool) -> Void
    private let alInterrumpir: () -> Void
    private var vencimiento: Task<Void, Never>?
    private var fueraDePrimerPlanoDesde: ContinuousClock.Instant?
    let finalizadoSinTiempo: Bool

    init(scramble: String, categoria: String, inspeccion: Bool, puedeParticipar: Bool, resultado: Int?, penalizacionInspeccionMasDos: Bool, finalizado: Bool,
         alPrepararIntento: @escaping () -> Bool, alInspeccionar: @escaping () -> Void,
         alResolver: @escaping () -> Void, alTerminar: @escaping (Int?, Bool) -> Void,
         alInterrumpir: @escaping () -> Void) {
        self.scramble = scramble
        self.categoria = categoria
        self.inspeccion = inspeccion
        self.puedeParticipar = puedeParticipar
        self.alPrepararIntento = alPrepararIntento
        self.alInspeccionar = alInspeccionar
        self.alResolver = alResolver
        self.alTerminar = alTerminar
        self.alInterrumpir = alInterrumpir
        self.finalizadoSinTiempo = finalizado && resultado == nil
        if let resultado {
            let masDos = penalizacionInspeccionMasDos && resultado >= 2_010
            let base = resultado - (masDos ? 2_000 : 0)
            resultadoCronometro = Tiempo(tiempo: Double(base) / 1000, scramble: scramble, fecha: Date(),
                                         categoria: categoria, penalizacion: masDos ? .masDos : .ninguna)
        }
    }

    var scrambleListo: Bool { puedeParticipar && resultadoCronometro == nil && !finalizadoSinTiempo }

    func iniciarInspeccion() {
        let reloj = ContinuousClock()
        let inicio = reloj.now
        guard scrambleListo, !timerState.intentoActivo, fueraDePrimerPlanoDesde == nil, alPrepararIntento() else { return }
        timerState.fase = .inspeccion(inicio)
        alInspeccionar()
        vencimiento = Task { [weak self] in
            do { try await reloj.sleep(until: inicio.advanced(by: TimerState.finInspeccion)) }
            catch { return }
            self?.vencerInspeccion(inicio: inicio)
        }
    }

    func iniciarResolucion(desdeInspeccion: Bool) {
        guard scrambleListo, fueraDePrimerPlanoDesde == nil else { return }
        let ahora = ContinuousClock().now
        if desdeInspeccion {
            guard case .inspeccion(let inicio) = timerState.fase else { return }
            guard let penalizacion = TimerState.penalizacionInspeccion(transcurrido: inicio.duration(to: ahora)) else {
                vencerInspeccion(inicio: inicio)
                return
            }
            vencimiento?.cancel()
            vencimiento = nil
            timerState.fase = .resolucion(ahora, penalizacion)
        } else {
            guard !inspeccion, !timerState.intentoActivo, alPrepararIntento() else { return }
            timerState.fase = .resolucion(ahora, .ninguna)
        }
        alResolver()
    }

    func detenerResolucion() {
        guard fueraDePrimerPlanoDesde == nil, case .resolucion(let inicio, let penalizacion) = timerState.fase else { return }
        let segundos = TimerState.segundos(desde: inicio)
        guard segundos >= 0.01 else { return }
        let resultado = Tiempo(tiempo: segundos, scramble: scramble, fecha: Date(), categoria: categoria, penalizacion: penalizacion)
        resultadoCronometro = resultado
        timerState.fase = .reposo
        alTerminar(resultado.segundosValidos.map { Int(($0 * 1000).nextUp) }, penalizacion == .masDos)
    }

    func actualizarPrimerPlano(_ activo: Bool) {
        let ahora = ContinuousClock().now
        guard activo else {
            if fueraDePrimerPlanoDesde == nil { fueraDePrimerPlanoDesde = ahora }
            return
        }
        guard let salida = fueraDePrimerPlanoDesde else { return }
        fueraDePrimerPlanoDesde = nil
        guard timerState.intentoActivo else { return }
        if salida.duration(to: ahora) >= .seconds(5) {
            mostrarDNF()
            alInterrumpir()
        } else if case .inspeccion(let inicio) = timerState.fase,
                  inicio.duration(to: ahora) >= TimerState.finInspeccion {
            vencerInspeccion(inicio: inicio)
        }
    }

    private func vencerInspeccion(inicio: ContinuousClock.Instant) {
        guard fueraDePrimerPlanoDesde == nil, case .inspeccion(let actual) = timerState.fase, actual == inicio else { return }
        mostrarDNF()
        alTerminar(nil, false)
    }

    func cancelarIntentoRechazado() {
        vencimiento?.cancel()
        vencimiento = nil
        timerState.fase = .reposo
        resultadoCronometro = nil
    }

    private func mostrarDNF() {
        vencimiento?.cancel()
        vencimiento = nil
        resultadoCronometro = Tiempo(tiempo: 0, scramble: scramble, fecha: Date(), categoria: categoria, penalizacion: .dnf)
        timerState.fase = .reposo
    }
}

struct CronometroSalaView: View {
    let ronda: RondaSala
    @ObservedObject var modelo: SalasOnlineViewModel
    let diseno: DisenoApp
    let mostrarScramble: Bool
    let salir: () -> Void
    let alCambiarIntento: (Bool) -> Void

    @StateObject private var cronometro: CronometroSala
    @State private var tocaCronometro = false
    @State private var confirmarCierre = false
    @State private var mostrarPendientesDiario = false
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon
    private var estiloRetro: Bool { diseno == .retro }
    private var estiloHorizonte: Bool { diseno == .horizonte }
    private var estiloPlumon: Bool { diseno == .plumon }
    @AppStorage(AjustesInicioCronometro.claveMantenerParaIniciar) private var mantener = AjustesInicioCronometro.mantenerPredeterminado
    @AppStorage(AjustesInicioCronometro.claveTiempoEspera) private var espera = AjustesInicioCronometro.esperaPredeterminada
    @AppStorage(AjustesInicioCronometro.claveTamanoTimer) private var tamanoTimer = AjustesInicioCronometro.tamanoTimerPredeterminado
    @AppStorage(AjustesInicioCronometro.claveFuenteTimer) private var fuenteTimer = AjustesInicioCronometro.fuenteTimerPredeterminada
    @AppStorage(AjustesInicioCronometro.claveTamanoScramble) private var tamanoScramble = AjustesInicioCronometro.tamanoScramblePredeterminado
    @AppStorage(AjustesInicioCronometro.claveFuenteScramble) private var fuenteScramble = AjustesInicioCronometro.fuenteScramblePredeterminada

    init(ronda: RondaSala, modelo: SalasOnlineViewModel, diseno: DisenoApp, mostrarScramble: Bool = true,
         salir: @escaping () -> Void, alCambiarIntento: @escaping (Bool) -> Void) {
        self.ronda = ronda
        self.modelo = modelo
        self.diseno = diseno
        self.mostrarScramble = mostrarScramble
        self.salir = salir
        self.alCambiarIntento = alCambiarIntento
        let jugador = ronda.jugadores.first { $0.id == modelo.jugadorLocalID }
        let guardado = modelo.resultadoGuardado(en: ronda.id)
        _cronometro = StateObject(wrappedValue: CronometroSala(
            scramble: ronda.scramble, categoria: ronda.categoria, inspeccion: ronda.inspeccion,
            puedeParticipar: jugador != nil, resultado: jugador?.milisegundos ?? guardado.milisegundos,
            penalizacionInspeccionMasDos: jugador?.estado == .terminado
                ? jugador?.penalizacionInspeccionMasDos == true : guardado.penalizacionInspeccionMasDos,
            finalizado: jugador?.estado == .terminado || guardado.pendiente,
            alPrepararIntento: { modelo.prepararIntento(rondaID: ronda.id) },
            alInspeccionar: { Task { await modelo.avisarInspeccion(rondaID: ronda.id) } },
            alResolver: { Task { await modelo.avisarInicio(rondaID: ronda.id) } },
            alTerminar: { milisegundos, masDos in
                modelo.enviarResultado(rondaID: ronda.id, milisegundos: milisegundos,
                                       motivoDNF: milisegundos == nil ? .inspeccion : nil,
                                       penalizacionInspeccionMasDos: masDos)
            },
            alInterrumpir: { modelo.interrumpirIntento(rondaID: ronda.id) }
        ))
    }

    private var rondaActual: RondaSala {
        guard let actual = modelo.sala?.ronda, actual.id == ronda.id else { return ronda }
        return actual
    }

    private var participantesOrdenados: [JugadorRonda] {
        rondaActual.jugadoresPorMedia
    }

    private var terminados: Int { rondaActual.jugadores.filter { $0.estado == .terminado }.count }
    private var fondo: Color { estiloRetro ? paleta.fondo : (estiloHorizonte ? horizonte.fondo : (estiloPlumon ? plumon.fondo : tema.fondo)) }
    private var texto: Color { estiloRetro ? paleta.texto : (estiloHorizonte ? horizonte.texto : (estiloPlumon ? plumon.tinta : tema.texto)) }

    private var esEspectador: Bool {
        guard let jugador = modelo.jugadorLocalID else { return false }
        return !rondaActual.jugadores.contains { $0.id == jugador }
    }

    private var esperandoAnfitrion: Bool {
        modelo.relevoPendiente || modelo.sala?.participantes.contains { $0.rol == .anfitrion } == false
    }

    private var mensajeEspectador: LocalizedStringKey {
        if modelo.desconectada || modelo.conectando { return "Reconecta para jugar en la siguiente ronda." }
        if esperandoAnfitrion { return "Esperando al anfitrión o su relevo" }
        return "Esta ronda ya empezó. Jugarás en la siguiente."
    }

    private var vistaActiva: Bool { tocaCronometro || cronometro.timerState.intentoActivo }

    private var estiloEditorial: Bool {
        diseno == .diario || diseno == .arcade || diseno == .ticket || diseno == .plano
    }

    private var puedeAvanzar: Bool {
        !vistaActiva && modelo.puedeIniciarSiguienteRonda &&
            (cronometro.resultadoCronometro == nil ||
             rondaActual.jugadores.contains { $0.id == modelo.jugadorLocalID && $0.estado == .terminado })
    }

    private var esperaConexionParaIniciar: Bool {
        !modelo.conexionConfirmada && !cronometro.timerState.intentoActivo &&
            !modelo.resultadoPendiente && modelo.rondaIntentoRechazado != rondaActual.id &&
            cronometro.scrambleListo && rondaActual.jugadores.contains {
                $0.id == modelo.jugadorLocalID && $0.estado == .listo
            }
    }

    private var intentosPendientes: [JugadorRonda] {
        rondaActual.jugadores.filter { $0.estado != .terminado }
    }

    var body: some View {
        GeometryReader { espacio in
            VStack(spacing: 0) {
                if !vistaActiva {
                    if estiloEditorial {
                        cabeceraEditorial
                            .padding(.bottom, 10)
                    } else if diseno == .terminal {
                        cabeceraTerminal
                    } else {
                        encabezado
                        clasificacion
                            .frame(height: max(150, espacio.size.height * 0.34))
                    }
                    if mostrarScramble { mezcla }
                }
                if esEspectador {
                    panelEspectador
                } else {
                    if !vistaActiva, modelo.rondaListaTrasEspectar == rondaActual.id,
                       cronometro.scrambleListo, !modelo.resultadoPendiente, modelo.conexionConfirmada {
                        Text("Ya puedes resolver")
                            .font(diseno == .terminal ? TerminalFuente.media.font(14) : .subheadline.weight(.semibold))
                            .padding(.top, 8)
                            .accessibilityIdentifier("salas-ronda-disponible")
                    }
                    instrumento
                    if esperaConexionParaIniciar {
                        Text("Esperando conexión para empezar")
                            .font(diseno == .terminal ? TerminalFuente.media.font(12) : .caption)
                            .multilineTextAlignment(.center)
                            .padding(.bottom, 4)
                            .accessibilityIdentifier("salas-ronda-espera-conexion")
                    }
                }
                if !vistaActiva { controlesRonda }
            }
            .padding(.horizontal, vistaActiva ? 0 : (estiloEditorial ? 16 : diseno == .terminal ? 14 : 12))
            .frame(maxWidth: vistaActiva ? .infinity : 650, maxHeight: .infinity)
            .frame(maxWidth: .infinity)
        }
        .background {
            if estiloHorizonte {
                VStack(spacing: 0) {
                    if vistaActiva {
                        HorizontePaisajeView(modo: .completo(atenuado: true))
                            .ignoresSafeArea()
                    } else {
                        HorizontePaisajeView(modo: .sutil(altura: 115))
                        Spacer(minLength: 0)
                    }
                }
                .allowsHitTesting(false)
            }
        }
        .foregroundStyle(texto)
        .transaction {
            $0.animation = nil
            $0.disablesAnimations = true
        }
        .onChange(of: scenePhase, initial: true) { _, fase in
            if fase != .active { tocaCronometro = false }
            cronometro.actualizarPrimerPlano(fase == .active)
        }
        .onChange(of: modelo.rondaIntentoRechazado) { _, rechazada in
            if rechazada == ronda.id {
                tocaCronometro = false
                cronometro.cancelarIntentoRechazado()
            }
        }
        .onChange(of: vistaActiva, initial: true) { _, activo in
            alCambiarIntento(activo)
        }
        .onChange(of: puedeAvanzar) { _, disponible in
            if !disponible { confirmarCierre = false }
        }
        .onChange(of: intentosPendientes.isEmpty) { _, sinPendientes in
            if sinPendientes {
                confirmarCierre = false
                mostrarPendientesDiario = false
            }
        }
        .alert(intentosPendientes.count == 1
               ? String(localized: "Cerrar ronda con 1 intento pendiente")
               : String(localized: "Cerrar ronda con \(intentosPendientes.count) intentos pendientes"),
               isPresented: $confirmarCierre) {
            Button("Esperar", role: .cancel) {}
            Button("Cerrar ronda", role: .destructive) { avanzarRonda(confirmado: true) }
        } message: {
            let nombres = intentosPendientes.map { modelo.nombreVisible($0.nombre, id: $0.id) }
            Text(String(localized: "Los intentos pendientes se registrarán como DNF.") + "\n\n" + nombres.joined(separator: "\n"))
        }
    }

    private var cabeceraEditorial: some View {
        let papel = tema.paletaDiario
        let lider = rondaActual.jugadoresPorPuntos.first
        let liderMedia = participantesOrdenados.first
        let local = rondaActual.jugadores.first { $0.id == modelo.jugadorLocalID }
        return VStack(spacing: 8) {
            if diseno == .plano {
                CabeceraPlano(titulo: LocalizedStringKey(rondaActual.categoria),
                              subtitulo: Text("Solve \(rondaActual.numero) · \(rondaActual.categoria)")) {
                    EtiquetaPlano(titulo: "S\(rondaActual.numero)", color: tema.paletaPlano.cian)
                    HerramientaPlano(titulo: "Salir de la sala", icono: "xmark", color: tema.paletaPlano.coral, accion: salir)
                        .accessibilityIdentifier("salas-salir")
                }
            } else if diseno == .ticket {
                CabeceraTicket(titulo: LocalizedStringKey(rondaActual.categoria),
                               subtitulo: Text("Solve \(rondaActual.numero) · \(rondaActual.categoria)")) {
                    Text("S\(rondaActual.numero)").font(FuenteTicket.titulo(15))
                        .foregroundStyle(.white).padding(8).background(tema.paletaTicket.hero, in: FormaBoleto(corte: .esquinas))
                    BotonIconoTicket(titulo: "Salir de la sala", icono: "xmark", accion: salir)
                        .accessibilityIdentifier("salas-salir")
                }
            } else if diseno == .arcade {
                CabeceraArcade(titulo: LocalizedStringKey(rondaActual.categoria),
                               subtitulo: Text("Solve \(rondaActual.numero) · \(rondaActual.categoria)")) {
                    EtiquetaArcade(titulo: Text("S\(rondaActual.numero)"), tinta: .amarillo)
                    ArcadePulsador(titulo: "Salir de la sala", icono: "xmark", tinta: .rojo, accion: salir)
                        .accessibilityIdentifier("salas-salir")
                }
            } else {
                CabeceraDiario(titulo: LocalizedStringKey(rondaActual.categoria),
                               subtitulo: Text("Solve \(rondaActual.numero) · \(rondaActual.categoria)")) {
                    Text("S\(rondaActual.numero)")
                        .font(TerminalFuente.negrita.font(11))
                        .foregroundStyle(papel.sobre(.bermellon))
                        .padding(8)
                        .background(papel.acento(.bermellon), in: RoundedRectangle(cornerRadius: 4))
                    SelloDiario(titulo: "Salir de la sala", icono: "xmark", tinta: .bermellon, rellenoPapel: true, neutral: true, accion: salir)
                        .accessibilityIdentifier("salas-salir")
                }
            }
            if diseno == .arcade || diseno == .ticket || diseno == .plano {
                clasificacionArcade
            } else {
                VStack(spacing: 8) {
                    datoDiario("Puntos", valor: lider.map { "1. \(modelo.nombreVisible($0.nombre, id: $0.id)) (\($0.puntos))" } ?? "—", tinta: .ocre)
                    datoDiario("Media", valor: liderMedia.map { "1. \(modelo.nombreVisible($0.nombre, id: $0.id)) · \(tiempo($0.mediaEnMilisegundos))" } ?? "—", tinta: .cobalto)
                    datoDiario("Último", valor: local?.ultimoEsDNF == true ? "DNF" : tiempo(local?.ultimoEnMilisegundos), tinta: .esmeralda)
                    Divider()
                    progresoRondaDiario
                }
                .padding(12)
                .panelDiarioOArcade(tema, profundo: true)
            }
        }
    }

    private var clasificacionArcade: some View {
        let paleta = tema.paletaArcade
        let ticket = tema.paletaTicket
        let oro = tema.esPlano ? tema.paletaPlano.amarillo : tema.esTicket ? ticket.tinta(.oro) : paleta.tinta(.amarillo)
        let cian = tema.esPlano ? tema.paletaPlano.cian : tema.esTicket ? ticket.tinta(.indigo) : paleta.tinta(.cian)
        let jugadores = Array(participantesOrdenados.prefix(6))
        return HStack(alignment: .top, spacing: 9) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Puntos").textCase(.uppercase).font(tema.esPlano ? FuentePlano.titulo(11) : tema.esTicket ? FuenteTicket.titulo(11) : FuenteArcade.pixel(10)).tracking(1)
                    .foregroundStyle(oro)
                ForEach(rondaActual.jugadoresPorPuntos.prefix(5)) { jugador in
                    HStack(spacing: 4) {
                        Text(modelo.nombreVisible(jugador.nombre, id: jugador.id)).lineLimit(1)
                        Spacer(minLength: 2)
                        Text("\(jugador.puntos)").foregroundStyle(oro)
                    }
                    .font(TerminalFuente.negrita.font(11.5))
                }
            }
            .padding(8)
            .frame(maxWidth: 115, alignment: .leading)
            .panelDiarioOArcade(tema, profundo: true)
            VStack(spacing: 7) {
                HStack(spacing: 8) {
                    Text("Jugador").frame(maxWidth: .infinity, alignment: .leading)
                    Text("Último").frame(width: 52, alignment: .trailing)
                    Text("Media").frame(width: 45, alignment: .trailing)
                }
                .font(tema.esPlano ? FuentePlano.titulo(11) : tema.esTicket ? FuenteTicket.titulo(11) : FuenteArcade.pixel(9.5)).textCase(.uppercase)
                .foregroundStyle(cian)
                ForEach(Array(jugadores.enumerated()), id: \.element.id) { indice, jugador in
                    HStack(spacing: 8) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("\(indice + 1). \(modelo.nombreVisible(jugador.nombre, id: jugador.id))").lineLimit(1)
                            Text(estadoVisible(jugador)).foregroundStyle(paleta.secundario).lineLimit(1)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        Text(jugador.ultimoEsDNF ? "DNF" : tiempo(jugador.ultimoEnMilisegundos))
                            .frame(width: 52, alignment: .trailing)
                        Text(tiempo(jugador.mediaEnMilisegundos)).foregroundStyle(cian)
                            .frame(width: 45, alignment: .trailing)
                    }
                    .font(TerminalFuente.negrita.font(11))
                }
            }
            .padding(8)
            .panelDiarioOArcade(tema, profundo: true)
        }
    }

    @ViewBuilder
    private var progresoRondaDiario: some View {
        let progreso = Text("\(terminados) de \(rondaActual.jugadores.count) terminaron")
            .font(.system(size: 12, weight: .semibold))
        if intentosPendientes.isEmpty {
            progreso
                .foregroundStyle(tema.paletaDiario.acento(.esmeralda))
                .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            DisclosureGroup(isExpanded: $mostrarPendientesDiario) {
                ViewThatFits(in: .vertical) {
                    filasPendientesDiario.fixedSize(horizontal: false, vertical: true)
                    ScrollView { filasPendientesDiario }
                }
                .frame(maxHeight: 110)
                .padding(.top, 6)
            } label: {
                progreso
                    .frame(maxWidth: .infinity, minHeight: 28, alignment: .leading)
            }
            .tint(tema.paletaDiario.acento(.cobalto))
            .accessibilityIdentifier("salas-diario-progreso")
        }
    }

    private var filasPendientesDiario: some View {
        VStack(spacing: 6) {
            ForEach(intentosPendientes) { jugador in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(modelo.nombreVisible(jugador.nombre, id: jugador.id))
                        .fontWeight(.semibold)
                        .lineLimit(2)
                    Spacer(minLength: 4)
                    Text(estadoVisible(jugador))
                        .foregroundStyle(tema.paletaDiario.secundario)
                        .layoutPriority(1)
                }
                .font(.caption)
                .accessibilityElement(children: .combine)
            }
        }
    }

    private func datoDiario(_ titulo: LocalizedStringKey, valor: String, tinta: PaletaDiario.Tinta) -> some View {
        HStack(spacing: 8) {
            Text(titulo).font(.system(size: 12, weight: .semibold)).foregroundStyle(tema.paletaDiario.secundario)
            Spacer(minLength: 8)
            Text(valor).font(diseno == .arcade ? TerminalFuente.negrita.font(13) : FuenteDiario.negrita.font(13))
                .foregroundStyle(diseno == .arcade ? tema.paletaArcade.tinta(tinta == .ocre ? .amarillo : tinta == .cobalto ? .cian : .verde) : tema.paletaDiario.acento(tinta))
                .lineLimit(1)
        }
    }

    private var cabeceraTerminal: some View {
        let paleta = tema.paletaTerminal
        let todos = terminados > 0 && terminados == rondaActual.jugadores.count
        return VStack(spacing: 0) {
            PestanaTerminal(titulo: Text("Sala privada"), subtitulo: "Solve \(rondaActual.numero) · \(rondaActual.categoria)") {
                BotonTerminal("Salir de la sala", icono: "xmark", color: paleta.texto, accion: salir)
                    .accessibilityIdentifier("salas-salir")
            }
            VStack(spacing: 0) {
                HStack {
                    Text("Clasificación")
                        .textCase(.uppercase)
                        .tracking(0.8)
                        .foregroundStyle(paleta.secundario)
                        .accessibilityIdentifier("salas-clasificacion")
                    Spacer(minLength: 4)
                    Text("\(terminados) de \(rondaActual.jugadores.count) terminaron")
                        .foregroundStyle(todos ? paleta.verde : paleta.azul)
                        .accessibilityIdentifier("salas-progreso-ronda")
                }
                .font(TerminalFuente.negrita.font(11))
                .padding(.vertical, 8)
                clasificacionTerminal
            }
            .padding(.horizontal, 14)
        }
    }

    private var clasificacionTerminal: some View {
        let paleta = tema.paletaTerminal
        let lideres = Array(rondaActual.jugadoresPorPuntos.prefix(5))
        return HStack(alignment: .top, spacing: 8) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Puntos")
                    .font(TerminalFuente.media.font(11))
                    .foregroundStyle(paleta.secundario)
                    .accessibilityIdentifier("salas-top-puntos")
                ScrollView {
                    LazyVStack(spacing: 4) {
                        ForEach(lideres) { jugador in
                            HStack(spacing: 3) {
                                Text(modelo.nombreVisible(jugador.nombre, id: jugador.id)).lineLimit(1)
                                Spacer(minLength: 0)
                                Text("\(jugador.puntos)")
                                    .font(TerminalFuente.negrita.font(11.5))
                                    .foregroundStyle(paleta.oro)
                            }
                            .font(TerminalFuente.media.font(11.5))
                            .padding(6)
                            .panelTerminal(paleta)
                            .accessibilityIdentifier("salas-puntos-jugador-\(jugador.id)")
                        }
                    }
                }
                .scrollBounceBehavior(.basedOnSize)
                .scrollIndicators(.hidden)
            }
            .frame(maxWidth: 114)
            VStack(spacing: 4) {
                HStack(spacing: 4) {
                    Text("Jugador").frame(maxWidth: .infinity, alignment: .leading)
                    Text("Último").frame(width: 64, alignment: .trailing)
                    Text("Media").frame(width: 52, alignment: .trailing)
                }
                .font(TerminalFuente.media.font(11))
                .foregroundStyle(paleta.secundario)
                ScrollView {
                    LazyVStack(spacing: 4) {
                        ForEach(Array(participantesOrdenados.enumerated()), id: \.element.id) { indice, jugador in
                            HStack(spacing: 4) {
                                VStack(alignment: .leading, spacing: 1) {
                                    HStack(spacing: 2) {
                                        Text("\(indice + 1).").foregroundStyle(paleta.secundario)
                                        Text(modelo.nombreVisible(jugador.nombre, id: jugador.id)).lineLimit(1)
                                        Text("(\(jugador.solves))").foregroundStyle(paleta.secundario)
                                        if jugador.id == modelo.jugadorLocalID {
                                            Text("Tú").foregroundStyle(paleta.azul)
                                        }
                                    }
                                    Text(estadoVisible(jugador)).foregroundStyle(paleta.secundario).lineLimit(1)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                Text(jugador.ultimoEsDNF ? "DNF" : tiempo(jugador.ultimoEnMilisegundos))
                                    .foregroundStyle(jugador.ultimoEsDNF ? paleta.rojo : paleta.texto)
                                    .frame(width: 60, alignment: .trailing)
                                Text(tiempo(jugador.mediaEnMilisegundos))
                                    .frame(width: 50, alignment: .trailing)
                            }
                            .font(TerminalFuente.seminegrita.font(11))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 5)
                            .panelTerminal(paleta)
                        }
                    }
                }
                .scrollBounceBehavior(.basedOnSize)
                .scrollIndicators(.hidden)
            }
        }
        .frame(height: min(174, max(58, CGFloat(max(lideres.count, participantesOrdenados.count)) * 39 + 20)), alignment: .top)
    }

    private var encabezado: some View {
        HStack {
            if estiloPlumon {
                HStack(spacing: 8) {
                    PlumonLineaForma(semilla: 17, grosor: 3.2, vertical: true)
                        .fill(plumon.azul)
                        .frame(width: 5, height: 26)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Sala privada")
                            .font(PlumonTipografia.titulo(.headline, peso: .bold))
                        Text("Solve \(rondaActual.numero) · \(rondaActual.categoria)")
                            .font(PlumonTipografia.etiqueta(.caption, peso: .semibold))
                            .foregroundStyle(plumon.secundario)
                            .accessibilityIdentifier("salas-numero-ronda")
                    }
                }
            } else {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Sala privada").font(estiloHorizonte ? HorizonteTipografia.titulo(.headline, peso: .bold) : .headline)
                    Text("Solve \(rondaActual.numero) · \(rondaActual.categoria)")
                        .font(.caption)
                        .foregroundStyle(texto.opacity(0.7))
                        .accessibilityIdentifier("salas-numero-ronda")
                }
            }
            Spacer()
            if estiloPlumon {
                IconoBotonPlumon(titulo: "Salir de la sala", icono: "xmark", colorAcento: plumon.tinta, semilla: 1701, accion: salir)
                    .accessibilityIdentifier("salas-salir")
            } else {
                Button(action: salir) {
                    Image(systemName: "xmark")
                        .font(.headline)
                        .frame(width: 44, height: 44)
                        .background(estiloRetro ? paleta.amarillo : (estiloHorizonte ? horizonte.superficieTranslucida : tema.superficie), in: RoundedRectangle(cornerRadius: diseno == .terminal ? 0 : estiloRetro ? 9 : 14))
                        .foregroundStyle(estiloRetro ? paleta.tinta : texto)
                        .overlay {
                            if estiloRetro {
                                RoundedRectangle(cornerRadius: 9).strokeBorder(paleta.linea, lineWidth: 1.5)
                            } else if estiloHorizonte {
                                RoundedRectangle(cornerRadius: 14).strokeBorder(horizonte.borde, lineWidth: 1)
                            }
                        }
                }
                .accessibilityLabel("Salir de la sala")
                .accessibilityIdentifier("salas-salir")
            }
        }
        .padding(.vertical, estiloPlumon ? 8 : 10)
    }

    private var clasificacion: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                if !estiloPlumon {
                    Image(systemName: "chart.bar.fill")
                        .font(.caption.weight(.black))
                        .frame(width: 29, height: 29)
                        .background(estiloRetro ? paleta.lavanda : (estiloHorizonte ? horizonte.acento.opacity(0.14) : tema.acento.opacity(0.12)), in: RoundedRectangle(cornerRadius: estiloRetro ? 6 : 9))
                        .foregroundStyle(estiloRetro ? paleta.tinta : (estiloHorizonte ? horizonte.acento : tema.acento))
                        .overlay {
                            if estiloRetro {
                                RoundedRectangle(cornerRadius: 6).strokeBorder(paleta.linea, lineWidth: 1.4)
                            }
                        }
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text("Clasificación")
                        .font(estiloPlumon ? PlumonTipografia.titulo(.headline, peso: .bold) : .headline.weight(.bold))
                        .accessibilityIdentifier("salas-clasificacion")
                    if estiloPlumon {
                        PlumonSubrayadoForma(semilla: 1703, grosor: 2.2)
                            .fill(plumon.azul)
                            .frame(width: 58, height: 3)
                            .accessibilityHidden(true)
                    }
                }
                Spacer(minLength: 4)
                if estiloPlumon {
                    let todos = terminados == rondaActual.jugadores.count && !rondaActual.jugadores.isEmpty
                    VStack(alignment: .trailing, spacing: 1) {
                        HStack(spacing: 4) {
                            if todos {
                                PlumonCheckForma(semilla: 1705, grosor: 2.0)
                                    .fill(plumon.verde)
                                    .frame(width: 11, height: 11)
                                    .accessibilityHidden(true)
                            }
                            Text("\(terminados) de \(rondaActual.jugadores.count) terminaron")
                                .font(PlumonTipografia.etiqueta(.caption, peso: .bold))
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                                .foregroundStyle(todos ? plumon.verde : plumon.azul)
                        }
                        PlumonSubrayadoForma(semilla: 1706, grosor: 1.8)
                            .fill(todos ? plumon.verde : plumon.azul)
                            .frame(width: 72, height: 3)
                            .accessibilityHidden(true)
                    }
                    .accessibilityIdentifier("salas-progreso-ronda")
                } else {
                    Text("\(terminados) de \(rondaActual.jugadores.count) terminaron")
                        .font(.caption.weight(.bold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 6)
                        .background(estiloRetro ? paleta.lima : (estiloHorizonte ? horizonte.acento.opacity(0.14) : tema.acento.opacity(0.10)), in: Capsule())
                        .foregroundStyle(estiloRetro ? paleta.tinta : (estiloHorizonte ? horizonte.acento : tema.acento))
                        .accessibilityIdentifier("salas-progreso-ronda")
                }
            }
            HStack(alignment: .top, spacing: estiloPlumon ? 4 : 8) {
                topPuntos
                    .frame(width: 92)
                if estiloPlumon {
                    PlumonLineaForma(semilla: 1709, grosor: 1.6, vertical: true, curvatura: 1.6)
                        .fill(plumon.trazoMedio)
                        .frame(width: 7)
                        .padding(.vertical, 4)
                        .accessibilityHidden(true)
                }
                VStack(spacing: 6) {
                    HStack(spacing: 3) {
                        Text("Jugador")
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Text("Último").frame(width: 50, alignment: .trailing)
                        Text("Media").frame(width: 43, alignment: .trailing)
                    }
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(estiloRetro ? paleta.secundario : (estiloPlumon ? plumon.secundario : texto.opacity(0.65)))
                    .padding(.horizontal, 5)
                    ScrollView {
                        LazyVStack(spacing: estiloPlumon ? 0 : 6) {
                            ForEach(Array(participantesOrdenados.enumerated()), id: \.element.id) { indice, jugador in
                                if estiloPlumon && indice > 0 {
                                    PlumonDivisorTrazo(semilla: semillaPlumonEstable(jugador.id, salto: 23), grosor: 1.3, corto: false)
                                        .frame(height: 6)
                                }
                                fila(jugador, posicion: indice + 1)
                            }
                        }
                        .padding(.bottom, estiloRetro ? 3 : 0)
                    }
                }
            }

        }
        .padding(.horizontal, 2)
        .padding(.top, 4)
        .padding(.bottom, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var topPuntos: some View {
        let top = Array(rondaActual.jugadoresPorPuntos.prefix(5))
        let maxPuntos = top.first?.puntos ?? 0

        return VStack(alignment: .leading, spacing: 5) {
            Text("Puntos")
                .font(estiloPlumon ? PlumonTipografia.etiqueta(.caption, peso: .bold) : .caption.weight(.bold))
                .foregroundStyle(estiloRetro ? paleta.secundario : (estiloPlumon ? plumon.secundario : texto.opacity(0.65)))
                .accessibilityIdentifier("salas-top-puntos")
            ScrollView {
                VStack(spacing: estiloPlumon ? 0 : 5) {
                    ForEach(Array(top.enumerated()), id: \.element.id) { idx, jugador in
                        if estiloPlumon && idx > 0 {
                            PlumonDivisorTrazo(semilla: semillaPlumonEstable(jugador.id, salto: 19), grosor: 1.3, corto: false)
                                .frame(height: 6)
                        }
                        HStack(spacing: 3) {
                            Text(modelo.nombreVisible(jugador.nombre, id: jugador.id))
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(estiloPlumon ? plumon.tinta : texto)
                                .lineLimit(1)
                                .truncationMode(.tail)
                            Spacer(minLength: 0)
                            Text("\(jugador.puntos)")
                                .font(.system(size: 12, weight: .black, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(estiloPlumon ? (jugador.puntos > 0 && jugador.puntos == maxPuntos ? plumon.azul : plumon.tinta) : texto)
                                .fixedSize()
                        }
                        .padding(.horizontal, estiloPlumon ? 2 : 5)
                        .frame(height: estiloPlumon ? 26 : 33)
                        .background {
                            if !estiloPlumon {
                                RoundedRectangle(cornerRadius: estiloRetro ? 6 : 8)
                                    .fill(estiloRetro ? (paleta.oscura ? paleta.fondo : paleta.menta.opacity(0.35)) : (estiloHorizonte ? horizonte.superficieTranslucida : tema.acento.opacity(0.07)))
                            }
                        }
                        .overlay {
                            if estiloRetro {
                                RoundedRectangle(cornerRadius: 6).strokeBorder(paleta.linea, lineWidth: 1)
                            } else if estiloHorizonte {
                                RoundedRectangle(cornerRadius: 8).strokeBorder(horizonte.borde.opacity(0.7), lineWidth: 0.8)
                            }
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("salas-puntos-jugador-\(jugador.id)")
                    }
                }
            }
        }
        .frame(maxHeight: .infinity, alignment: .top)
    }

    private func fila(_ jugador: JugadorRonda, posicion: Int) -> some View {
        HStack(spacing: 3) {
            if estiloPlumon {
                Text("\(posicion)")
                    .font(PlumonTipografia.cifra(.caption, peso: .heavy))
                    .frame(width: 20, height: 22)
                    .foregroundStyle(posicion == 1 ? plumon.azul : plumon.secundario)
            } else {
                Text("\(posicion)")
                    .font(.system(size: 12, weight: .black, design: .rounded))
                    .frame(width: 21, height: 25)
                    .background(estiloRetro ? (posicion == 1 ? paleta.amarillo : paleta.menta) : (estiloHorizonte ? horizonte.acento.opacity(posicion == 1 ? 0.2 : 0.1) : tema.acento.opacity(posicion == 1 ? 0.18 : 0.09)), in: RoundedRectangle(cornerRadius: estiloRetro ? 4 : 6))
                    .foregroundStyle(estiloRetro ? paleta.tinta : (estiloHorizonte ? horizonte.acento : tema.acento))
            }
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 2) {
                    Text(modelo.nombreVisible(jugador.nombre, id: jugador.id)).lineLimit(1)
                    Text("(\(jugador.solves))").fixedSize()
                    if jugador.id == modelo.jugadorLocalID {
                        Text("Tú")
                            .font(.system(size: 9, weight: .heavy))
                            .foregroundStyle(estiloRetro ? paleta.tinta : (estiloHorizonte ? horizonte.acento : (estiloPlumon ? plumon.azul : tema.acento)))
                    }
                }
                .font(.system(size: 12, weight: .bold))
                Text(estadoVisible(jugador))
                    .font(.system(size: 11, weight: .medium))
                    .lineLimit(1)
                    .foregroundStyle(estiloRetro ? paleta.secundario : (estiloPlumon ? colorEstadoPlumon(jugador.estado) : texto.opacity(0.65)))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: 2) {
                if ganoUltimaRonda(jugador) {
                    if estiloPlumon {
                        PlumonEstrellaForma(semilla: semillaPlumonEstable(jugador.id, salto: 29), grosor: 1.5)
                            .fill(plumon.amarillo)
                            .frame(width: 11, height: 11)
                            .accessibilityLabel("Ganador de la última ronda")
                            .accessibilityIdentifier("salas-estrella-\(jugador.id)")
                    } else {
                        Image(systemName: "star.fill")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(estiloRetro ? paleta.naranja : (estiloHorizonte ? horizonte.acento : tema.acento))
                            .accessibilityLabel("Ganador de la última ronda")
                            .accessibilityIdentifier("salas-estrella-\(jugador.id)")
                    }
                }
                Text(jugador.ultimoEsDNF ? "DNF" : tiempo(jugador.ultimoEnMilisegundos))
                    .foregroundStyle(estiloPlumon ? (jugador.ultimoEsDNF ? plumon.rojo : plumon.tinta) : texto)
                    .lineLimit(1).minimumScaleFactor(0.6)
            }
            .font(.system(size: 12, weight: .semibold, design: .monospaced))
            .frame(width: 50, alignment: .trailing)
            Text(tiempo(jugador.mediaEnMilisegundos))
                .font(.system(size: 12, weight: .heavy, design: .monospaced))
                .lineLimit(1).minimumScaleFactor(0.6)
                .foregroundStyle(estiloRetro ? texto : (estiloHorizonte ? horizonte.acento : (estiloPlumon ? (jugador.mediaEnMilisegundos == nil ? plumon.terciario : plumon.azul) : tema.acento)))
                .frame(width: 43, alignment: .trailing)
        }
        .padding(.horizontal, estiloPlumon ? 2 : 5)
        .padding(.vertical, estiloPlumon ? 5 : 7)
        .background {
            if !estiloPlumon {
                RoundedRectangle(cornerRadius: estiloRetro ? 8 : 12)
                    .fill(estiloRetro ? (paleta.oscura ? paleta.fondo : paleta.amarillo.opacity(0.13)) : (estiloHorizonte ? horizonte.superficieTranslucida : tema.acento.opacity(0.045)))
            }
        }
        .overlay {
            if !estiloPlumon {
                RoundedRectangle(cornerRadius: estiloRetro ? 8 : 12)
                    .strokeBorder(estiloRetro ? paleta.linea : (estiloHorizonte ? horizonte.borde.opacity(0.7) : tema.linea.opacity(0.18)), lineWidth: estiloRetro ? 1.2 : 0.8)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("salas-jugador-\(jugador.id)")
    }

    private func colorEstadoPlumon(_ estado: JugadorRonda.Estado) -> Color {
        switch estado {
        case .terminado: plumon.verde
        case .resolviendo: plumon.azul
        case .inspeccionando: plumon.amarilloTexto
        case .listo: plumon.secundario
        }
    }

    private func ganoUltimaRonda(_ jugador: JugadorRonda) -> Bool {
        guard let ganada = jugador.ultimaRondaGanada,
              ganada == rondaActual.ultimaRondaPuntuada,
              !jugador.ultimoEsDNF else { return false }
        if let ultimo = jugador.resultadosRecientes?.first {
            return ultimo.numeroRonda == ganada
        }
        return jugador.estado == .terminado
            ? rondaActual.numero == ganada
            : rondaActual.numero == ganada + 1
    }

    private func tiempo(_ milisegundos: Int?) -> String {
        milisegundos.map { tiempoCompactoCronometro(String(formatoTiempo(Double($0) / 1000).dropLast())) } ?? "—"
    }

    private func estadoVisible(_ jugador: JugadorRonda) -> LocalizedStringKey {
        if jugador.id == modelo.jugadorLocalID, modelo.resultadoGuardado(en: ronda.id).pendiente {
            return "Pendiente de envío"
        }
        if jugador.estado != .terminado {
            switch modelo.presencia[jugador.id] {
            case "left": return "Abandonó"
            case "reconnecting": return "Reconectando"
            case "disconnected": return "Desconectado"
            default: break
            }
        }
        return estado(jugador.estado)
    }

    private func estado(_ estado: JugadorRonda.Estado) -> LocalizedStringKey {
        switch estado {
        case .listo: "Listo"
        case .inspeccionando: "Inspeccionando"
        case .resolviendo: "Resolviendo"
        case .terminado: "Terminado"
        }
    }

    @ViewBuilder
    private func separador(semilla: Int) -> some View {
        if estiloPlumon {
            PlumonDivisorTrazo(semilla: semilla, grosor: 1.8, corto: false)
        } else {
            Rectangle()
                .fill(estiloRetro ? paleta.linea.opacity(0.45) : (estiloHorizonte ? horizonte.borde.opacity(0.65) : texto.opacity(0.18)))
                .frame(height: estiloRetro ? 1.5 : 1)
                .accessibilityHidden(true)
        }
    }

    private var mezcla: some View {
        let papel = tema.paletaDiario
        return VStack(spacing: 0) {
            if !estiloEditorial { separador(semilla: 1721) }
            Group {
                if rondaActual.scramble.count > 110 {
                    ViewThatFits(in: .vertical) {
                        textoScramble
                            .fixedSize(horizontal: false, vertical: true)
                        ScrollView {
                            textoScramble
                        }
                        .scrollIndicators(.visible)
                        .overlay(alignment: .bottomTrailing) {
                            Image(systemName: "chevron.down")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(texto.opacity(0.65))
                                .padding(4)
                                .background(fondo, in: Circle())
                                .allowsHitTesting(false)
                                .accessibilityHidden(true)
                        }
                    }
                    .frame(maxHeight: 120)
                } else {
                    textoScramble
                }
            }
                .font(estiloEditorial ? TerminalFuente.negrita.font(tamanoScramble.tamanoFuenteAjustado(para: rondaActual.categoria)) : diseno == .terminal
                      ? fuenteScramble.fuenteTerminal(tamano: tamanoScramble.tamanoFuenteAjustado(para: rondaActual.categoria))
                      : fuenteScramble.font(tamano: tamanoScramble.tamanoFuenteAjustado(para: rondaActual.categoria), pesoPredeterminado: .semibold))
                .frame(maxWidth: .infinity)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 4)
                .padding(.vertical, 10)
                .foregroundStyle(texto)
                .background {
                    if diseno == .arcade || diseno == .ticket || diseno == .plano { Color.clear.panelDiarioOArcade(tema, profundo: true) }
                    else if estiloEditorial {
                        BordeRasgadoDiario().fill(papel.superficie)
                            .overlay { BordeRasgadoDiario().stroke(papel.borde, lineWidth: 1) }
                    }
                }
            if !estiloEditorial { separador(semilla: 1723) }
        }
    }

    private var panelEspectador: some View {
        VStack(spacing: 6) {
            Text("Espectador")
                .font(diseno == .terminal ? TerminalFuente.negrita.font(22) : .title3.bold())
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("salas-espectador")
            Text(mensajeEspectador)
                .font(diseno == .terminal ? TerminalFuente.media.font(14) : .subheadline)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("salas-espectador-descripcion")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var instrumento: some View {
        SuperficieCronometro(
            vm: cronometro,
            mantenerParaIniciar: mantener,
            tiempoEspera: AjustesInicioCronometro.esperaValida(espera),
            inspeccionForzada: rondaActual.inspeccion,
            fondoTactil: fondo.opacity(0.04),
            inicioHabilitado: modelo.conexionConfirmada || cronometro.timerState.intentoActivo,
            alCambiarContacto: { tocaCronometro = $0 }
        ) { lectura, color in
            Text(cronometro.finalizadoSinTiempo ? "DNF" : lectura)
                .font(fuenteTimer == .predeterminado && diseno == .arcade
                  ? FuenteArcade.pixel(AjustesInicioCronometro.tamanoTimerValido(tamanoTimer))
                  : fuenteTimer == .predeterminado && diseno == .plano
                  ? FuentePlano.titulo(AjustesInicioCronometro.tamanoTimerValido(tamanoTimer) * 1.10)
                  : fuenteTimer == .predeterminado && diseno == .ticket
                  ? FuenteTicket.titulo(AjustesInicioCronometro.tamanoTimerValido(tamanoTimer) * 1.18)
                  : fuenteTimer == .predeterminado && estiloEditorial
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
                .foregroundStyle(color ?? (estiloPlumon && cronometro.finalizadoSinTiempo ? plumon.rojo : texto))
                .accessibilityIdentifier("salas-cronometro-ronda")
                .padding(.horizontal, 12)
        }
        .allowsHitTesting(scenePhase == .active && !modelo.iniciandoRonda && modelo.rondaIntentoRechazado != rondaActual.id &&
                          (!modelo.resultadoPendiente || cronometro.timerState.intentoActivo))
    }

    private var textoScramble: some View {
        Text(tema.esPlano ? tema.paletaPlano.mezcla(rondaActual.scramble) : tema.esTicket ? tema.paletaTicket.mezcla(rondaActual.scramble) : tema.esArcade ? tema.paletaArcade.mezcla(rondaActual.scramble) : tema.esDiario ? tema.paletaDiario.mezcla(rondaActual.scramble) : tema.esTerminal ? tema.paletaTerminal.mezcla(rondaActual.scramble) : AttributedString(rondaActual.scramble))
            .textSelection(.enabled)
            .accessibilityIdentifier("salas-scramble-ronda")
    }

    @ViewBuilder
    private var controlesRonda: some View {
        VStack(spacing: 6) {
            if modelo.relevoPendiente, !esEspectador { Text("Esperando al anfitrión o su relevo").font(.caption) }
            if modelo.rondaInterrumpida == rondaActual.id { Text("Intento interrumpido").font(.caption) }
            if let aviso = modelo.avisoResultado {
                Text(aviso).font(.caption)
            }
            if modelo.resultadoPendiente {
                HStack {
                    Text("Tiempo pendiente de envío").font(.caption)
                    Spacer()
                    Button("Reintentar") { Task { await modelo.reintentarResultado() } }
                        .disabled(modelo.enviandoResultado)
                }
            }
            if modelo.desconectada {
                HStack {
                    Text("Conexión perdida")
                        .font(.caption)
                    Spacer()
                    Button("Reconectar") { Task { await modelo.reconectar() } }
                        .disabled(modelo.conectando)
                        .accessibilityIdentifier("salas-reconectar")
                }
                .frame(minHeight: 44)
            }
            if modelo.sala?.esAnfitrion == true && !rondaActual.jugadores.isEmpty {
                if estiloPlumon {
                    botonSiguienteRonda.buttonStyle(BotonPlumon(color: plumon.azul, semilla: 1735))
                } else if estiloEditorial {
                    botonSiguienteRonda.buttonStyle(EstiloAccionRonda(diseno: diseno))
                } else {
                    botonSiguienteRonda
                        .font(.headline)
                        .foregroundStyle(estiloRetro ? paleta.tinta : (estiloHorizonte ? horizonte.textoSobreAcento : tema.textoSobreAcento))
                        .background {
                            RoundedRectangle(cornerRadius: diseno == .terminal ? 0 : estiloRetro ? 9 : 14)
                                .fill(estiloRetro ? paleta.naranja : (estiloHorizonte ? horizonte.acento : tema.acento))
                        }
                        .buttonStyle(.plain)
                }
            }
        }
        .padding(.bottom, 4)
    }

    private var botonSiguienteRonda: some View {
        Button {
            guard puedeAvanzar else { return }
            if intentosPendientes.isEmpty {
                avanzarRonda(confirmado: false)
            } else {
                confirmarCierre = true
            }
        } label: {
            Text("Siguiente ronda").frame(maxWidth: .infinity, minHeight: 44)
        }
        .disabled(!puedeAvanzar)
        .opacity(puedeAvanzar ? 1 : 0.55)
        .accessibilityIdentifier("salas-siguiente-ronda")
    }

    private func avanzarRonda(confirmado: Bool) {
        Task {
            guard puedeAvanzar else { return }
            let quedanPendientes = !intentosPendientes.isEmpty
            guard confirmado || !quedanPendientes else { return }
            await modelo.iniciarSiguienteRonda(forzar: quedanPendientes, rondaID: ronda.id)
        }
    }

}

private struct EstiloAccionRonda: ButtonStyle {
    let diseno: DisenoApp

    @ViewBuilder
    func makeBody(configuration: Configuration) -> some View {
        if diseno == .plano {
            AccionRondaPlano().makeBody(configuration: configuration)
        } else if diseno == .ticket {
            BotonTicket(tinta: .coral).makeBody(configuration: configuration)
        } else if diseno == .arcade {
            BotonRectangularArcade(acento: .amarillo, relleno: true, alto: 36).makeBody(configuration: configuration)
        } else {
            BotonDiario(tinta: .bermellon, relleno: true, anchoCompleto: true).makeBody(configuration: configuration)
        }
    }
}


private struct AccionRondaPlano: ButtonStyle {
    @Environment(\.temaApp) private var tema
    @Environment(\.isEnabled) private var habilitado

    func makeBody(configuration: Configuration) -> some View {
        let p = tema.paletaPlano
        return PulsacionPlano().makeBody(configuration: configuration)
            .font(FuentePlano.titulo(14)).foregroundStyle(p.sobre(p.cian))
            .frame(minHeight: 44)
            .background(p.cian, in: RoundedRectangle(cornerRadius: 6))
            .opacity(habilitado ? 1 : 0.42)
            .contentShape(Rectangle())
    }
}
