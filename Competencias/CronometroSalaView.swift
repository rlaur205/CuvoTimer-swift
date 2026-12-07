import SwiftUI

@MainActor
private final class CronometroSala: ObservableObject, FuenteSuperficieCronometro {
    @Published private(set) var timerState = TimerState()
    @Published private(set) var resultadoCronometro: Tiempo?

    private let scramble: String
    private let categoria: String
    private let puedeParticipar: Bool
    private let inspeccion: Bool
    private let alInspeccionar: () -> Void
    private let alTerminar: (Int?) -> Void
    private var vencimiento: Task<Void, Never>?
    let finalizadoSinTiempo: Bool

    init(scramble: String, categoria: String, inspeccion: Bool, puedeParticipar: Bool, resultado: Int?, finalizado: Bool,
         alInspeccionar: @escaping () -> Void, alTerminar: @escaping (Int?) -> Void) {
        self.scramble = scramble
        self.categoria = categoria
        self.inspeccion = inspeccion
        self.puedeParticipar = puedeParticipar
        self.alInspeccionar = alInspeccionar
        self.alTerminar = alTerminar
        self.finalizadoSinTiempo = finalizado && resultado == nil
        if let resultado {
            resultadoCronometro = Tiempo(tiempo: Double(resultado) / 1000, scramble: scramble, fecha: Date(), categoria: categoria)
        }
    }

    var scrambleListo: Bool { puedeParticipar && resultadoCronometro == nil && !finalizadoSinTiempo }

    func iniciarInspeccion() {
        guard scrambleListo, !timerState.intentoActivo else { return }
        let reloj = ContinuousClock()
        let inicio = reloj.now
        timerState.fase = .inspeccion(inicio)
        alInspeccionar()
        vencimiento = Task { [weak self] in
            do { try await reloj.sleep(until: inicio.advanced(by: TimerState.finInspeccion)) }
            catch { return }
            self?.vencerInspeccion(inicio: inicio)
        }
    }

    func iniciarResolucion(desdeInspeccion: Bool) {
        guard scrambleListo else { return }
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
            guard !inspeccion, !timerState.intentoActivo else { return }
            timerState.fase = .resolucion(ahora, .ninguna)
        }
    }

    func detenerResolucion() {
        guard case .resolucion(let inicio, let penalizacion) = timerState.fase else { return }
        let segundos = TimerState.segundos(desde: inicio)
        guard segundos >= 0.01 else { return }
        let resultado = Tiempo(tiempo: segundos, scramble: scramble, fecha: Date(), categoria: categoria, penalizacion: penalizacion)
        resultadoCronometro = resultado
        timerState.fase = .reposo
        alTerminar(resultado.segundosValidos.map { Int(($0 * 1000).nextUp) })
    }

    private func vencerInspeccion(inicio: ContinuousClock.Instant) {
        guard case .inspeccion(let actual) = timerState.fase, actual == inicio else { return }
        vencimiento?.cancel()
        vencimiento = nil
        resultadoCronometro = Tiempo(tiempo: 0, scramble: scramble, fecha: Date(), categoria: categoria, penalizacion: .dnf)
        timerState.fase = .reposo
        alTerminar(nil)
    }
}

struct CronometroSalaView: View {
    let ronda: RondaSala
    @ObservedObject var modelo: SalasOnlineViewModel
    let estiloRetro: Bool
    let mostrarScramble: Bool
    let salir: () -> Void

    @StateObject private var cronometro: CronometroSala
    @State private var confirmarSiguienteRonda = false
    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @AppStorage(AjustesInicioCronometro.claveMantenerParaIniciar) private var mantener = AjustesInicioCronometro.mantenerPredeterminado
    @AppStorage(AjustesInicioCronometro.claveTiempoEspera) private var espera = AjustesInicioCronometro.esperaPredeterminada
    @AppStorage(AjustesInicioCronometro.claveColorListo) private var colorListo = AjustesInicioCronometro.colorPredeterminado
    @AppStorage(AjustesInicioCronometro.claveTamanoTimer) private var tamanoTimer = AjustesInicioCronometro.tamanoTimerPredeterminado
    @AppStorage(AjustesInicioCronometro.claveFuenteTimer) private var fuenteTimer = AjustesInicioCronometro.fuenteTimerPredeterminada
    @AppStorage(AjustesInicioCronometro.claveTamanoScramble) private var tamanoScramble = AjustesInicioCronometro.tamanoScramblePredeterminado
    @AppStorage(AjustesInicioCronometro.claveFuenteScramble) private var fuenteScramble = AjustesInicioCronometro.fuenteScramblePredeterminada

