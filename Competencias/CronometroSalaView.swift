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
    @FocusState private var reconectarEnfocado: Bool
    @State private var altoTextoScramble: CGFloat = 88
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.locale) private var locale
    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon
    private var arte = PaletaTorneoOnline()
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
        let resultadoEliminado = jugador?.resultadoEliminado == true
        let guardado = modelo.resultadoGuardado(en: ronda.id)
        _cronometro = StateObject(wrappedValue: CronometroSala(
            scramble: ronda.scramble, categoria: ronda.categoria, inspeccion: ronda.inspeccion,
            puedeParticipar: jugador != nil && !resultadoEliminado,
            resultado: resultadoEliminado ? nil : jugador?.milisegundos ?? guardado.milisegundos,
            penalizacionInspeccionMasDos: jugador?.estado == .terminado
                ? jugador?.penalizacionInspeccionMasDos == true : guardado.penalizacionInspeccionMasDos,
            finalizado: !resultadoEliminado && (jugador?.estado == .terminado || guardado.pendiente),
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
        if modelo.esTorneo {
            if modelo.desconectada || modelo.conectando { return "Reconecta para seguir el torneo." }
            if esperandoAnfitrion { return "Esperando al anfitrión o su relevo" }
            if rondaActual.torneo?.completed.contains(where: { ronda in
                ronda.standings.contains { $0.id == modelo.jugadorLocalID }
            }) == true {
                return "Quedaste eliminado. Puedes seguir el torneo como espectador."
            }
            return "Estás viendo el torneo como espectador."
        }
        if modelo.desconectada || modelo.conectando { return "Reconecta para jugar en la siguiente ronda." }
        if esperandoAnfitrion { return "Esperando al anfitrión o su relevo" }
        return "Esta ronda ya empezó. Jugarás en la siguiente."
    }

    private var vistaActiva: Bool { tocaCronometro || cronometro.timerState.intentoActivo }

    private var estiloEditorial: Bool {
        diseno == .diario || diseno == .arcade || diseno == .ticket || diseno == .plano
    }

    private var margenControlesSobreDock: CGFloat {
        // Compensa el inset de la barra y el borde dibujado del botón.
        let distanciaAlDock: CGFloat = 12
        let espacioIncluido: CGFloat
        switch diseno {
        case .clasico: espacioIncluido = 8
        case .horizonte: espacioIncluido = 0
        case .retro: espacioIncluido = 3
        case .arcade: espacioIncluido = 4
        case .ticket: espacioIncluido = 5
        case .plumon, .terminal, .diario, .plano: espacioIncluido = 6
        }
        return distanciaAlDock - espacioIncluido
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

    @Environment(\.colorScheme) private var esquemaTabla
    @Environment(\.dynamicTypeSize) private var tipoDinamicoTorneo
    @ScaledMetric(relativeTo: .caption) private var altoFilaPuntos: CGFloat = 24
    @ScaledMetric(relativeTo: .body) private var altoFilaCompacta: CGFloat = 52
    @ScaledMetric(relativeTo: .body) private var altoFilaTerminal: CGFloat = 64
    @ScaledMetric(relativeTo: .caption) private var altoFilaConPanel: CGFloat = 56
    @ScaledMetric(relativeTo: .caption) private var altoEncabezadoTabla: CGFloat = 19

    private var filasVisibles: CGFloat { CGFloat(min(3, max(1, participantesOrdenados.count))) }

    private func altoLista(fila: CGFloat) -> CGFloat {
        filasVisibles * fila + (filasVisibles - 1) * 4
    }

    var body: some View {
        VStack(spacing: 0) {
            if !vistaActiva {
                encabezado
                progresoRonda
                if rondaActual.torneo != nil {
                    estadoTorneo.padding(.bottom, 6)
                } else if estiloEditorial {
                    clasificacionEditorial.padding(.bottom, 6)
                } else if diseno == .terminal {
                    clasificacionTerminal.padding(.bottom, 8)
                } else {
                    clasificacion.padding(.bottom, 6)
                }
                if mostrarScramble && rondaActual.torneo?.finished != true { mezcla }
            }
            if rondaActual.torneo?.finished == true {
                Spacer()
                Label("Torneo finalizado", systemImage: "trophy.fill")
                    .font(.headline)
                    .accessibilityIdentifier("torneo-finalizado")
                Spacer()
            } else if esEspectador {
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
            }
        }
        .fullScreenCover(isPresented: $confirmarCierre) {
            let titulo = modelo.esTorneo ? Text("Cerrar intento") : intentosPendientes.count == 1
                ? Text("Cerrar ronda con 1 intento pendiente")
                : Text("Cerrar ronda con \(intentosPendientes.count) intentos pendientes")
            PanelDialogoSala(diseno: diseno, titulo: titulo, cancelar: { confirmarCierre = false }) {
                Text("Los intentos pendientes se registrarán como DNF.").font(.subheadline)
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(intentosPendientes) { jugador in
                        Text(modelo.nombreVisible(jugador.nombre, id: jugador.id))
                    }
                }
                .font(.subheadline)
                AccionesDialogoSala(diseno: diseno, botonCancelar: "Esperar", botonConfirmar: modelo.esTorneo ? "Registrar DNF" : "Cerrar ronda",
                                   cancelar: { confirmarCierre = false }) {
                    confirmarCierre = false
                    avanzarRonda(confirmado: true)
                }
            }
            .presentationBackground(.clear)
        }
    }

    private var clasificacionEditorial: some View {
        let paleta = tema.paletaArcade
        let ticket = tema.paletaTicket
        let papel = tema.paletaDiario
        let oscuro = tema.colorScheme == .dark
        let puntos: Color = tema.esDiario
            ? (oscuro ? papel.acento(.ocre) : Color(red: 0x7A / 255, green: 0x4A / 255, blue: 0x00 / 255))
            : tema.esPlano ? (oscuro ? tema.paletaPlano.amarillo : Color(red: 0x9A / 255, green: 0x53 / 255, blue: 0x00 / 255))
            : tema.esTicket ? (oscuro ? ticket.tinta(.oro) : Color(red: 0x9A / 255, green: 0x5A / 255, blue: 0x00 / 255))
            : (oscuro ? paleta.tinta(.amarillo) : Color(red: 0xA6 / 255, green: 0x46 / 255, blue: 0x00 / 255))
        let media = tema.esDiario ? papel.acento(.cobalto) : tema.esPlano ? tema.paletaPlano.cian : tema.esTicket ? ticket.tinta(.indigo) : paleta.tinta(.cian)
        let colorEstado = tema.esDiario ? papel.secundario : tema.texto.opacity(0.78)
        let fuenteFila = tema.esDiario ? FuenteDiario.negrita.font(13) : TerminalFuente.negrita.font(12)
        let fuentePuntos = tema.esDiario ? FuenteDiario.negrita.font(13) : TerminalFuente.negrita.font(12)
        let titulo = tema.esDiario ? FuenteDiario.negrita.font(11) : tema.esPlano ? FuentePlano.titulo(11) : tema.esTicket ? FuenteTicket.titulo(11) : FuenteArcade.pixel(9.5)
        let anchoUltimo: CGFloat = tema.esDiario ? 48 : 52
        let colorRegla = tema.esDiario ? papel.regla : tema.linea.opacity(0.4)
        let margen: CGFloat = tema.esArcade ? 12 : 8
        let jugadores = participantesOrdenados
        let fondoPuntos: Color = {
            if tema.esDiario { return oscuro ? papel.superficie : papel.suave(.ocre) }
            if tema.esPlano { return oscuro ? tema.paletaPlano.superficie : Color(red: 0xFE / 255, green: 0xF3 / 255, blue: 0xD6 / 255) }
            if tema.esTicket { return oscuro ? ticket.superficie : ticket.suave(.oro) }
            return oscuro ? paleta.superficie : paleta.suave(.amarillo)
        }()
        let fondoJugador: Color = {
            if tema.esDiario { return oscuro ? papel.superficie : papel.suave(.cobalto) }
            if tema.esPlano { return oscuro ? tema.paletaPlano.superficie : Color(red: 0xE1 / 255, green: 0xEF / 255, blue: 0xFB / 255) }
            if tema.esTicket { return oscuro ? ticket.superficie : ticket.suave(.indigo) }
            return oscuro ? paleta.superficie : paleta.suave(.azul)
        }()
        return VStack(spacing: 5) {
            HStack(alignment: .top, spacing: 9) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Puntos").textCase(.uppercase).font(tema.esArcade ? FuenteArcade.pixel(10) : titulo).tracking(1)
                        .foregroundStyle(tema.esDiario ? (oscuro ? papel.acento(.ocre) : Color(red: 0x7A / 255, green: 0x4A / 255, blue: 0x00 / 255)) : puntos)
                        .frame(height: altoEncabezadoTabla)
                    divisorCabeceraEditorial(colorRegla: colorRegla)
                    listaPuntos(alto: altoLista(fila: altoFilaCompacta), color: puntos, fuente: fuentePuntos)
                }
                .padding(margen)
                .frame(maxWidth: tema.esDiario ? 105 : 115, alignment: .leading)
                .background {
                    if oscuro {
                        if tema.esDiario {
                            RoundedRectangle(cornerRadius: 8).fill(fondoPuntos)
                                .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(papel.acento(.ocre).opacity(0.72), lineWidth: 1.4) }
                        } else if tema.esTicket {
                            Color.clear.marcoTicket(ticket, corte: .recibo(doble: true), fondo: fondoPuntos, borde: ticket.tinta(.oro).opacity(0.72), radio: 14)
                        } else if tema.esPlano {
                            Color.clear.placaPlano(tema.paletaPlano, fondo: fondoPuntos, borde: tema.paletaPlano.amarillo.opacity(0.78))
                        } else {
                            Color.clear.marcoArcade(paleta, fondo: fondoPuntos, borde: paleta.tinta(.amarillo), paso: 4, doble: false, sombra: CGSize(width: 2, height: 4))
                        }
                    } else {
                        Color.clear.panelDiarioOArcade(tema, profundo: true, fondo: fondoPuntos)
                    }
                }
                VStack(spacing: 0) {
                    HStack(spacing: 8) {
                        Text("Jugador").frame(maxWidth: .infinity, alignment: .leading)
                        Text("Último").lineLimit(1).minimumScaleFactor(0.7).frame(width: anchoUltimo, alignment: .trailing)
                        Text("Media").lineLimit(1).minimumScaleFactor(0.7).frame(width: 45, alignment: .trailing)
                    }
                    .font(titulo).textCase(.uppercase)
                    .foregroundStyle(tema.esDiario ? papel.texto : media)
                    .frame(height: altoEncabezadoTabla)
                    divisorCabeceraEditorial(colorRegla: colorRegla)
                    ScrollView {
                        LazyVStack(spacing: 4) {
                            ForEach(Array(jugadores.enumerated()), id: \.element.id) { indice, jugador in
                                VStack(alignment: .leading, spacing: 3) {
                                    HStack(spacing: 8) {
                                        VStack(alignment: .leading, spacing: 3) {
                                            HStack(alignment: .firstTextBaseline, spacing: 3) {
                                                Text("\(indice + 1).").fixedSize()
                                                Text(modelo.nombreVisible(jugador.nombre, id: jugador.id))
                                                    .lineLimit(1)
                                                    .truncationMode(.middle)
                                                    .fixedSize(horizontal: false, vertical: true)
                                            }
                                            if diseno != .ticket {
                                                estadoConSolves(jugador).foregroundStyle(colorEstado)
                                            }
                                        }
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        let colorDnfEditorial: Color = tema.esDiario ? papel.acento(.bermellon)
                                            : tema.esPlano ? tema.paletaPlano.coral
                                            : tema.esTicket ? ticket.tinta(.coral)
                                            : paleta.tinta(.rojo)
                                        Text(jugador.ultimoEsDNF ? "DNF" : tiempo(jugador.ultimoEnMilisegundos))
                                            .lineLimit(1).minimumScaleFactor(0.65)
                                            .foregroundStyle(jugador.ultimoEsDNF ? colorDnfEditorial : texto)
                                            .frame(width: anchoUltimo, alignment: .trailing)
                                        Text(tiempo(jugador.mediaEnMilisegundos)).foregroundStyle(media)
                                            .lineLimit(1).minimumScaleFactor(0.65)
                                            .frame(width: 45, alignment: .trailing)
                                    }
                                    if diseno == .ticket {
                                        estadoConSolves(jugador).foregroundStyle(colorEstado)
                                    }
                                }
                                .font(fuenteFila)
                                .frame(height: altoFilaCompacta)
                                .overlay(alignment: .top) {
                                    if indice > 0 {
                                        Rectangle().fill(colorRegla).frame(height: 0.7).offset(y: -2)
                                            .accessibilityHidden(true)
                                    }
                                }
                                .accessibilityElement(children: .combine)
                                .accessibilityIdentifier("salas-jugador-\(jugador.id)")
                            }
                        }
                    }
                    .scrollBounceBehavior(.basedOnSize)
                    .frame(height: altoLista(fila: altoFilaCompacta))
                }
                .padding(margen)
                .background {
                    if oscuro {
                        if tema.esDiario {
                            RoundedRectangle(cornerRadius: 8).fill(fondoJugador)
                                .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(papel.acento(.cobalto).opacity(0.72), lineWidth: 1.4) }
                        } else if tema.esTicket {
                            Color.clear.marcoTicket(ticket, corte: .recibo(doble: true), fondo: fondoJugador, borde: ticket.tinta(.indigo).opacity(0.72), radio: 14)
                        } else if tema.esPlano {
                            Color.clear.placaPlano(tema.paletaPlano, fondo: fondoJugador, borde: tema.paletaPlano.cian.opacity(0.78))
                        } else {
                            Color.clear.marcoArcade(paleta, fondo: fondoJugador, borde: paleta.tinta(.azul), paso: 4, doble: false, sombra: CGSize(width: 2, height: 4))
                        }
                    } else {
                        Color.clear.panelDiarioOArcade(tema, profundo: true, fondo: fondoJugador)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func divisorCabeceraEditorial(colorRegla: Color) -> some View {
        if tema.esTicket {
            Canvas { ctx, size in
                var path = Path()
                path.move(to: CGPoint(x: 0, y: size.height / 2))
                path.addLine(to: CGPoint(x: size.width, y: size.height / 2))
                ctx.stroke(path, with: .color(tema.paletaTicket.borde.opacity(0.45)), style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
            }
            .frame(height: 1)
            .accessibilityHidden(true)
        } else if tema.esPlano {
            Rectangle().fill(tema.paletaPlano.borde.opacity(0.55)).frame(height: 0.8).accessibilityHidden(true)
        } else {
            Rectangle().fill(colorRegla).frame(height: 0.7).accessibilityHidden(true)
        }
    }

    private var clasificacionTerminal: some View {
        let paleta = tema.paletaTerminal
        let anchoUltimo: CGFloat = 50
        let anchoMedia: CGFloat = 43
        let fondoPuntos = paleta.oscura ? paleta.superficie : Color(red: 0xFA / 255, green: 0xF2 / 255, blue: 0xDF / 255)
        let fondoJugador = paleta.oscura ? paleta.superficie : Color(red: 0xEB / 255, green: 0xF1 / 255, blue: 0xFC / 255)
        let colorPuntos = paleta.oscura ? paleta.oro : Color(red: 0x8A / 255, green: 0x5E / 255, blue: 0x00 / 255)
        return HStack(alignment: .top, spacing: 8) {
            VStack(alignment: .leading, spacing: 0) {
                Text("Puntos")
                    .font(TerminalFuente.negrita.font(11))
                    .foregroundStyle(colorPuntos)
                    .accessibilityIdentifier("salas-top-puntos")
                    .frame(height: altoEncabezadoTabla, alignment: .center)
                Rectangle().fill(paleta.oro.opacity(paleta.oscura ? 0.68 : 0.48)).frame(height: 1).accessibilityHidden(true)
                listaPuntos(alto: altoLista(fila: altoFilaTerminal), color: colorPuntos, fuente: TerminalFuente.media.font(11.5))
            }
            .padding(.horizontal, 7)
            .padding(.vertical, 6)
            .frame(width: 98, alignment: .leading)
            .background(fondoPuntos)
            .overlay { Rectangle().strokeBorder(paleta.oro.opacity(paleta.oscura ? 0.68 : 0.48), lineWidth: 1) }
            VStack(spacing: 0) {
                HStack(spacing: 4) {
                    Text("Jugador").frame(maxWidth: .infinity, alignment: .leading)
                    Text("Último").lineLimit(1).minimumScaleFactor(0.65)
                        .frame(width: anchoUltimo, alignment: .trailing)
                    Text("Media").lineLimit(1).minimumScaleFactor(0.65)
                        .frame(width: anchoMedia, alignment: .trailing)
                }
                .font(TerminalFuente.negrita.font(11))
                .foregroundStyle(paleta.secundario)
                .frame(height: altoEncabezadoTabla, alignment: .center)
                Rectangle().fill(paleta.borde).frame(height: 1).accessibilityHidden(true)
                ScrollView {
                    LazyVStack(spacing: 4) {
                        ForEach(Array(participantesOrdenados.enumerated()), id: \.element.id) { indice, jugador in
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 4) {
                                    HStack(alignment: .firstTextBaseline, spacing: 3) {
                                        Text("\(indice + 1).").foregroundStyle(paleta.secundario)
                                            .fixedSize()
                                        Text(modelo.nombreVisible(jugador.nombre, id: jugador.id))
                                            .lineLimit(1)
                                            .truncationMode(.middle)
                                            .fixedSize(horizontal: false, vertical: true)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    Text(jugador.ultimoEsDNF ? "DNF" : tiempo(jugador.ultimoEnMilisegundos))
                                        .foregroundStyle(jugador.ultimoEsDNF ? paleta.rojo : paleta.texto)
                                        .lineLimit(1).minimumScaleFactor(0.65)
                                        .frame(width: anchoUltimo, alignment: .trailing)
                                    Text(tiempo(jugador.mediaEnMilisegundos))
                                        .lineLimit(1).minimumScaleFactor(0.65)
                                        .frame(width: anchoMedia, alignment: .trailing)
                                }
                                HStack(spacing: 5) {
                                    estadoConSolves(jugador)
                                }
                                .foregroundStyle(paleta.secundario)
                            }
                            .font(TerminalFuente.seminegrita.font(11))
                            .padding(.vertical, 5)
                            .frame(height: altoFilaTerminal)
                            .overlay(alignment: .top) {
                                if indice > 0 {
                                    Rectangle().fill(paleta.borde.opacity(0.65)).frame(height: 0.6).offset(y: -2).accessibilityHidden(true)
                                }
                            }
                            .accessibilityElement(children: .combine)
                        }
                    }
                }
                .scrollBounceBehavior(.basedOnSize)
                .frame(height: altoLista(fila: altoFilaTerminal))
            }
            .padding(.horizontal, 7)
            .padding(.vertical, 6)
            .background(fondoJugador)
            .overlay { Rectangle().strokeBorder(paleta.oscura ? paleta.azul.opacity(0.65) : paleta.borde, lineWidth: 1) }
        }
    }

    private var encabezado: some View {
        HStack(spacing: 8) {
            Text(rondaActual.categoria)
                .font(fuenteEncabezado)
                .lineLimit(1)
                .minimumScaleFactor(0.65)
                .accessibilityAddTraits(.isHeader)
            numeroRonda
                .fixedSize()
                .accessibilityLabel("Solve \(rondaActual.torneo?.attempt ?? rondaActual.numero)")
                .accessibilityIdentifier("salas-numero-ronda")
            Spacer(minLength: 4)
            cerrarRonda
                .accessibilityIdentifier("salas-salir")
        }
        .padding(.vertical, 8)
    }

    private var fuenteEncabezado: Font {
        switch diseno {
        case .arcade: FuenteArcade.pixel(18)
        case .diario: FuenteDiario.negrita.font(24)
        case .ticket: FuenteTicket.titulo(26)
        case .plano: FuentePlano.titulo(24)
        case .terminal: TerminalFuente.negrita.font(22)
        case .horizonte: HorizonteTipografia.titulo(.title2, peso: .bold)
        case .plumon: PlumonTipografia.titulo(.title2, peso: .bold)
        default: .title2.bold()
        }
    }

    @ViewBuilder
    private var numeroRonda: some View {
        let etiqueta = Text("S\(rondaActual.torneo?.attempt ?? rondaActual.numero)")
        switch diseno {
        case .arcade: EtiquetaArcade(titulo: etiqueta, tinta: .amarillo)
        case .diario:
            let papel = tema.paletaDiario
            etiqueta.font(TerminalFuente.negrita.font(12))
                .foregroundStyle(papel.sobre(.bermellon))
                .frame(minWidth: 30, minHeight: 30)
                .background(papel.acento(.bermellon), in: RoundedRectangle(cornerRadius: 5))
        case .ticket:
            etiqueta.font(FuenteTicket.titulo(15))
                .foregroundStyle(tema.paletaTicket.sobre(.indigo)).padding(8)
                .marcoTicket(tema.paletaTicket, corte: .esquinas, fondo: tema.paletaTicket.tinta(.indigo), radio: 6)
        case .plano: EtiquetaPlano(titulo: "S\(rondaActual.torneo?.attempt ?? rondaActual.numero)", color: tema.paletaPlano.amarillo, fondoSolido: true)
        case .terminal:
            etiqueta.font(TerminalFuente.negrita.font(12))
                .padding(.horizontal, 8).padding(.vertical, 5).panelTerminal(tema.paletaTerminal)
        case .retro:
            etiqueta.font(.caption.monospaced().bold()).foregroundStyle(paleta.tinta)
                .padding(.horizontal, 8).padding(.vertical, 5).cajaRetro(paleta.lavanda, radio: 9, desplazamiento: 1)
        case .plumon:
            etiqueta.font(PlumonTipografia.cifra(.caption, peso: .bold)).foregroundStyle(plumon.azul)
                .padding(.horizontal, 8).padding(.vertical, 5)
                .marcoPlumon(color: plumon.azul, semilla: 1702, grosor: 1.8, radio: 10)
        default:
            let colores = PaletaSalaClasica(tema: tema)
            etiqueta.font(.caption.monospacedDigit().bold())
                .foregroundStyle(modelo.esTorneo ? colores.tintaAcento : tema.texto)
                .padding(.horizontal, 9).padding(.vertical, 5)
                .background(tema.estilo(.resumen).superficie, in: Capsule())
                .overlay { Capsule().strokeBorder(colores.borde, lineWidth: 1) }
        }
    }

    @ViewBuilder
    private var cerrarRonda: some View {
        switch diseno {
        case .arcade: ArcadePulsador(titulo: "Salir de la sala", icono: "xmark", tinta: .rojo, accion: salir)
        case .diario: SelloDiario(titulo: "Salir de la sala", icono: "xmark", tinta: .bermellon, rellenoPapel: true, neutral: true, accion: salir)
        case .ticket: BotonIconoTicket(titulo: "Salir de la sala", icono: "xmark", accion: salir)
        case .plano: HerramientaPlano(titulo: "Salir de la sala", icono: "xmark", color: tema.paletaPlano.coral, fondoSolido: true, accion: salir)
        case .terminal:
            Button(action: salir) {
                GlifoTerminal(sistema: "xmark", tamano: 18)
                    .foregroundStyle(tema.paletaTerminal.texto)
                    .frame(width: 44, height: 44)
                    .background(tema.paletaTerminal.superficie)
                    .overlay { Rectangle().strokeBorder(tema.paletaTerminal.borde, lineWidth: 1) }
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Salir de la sala")
        case .retro: IconoBotonRetro(titulo: "Salir de la sala", icono: "xmark", relleno: paleta.amarillo, accion: salir)
        case .plumon: IconoBotonPlumon(titulo: "Salir de la sala", icono: "xmark", colorAcento: plumon.tinta, semilla: 1701, accion: salir)
        case .horizonte where horizonte.oscura:
            Button(action: salir) {
                Image(systemName: "xmark")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(horizonte.acento)
                    .frame(width: 44, height: 44)
                    .background(horizonte.superficieSolida.opacity(0.92), in: Circle())
                    .overlay { Circle().strokeBorder(horizonte.acento.opacity(0.45), lineWidth: 1) }
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Salir de la sala")
        default:
            Button(action: salir) {
                Image(systemName: "xmark")
                    .font(.body.weight(.semibold))
                    .frame(minWidth: 24, minHeight: 24)
            }
            .buttonSalaNativo()
            .buttonBorderShape(.circle)
            .accessibilityLabel("Salir de la sala")
        }
    }

    @ViewBuilder
    private var estadoTorneo: some View {
        if let torneo = rondaActual.torneo {
            let colores = PaletaSalaClasica(tema: tema)
            let secundario = estiloRetro ? paleta.secundario : colores.secundario
            PanelTorneoOnline(diseno: diseno) {
                if diseno.arteTorneoOnline {
                    let layout = tipoDinamicoTorneo >= .xxxLarge ? AnyLayout(VStackLayout(spacing: 8)) : AnyLayout(HStackLayout(spacing: 12))
                    layout {
                        DatoTematicoTorneo(titulo: "Intento", icono: "stopwatch", color: arte.amarillo) {
                            Text("\(torneo.attempt)/\(torneo.attemptCount)")
                        }
                        if let corte = torneo.cuts.indices.contains(torneo.stage - 1) ? torneo.cuts[torneo.stage - 1] : nil {
                            DatoTematicoTorneo(titulo: "Clasifican", icono: "arrow.up.right", color: arte.menta) {
                                Text("\(corte)")
                            }
                        }
                    }
                } else {
                    LabeledContent {
                        Text("\(torneo.attempt)/\(torneo.attemptCount)").monospacedDigit()
                    } label: {
                        Label("Intento", systemImage: "stopwatch")
                    }
                    if torneo.cuts.indices.contains(torneo.stage - 1) {
                        LabeledContent {
                            Text("\(torneo.cuts[torneo.stage - 1])").monospacedDigit()
                        } label: {
                            Label("Clasifican", systemImage: "arrow.up.right")
                        }
                    }
                }
                if !torneo.finished {
                    Divider().overlay(estiloRetro ? paleta.linea.opacity(0.45) : colores.borde)
                    ScrollView {
                        VStack(spacing: 6) {
                            ForEach(rondaActual.jugadores) { jugador in
                                LabeledContent {
                                    if diseno.arteTorneoOnline {
                                        let color: Color = switch jugador.estado {
                                        case .listo: arte.lavanda
                                        case .inspeccionando: arte.amarillo
                                        case .resolviendo: arte.naranja
                                        case .terminado: jugador.milisegundos == nil ? arte.coral : arte.menta
                                        }
                                        SelloTorneo(color: color) { Text(estadoTorneoJugador(jugador)) }
                                    } else if jugador.estado == .terminado {
                                        Label(estadoTorneoJugador(jugador),
                                              systemImage: jugador.milisegundos == nil ? "xmark.circle" : "checkmark.circle")
                                            .foregroundStyle(jugador.milisegundos == nil ? (estiloRetro ? arte.coral : colores.peligro) : secundario)
                                    } else {
                                        Text(estadoTorneoJugador(jugador)).foregroundStyle(secundario)
                                    }
                                } label: {
                                    Text(modelo.nombreVisible(jugador.nombre, id: jugador.id))
                                        .lineLimit(1).truncationMode(.middle)
                                }
                            }
                        }
                    }
                    .scrollBounceBehavior(.basedOnSize)
                    .frame(maxHeight: diseno.arteTorneoOnline ? 92 : 78)
                }
            }
            .font(.subheadline)
            .accessibilityIdentifier("torneo-estado-ronda")
        }
    }

    private func estadoTorneoJugador(_ jugador: JugadorRonda) -> LocalizedStringKey {
        switch jugador.estado {
        case .listo: "Listo"
        case .inspeccionando: "Inspeccionando"
        case .resolviendo: "Resolviendo"
        case .terminado: jugador.milisegundos == nil ? "DNF" : "Terminado"
        }
    }

    private var progresoRonda: some View {
        HStack(spacing: 8) {
            Text(rondaActual.torneo.map { $0.tituloRonda($0.stage) } ?? "Ronda actual")
                .font(fuenteProgreso)
                .textCase(diseno == .terminal ? .uppercase : nil)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("salas-clasificacion")
            Spacer(minLength: 4)
            let todos = terminados > 0 && terminados == rondaActual.jugadores.count
            let avance = Text("\(terminados) de \(rondaActual.jugadores.count) terminaron")
                .font(diseno == .terminal ? TerminalFuente.negrita.font(11) : .caption.bold())
                .multilineTextAlignment(.trailing)
                .lineLimit(2)
                .padding(.horizontal, 7).padding(.vertical, 5)
            Group {
                switch diseno {
                case .arcade:
                    avance.foregroundStyle(tema.paletaArcade.tinta(todos ? .verde : .cian))
                        .marcoArcade(tema.paletaArcade, paso: 2, doble: false)
                case .plano:
                    let p = tema.paletaPlano
                    let tinta = todos ? p.esmeralda : p.cian
                    avance.foregroundStyle(tinta)
                        .placaPlano(p, fondo: p.oscura ? p.profunda : p.superficie, borde: tinta, corte: 5, grosor: 1.6)
                case .retro:
                    avance.foregroundStyle(paleta.tinta).cajaRetro(paleta.lima, relieve: false, radio: 20)
                case .diario:
                    avance.foregroundStyle(todos ? tema.paletaDiario.acento(.esmeralda) : tema.paletaDiario.secundario)
                case .terminal:
                    avance.foregroundStyle(todos ? tema.paletaTerminal.verde : tema.paletaTerminal.azul)
                case .plumon:
                    avance.foregroundStyle(todos ? plumon.verde : plumon.azul)
                        .marcoPlumon(color: todos ? plumon.verde : plumon.azul, semilla: 1706, grosor: 1.7, radio: 10)
                case .horizonte:
                    let color = todos ? horizonte.positivo : horizonte.acento
                    avance.foregroundStyle(color)
                        .background {
                            Capsule().fill(horizonte.superficie)
                                .overlay { Capsule().fill(color.opacity(0.13)) }
                        }
                case .ticket:
                    let ticket = tema.paletaTicket
                    let tinta: PaletaTicket.Tinta = todos ? .teal : .indigo
                    avance.foregroundStyle(ticket.tinta(tinta))
                        .background(ticket.suave(tinta), in: Capsule())
                        .overlay { Capsule().strokeBorder(ticket.tinta(tinta).opacity(0.45), lineWidth: 1) }
                default:
                    let colores = PaletaSalaClasica(tema: tema)
                    let verde = tema.colorScheme == .dark ? Color(red: 0.42, green: 0.85, blue: 0.58) : Color(red: 0.08, green: 0.49, blue: 0.28)
                    let color = todos ? verde : colores.tintaAcento
                    avance.foregroundStyle(color).background(color.opacity(0.13), in: Capsule())
                }
            }
            .accessibilityIdentifier("salas-progreso-ronda")
        }
        .padding(.bottom, 8)
    }

    private var fuenteProgreso: Font {
        switch diseno {
        case .arcade: FuenteArcade.pixel(11)
        case .diario: FuenteDiario.negrita.font(16)
        case .ticket: FuenteTicket.titulo(18)
        case .plano: FuentePlano.titulo(16)
        case .terminal: TerminalFuente.negrita.font(11)
        case .horizonte: HorizonteTipografia.titulo(.headline, peso: .bold)
        case .plumon: PlumonTipografia.titulo(.headline, peso: .bold)
        default: .headline
        }
    }

    private var clasificacion: some View {
        let oscuro = tema.colorScheme == .dark
        let fondoPuntos: Color = estiloRetro
            ? (paleta.oscura ? paleta.papel : Color(red: 0xFF / 255, green: 0xF0 / 255, blue: 0xBA / 255))
            : estiloHorizonte
            ? (horizonte.oscura ? horizonte.superficieSolida.opacity(0.90) : Color(red: 0xFC / 255, green: 0xE7 / 255, blue: 0xD6 / 255).opacity(0.92))
            : estiloPlumon
            ? (plumon.oscura ? plumon.fondo : Color(red: 0xFF / 255, green: 0xF4 / 255, blue: 0xB8 / 255))
            : PaletaSalaClasica(tema: tema).realce
        let fondoJugador: Color = estiloRetro
            ? (paleta.oscura ? paleta.papel : Color(red: 0xEA / 255, green: 0xE4 / 255, blue: 0xFF / 255))
            : estiloHorizonte
            ? (horizonte.oscura ? horizonte.superficieSolida.opacity(0.90) : Color(red: 0xEF / 255, green: 0xE6 / 255, blue: 0xF8 / 255).opacity(0.92))
            : estiloPlumon
            ? (plumon.oscura ? plumon.fondo : Color(red: 0xE6 / 255, green: 0xF9 / 255, blue: 0xED / 255))
            : PaletaSalaClasica(tema: tema).panel
        let separadorFila: Color = estiloRetro
            ? (paleta.oscura ? paleta.lavanda.opacity(0.28) : paleta.linea.opacity(0.25))
            : estiloHorizonte
            ? (horizonte.oscura ? horizonte.cielo.opacity(0.2) : horizonte.borde.opacity(0.45))
            : diseno == .clasico
            ? tema.linea.opacity(oscuro ? 0.55 : 0.35)
            : (oscuro ? Color.white.opacity(0.16) : tema.linea.opacity(0.28))
        return HStack(alignment: .top, spacing: 8) {
            topPuntos
                .padding(.horizontal, 7)
                .padding(.vertical, 6)
                .frame(width: 96, alignment: .leading)
                .modifier(MarcoTarjetaSala(diseno: diseno, fondo: fondoPuntos, esPuntos: true, semillaPlumon: 1708, tema: tema, paleta: paleta, horizonte: horizonte, plumon: plumon))
            VStack(spacing: 0) {
                HStack(spacing: 3) {
                    Text("Jugador")
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text("Último").frame(width: 50, alignment: .trailing)
                    Text("Media").frame(width: 43, alignment: .trailing)
                }
                .font(estiloPlumon ? PlumonTipografia.etiqueta(.caption, peso: .bold) : .system(size: 11, weight: .bold))
                .foregroundStyle(estiloRetro ? (paleta.oscura ? paleta.lavanda : paleta.secundario) : estiloHorizonte ? horizonte.acento : (estiloPlumon ? plumon.verde : texto.opacity(0.68)))
                .frame(height: altoEncabezadoTabla, alignment: .center)
                divisorCabeceraSala(semilla: 1712, color: separadorFila)
                ScrollView {
                    LazyVStack(spacing: 4) {
                        ForEach(Array(participantesOrdenados.enumerated()), id: \.element.id) { indice, jugador in
                            fila(jugador, posicion: indice + 1)
                                .overlay(alignment: .top) {
                                    if indice > 0 {
                                        if estiloPlumon {
                                            PlumonDivisorTrazo(semilla: semillaPlumonEstable(jugador.id, salto: 23), grosor: 1.2, corto: false)
                                                .frame(height: 4).offset(y: -4).allowsHitTesting(false)
                                        } else {
                                            Rectangle().fill(separadorFila).frame(height: 0.6).offset(y: -2).accessibilityHidden(true)
                                        }
                                    }
                                }
                        }
                    }
                }
                .scrollBounceBehavior(.basedOnSize)
                .frame(height: altoLista(fila: altoFilaConPanel))
            }
            .padding(.horizontal, 7)
            .padding(.vertical, 6)
            .modifier(MarcoTarjetaSala(diseno: diseno, fondo: fondoJugador, esPuntos: false, semillaPlumon: 1711, tema: tema, paleta: paleta, horizonte: horizonte, plumon: plumon))
        }
        .padding(.horizontal, 2)
        .padding(.top, 4)
        .padding(.bottom, estiloRetro ? 3 : 2)
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }

    @ViewBuilder
    private func divisorCabeceraSala(semilla: Int, color: Color) -> some View {
        if estiloPlumon {
            PlumonDivisorTrazo(semilla: semilla, grosor: 1.2, corto: false)
                .frame(height: 3)
                .accessibilityHidden(true)
        } else {
            Rectangle().fill(color).frame(height: estiloRetro ? 1 : 0.7).accessibilityHidden(true)
        }
    }

    private var topPuntos: some View {
        let colorScore: Color = estiloRetro
            ? (paleta.oscura ? paleta.amarillo : paleta.tinta)
            : estiloHorizonte ? (horizonte.oscura ? horizonte.dorado : Color(red: 0x8C / 255, green: 0x41 / 255, blue: 0x00 / 255))
            : estiloPlumon ? (plumon.oscura ? plumon.amarillo : plumon.tinta)
            : texto
        let colorDivisor: Color = estiloRetro
            ? (paleta.oscura ? paleta.amarillo.opacity(0.35) : paleta.linea.opacity(0.3))
            : estiloHorizonte
            ? (horizonte.oscura ? horizonte.dorado.opacity(0.28) : Color(red: 0xD9 / 255, green: 0xA7 / 255, blue: 0x88 / 255).opacity(0.55))
            : diseno == .clasico
            ? tema.linea.opacity(tema.colorScheme == .dark ? 0.55 : 0.35)
            : (tema.colorScheme == .dark ? Color.white.opacity(0.16) : tema.linea.opacity(0.28))
        return VStack(alignment: .leading, spacing: 0) {
            Text("Puntos")
                .font(estiloPlumon ? PlumonTipografia.etiqueta(.caption, peso: .bold) : .caption.weight(.bold))
                .foregroundStyle(estiloRetro ? (paleta.oscura ? paleta.amarillo : paleta.secundario) : estiloHorizonte ? colorScore : (estiloPlumon ? colorScore : texto.opacity(0.68)))
                .accessibilityIdentifier("salas-top-puntos")
                .frame(height: altoEncabezadoTabla, alignment: .center)
            divisorCabeceraSala(semilla: 1707, color: colorDivisor)
            listaPuntos(alto: altoLista(fila: altoFilaConPanel), color: colorScore)
        }
    }

    private func listaPuntos(alto: CGFloat, color: Color, fuente: Font = .system(size: 12, weight: .semibold)) -> some View {
        let jugadores = rondaActual.jugadoresPorPuntos
        let separador = diseno == .clasico
            ? tema.linea.opacity(esquemaTabla == .dark ? 0.60 : 0.45)
            : (esquemaTabla == .dark ? Color.white.opacity(0.28) : Color.gray.opacity(0.45))
        let filasCompletas = max(1, Int(alto / altoFilaPuntos))
        return ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(Array(jugadores.enumerated()), id: \.element.id) { indice, jugador in
                    HStack(spacing: 4) {
                        Text(modelo.nombreVisible(jugador.nombre, id: jugador.id))
                            .lineLimit(1)
                            .truncationMode(.middle)
                        Spacer(minLength: 0)
                        Text("\(jugador.puntos)")
                            .fontWeight(.bold)
                            .monospacedDigit()
                            .foregroundStyle(estiloPlumon && jugador.puntos > 0 && jugador.puntos == jugadores.first?.puntos
                                             ? plumon.azul : color)
                            .fixedSize()
                    }
                    .font(fuente)
                    .frame(height: altoFilaPuntos)
                    .overlay(alignment: .top) {
                        if indice > 0 {
                            Rectangle().fill(separador).frame(height: 0.5).accessibilityHidden(true)
                        }
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("salas-puntos-jugador-\(jugador.id)")
                }
            }
            .animarMovimiento(.estructura, valor: jugadores.map(\.id), habilitado: diseno != .clasico && !vistaActiva)
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(height: CGFloat(filasCompletas) * altoFilaPuntos)
        .frame(height: alto, alignment: .top)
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
                Text(modelo.nombreVisible(jugador.nombre, id: jugador.id))
                    .font(.system(size: 12, weight: .bold))
                    .lineLimit(1)
                    .truncationMode(.middle)
                estadoConSolves(jugador)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(estiloRetro ? paleta.secundario : (estiloPlumon ? colorEstadoPlumon(jugador.estado) : texto.opacity(0.65)))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: 2) {
                let colorDnf: Color = estiloPlumon ? plumon.rojo
                    : estiloRetro ? (paleta.oscura ? Color(red: 0xFF / 255, green: 0x8A / 255, blue: 0x7A / 255) : Color(red: 0xB5 / 255, green: 0x2D / 255, blue: 0x18 / 255))
                    : estiloHorizonte ? horizonte.peligro
                    : PaletaSalaClasica(tema: tema).peligro
                Text(jugador.ultimoEsDNF ? "DNF" : tiempo(jugador.ultimoEnMilisegundos))
                    .foregroundStyle(jugador.ultimoEsDNF ? colorDnf : (estiloPlumon ? plumon.tinta : texto))
                    .lineLimit(1).minimumScaleFactor(0.6)
            }
            .font(.system(size: 12, weight: .semibold, design: .monospaced))
            .frame(width: 50, alignment: .trailing)
            Text(tiempo(jugador.mediaEnMilisegundos))
                .font(.system(size: 12, weight: .heavy, design: .monospaced))
                .lineLimit(1).minimumScaleFactor(0.6)
                .foregroundStyle(estiloRetro ? texto : (estiloHorizonte ? horizonte.acento : (estiloPlumon ? (jugador.mediaEnMilisegundos == nil ? plumon.terciario : plumon.azul) : diseno == .clasico ? PaletaSalaClasica(tema: tema).tintaAcento : tema.acento)))
                .frame(width: 43, alignment: .trailing)
        }
        .padding(.vertical, estiloPlumon ? 4 : 5)
        .frame(height: altoFilaConPanel)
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
        milisegundos.map { FormatoVisualTiempo.compacto.aplicar(String(formatoTiempo(Double($0) / 1000).dropLast())) } ?? "—"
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

    private func estadoConSolves(_ jugador: JugadorRonda) -> some View {
        let estado = estadoVisible(jugador)
        let pendienteTicket = diseno == .ticket && jugador.id == modelo.jugadorLocalID
            && modelo.resultadoGuardado(en: ronda.id).pendiente
        return HStack(alignment: .firstTextBaseline, spacing: 4) {
            Text(pendienteTicket ? "Por enviar" : estado)
                .lineLimit(diseno == .ticket ? 2 : 1)
                .minimumScaleFactor(0.8)
                .accessibilityLabel(Text(estado))
            Text("(\(jugador.solves))").fixedSize()
            if jugador.id == modelo.jugadorLocalID {
                let colorTu: Color = switch diseno {
                case .retro: paleta.oscura ? paleta.naranja : Color(red: 0x9E / 255, green: 0x3C / 255, blue: 0x00 / 255)
                case .horizonte: horizonte.acento
                case .plumon: plumon.azul
                case .terminal: tema.paletaTerminal.azul
                case .diario: tema.paletaDiario.acento(.cobalto)
                case .arcade: tema.paletaArcade.tinta(.cian)
                case .ticket: tema.paletaTicket.tinta(.indigo)
                case .plano: tema.paletaPlano.cian
                case .clasico: PaletaSalaClasica(tema: tema).tintaAcento
                }
                Text("Tú").fontWeight(.bold).foregroundStyle(colorTu).fixedSize()
            }
            if ganoUltimaRonda(jugador) {
                Image(systemName: "star.fill")
                    .foregroundStyle(estiloRetro ? paleta.naranja : tema.acento)
                    .accessibilityLabel("Ganador de la última ronda")
            }
        }
        .accessibilityElement(children: .combine)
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
        let altoMaximo: CGFloat = 88
        let tamano = tamanoScramble.tamanoFuenteAjustado(para: rondaActual.categoria)
        let mezclaTematica = diseno.arteTorneoOnline && rondaActual.torneo != nil
        let oscuro = tema.colorScheme == .dark
        let fondoScramble: Color = switch diseno {
        case .retro: paleta.oscura ? paleta.papel : Color(red: 0xC6 / 255, green: 0xF0 / 255, blue: 0xDC / 255)
        case .horizonte: horizonte.oscura ? horizonte.superficieSolida.opacity(0.90) : Color(red: 0xDF / 255, green: 0xEA / 255, blue: 0xFA / 255).opacity(0.92)
        case .plumon: plumon.oscura ? plumon.fondo : Color(red: 0xDC / 255, green: 0xEB / 255, blue: 0xFF / 255)
        case .terminal: tema.paletaTerminal.oscura ? tema.paletaTerminal.superficie : Color(red: 0xE4 / 255, green: 0xF2 / 255, blue: 0xF5 / 255)
        case .diario: papel.oscura ? papel.superficie : papel.suave(.petroleo)
        case .arcade: tema.paletaArcade.oscura ? tema.paletaArcade.superficie : tema.paletaArcade.suave(.cian)
        case .ticket: tema.paletaTicket.oscura ? tema.paletaTicket.superficie : tema.paletaTicket.suave(.teal)
        case .plano: oscuro ? tema.paletaPlano.superficie : Color(red: 0xDC / 255, green: 0xEC / 255, blue: 0xFB / 255)
        case .clasico: PaletaSalaClasica(tema: tema).campo
        }
        let fondoTintado = estiloRetro || estiloPlumon || estiloHorizonte
        return VStack(spacing: 0) {
            ScrollView {
                scrambleAjustado(tamano: tamano)
                    .accessibilityIdentifier("salas-scramble-ronda")
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity)
                    .onGeometryChange(for: CGFloat.self) { proxy in
                        min(proxy.size.height.rounded(.up), altoMaximo)
                    } action: { altoTextoScramble = $0 }
            }
                .scrollIndicators(.visible)
                .scrollBounceBehavior(.basedOnSize)
                .frame(height: altoTextoScramble)
                .id(rondaActual.id)
                .frame(maxWidth: .infinity)
                .multilineTextAlignment(.center)
                .padding(.horizontal, estiloEditorial ? 12 : 8)
                .padding(.vertical, diseno == .diario || diseno == .ticket ? 8 : 7)
                .foregroundStyle(mezclaTematica && fondoTintado ? arte.tintaSobre(arte.lavanda) : estiloRetro ? (paleta.oscura ? paleta.texto : paleta.tinta) : estiloHorizonte ? horizonte.texto : estiloPlumon ? plumon.tinta : texto)
                .background {
                    if mezclaTematica {
                        Color.clear.modifier(MarcoTorneoOnline(diseno: diseno,
                            color: fondoTintado ? arte.lavanda : nil,
                            borde: fondoTintado ? arte.bordeSobre(arte.lavanda) : nil))
                    } else if estiloPlumon {
                        RoundedRectangle(cornerRadius: 12).fill(fondoScramble)
                            .marcoPlumon(color: plumon.azul, semilla: 1722, grosor: 2.2, radio: 12)
                    } else if estiloRetro {
                        Color.clear.cajaRetro(fondoScramble, relieve: true, radio: 10, desplazamiento: 2.5, grosor: 1.5)
                            .overlay {
                                if paleta.oscura {
                                    RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(paleta.menta.opacity(0.7), lineWidth: 1.5)
                                }
                            }
                    } else if estiloHorizonte {
                        RoundedRectangle(cornerRadius: 14, style: .continuous).fill(fondoScramble)
                            .overlay {
                                RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(
                                    LinearGradient(
                                        colors: horizonte.oscura
                                            ? [horizonte.cielo.opacity(0.42), horizonte.cielo.opacity(0.14)]
                                            : [Color.white.opacity(0.65), Color(red: 0x8B / 255, green: 0xAF / 255, blue: 0xD8 / 255).opacity(0.75)],
                                        startPoint: .top, endPoint: .bottom
                                    ), lineWidth: 1
                                )
                            }
                    } else if diseno == .terminal {
                        let p = tema.paletaTerminal
                        Rectangle().fill(fondoScramble)
                            .overlay { Rectangle().strokeBorder(p.oscura ? p.cian.opacity(0.68) : p.borde, lineWidth: 1) }
                    } else if diseno == .clasico {
                        RoundedRectangle(cornerRadius: 14, style: .continuous).fill(tema.estilo(.promedios).superficie)
                            .shadow(color: Color.black.opacity(oscuro ? 0.28 : 0.07), radius: 6, y: 2)
                            .overlay {
                                RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(
                                    PaletaSalaClasica(tema: tema).borde, lineWidth: 1
                                )
                            }
                    } else if diseno == .plano {
                        let p = tema.paletaPlano
                        Color.clear.placaPlano(p, fondo: fondoScramble, borde: oscuro ? p.esmeralda.opacity(0.78) : p.borde)
                    } else if diseno == .arcade {
                        let p = tema.paletaArcade
                        Color.clear.marcoArcade(p, fondo: fondoScramble, borde: oscuro ? p.tinta(.cian) : p.borde, paso: 5.5, doble: true, sombra: CGSize(width: 2, height: 4))
                    } else if diseno == .ticket {
                        let p = tema.paletaTicket
                        Color.clear.marcoTicket(p, corte: .recibo(doble: true), fondo: fondoScramble, borde: oscuro ? p.tinta(.teal).opacity(0.72) : p.borde, radio: 14)
                    } else if estiloEditorial {
                        BordeRasgadoDiario().fill(fondoScramble)
                            .overlay { BordeRasgadoDiario().stroke(oscuro ? papel.acento(.petroleo).opacity(0.72) : papel.borde.opacity(0.72), lineWidth: oscuro ? 1.4 : 1.2) }
                            .background {
                                TramaDiario(color: papel.borde.opacity(oscuro ? 0.50 : 0.28))
                                    .clipShape(BordeRasgadoDiario())
                                    .offset(x: 3, y: 3)
                            }
                    }
                }
                .padding(.trailing, diseno == .diario || estiloRetro ? 3 : 0)
                .padding(.bottom, diseno == .diario || estiloRetro ? 3 : 0)
        }
    }

    private var panelEspectador: some View {
        VStack(spacing: 6) {
            Group {
                if rondaActual.torneo != nil { Label("Espectador", systemImage: "eye") }
                else { Text("Espectador") }
            }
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
        let edicion = modelo.edicionResultado(en: rondaActual.id)
        return SuperficieCronometro(
            vm: cronometro,
            mantenerParaIniciar: mantener,
            tiempoEspera: AjustesInicioCronometro.esperaValida(espera),
            inspeccionForzada: rondaActual.inspeccion,
            fondoTactil: fondo.opacity(0.04),
            inicioHabilitado: modelo.conexionConfirmada || cronometro.timerState.intentoActivo,
            alCambiarContacto: { tocaCronometro = $0 }
        ) { lectura, color in
            VStack(spacing: -3) {
                lecturaCronometro(texto: edicion.map(textoResultadoSala) ?? (cronometro.finalizadoSinTiempo ? "DNF" : lectura),
                                  color: color)
                if let edicion {
                    HStack(spacing: 8) {
                        botonPenalizacionSala(.masDos, activa: edicion.penalty, titulo: "+2")
                        botonPenalizacionSala(.dnf, activa: edicion.penalty, titulo: "DNF")
                        botonPenalizacionSala(.correcto, activa: edicion.penalty, titulo: "Sin penalización manual")
                    }
                }
            }
        }
        .allowsHitTesting(scenePhase == .active && !modelo.iniciandoRonda && modelo.rondaIntentoRechazado != rondaActual.id &&
                          (edicion != nil || !modelo.resultadoPendiente || cronometro.timerState.intentoActivo))
    }

    private func textoResultadoSala(_ edicion: EdicionResultadoSala) -> String {
        guard let milisegundos = edicion.milisegundos else { return "DNF" }
        let valor = ConfiguracionCompetencia.texto(milisegundos / 10, locale: locale)
        return edicion.masDosAplicado ? valor + "+" : valor
    }

    @ScaledMetric(relativeTo: .subheadline) private var fuentePenalizacion: CGFloat = 16

    private func botonPenalizacionSala(_ penalizacion: EdicionResultadoSala.Penalizacion,
                                        activa: EdicionResultadoSala.Penalizacion, titulo: LocalizedStringKey) -> some View {
        let colores = PaletaSalaClasica(tema: tema)
        let seleccionado = penalizacion == activa
        let acento: Color = switch diseno {
        case .clasico: colores.tintaAcento
        case .retro: paleta.lima
        case .horizonte: horizonte.acento
        case .plumon: plumon.azul
        default: tema.acento
        }
        let tinta = penalizacion == .dnf ? colores.peligro : acento
        let retroClaro = estiloRetro && !paleta.oscura && penalizacion != .dnf
        let rol: AcentoSalaAmigos = switch penalizacion {
        case .masDos: .oro
        case .dnf: .coral
        case .correcto: .menta
        }
        let rellenoAmigos = modelo.esTorneo || (estiloRetro && !paleta.oscura && !seleccionado) ? nil
            : rol.relleno(diseno, oscuro: estiloRetro ? paleta.oscura : estiloHorizonte ? horizonte.oscura : tema.colorScheme == .dark, destacado: seleccionado)
        let colorTexto = rellenoAmigos != nil ? (seleccionado ? rol.tintaControl(diseno, oscuro: tema.colorScheme == .dark) : texto)
            : seleccionado ? (retroClaro ? paleta.tinta : tinta) : texto
        let escala: CGFloat = [.retro, .arcade, .plano].contains(diseno) ? 0.85 : 0.90
        return Button {
            modelo.corregirPenalizacion(penalizacion, rondaID: rondaActual.id)
        } label: {
            Group {
                if penalizacion == .correcto {
                    Image(systemName: "checkmark")
                } else {
                    Text(titulo)
                }
            }
            .font(.system(size: fuentePenalizacion * escala, weight: .semibold))
            .foregroundStyle(colorTexto)
            .frame(minWidth: 44 * escala, minHeight: 34 * escala)
            .background {
                let panel = estiloRetro ? paleta.papel
                    : estiloHorizonte ? horizonte.superficieTranslucida : diseno == .clasico ? colores.panel : tema.superficie
                let relleno = rellenoAmigos ?? (seleccionado ? tinta.opacity(estiloRetro ? 0.28 : 0.15) : panel)
                let borde = if diseno == .plano && !modelo.esTorneo {
                    tema.paletaPlano.borde
                } else if retroClaro {
                    paleta.linea
                } else if seleccionado {
                    rellenoAmigos ?? tinta
                } else {
                    diseno == .clasico ? colores.borde : tema.linea
                }
                fondoPenalizacionSala(relleno: relleno, borde: borde)
                    .allowsHitTesting(false)
            }
            .frame(minWidth: 44, minHeight: 44, alignment: .top)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(titulo)
        .accessibilityAddTraits(seleccionado ? .isSelected : [])
        .accessibilityIdentifier("salas-penalizacion-\(penalizacion.rawValue)")
    }

    @ViewBuilder
    private func fondoPenalizacionSala(relleno: Color, borde: Color) -> some View {
        switch diseno {
        case .arcade:
            Color.clear.marcoArcade(tema.paletaArcade, fondo: relleno, borde: borde, paso: 2, grosor: 1.2)
        case .plano:
            Color.clear.placaPlano(tema.paletaPlano, fondo: relleno, borde: borde, corte: 5, grosor: 1)
        case .ticket:
            Color.clear.marcoTicket(tema.paletaTicket, fondo: relleno, borde: borde, radio: 6, mordida: 3, sombra: false)
        case .plumon:
            RoundedRectangle(cornerRadius: 8).fill(relleno).marcoPlumon(color: borde, semilla: 1741, grosor: 1.35, radio: 8)
        case .retro:
            let forma = RoundedRectangle(cornerRadius: 8)
            Color.clear.cajaRetro(paleta.papel, radio: 8, desplazamiento: 2)
                .overlay { forma.fill(relleno).overlay { forma.strokeBorder(borde) } }
        case .terminal, .diario:
            let forma = RoundedRectangle(cornerRadius: diseno == .terminal ? 0 : 4)
            forma.fill(relleno).overlay { forma.strokeBorder(borde) }
        case .clasico, .horizonte:
            Capsule().fill(relleno).overlay { Capsule().strokeBorder(borde) }
        }
    }

    private func lecturaCronometro(texto lectura: String, color: Color?) -> some View {
        Text(lectura)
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

    private func fuenteMezcla(tamano: CGFloat) -> Font {
        if estiloEditorial { return TerminalFuente.negrita.font(tamano) }
        if diseno == .terminal { return fuenteScramble.fuenteTerminal(tamano: tamano) }
        return fuenteScramble.font(tamano: tamano, pesoPredeterminado: .semibold)
    }

    @ViewBuilder
    private func scrambleAjustado(tamano: CGFloat) -> some View {
        let base = diseno == .plano ? max(11, tamano * 0.9) : tamano
        let referencia = rondaActual.categoria == "2x2" ? "R2" : "R2\nR2"
        if rondaActual.categoria == "2x2" || rondaActual.categoria == "3x3" {
            let escalas: [CGFloat] = [1, 0.95, 0.90, 0.85, 0.80, 0.75, 0.70]
            AjusteScrambleSala {
                ForEach(escalas, id: \.self) { escala in
                    let fuente = fuenteMezcla(tamano: base * escala)
                    textoScramble.font(fuente)
                    Text(verbatim: referencia)
                        .font(fuente)
                        .hidden()
                        .accessibilityHidden(true)
                }
            }
            .clipped()
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: rondaActual.scramble))
        } else {
            textoScramble.font(fuenteMezcla(tamano: base))
        }
    }

    private var textoScramble: some View {
        Text(tema.esPlano ? tema.paletaPlano.mezcla(rondaActual.scramble) : tema.esTicket ? tema.paletaTicket.mezcla(rondaActual.scramble) : tema.esArcade ? tema.paletaArcade.mezcla(rondaActual.scramble) : tema.esDiario ? tema.paletaDiario.mezcla(rondaActual.scramble) : tema.esTerminal ? tema.paletaTerminal.mezcla(rondaActual.scramble) : AttributedString(rondaActual.scramble))
            .textSelection(.enabled)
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
                if diseno == .arcade {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Conexión perdida").font(.caption)
                        Button {
                            Task { await modelo.reconectar() }
                        } label: {
                            Text("Reconectar").frame(minHeight: 44)
                        }
                        .buttonStyle(BotonArcade(tinta: .amarillo, anchoCompleto: true, tamanoTexto: 14,
                                                resaltaFoco: reconectarEnfocado))
                        .focused($reconectarEnfocado)
                        .disabled(modelo.conectando)
                        .accessibilityIdentifier("salas-reconectar")
                    }
                } else {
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
            }
            if modelo.esTorneo, let error = modelo.error {
                Text(error).font(.caption).foregroundStyle(PaletaSalaClasica(tema: tema).peligro)
            }
            if modelo.sala?.esAnfitrion == true && !rondaActual.jugadores.isEmpty && rondaActual.torneo?.finished != true {
                if diseno.accionIlustradaTorneo && rondaActual.torneo != nil {
                    botonSiguienteRonda.buttonStyle(BotonAccionTematicoTorneo(diseno: diseno, color: arte.amarillo))
                } else {
                    switch diseno {
                    case .clasico: botonSiguienteRonda.buttonSalaNativo(destacado: true).padding(.bottom, 8)
                    case .retro: botonSiguienteRonda.buttonStyle(BotonRetro(relleno: paleta.naranja)).padding(.trailing, 3)
                    case .horizonte: botonSiguienteRonda.buttonStyle(BotonHorizonte(estilo: .primario))
                    case .plumon: botonSiguienteRonda.buttonStyle(BotonPlumon(color: plumon.azul, semilla: 1741))
                    case .arcade: botonSiguienteRonda.buttonStyle(BotonArcade(tinta: .amarillo, relleno: true, anchoCompleto: true, tamanoTexto: 14))
                    case .diario:
                        let papel = tema.paletaDiario
                        botonSiguienteRonda.buttonStyle(.plain)
                            .font(FuenteDiario.negrita.font(15))
                            .foregroundStyle(papel.sobre(.bermellon))
                            .background(papel.acento(.bermellon), in: RoundedRectangle(cornerRadius: 6))
                            .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(papel.borde, lineWidth: 1.5).allowsHitTesting(false) }
                    case .ticket: botonSiguienteRonda.buttonStyle(BotonTicket(tinta: .coral, relleno: true, estiloSalaEspera: true))
                    case .plano: botonSiguienteRonda.buttonStyle(AccionSalaPlano(destacado: true))
                    case .terminal:
                        botonSiguienteRonda.buttonStyle(.plain)
                            .font(TerminalFuente.negrita.font(14))
                            .foregroundStyle(puedeAvanzar ? tema.textoSobreAcento : tema.texto)
                            .background(puedeAvanzar ? tema.acento : tema.superficie)
                            .overlay { Rectangle().strokeBorder(tema.linea, lineWidth: 1) }
                    }
                }
            }
        }
        .padding(.bottom, margenControlesSobreDock)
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
            if diseno == .clasico {
                Group {
                    if let torneo = rondaActual.torneo {
                        Label(torneo.accionSiguiente,
                              systemImage: torneo.ultimoIntento && torneo.esFinal ? "flag.checkered" : "arrow.right")
                    } else {
                        Text("Siguiente ronda")
                    }
                }
                    .frame(maxWidth: .infinity, minHeight: 18)
                    .foregroundStyle(tema.textoSobreAcento)
            } else if estiloPlumon || (diseno.accionIlustradaTorneo && rondaActual.torneo != nil) {
                let torneo = rondaActual.torneo
                Label(torneo?.accionSiguiente ?? "Siguiente ronda",
                      systemImage: torneo?.ultimoIntento == true && torneo?.esFinal == true ? "trophy" : "arrow.right")
                    .frame(maxWidth: .infinity, minHeight: 20)
            } else {
                Text(rondaActual.torneo?.accionSiguiente ?? "Siguiente ronda").frame(maxWidth: .infinity, minHeight: 44)
            }
        }
        .disabled(!puedeAvanzar)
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

