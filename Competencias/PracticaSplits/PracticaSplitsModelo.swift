import SwiftUI

struct IntentoSplits: Codable, Identifiable, Sendable {
    let tiempo: Tiempo
    let fases: [String]
    let parciales: [TimeInterval]

    var id: UUID { tiempo.id }
}

struct SesionSplits: Codable, Identifiable, Sendable {
    let id: UUID
    var nombre: String
    let categoria: String
    var fases: [String]
    var intentos: [IntentoSplits] = []

    static let cantidadFases = 2...10
    fileprivate static let cantidadFasesHistorial = 2...12
    var tiempos: [Tiempo] { intentos.map(\.tiempo) }
    var nombreVisible: String { nombre == "\(categoria) · Splits" ? categoria : nombre }

    var intentosComparables: [IntentoSplits] {
        intentos.filter {
            $0.fases == fases && $0.parciales.count == fases.count && $0.tiempo.segundosValidos != nil
        }
    }
}

private struct HistorialSplits: Codable, Sendable {
    var sesiones: [SesionSplits] = []
    var seleccion: UUID?
}

@MainActor
final class PracticaSplitsModelo: FuenteCronometroTematico, FuenteEstadisticasTematicas, FuenteHistorialTematico, FuenteSesionesTematicas {
    @Published private var historial = HistorialSplits()
    @Published private(set) var carga = EstadoCargaHistorial.pendiente
    @Published private(set) var estadoScramble = EstadoScramble.preparando
    @Published private(set) var timerState = TimerState()
    @Published private(set) var parciales: [TimeInterval] = []
    @Published private(set) var resultadoCronometro: Tiempo?
    @Published private(set) var guardando = false
    @Published private(set) var cambiosSinGuardar = false
    @Published var avisoRecuperacion = false
    @Published var avisoGuardado = false
    @Published private(set) var ordenTiempos = OrdenLista(criterio: OrdenTiempos.fecha, direccion: .descendente)
    @Published private(set) var ordenSesiones = OrdenLista(criterio: OrdenSesiones.fecha, direccion: .ascendente)
    @Published private(set) var recordsEstadisticos: [Int: ResultadoPB] = [:]
    private(set) var revisionTiempos = 0
    private(set) var revisionEstadisticas = 0

    private let archivo: ArchivoHistorial<HistorialSplits>
    private var tareaScramble: Task<Void, Never>?
    private var vencimientoInspeccion: Task<Void, Never>?
    private var marcaAnterior: TimeInterval = 0

    init() {
        archivo = ArchivoHistorial(
            url: URL.applicationSupportDirectory.appending(path: "CuvoTimer/practica-splits.json"),
            decodificar: { datos in
                let historial = try JSONDecoder().decode(HistorialSplits.self, from: datos)
                guard historial.sesiones.allSatisfy({ sesion in
                    SesionSplits.cantidadFasesHistorial.contains(sesion.fases.count) &&
                        sesion.intentos.allSatisfy { intento in
                            intento.tiempo.esDNFDeInspeccion
                                ? intento.parciales.isEmpty
                                : intento.parciales.count == intento.fases.count
                        }
                }) else { throw CocoaError(.fileReadCorruptFile) }
                return historial
            },
            codificar: { try JSONEncoder().encode($0) }
        )
    }

    var sesiones: [SesionSplits] { historial.sesiones }

    var sesion: SesionSplits? {
        sesiones.first { $0.id == historial.seleccion } ?? sesiones.first
    }

    var scramble: String? {
        if case .listo(let mezcla) = estadoScramble { return mezcla }
        return nil
    }

    var puedeEditar: Bool {
        carga == .listo && !timerState.intentoActivo && !guardando && !cambiosSinGuardar
    }

    var scrambleListo: Bool { scramble != nil && !guardando && !cambiosSinGuardar }