    init(ronda: RondaSala, modelo: SalasOnlineViewModel, estiloRetro: Bool, mostrarScramble: Bool = true, salir: @escaping () -> Void) {
        self.ronda = ronda
        self.modelo = modelo
        self.estiloRetro = estiloRetro
        self.mostrarScramble = mostrarScramble
        self.salir = salir
        let jugador = ronda.jugadores.first { $0.id == modelo.jugadorLocalID }
        _cronometro = StateObject(wrappedValue: CronometroSala(
            scramble: ronda.scramble, categoria: ronda.categoria, inspeccion: ronda.inspeccion,
            puedeParticipar: jugador != nil, resultado: jugador?.milisegundos, finalizado: jugador?.estado == .terminado,
            alInspeccionar: { Task { await modelo.avisarInspeccion(rondaID: ronda.id) } },
            alTerminar: { milisegundos in Task { await modelo.enviarResultado(rondaID: ronda.id, milisegundos: milisegundos) } }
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
    private var fondo: Color { estiloRetro ? paleta.fondo : tema.fondo }
    private var texto: Color { estiloRetro ? paleta.texto : tema.texto }

    var body: some View {
        GeometryReader { espacio in
            VStack(spacing: 0) {
                encabezado
                clasificacion
                    .frame(height: max(160, espacio.size.height * 0.36))
                instrumento
                    .frame(maxHeight: .infinity)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 12)
            .frame(maxWidth: 650)
            .frame(maxWidth: .infinity)
        }
        .background(fondo.ignoresSafeArea())
        .foregroundStyle(texto)
        .alert("Aún hay competidores en curso", isPresented: $confirmarSiguienteRonda) {
            Button("Cancelar", role: .cancel) {}
            Button("Siguiente ronda", role: .destructive) {
                Task { await modelo.iniciarSiguienteRonda(forzar: true, rondaID: ronda.id) }
            }
        } message: {
            Text("Los competidores que no hayan terminado recibirán un DNF.")
        }
        .onChange(of: cronometro.timerState.estaCorriendo) { _, activa in
            if activa {
                Task { await modelo.avisarInicio(rondaID: ronda.id) }
            }
        }
    }

    private var encabezado: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Sala privada").font(.headline)
                Text("Solve \(rondaActual.numero) · \(rondaActual.categoria)")
                    .font(.caption)
                    .foregroundStyle(texto.opacity(0.7))
                    .accessibilityIdentifier("salas-numero-ronda")
            }
            Spacer()
            Button(action: salir) {
                Image(systemName: "xmark")
                    .font(.headline)
                    .frame(width: 44, height: 44)
                    .background(estiloRetro ? paleta.amarillo : tema.superficie, in: RoundedRectangle(cornerRadius: estiloRetro ? 9 : 14))
                    .foregroundStyle(estiloRetro ? paleta.tinta : texto)
                    .overlay {
                        if estiloRetro {
                            RoundedRectangle(cornerRadius: 9).strokeBorder(paleta.linea, lineWidth: 1.5)
                        }
                    }
            }
            .accessibilityLabel("Salir de la sala")
            .accessibilityIdentifier("salas-salir")
        }
        .padding(.vertical, 10)
    }

