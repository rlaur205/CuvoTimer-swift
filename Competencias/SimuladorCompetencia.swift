import Foundation
import Combine

enum AvisoCompetencia: String {
    case recuperado = "El historial de competencias estaba dañado. Se conservó una copia y se abrió un historial nuevo."
    case activa = "Ya tienes una competencia en curso."
    case guardado = "No se pudo guardar la competencia. Vuelve a intentarlo."
}

struct ArchivoCompetencias: Codable, Sendable {
    var activa: CompetenciaSimulada?
    var historial: [CompetenciaSimulada] = []

    static func decodificar(_ datos: Data) throws -> Self {
        let archivo = try JSONDecoder().decode(Self.self, from: datos)
        guard archivo.activa.map({ $0.esValida && $0.resultado == nil }) ?? true,
              archivo.historial.allSatisfy({ $0.esValida && $0.resultado != nil }) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        return archivo
    }
}

@MainActor
final class SimuladorCompetencia: FuenteSuperficieCronometro {
    @Published private var archivo = ArchivoCompetencias()
    @Published private(set) var timerState = TimerState()
    @Published private(set) var preparandoScramble = false
    @Published private(set) var errorScramble = false
    @Published private(set) var intentoPendiente: Tiempo?
    @Published private(set) var cargaHistorial = EstadoCargaHistorial.pendiente
    @Published private var guardadoEnCurso: Task<Bool, Never>?
    @Published var aviso: AvisoCompetencia?

    private let archivoHistorial: ArchivoHistorial<ArchivoCompetencias>
    private var vencimientoInspeccion: Task<Void, Never>?

    init(url: URL = URL.applicationSupportDirectory.appending(path: "CuvoTimer/competencias.json")) {
        archivoHistorial = ArchivoHistorial(
            url: url, decodificar: ArchivoCompetencias.decodificar,
            codificar: { try JSONEncoder().encode($0) }
        )
    }

    var activa: CompetenciaSimulada? { archivo.activa }
    var historial: [CompetenciaSimulada] { archivo.historial }
    var guardando: Bool { guardadoEnCurso != nil }
    var scrambleListo: Bool { activa?.scramblePendiente != nil && intentoPendiente == nil && !guardando }
    var resultadoCronometro: Tiempo? {
        intentoPendiente ?? activa?.rondaActual?.intentos.last
    }

    func cargarHistorial() async {
        guard cargaHistorial == .pendiente || cargaHistorial == .error else { return }
        cargaHistorial = .cargando
        do {
            let resultado = try await archivoHistorial.abrir(inicial: ArchivoCompetencias())
            archivo = resultado.contenido
            aviso = resultado.recuperado ? .recuperado : nil
            cargaHistorial = .listo
        } catch {
            cargaHistorial = .error
        }
    }

    @discardableResult
    func iniciar(_ configuracion: ConfiguracionCompetencia) async -> Bool {
        guard activa == nil else {
            aviso = .activa
            return false
        }
        guard await guardar(ArchivoCompetencias(activa: CompetenciaSimulada(configuracion: configuracion), historial: historial)) else { return false }
        timerState = TimerState()
        errorScramble = false
        return true
    }

    func descartarActiva(_ id: UUID) async {
        guard activa?.id == id, await guardar(ArchivoCompetencias(activa: nil, historial: historial)) else { return }
        intentoPendiente = nil
        preparandoScramble = false
        errorScramble = false
        cancelarIntentoEnCurso()
    }

    func eliminarDelHistorial(_ id: UUID) async {
        var cambios = archivo
        guard let indice = cambios.historial.firstIndex(where: { $0.id == id }) else { return }
        cambios.historial.remove(at: indice)
        _ = await guardar(cambios)
    }

    func prepararScramble() {
        guard let competencia = activa, !competencia.rondaListaParaConfirmar,
              competencia.scramblePendiente == nil, !preparandoScramble else { return }
        guard let puzzle = ScrambleEngine.Puzzle(categoria: competencia.configuracion.categoria) else {
            errorScramble = true
            return
        }
        preparandoScramble = true
        errorScramble = false
        Task { await cargarScramble(puzzle, competenciaID: competencia.id) }
    }