    var sesionActual: Sesion {
        guard let sesion else { return Sesion(tiempos: [], nombre: "", categoria: "") }
        return sesion.comoSesion
    }
    var scrambleActual: String { scramble ?? "" }
    var resumenEstadistico: ResumenEstadisticasPractica { .init(tiempos: sesion?.tiempos ?? []) }
    var tiemposRecorrer: [Tiempo] { ordenarTiempos(sesionActual.tiempos, por: ordenTiempos) }
    var sesionesOrdenadas: [Sesion] { ordenarSesiones(sesiones.map(\.comoSesion), por: ordenSesiones) }
    var esRecordDelUltimoResultado: Bool {
        guard let resultadoCronometro else { return false }
        return resumenEstadistico.mejor?.id == resultadoCronometro.id
    }

    func reintentarScramble() { prepararScramble() }
    func borrarUltimoTiempo(id: UUID) { borrarIntento(id) }
    func eliminarTiempoSeleccionado(tiempo: Tiempo) { borrarIntento(tiempo.id) }
    func establecerPenalizacion(_ penalizacion: PenalizacionTiempo, tiempoID: UUID) {}
    func seleccionarSesion(_ sesion: Sesion) { seleccionar(sesion.id) }
    func cambiarOrdenSesiones(_ criterio: OrdenSesiones) { ordenSesiones.seleccionar(criterio) }

    func cambiarOrdenTiempos(_ criterio: OrdenTiempos) {
        revisionTiempos += 1
        ordenTiempos.seleccionar(criterio)
    }

    func cargarRecordsEstadisticos() async {
        let tiempos = sesionActual.tiempos
        let revision = revisionEstadisticas
        let tarea = Task.detached {
            var resultados = [3: PBmo3(tiempos: tiempos)]
            for cantidad in ventanasAoEstadisticas where !Task.isCancelled {
                resultados[cantidad] = PBavg(tiempos: tiempos, cantidad: cantidad)
            }
            return resultados
        }
        let resultado = await withTaskCancellationHandler { await tarea.value } onCancel: { tarea.cancel() }
        guard !Task.isCancelled, revision == revisionEstadisticas else { return }
        recordsEstadisticos = resultado
    }

    func eliminarTodosTiempos() {
        guard puedeEditar, let sesion, let indice = sesiones.firstIndex(where: { $0.id == sesion.id }) else { return }
        historial.sesiones[indice].intentos.removeAll()
        reiniciarCronometro()
        guardar()
    }

    func borrarCategoria(sesionAEliminar: Sesion) {
        guard puedeEditar, sesiones.count > 1 else { return }
        let eliminarActiva = sesion?.id == sesionAEliminar.id
        historial.sesiones.removeAll { $0.id == sesionAEliminar.id }
        if eliminarActiva {
            historial.seleccion = sesiones.first?.id
            reiniciarCronometro()
            prepararScramble()
        }
        guardar()
    }

    func cargar() async {
        guard carga == .pendiente || carga == .error else { return }
        carga = .cargando
        do {
            let resultado = try await archivo.abrir(inicial: HistorialSplits())
            historial = resultado.contenido
            avisoRecuperacion = resultado.recuperado
            carga = .listo
            prepararScramble()
        } catch {
            carga = .error
        }
    }

    func seleccionar(_ id: UUID) {
        guard puedeEditar, sesion?.id != id, sesiones.contains(where: { $0.id == id }) else { return }
        historial.seleccion = id
        reiniciarCronometro()
        prepararScramble()
        guardar()
    }

    func crearSesion(_ nueva: SesionSplits) {
        guard puedeEditar, SesionSplits.cantidadFases.contains(nueva.fases.count),
              !sesiones.contains(where: { $0.id == nueva.id }) else { return }
        historial.sesiones.append(nueva)
        historial.seleccion = nueva.id
        reiniciarCronometro()
        prepararScramble()
        guardar()
    }

    func borrarIntento(_ id: UUID) {
        guard puedeEditar, let sesion,
              let indice = sesiones.firstIndex(where: { $0.id == sesion.id }) else { return }
        historial.sesiones[indice].intentos.removeAll { $0.id == id }
        if resultadoCronometro?.id == id { reiniciarCronometro() }
        guardar()
    }