// Measures untruncated text at each size and keeps every move if extra lines are needed.
private struct AjusteScrambleSala: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let ancho = proposal.width ?? subviews[0].sizeThatFits(.unspecified).width
        let (_, medida) = medidaElegida(ancho: ancho, subviews: subviews)
        return CGSize(width: ancho, height: medida.height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let (indice, _) = medidaElegida(ancho: bounds.width, subviews: subviews)
        let ancho = ProposedViewSize(width: bounds.width, height: nil)
        for posicion in subviews.indices {
            let centro = posicion == indice ? bounds.midX : bounds.midX - bounds.width * 2
            subviews[posicion].place(at: CGPoint(x: centro, y: bounds.minY), anchor: .top, proposal: ancho)
        }
    }

    private func medidaElegida(ancho: CGFloat, subviews: Subviews) -> (Int, CGSize) {
        let propuesta = ProposedViewSize(width: ancho, height: nil)
        for indice in stride(from: 0, to: subviews.count - 2, by: 2) {
            let medida = subviews[indice].sizeThatFits(propuesta)
            let limite = subviews[indice + 1].sizeThatFits(.unspecified).height
            if medida.height <= limite + 0.5 && medida.width <= ancho + 0.5 {
                return (indice, medida)
            }
        }
        let ultimo = subviews.count - 2
        return (ultimo, subviews[ultimo].sizeThatFits(propuesta))
    }
}