    private var clasificacion: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 8) {
                Image(systemName: "chart.bar.fill")
                    .font(.caption.weight(.black))
                    .frame(width: 29, height: 29)
                    .background(estiloRetro ? paleta.lavanda : tema.acento.opacity(0.12), in: RoundedRectangle(cornerRadius: estiloRetro ? 6 : 9))
                    .foregroundStyle(estiloRetro ? paleta.tinta : tema.acento)
                    .overlay {
                        if estiloRetro {
                            RoundedRectangle(cornerRadius: 6).strokeBorder(paleta.linea, lineWidth: 1.4)
                        }
                    }
                Text("Clasificación")
                    .font(.headline.weight(.bold))
                    .accessibilityIdentifier("salas-clasificacion")
                Spacer(minLength: 4)
                Text("\(terminados) de \(rondaActual.jugadores.count) terminaron")
                    .font(.caption2.weight(.bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 6)
                    .background(estiloRetro ? paleta.lima : tema.acento.opacity(0.10), in: Capsule())
                    .foregroundStyle(estiloRetro ? paleta.tinta : tema.acento)
                    .accessibilityIdentifier("salas-progreso-ronda")
            }
            HStack(alignment: .top, spacing: 8) {
                topPuntos
                    .frame(width: 88)
                VStack(spacing: 6) {
                    HStack(spacing: 3) {
                        Text("Jugador")
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Text("Último").frame(width: 50, alignment: .trailing)
                        Text("Media").frame(width: 43, alignment: .trailing)
                    }
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(estiloRetro ? paleta.secundario : texto.opacity(0.65))
                    .padding(.horizontal, 5)
                    ScrollView {
                        LazyVStack(spacing: 6) {
                            ForEach(Array(participantesOrdenados.enumerated()), id: \.element.id) { indice, jugador in
                                fila(jugador, posicion: indice + 1)
                            }
                        }
                        .padding(.bottom, estiloRetro ? 3 : 0)
                    }
                }
            }

        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background {
            RoundedRectangle(cornerRadius: estiloRetro ? 9 : 14)
                .fill(estiloRetro ? paleta.papel : tema.superficie)
                .shadow(color: estiloRetro ? paleta.sombra : tema.linea.opacity(0.08), radius: estiloRetro ? 0 : 8, x: estiloRetro ? 3 : 0, y: estiloRetro ? 3 : 4)
        }
        .overlay {
            RoundedRectangle(cornerRadius: estiloRetro ? 9 : 14)
                .strokeBorder(estiloRetro ? paleta.linea : tema.linea.opacity(0.3), lineWidth: estiloRetro ? 1.8 : 1)
        }
    }

    private var topPuntos: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text("Puntos")
                .font(.caption2.weight(.bold))
                .foregroundStyle(estiloRetro ? paleta.secundario : texto.opacity(0.65))
                .accessibilityIdentifier("salas-top-puntos")
            ForEach(Array(rondaActual.jugadoresPorPuntos.prefix(5))) { jugador in
                HStack(spacing: 3) {
                    Text(jugador.nombre)
                        .font(.system(size: 10, weight: .semibold))
                        .lineLimit(1)
                        .truncationMode(.tail)
                    Spacer(minLength: 0)
                    Text("\(jugador.puntos)")
                        .font(.system(size: 10, weight: .black, design: .rounded))
                        .monospacedDigit()
                        .fixedSize()
                }
                .padding(.horizontal, 5)
                .frame(height: 28)
                .background(estiloRetro ? (paleta.oscura ? paleta.fondo : paleta.menta.opacity(0.35)) : tema.acento.opacity(0.07),
                            in: RoundedRectangle(cornerRadius: estiloRetro ? 6 : 8))
                .overlay {
                    if estiloRetro {
                        RoundedRectangle(cornerRadius: 6).strokeBorder(paleta.linea, lineWidth: 1)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("salas-puntos-jugador-\(jugador.id)")
            }
        }
    }

    private func fila(_ jugador: JugadorRonda, posicion: Int) -> some View {
        HStack(spacing: 3) {
            Text("\(posicion)")
                .font(.system(size: 10, weight: .black, design: .rounded))
                .frame(width: 19, height: 23)
                .background(estiloRetro ? (posicion == 1 ? paleta.amarillo : paleta.menta) : tema.acento.opacity(posicion == 1 ? 0.18 : 0.09), in: RoundedRectangle(cornerRadius: estiloRetro ? 4 : 6))
                .foregroundStyle(estiloRetro ? paleta.tinta : tema.acento)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 2) {
                    Text(jugador.nombre).lineLimit(1)
                    Text("(\(jugador.solves))").fixedSize()
                    if jugador.id == modelo.jugadorLocalID {
                        Text("Tú")
                            .font(.system(size: 8, weight: .heavy))
                            .foregroundStyle(estiloRetro ? paleta.tinta : tema.acento)
                    }
                }
                .font(.system(size: 10, weight: .bold))
                Text(estado(jugador.estado))
                    .font(.system(size: 9, weight: .medium))
                    .lineLimit(1)
                    .foregroundStyle(estiloRetro ? paleta.secundario : texto.opacity(0.65))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: 2) {
                if ganoUltimaRonda(jugador) {
                    Image(systemName: "star.fill")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(estiloRetro ? paleta.naranja : tema.acento)
                        .accessibilityLabel("Ganador de la última ronda")
                        .accessibilityIdentifier("salas-estrella-\(jugador.id)")
                }
                Text(jugador.ultimoEsDNF ? "DNF" : tiempo(jugador.ultimoEnMilisegundos))
                    .lineLimit(1).minimumScaleFactor(0.6)
            }
            .font(.system(size: 10, weight: .semibold, design: .monospaced))
            .frame(width: 50, alignment: .trailing)
            Text(tiempo(jugador.mediaEnMilisegundos))
                .font(.system(size: 10, weight: .heavy, design: .monospaced))
                .lineLimit(1).minimumScaleFactor(0.6)
                .foregroundStyle(estiloRetro ? texto : tema.acento)
                .frame(width: 43, alignment: .trailing)
        }
        .padding(.horizontal, 5)
        .padding(.vertical, 7)
        .background(estiloRetro ? (paleta.oscura ? paleta.fondo : paleta.amarillo.opacity(0.13)) : tema.acento.opacity(0.045), in: RoundedRectangle(cornerRadius: estiloRetro ? 8 : 12))
        .overlay {
            RoundedRectangle(cornerRadius: estiloRetro ? 8 : 12)
                .strokeBorder(estiloRetro ? paleta.linea : tema.linea.opacity(0.18), lineWidth: estiloRetro ? 1.2 : 0.8)
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("salas-jugador-\(jugador.id)")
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
        milisegundos.map { String(formatoTiempo(Double($0) / 1000).dropLast()) } ?? "—"
    }

    private func estado(_ estado: JugadorRonda.Estado) -> LocalizedStringKey {
        switch estado {
        case .listo: "Listo"
        case .inspeccionando: "Inspeccionando"
        case .resolviendo: "Resolviendo"
        case .terminado: "Terminado"
        }
    }

    private var instrumento: some View {
        VStack(spacing: 10) {
            Group {
                if rondaActual.scramble.count > 110 {
                    ScrollView { textoScramble }
                        .frame(height: 90)
                } else {
                    textoScramble
                }
            }
                .font(fuenteScramble.font(tamano: tamanoScramble.tamanoFuenteAjustado(para: rondaActual.categoria), pesoPredeterminado: .semibold))
                .frame(maxWidth: .infinity)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 12)
                .padding(.vertical, 11)
                .background {
                    RoundedRectangle(cornerRadius: estiloRetro ? 10 : 16)
                        .fill(estiloRetro ? paleta.menta : tema.superficie)
                        .shadow(color: estiloRetro ? paleta.sombra : tema.linea.opacity(0.06), radius: estiloRetro ? 0 : 6, x: estiloRetro ? 3 : 0, y: estiloRetro ? 3 : 3)
                }
                .foregroundStyle(estiloRetro ? paleta.tinta : texto)
                .overlay {
                    RoundedRectangle(cornerRadius: estiloRetro ? 10 : 16)
                        .strokeBorder(estiloRetro ? paleta.linea : tema.linea.opacity(0.25), lineWidth: estiloRetro ? 1.6 : 1)
                }
                .opacity(mostrarScramble ? 1 : 0)
                .allowsHitTesting(mostrarScramble)
                .accessibilityHidden(!mostrarScramble)
            SuperficieCronometro(
                vm: cronometro,
                mantenerParaIniciar: mantener,
                tiempoEspera: AjustesInicioCronometro.esperaValida(espera),
                colorListo: colorListo.color,
                inspeccionForzada: rondaActual.inspeccion
            ) { lectura, color in
                VStack(spacing: 8) {
                    Text(cronometro.finalizadoSinTiempo ? "DNF" : lectura)
                        .font(fuenteTimer == .predeterminado && estiloRetro
                              ? .system(size: AjustesInicioCronometro.tamanoTimerValido(tamanoTimer), weight: .black, design: .monospaced)
                              : fuenteTimer.font(tamano: AjustesInicioCronometro.tamanoTimerValido(tamanoTimer), pesoPredeterminado: .bold))
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.45)
                        .foregroundStyle(color ?? texto)
                        .accessibilityIdentifier("salas-cronometro-ronda")
                    if !cronometro.timerState.estaCorriendo {
                        Group {
                            if cronometro.resultadoCronometro != nil || cronometro.finalizadoSinTiempo {
                                Text("Tiempo local")
                                    .accessibilityIdentifier("salas-tiempo-local")
                            } else if !cronometro.scrambleListo {
                                Text("Observando")
                            } else {
                                Text(mantener ? "Mantén para iniciar" : "Toca para iniciar")
                            }
                        }
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(estiloRetro ? paleta.tinta : tema.acento)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background {
                            RoundedRectangle(cornerRadius: estiloRetro ? 7 : 12)
                                .fill(estiloRetro ? paleta.naranja : tema.acento.opacity(0.10))
                                .shadow(color: estiloRetro ? paleta.sombra : .clear, radius: 0, x: 2, y: 2)
                        }
                        .overlay {
                            if estiloRetro {
                                RoundedRectangle(cornerRadius: 7).strokeBorder(paleta.linea, lineWidth: 1.3)
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .frame(maxHeight: .infinity)
            .background {
                RoundedRectangle(cornerRadius: estiloRetro ? 12 : 18)
                    .fill(estiloRetro ? paleta.papel : tema.superficie)
                    .shadow(color: estiloRetro ? paleta.sombra : tema.linea.opacity(0.08), radius: estiloRetro ? 0 : 8, x: estiloRetro ? 3 : 0, y: estiloRetro ? 3 : 4)
                    .overlay {
                        RoundedRectangle(cornerRadius: estiloRetro ? 12 : 18)
                            .fill(LinearGradient(
                        colors: [estiloRetro ? paleta.naranja.opacity(paleta.oscura ? 0.16 : 0.22) : tema.acento.opacity(0.07), estiloRetro ? paleta.papel : tema.superficie],
                        startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ))
                    }
            }
            .overlay {
                RoundedRectangle(cornerRadius: estiloRetro ? 12 : 18)
                    .strokeBorder(estiloRetro ? paleta.linea : tema.linea.opacity(0.25), lineWidth: estiloRetro ? 1.8 : 1)
            }
            controlesRonda
        }
        .padding(.top, 12)
    }

    @ViewBuilder
    private var textoScramble: some View {
        if mostrarScramble {
            Text(rondaActual.scramble)
                .textSelection(.enabled)
                .accessibilityIdentifier("salas-scramble-ronda")
        } else {
            Text(rondaActual.scramble)
                .hidden()
                .accessibilityHidden(true)
        }
    }

    @ViewBuilder
    private var controlesRonda: some View {
        VStack(spacing: 3) {
            if modelo.desconectada {
                HStack {
                    Text("Conexión interrumpida").font(.caption)
                    Spacer()
                    Button("Reconectar") { Task { await modelo.reconectar() } }
                        .disabled(modelo.conectando)
                        .accessibilityIdentifier("salas-reconectar")
                }
                .frame(minHeight: 44)
            } else if modelo.resultadoPendiente {
                HStack {
                    Text("Resultado pendiente de envío").font(.caption)
                    Spacer()
                    Button("Reintentar") { Task { await modelo.reintentarResultado() } }
                        .disabled(modelo.enviandoResultado)
                        .accessibilityIdentifier("salas-reintentar-resultado")
                }
                .frame(minHeight: 44)
            } else if modelo.sala?.esAnfitrion == true && !rondaActual.jugadores.isEmpty {
                Button {
                    if terminados == rondaActual.jugadores.count {
                        Task { await modelo.iniciarSiguienteRonda(rondaID: ronda.id) }
                    } else {
                        confirmarSiguienteRonda = true
                    }
                } label: {
                    HStack(spacing: 8) {
                        if modelo.iniciandoRonda {
                            ProgressView().tint(estiloRetro ? paleta.tinta : tema.textoSobreAcento)
                        }
                        Text("Siguiente ronda")
                    }
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .foregroundStyle(estiloRetro ? paleta.tinta : tema.textoSobreAcento)
                    .background {
                        RoundedRectangle(cornerRadius: estiloRetro ? 9 : 14)
                            .fill(estiloRetro ? paleta.naranja : tema.acento)
                            .shadow(color: estiloRetro ? paleta.sombra : .clear, radius: 0, x: 3, y: 3)
                    }
                    .overlay {
                        if estiloRetro {
                            RoundedRectangle(cornerRadius: 9).strokeBorder(paleta.linea, lineWidth: 1.5)
                        }
                    }
                }
                .buttonStyle(.plain)
                .disabled(!modelo.puedeIniciarSiguienteRonda)
                .opacity(modelo.puedeIniciarSiguienteRonda ? 1 : 0.6)
                .accessibilityIdentifier("salas-siguiente-ronda")
            }
            if let error = modelo.error {
                Text(error)
                    .font(.caption2)
                    .lineLimit(2)
                    .foregroundStyle(estiloRetro ? paleta.coral : .red)
                    .accessibilityIdentifier("salas-error-ronda")
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 70, alignment: .top)
    }
}