    func guardar() {
        guard !guardando else { return }
        revisionTiempos += 1
        revisionEstadisticas += 1
        recordsEstadisticos = [:]
        guardando = true
        cambiosSinGuardar = true
        let contenido = historial
        Task {
            defer { guardando = false }
            do {
                try await archivo.guardar(contenido)
                cambiosSinGuardar = false
            } catch {
                avisoGuardado = true
            }
        }
    }

    func prepararScramble() {
        tareaScramble?.cancel()
        guard let categoria = sesion?.categoria else { return }
        estadoScramble = .preparando
        guard let puzzle = ScrambleEngine.Puzzle(categoria: categoria) else {
            estadoScramble = .error
            return
        }
        tareaScramble = Task { [weak self] in
            do {
                let mezcla = try await ScrambleEngine.shared.scramble(puzzle: puzzle)
                try Task.checkCancellation()
                self?.estadoScramble = .listo(mezcla)
            } catch {
                guard !Task.isCancelled else { return }
                self?.estadoScramble = .error
            }
        }
    }

    func iniciarInspeccion() {
        guard scrambleListo, !timerState.intentoActivo else { return }
        reiniciarCronometro()
        let reloj = ContinuousClock()
        let inicio = reloj.now
        timerState.fase = .inspeccion(inicio)
        vencimientoInspeccion = Task { [weak self] in
            do {
                try await reloj.sleep(until: inicio.advanced(by: TimerState.finInspeccion))
            } catch {
                return
            }
            self?.vencerInspeccion(inicio)
        }
    }

    func iniciarResolucion(desdeInspeccion: Bool) {
        guard scrambleListo, !timerState.estaCorriendo, timerState.enInspeccion == desdeInspeccion else { return }
        let ahora = ContinuousClock().now
        var penalizacion = PenalizacionTiempo.ninguna
        if case .inspeccion(let inicio) = timerState.fase {
            guard let valor = TimerState.penalizacionInspeccion(transcurrido: inicio.duration(to: ahora)) else {
                vencerInspeccion(inicio)
                return
            }
            penalizacion = valor
        }
        reiniciarCronometro()
        timerState.fase = .resolucion(ahora, penalizacion)
    }

    // La superficie llama esta acción con cada toque durante la resolución.
    func detenerResolucion() {
        guard case .resolucion(let inicio, let penalizacion) = timerState.fase, let sesion,
              parciales.count < sesion.fases.count else { return }
        let acumulado = TimerState.segundos(desde: inicio)
        let parcial = acumulado - marcaAnterior
        guard parcial >= 0.01 else { return }
        parciales.append(parcial)
        marcaAnterior = acumulado

        if parciales.count == sesion.fases.count {
            registrar(duracion: acumulado, penalizacion: penalizacion)
        }
    }

    func cancelarIntento() {
        guard timerState.intentoActivo else { return }
        reiniciarCronometro()
    }

    private func vencerInspeccion(_ inicio: ContinuousClock.Instant) {
        guard case .inspeccion(let activa) = timerState.fase, activa == inicio else { return }
        registrar(duracion: 0, penalizacion: .dnf)
    }

    private func reiniciarCronometro() {
        vencimientoInspeccion?.cancel()
        vencimientoInspeccion = nil
        timerState = TimerState()
        resultadoCronometro = nil
        parciales = []
        marcaAnterior = 0
    }

    private func registrar(duracion: TimeInterval, penalizacion: PenalizacionTiempo) {
        guard let sesion, let scramble,
              let indice = sesiones.firstIndex(where: { $0.id == sesion.id }) else { return }
        let tiempo = Tiempo(tiempo: duracion, scramble: scramble, fecha: .now,
                            categoria: sesion.categoria, penalizacion: penalizacion)
        historial.sesiones[indice].intentos.append(IntentoSplits(tiempo: tiempo, fases: sesion.fases, parciales: parciales))
        reiniciarCronometro()
        resultadoCronometro = tiempo
        prepararScramble()
        guardar()
    }
}

extension SesionSplits {
    var comoSesion: Sesion { Sesion(id: id, tiempos: tiempos, nombre: nombreVisible, categoria: categoria) }
}
