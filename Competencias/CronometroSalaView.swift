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
    @State private var altoTextoScramble: CGFloat = 88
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

    @Environment(\.colorScheme) private var esquemaTabla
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
                if estiloEditorial {
                    clasificacionEditorial.padding(.bottom, 5)
                } else if diseno == .terminal {
                    clasificacionTerminal
                } else {
                    clasificacion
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

    private var clasificacionEditorial: some View {
        let paleta = tema.paletaArcade
        let ticket = tema.paletaTicket
        let papel = tema.paletaDiario
        let puntos = tema.esDiario ? papel.acento(.ocre) : tema.esPlano ? tema.paletaPlano.amarillo : tema.esTicket ? ticket.tinta(.oro) : paleta.tinta(.amarillo)
        let media = tema.esDiario ? papel.acento(.cobalto) : tema.esPlano ? tema.paletaPlano.cian : tema.esTicket ? ticket.tinta(.indigo) : paleta.tinta(.cian)
        let colorEstado = tema.esDiario ? papel.secundario : tema.texto.opacity(0.78)
        let fuenteFila = tema.esDiario ? FuenteDiario.negrita.font(13) : TerminalFuente.negrita.font(12)
        let fuentePuntos = tema.esDiario ? FuenteDiario.negrita.font(13) : TerminalFuente.negrita.font(12)
        let titulo = tema.esDiario ? FuenteDiario.negrita.font(11) : tema.esPlano ? FuentePlano.titulo(11) : tema.esTicket ? FuenteTicket.titulo(11) : FuenteArcade.pixel(9.5)
        let anchoUltimo: CGFloat = tema.esDiario ? 48 : 52
        let colorRegla = tema.esDiario ? papel.regla : tema.linea.opacity(0.4)
        let margen: CGFloat = tema.esArcade ? 12 : 8
        let jugadores = participantesOrdenados
        return VStack(spacing: 5) {
            HStack(alignment: .top, spacing: 9) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Puntos").textCase(.uppercase).font(tema.esArcade ? FuenteArcade.pixel(10) : titulo).tracking(1)
                        .foregroundStyle(tema.esDiario ? papel.texto : puntos)
                        .frame(height: altoEncabezadoTabla)
                    Rectangle().fill(colorRegla).frame(height: 0.7).accessibilityHidden(true)
                    listaPuntos(alto: altoLista(fila: altoFilaCompacta), color: puntos, fuente: fuentePuntos)
                }
                .padding(margen)
                .frame(maxWidth: tema.esDiario ? 105 : 115, alignment: .leading)
                .panelDiarioOArcade(tema, profundo: true)
                VStack(spacing: 0) {
                    HStack(spacing: 8) {
                        Text("Jugador").frame(maxWidth: .infinity, alignment: .leading)
                        Text("Último").lineLimit(1).minimumScaleFactor(0.7).frame(width: anchoUltimo, alignment: .trailing)
                        Text("Media").lineLimit(1).minimumScaleFactor(0.7).frame(width: 45, alignment: .trailing)
                    }
                    .font(titulo).textCase(.uppercase)
                    .foregroundStyle(tema.esDiario ? papel.texto : media)
                    .frame(height: altoEncabezadoTabla)
                    Rectangle().fill(colorRegla).frame(height: 0.7).accessibilityHidden(true)
                    ScrollView {
                        LazyVStack(spacing: 4) {
                            ForEach(Array(jugadores.enumerated()), id: \.element.id) { indice, jugador in
                                HStack(spacing: 8) {
                                    VStack(alignment: .leading, spacing: 3) {
                                        HStack(alignment: .firstTextBaseline, spacing: 3) {
                                            Text("\(indice + 1).").fixedSize()
                                            Text(modelo.nombreVisible(jugador.nombre, id: jugador.id))
                                                .lineLimit(2)
                                                .fixedSize(horizontal: false, vertical: true)
                                        }
                                        estadoConSolves(jugador).foregroundStyle(colorEstado)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    HStack(spacing: 2) {
                                        Text(jugador.ultimoEsDNF ? "DNF" : tiempo(jugador.ultimoEnMilisegundos))
                                            .lineLimit(1).minimumScaleFactor(0.65)
                                            .foregroundStyle(tema.esDiario && jugador.ultimoEsDNF ? papel.acento(.bermellon) : texto)
                                    }
                                    .frame(width: anchoUltimo, alignment: .trailing)
                                    Text(tiempo(jugador.mediaEnMilisegundos)).foregroundStyle(media)
                                        .lineLimit(1).minimumScaleFactor(0.65)
                                        .frame(width: 45, alignment: .trailing)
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
                .panelDiarioOArcade(tema, profundo: true)
            }
        }
    }

    private var clasificacionTerminal: some View {
        let paleta = tema.paletaTerminal
        let anchoUltimo: CGFloat = 50
        let anchoMedia: CGFloat = 43
        return HStack(alignment: .top, spacing: 8) {
            VStack(alignment: .leading, spacing: 0) {
                Text("Puntos")
                    .font(TerminalFuente.media.font(11))
                    .foregroundStyle(paleta.secundario)
                    .accessibilityIdentifier("salas-top-puntos")
                    .frame(height: altoEncabezadoTabla, alignment: .top)
                listaPuntos(alto: altoLista(fila: altoFilaTerminal), color: paleta.oro, fuente: TerminalFuente.media.font(11.5))
            }
            .frame(width: 94)
            VStack(spacing: 0) {
                HStack(spacing: 4) {
                    Text("Jugador").frame(maxWidth: .infinity, alignment: .leading)
                    Text("Último").lineLimit(1).minimumScaleFactor(0.65)
                        .frame(width: anchoUltimo, alignment: .trailing)
                    Text("Media").lineLimit(1).minimumScaleFactor(0.65)
                        .frame(width: anchoMedia, alignment: .trailing)
                }
                .font(TerminalFuente.media.font(11))
                .foregroundStyle(paleta.secundario)
                .padding(.horizontal, 6)
                .frame(height: altoEncabezadoTabla, alignment: .top)
                ScrollView {
                    LazyVStack(spacing: 4) {
                        ForEach(Array(participantesOrdenados.enumerated()), id: \.element.id) { indice, jugador in
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 4) {
                                    HStack(alignment: .firstTextBaseline, spacing: 3) {
                                        Text("\(indice + 1).").foregroundStyle(paleta.secundario)
                                            .fixedSize()
                                        Text(modelo.nombreVisible(jugador.nombre, id: jugador.id))
                                            .lineLimit(2)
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
                            .padding(.horizontal, 6)
                            .padding(.vertical, 5)
                            .frame(height: altoFilaTerminal)
                            .panelTerminal(paleta)
                            .accessibilityElement(children: .combine)
                        }
                    }
                }
                .scrollBounceBehavior(.basedOnSize)
                .frame(height: altoLista(fila: altoFilaTerminal))
            }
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
                .accessibilityLabel("Solve \(rondaActual.numero)")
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
        let etiqueta = Text("S\(rondaActual.numero)")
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
        case .plano: EtiquetaPlano(titulo: "S\(rondaActual.numero)", color: tema.paletaPlano.amarillo, fondoSolido: true)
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
            etiqueta.font(.caption.monospacedDigit().bold()).foregroundStyle(.secondary)
                .padding(.horizontal, 9).padding(.vertical, 5)
                .background(.thinMaterial, in: Capsule())
        }
    }

    @ViewBuilder
    private var cerrarRonda: some View {
        switch diseno {
        case .arcade: ArcadePulsador(titulo: "Salir de la sala", icono: "xmark", tinta: .rojo, accion: salir)
        case .diario: SelloDiario(titulo: "Salir de la sala", icono: "xmark", tinta: .bermellon, rellenoPapel: true, neutral: true, accion: salir)
        case .ticket: BotonIconoTicket(titulo: "Salir de la sala", icono: "xmark", accion: salir)
        case .plano: HerramientaPlano(titulo: "Salir de la sala", icono: "xmark", color: tema.paletaPlano.coral, fondoSolido: true, accion: salir)
        case .terminal: BotonTerminal("Salir de la sala", icono: "xmark", color: tema.paletaTerminal.texto, accion: salir)
        case .retro: IconoBotonRetro(titulo: "Salir de la sala", icono: "xmark", relleno: paleta.amarillo, accion: salir)
        case .plumon: IconoBotonPlumon(titulo: "Salir de la sala", icono: "xmark", colorAcento: plumon.tinta, semilla: 1701, accion: salir)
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

    private var progresoRonda: some View {
        HStack(spacing: 8) {
            Text("Clasificación")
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
                default:
                    let color = todos ? Color.green : (estiloHorizonte ? horizonte.acento : tema.acento)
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
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: estiloPlumon ? 4 : 8) {
                topPuntos
                    .padding(.horizontal, estiloRetro ? 6 : 0)
                    .padding(.top, estiloRetro ? 5 : 0)
                    .frame(width: 92)
                    .background {
                        if estiloRetro {
                            RoundedRectangle(cornerRadius: 8).fill(paleta.papel)
                                .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(paleta.linea, lineWidth: 1) }
                        }
                    }
                if estiloPlumon {
                    PlumonLineaForma(semilla: 1709, grosor: 1.6, vertical: true, curvatura: 1.6)
                        .fill(plumon.trazoMedio)
                        .frame(width: 7, height: altoEncabezadoTabla + altoLista(fila: altoFilaConPanel))
                        .accessibilityHidden(true)
                }
                VStack(spacing: 0) {
                    HStack(spacing: 3) {
                        Text("Jugador")
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Text("Último").frame(width: 50, alignment: .trailing)
                        Text("Media").frame(width: 43, alignment: .trailing)
                    }
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(estiloRetro ? paleta.secundario : (estiloPlumon ? plumon.secundario : texto.opacity(0.65)))
                    .padding(.horizontal, 5)
                    .frame(height: altoEncabezadoTabla, alignment: .top)
                    ScrollView {
                        LazyVStack(spacing: 4) {
                            ForEach(Array(participantesOrdenados.enumerated()), id: \.element.id) { indice, jugador in
                                fila(jugador, posicion: indice + 1)
                                    .overlay(alignment: .top) {
                                        if estiloPlumon && indice > 0 {
                                            PlumonDivisorTrazo(semilla: semillaPlumonEstable(jugador.id, salto: 23), grosor: 1.3, corto: false)
                                                .frame(height: 4).offset(y: -4).allowsHitTesting(false)
                                        }
                                    }
                            }
                        }
                    }
                    .scrollBounceBehavior(.basedOnSize)
                    .frame(height: altoLista(fila: altoFilaConPanel))
                }
            }

        }
        .padding(.horizontal, 2)
        .padding(.top, 4)
        .padding(.bottom, 5)
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }

    private var topPuntos: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Puntos")
                .font(estiloPlumon ? PlumonTipografia.etiqueta(.caption, peso: .bold) : .caption.weight(.bold))
                .foregroundStyle(estiloRetro ? paleta.secundario : (estiloPlumon ? plumon.secundario : texto.opacity(0.65)))
                .accessibilityIdentifier("salas-top-puntos")
                .frame(height: altoEncabezadoTabla, alignment: .top)
            listaPuntos(alto: altoLista(fila: altoFilaConPanel) - (estiloRetro ? 5 : 0), color: estiloRetro ? (paleta.oscura ? paleta.amarillo : paleta.texto) : texto)
        }
    }

    private func listaPuntos(alto: CGFloat, color: Color, fuente: Font = .system(size: 12, weight: .semibold)) -> some View {
        let jugadores = rondaActual.jugadoresPorPuntos
        let separador = esquemaTabla == .dark ? Color.white.opacity(0.28) : Color.gray.opacity(0.45)
        let filasCompletas = max(1, Int(alto / altoFilaPuntos))
        return ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(Array(jugadores.enumerated()), id: \.element.id) { indice, jugador in
                    HStack(spacing: 4) {
                        Text(modelo.nombreVisible(jugador.nombre, id: jugador.id))
                            .lineLimit(1)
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
                HStack(spacing: 2) {
                    Text(modelo.nombreVisible(jugador.nombre, id: jugador.id)).lineLimit(2)
                }
                .font(.system(size: 12, weight: .bold))
                estadoConSolves(jugador)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(estiloRetro ? paleta.secundario : (estiloPlumon ? colorEstadoPlumon(jugador.estado) : texto.opacity(0.65)))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: 2) {
                Text(jugador.ultimoEsDNF ? "DNF" : tiempo(jugador.ultimoEnMilisegundos))
                    .foregroundStyle(estiloPlumon ? (jugador.ultimoEsDNF ? plumon.rojo : plumon.tinta) : diseno == .clasico && jugador.ultimoEsDNF ? PaletaSalaClasica(tema: tema).peligro : texto)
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
        .padding(.horizontal, estiloPlumon ? 2 : 5)
        .padding(.vertical, estiloPlumon ? 4 : 5)
        .frame(height: altoFilaConPanel)
        .background {
            if diseno == .clasico {
                Color.clear.superficieSalaClasica(tema, radio: 10, resaltada: posicion == 1)
            } else if !estiloPlumon {
                RoundedRectangle(cornerRadius: estiloRetro ? 8 : 12)
                    .fill(estiloRetro ? (paleta.oscura ? paleta.fondo : paleta.amarillo.opacity(0.13)) : (estiloHorizonte ? horizonte.superficieTranslucida : tema.acento.opacity(0.045)))
            }
        }
        .overlay {
            if !estiloPlumon && diseno != .clasico {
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

    private func estadoConSolves(_ jugador: JugadorRonda) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            Text(estadoVisible(jugador))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text("(\(jugador.solves))").fixedSize()
            if jugador.id == modelo.jugadorLocalID {
                Text("Tú").fontWeight(.bold).fixedSize()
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
        return VStack(spacing: 0) {
            if !estiloEditorial && diseno != .plano && diseno != .clasico { separador(semilla: 1721) }
            ScrollView {
                textoScramble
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
                .font(estiloEditorial ? TerminalFuente.negrita.font(tamano) : diseno == .terminal
                      ? fuenteScramble.fuenteTerminal(tamano: tamano)
                      : fuenteScramble.font(tamano: diseno == .plano ? max(11, tamano * 0.9) : tamano, pesoPredeterminado: .semibold))
                .frame(maxWidth: .infinity)
                .multilineTextAlignment(.center)
                .padding(.horizontal, estiloEditorial ? 12 : 8)
                .padding(.vertical, diseno == .diario || diseno == .ticket ? 8 : 6)
                .foregroundStyle(texto)
                .background {
                    if diseno == .clasico {
                        Color.clear.superficieSalaClasica(tema, radio: 12)
                    } else if diseno == .plano {
                        Color.clear.marcoPlano(tema.paletaPlano)
                    } else if diseno == .arcade || diseno == .ticket { Color.clear.panelDiarioOArcade(tema, profundo: true) }
                    else if estiloEditorial {
                        BordeRasgadoDiario().fill(papel.superficie)
                            .overlay { BordeRasgadoDiario().stroke(papel.borde, lineWidth: 1) }
                    }
                }
            if !estiloEditorial && diseno != .plano && diseno != .clasico { separador(semilla: 1723) }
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
                switch diseno {
                case .clasico: botonSiguienteRonda.buttonSalaNativo(destacado: true).padding(.bottom, 8)
                case .retro: botonSiguienteRonda.buttonStyle(BotonRetro(relleno: paleta.naranja)).padding(.trailing, 3)
                case .horizonte: botonSiguienteRonda.buttonStyle(BotonHorizonte(estilo: .primario))
                case .plumon: botonSiguienteRonda.buttonStyle(BotonPlumon(color: plumon.azul, semilla: 1735))
                case .arcade: botonSiguienteRonda.buttonStyle(BotonArcade(tinta: .amarillo, relleno: true, anchoCompleto: true))
                case .diario: botonSiguienteRonda.buttonStyle(BotonDiario(tinta: .bermellon, relleno: true, anchoCompleto: true))
                case .ticket: botonSiguienteRonda.buttonStyle(BotonTicket(tinta: .coral))
                case .plano: botonSiguienteRonda.buttonStyle(BotonPlano(anchoCompleto: true))
                case .terminal:
                    botonSiguienteRonda.buttonStyle(.plain)
                        .font(TerminalFuente.negrita.font(14))
                        .foregroundStyle(puedeAvanzar ? tema.textoSobreAcento : tema.texto)
                        .background(puedeAvanzar ? tema.acento : tema.superficie)
                        .overlay { Rectangle().strokeBorder(tema.linea, lineWidth: 1) }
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
            if diseno == .clasico {
                Text("Siguiente ronda").frame(maxWidth: .infinity, minHeight: 44)
                    .foregroundStyle(tema.textoSobreAcento)
            } else {
                Text("Siguiente ronda").frame(maxWidth: .infinity, minHeight: 44)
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