    private func cargarScramble(_ puzzle: ScrambleEngine.Puzzle, competenciaID: UUID) async {
        defer {
            if activa?.id == competenciaID { preparandoScramble = false }
        }

        do {
            let scramble = try await ScrambleEngine.shared.scramble(puzzle: puzzle)
            _ = await guardadoEnCurso?.value
            guard var actual = activa, actual.id == competenciaID,
                  actual.preparar(scramble: scramble) else { return }
            if !(await guardar(ArchivoCompetencias(activa: actual, historial: historial))) {
                errorScramble = true
            }
        } catch {
            guard activa?.id == competenciaID else { return }
            errorScramble = true
        }
    }

    func iniciarInspeccion() {
        guard scrambleListo, !timerState.intentoActivo else { return }
        let reloj = ContinuousClock()
        let inicio = reloj.now
        timerState.fase = .inspeccion(inicio)
        vencimientoInspeccion = Task { [weak self] in
            do {
                try await reloj.sleep(until: inicio.advanced(by: TimerState.finInspeccion))
            } catch {
                return
            }
            self?.vencerInspeccion(inicio: inicio)
        }
    }

    func iniciarResolucion(desdeInspeccion: Bool) {
        guard scrambleListo, desdeInspeccion, case .inspeccion(let inicio) = timerState.fase else { return }
        let ahora = ContinuousClock().now
        guard let penalizacion = TimerState.penalizacionInspeccion(transcurrido: inicio.duration(to: ahora)) else {
            vencerInspeccion(inicio: inicio)
            return
        }
        cancelarVencimiento()
        timerState.fase = .resolucion(ahora, penalizacion)
    }

    func detenerResolucion() {
        guard case .resolucion(let inicio, let penalizacion) = timerState.fase else { return }
        let segundos = TimerState.segundos(desde: inicio)
        guard segundos >= 0.01 else { return }
        registrar(segundos, penalizacion: penalizacion)
    }

    func cancelarIntentoEnCurso() {
        cancelarVencimiento()
        timerState = TimerState()
    }

    private func vencerInspeccion(inicio: ContinuousClock.Instant) {
        guard case .inspeccion(let actual) = timerState.fase, inicio == actual else { return }
        cancelarVencimiento()
        registrar(0, penalizacion: .dnf)
    }

    private func cancelarVencimiento() {
        vencimientoInspeccion?.cancel()
        vencimientoInspeccion = nil
    }

    private func registrar(_ segundos: TimeInterval, penalizacion: PenalizacionTiempo) {
        guard let activa, let scramble = activa.scramblePendiente else { return }
        intentoPendiente = Tiempo(
            tiempo: segundos, scramble: scramble, fecha: Date(),
            categoria: activa.configuracion.categoria, penalizacion: penalizacion
        )
        timerState = TimerState(tiempoTranscurrido: segundos)
        reintentarGuardado()
    }

    func reintentarGuardado() {
        Task { await guardarIntentoPendiente() }
    }

    private func guardarIntentoPendiente() async {
        _ = await guardadoEnCurso?.value
        guard let intentoPendiente, var torneo = activa, torneo.registrar(intentoPendiente) else { return }
        _ = await guardar(ArchivoCompetencias(activa: torneo, historial: historial), confirmaIntento: true)
    }

    func cambiarPenalizacion(_ id: UUID, _ penalizacion: PenalizacionTiempo) async {
        guard var torneo = activa, torneo.penalizar(id, penalizacion: penalizacion) else { return }
        _ = await guardar(ArchivoCompetencias(activa: torneo, historial: historial))
    }

    func confirmarRonda() async -> CompetenciaSimulada? {
        guard var torneo = activa, torneo.confirmarRonda() else { return nil }
        let final = torneo.resultado != nil
        let cambios = final ? ArchivoCompetencias(activa: nil, historial: [torneo] + historial)
            : ArchivoCompetencias(activa: torneo, historial: historial)
        guard await guardar(cambios) else { return nil }
        timerState = TimerState()
        return final ? torneo : nil
    }

    private func guardar(_ siguiente: ArchivoCompetencias, confirmaIntento: Bool = false) async -> Bool {
        guard cargaHistorial == .listo, !guardando else { return false }
        let tarea = Task {
            defer { guardadoEnCurso = nil }
            do {
                try await archivoHistorial.guardar(siguiente)
                archivo = siguiente
                if confirmaIntento { intentoPendiente = nil }
                if aviso == .guardado { aviso = nil }
                return true
            } catch {
                aviso = .guardado
                return false
            }
        }
        guardadoEnCurso = tarea
        return await tarea.value
    }
}