private struct MarcoTarjetaSala: ViewModifier {
    let diseno: DisenoApp
    let fondo: Color
    let esPuntos: Bool
    let semillaPlumon: Int
    let tema: TemaApp
    let paleta: PaletaRetro
    let horizonte: PaletaHorizonte
    let plumon: PaletaPlumon

    func body(content: Content) -> some View {
        let oscuro = tema.colorScheme == .dark
        switch diseno {
        case .retro:
            content
                .cajaRetro(fondo, relieve: true, radio: 10, desplazamiento: 2.5, grosor: 1.5)
                .overlay {
                    if paleta.oscura {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .strokeBorder((esPuntos ? paleta.amarillo : paleta.lavanda).opacity(0.7), lineWidth: 1.5)
                            .allowsHitTesting(false)
                    }
                }
                .padding(.trailing, 2.5)
                .padding(.bottom, 3.5)
        case .horizonte:
            let bordeInf = esPuntos
                ? Color(red: 0xD9 / 255, green: 0xA7 / 255, blue: 0x88 / 255).opacity(0.75)
                : Color(red: 0xB8 / 255, green: 0xA2 / 255, blue: 0xD6 / 255).opacity(0.8)
            let brilloOsc = esPuntos ? horizonte.dorado : horizonte.cielo
            content
                .background(fondo, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                colors: horizonte.oscura
                                    ? [brilloOsc.opacity(0.45), brilloOsc.opacity(0.14)]
                                    : [Color.white.opacity(0.65), bordeInf],
                                startPoint: .top, endPoint: .bottom
                            ),
                            lineWidth: 1
                        )
                        .allowsHitTesting(false)
                }
        case .plumon:
            let borde: Color = esPuntos
                ? (plumon.oscura ? plumon.amarillo : plumon.tinta)
                : plumon.verde
            content
                .background(fondo, in: RoundedRectangle(cornerRadius: 12))
                .marcoPlumon(color: borde, semilla: semillaPlumon, grosor: 1.8, radio: 12)
        default:
            content
                .background(fondo, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .shadow(color: Color.black.opacity(oscuro ? 0.28 : 0.07), radius: 6, y: 2)
                .overlay {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(diseno == .clasico ? PaletaSalaClasica(tema: tema).borde : (oscuro ? Color.white.opacity(0.16) : tema.acento.opacity(0.20)), lineWidth: 1)
                        .allowsHitTesting(false)
                }
        }
    }
}
