import Foundation
import SwiftUI

enum AvisoHistorialPractica {
    case recuperado
    case guardado
}

@MainActor
class RubikViewModel: ObservableObject {
    private static let claveHistorial = "savedSesiones"
    private static let claveSesionSeleccionada = "sesionSeleccionadaID"

    @Published private(set) var tiemposPrincipal: [Sesion]
    @Published private(set) var sesionActual: Sesion {
        didSet {
            if oldValue.id != sesionActual.id || oldValue.tiempos != sesionActual.tiempos {
                actualizarResumenEstadistico()
            }
        }
    }
    @Published private(set) var tiemposRecorrer: [Tiempo] = []
    private(set) var revisionTiempos = 0
    @Published private(set) var estadoScramble = EstadoScramble.preparando
    @Published private(set) var ordenTiempos = OrdenLista(criterio: OrdenTiempos.fecha, direccion: .descendente)
    @Published private(set) var ordenSesiones = OrdenLista(criterio: OrdenSesiones.fecha, direccion: .ascendente)
    @Published private var idTiempoMostrado: UUID?
    @Published private(set) var cargaHistorial = EstadoCargaHistorial.pendiente
    @Published var avisoHistorial: AvisoHistorialPractica?

    private let preferencias: UserDefaults
    private let archivoHistorial: ArchivoHistorial<[Sesion]>
    private var ultimoGuardado: Task<Void, Error>?
    private var importando = false
    private var tiemposAscendentes: [Tiempo] = []
    private var tiemposDescendentes: [Tiempo]?
    private(set) var revisionEstadisticas = 0
    @Published private(set) var resumenEstadistico = ResumenEstadisticasPractica()
    @Published private(set) var recordsEstadisticos: [Int: ResultadoPB] = [:]
    private var tareaResumen: Task<Void, Never>?

    private func actualizarResumenEstadistico() {
        revisionEstadisticas += 1
        recordsEstadisticos = [:]
        tareaResumen?.cancel()
        let tiempos = sesionActual.tiempos
        if tiempos.count <= 100 {
            resumenEstadistico = ResumenEstadisticasPractica(tiempos: tiempos)
            return
        }
        resumenEstadistico = ResumenEstadisticasPractica()
        tareaResumen = Task { [weak self] in
            let calculo = Task.detached(priority: .userInitiated) {
                ResumenEstadisticasPractica(tiempos: tiempos)
            }
            let resumen = await withTaskCancellationHandler {
                await calculo.value
            } onCancel: {
                calculo.cancel()
            }
            guard !Task.isCancelled else { return }
            self?.resumenEstadistico = resumen
        }
    }

    func cargarRecordsEstadisticos() async {
        guard recordsEstadisticos.isEmpty, !sesionActual.tiempos.isEmpty else { return }
        let revision = revisionEstadisticas
        let tiempos = sesionActual.tiempos
        let calculo = Task.detached(priority: .userInitiated) {
            var records = [3: PBmo3(tiempos: tiempos)]
            for cantidad in ventanasAoEstadisticas {
                guard !Task.isCancelled else { break }
                records[cantidad] = PBavg(tiempos: tiempos, cantidad: cantidad)
            }
            return records
        }
        let records = await withTaskCancellationHandler {
            await calculo.value
        } onCancel: {
            calculo.cancel()
        }
        guard !Task.isCancelled, revision == revisionEstadisticas else { return }
        recordsEstadisticos = records
    }

    private var puedeEditarHistorial: Bool { cargaHistorial == .listo && !importando }

    var sesionesOrdenadas: [Sesion] {
        ordenarSesiones(tiemposPrincipal, por: ordenSesiones)
    }

    var scrambleActual: String {
        if case .listo(let scramble) = estadoScramble { return scramble }
        return ""
    }

    var scrambleListo: Bool {
        if puedeEditarHistorial, case .listo = estadoScramble { return true }
        return false
    }

    var resultadoCronometro: Tiempo? {
        guard let ultimo = sesionActual.tiempos.last, ultimo.id == idTiempoMostrado else { return nil }
        return ultimo
    }

    @Published private(set) var timerState = TimerState()
    private var vencimientoInspeccion: Task<Void, Never>?

    init(
        urlHistorial: URL = URL.applicationSupportDirectory.appending(path: "CuvoTimer/sesiones.json"),
        preferencias: UserDefaults = .standard
    ) {
        self.preferencias = preferencias
        archivoHistorial = ArchivoHistorial(url: urlHistorial, decodificar: Self.decodificarSesiones, codificar: Self.codificarSesiones)
        let sesiones = Self.sesionesIniciales()
        tiemposPrincipal = sesiones
        sesionActual = sesiones[0]
    }

    func cargarHistorial() async {
        guard cargaHistorial == .pendiente || cargaHistorial == .error else { return }
        cargaHistorial = .cargando
        let resultado: (contenido: [Sesion], recuperado: Bool)
        do {
            resultado = try await archivoHistorial.abrir(
                inicial: tiemposPrincipal,
                legado: preferencias.data(forKey: Self.claveHistorial)
            )
        } catch {
            cargaHistorial = .error
            return
        }
        tiemposPrincipal = resultado.contenido
        sesionActual = recuperarSeleccion(en: resultado.contenido) ?? resultado.contenido[0]
        guardarSeleccion()
        actualizarTiempos()
        avisoHistorial = resultado.recuperado ? .recuperado : nil
        cargaHistorial = .listo

        ScrambleService.shared.alPrimerScramble = { [weak self] categoria in
            guard let self, self.estadoScramble == .preparando,
                  categoria == self.sesionActual.categoria else { return }
            self.nuevoScramble()
        }
        ScrambleService.shared.alFallar = { [weak self] categoria in
            guard let self, self.estadoScramble == .preparando,
                  categoria == self.sesionActual.categoria else { return }
            self.estadoScramble = .error
        }
        estadoScramble = ScrambleService.shared.siguiente(categoria: sesionActual.categoria)
    }

    private nonisolated static func decodificarSesiones(_ datos: Data) throws -> [Sesion] {
        let decodificador = JSONDecoder()
        decodificador.dateDecodingStrategy = .custom { decoder in
            let valor = try decoder.singleValueContainer()
            if let segundos = try? valor.decode(Double.self) {
                return Date(timeIntervalSinceReferenceDate: segundos)
            }
            return try Date.ISO8601FormatStyle().parse(valor.decode(String.self))
        }
        let sesiones = try decodificador.decode([Sesion].self, from: datos)
        guard !sesiones.isEmpty else { throw CocoaError(.fileReadCorruptFile) }
        return sesiones
    }

    private static func sesionesIniciales() -> [Sesion] {
        [
            Sesion(tiempos: [], nombre: "Standard", categoria: "3x3"),
            Sesion(tiempos: [], nombre: "Standard2", categoria: "2x2"),
            Sesion(tiempos: [], nombre: "Standard4", categoria: "4x4"),
            Sesion(tiempos: [], nombre: "Standard3", categoria: "5x5"),
            Sesion(tiempos: [], nombre: "Standard6", categoria: "5x5")
        ]
    }

    private func recuperarSeleccion(en sesiones: [Sesion]) -> Sesion? {
        if let valor = preferencias.string(forKey: Self.claveSesionSeleccionada),
           let id = UUID(uuidString: valor) {
            return sesiones.first { $0.id == id }
        }

        // Las versiones anteriores guardaban únicamente el nombre y la categoría.
        let nombre = preferencias.string(forKey: "nombreSeleccionada") ?? "Standard"
        let categoria = preferencias.string(forKey: "categoriaSeleccionada") ?? "3x3"
        return sesiones.first { $0.nombre == nombre && $0.categoria == categoria }
    }

    private func guardarSeleccion() {
        preferencias.set(sesionActual.id.uuidString, forKey: Self.claveSesionSeleccionada)
    }

    private func guardarSesiones() {
        _ = encolarGuardado(tiemposPrincipal, avisarError: true)
    }

    private func encolarGuardado(_ sesiones: [Sesion], avisarError: Bool) -> Task<Void, Error> {
        let anterior = ultimoGuardado
        let archivo = archivoHistorial
        let tarea = Task { [weak self] in
            _ = await anterior?.result
            do {
                try await archivo.guardar(sesiones)
                if self?.avisoHistorial == .guardado { self?.avisoHistorial = nil }
            } catch {
                if avisarError { self?.avisoHistorial = .guardado }
                throw error
            }
        }
        ultimoGuardado = tarea
        return tarea
    }

    func reintentarGuardado() {
        guard puedeEditarHistorial else { return }
        avisoHistorial = nil
        guardarSesiones()
    }

    private nonisolated static func codificarSesiones(_ sesiones: [Sesion]) throws -> Data {
        let codificador = JSONEncoder()
        codificador.dateEncodingStrategy = .custom { fecha, encoder in
            var valor = encoder.singleValueContainer()
            let segundos = fecha.timeIntervalSinceReferenceDate
            // Las fechas con fracciones se guardan como número para conservar su precisión.
            if segundos.rounded(.towardZero) == segundos {
                try valor.encode(Date.ISO8601FormatStyle().format(fecha))
            } else {
                try valor.encode(segundos)
            }
        }
        return try codificador.encode(sesiones)
    }

    private func actualizarTiempos() {
        tiemposAscendentes = ordenarTiempos(sesionActual.tiempos, por: OrdenLista(
            criterio: ordenTiempos.criterio, direccion: .ascendente
        ))
        tiemposDescendentes = nil
        publicarTiemposOrdenados()
    }

    private func publicarTiemposOrdenados() {
        let tiempos: [Tiempo]
        if ordenTiempos.direccion == .descendente {
            let inversos = tiemposDescendentes ?? Array(tiemposAscendentes.reversed())
            tiemposDescendentes = inversos
            tiempos = inversos
        } else {
            tiempos = tiemposAscendentes
        }
        if !tiemposRecorrer.elementsEqual(tiempos, by: { $0.id == $1.id }) {
            revisionTiempos += 1
        }
        tiemposRecorrer = tiempos
    }

    private func guardarCambiosSesionActual() {
        if let indice = tiemposPrincipal.firstIndex(where: { $0.id == sesionActual.id }) {
            tiemposPrincipal[indice] = sesionActual
        }
        actualizarTiempos()
        guardarSesiones()
    }

    func eliminarTiempoSeleccionado(tiempo: Tiempo) {
        guard puedeEditarHistorial,
              let indice = sesionActual.tiempos.firstIndex(where: { $0.id == tiempo.id }) else { return }
        sesionActual.tiempos.remove(at: indice)
        if idTiempoMostrado == tiempo.id {
            limpiarResultadoCronometro()
        }
        guardarCambiosSesionActual()
    }

    func eliminarTodosTiempos() {
        guard puedeEditarHistorial else { return }
        sesionActual.tiempos.removeAll()
        limpiarResultadoCronometro()
        guardarCambiosSesionActual()
    }

    func establecerPenalizacion(_ penalizacion: PenalizacionTiempo, tiempoID: UUID) {
        guard puedeEditarHistorial, let indice = sesionActual.tiempos.firstIndex(where: { $0.id == tiempoID }),
              !sesionActual.tiempos[indice].esDNFDeInspeccion else { return }

        if sesionActual.tiempos.last?.id == tiempoID {
            idTiempoMostrado = tiempoID
        }
        guard sesionActual.tiempos[indice].penalizacion != penalizacion else { return }

        sesionActual.tiempos[indice].penalizacion = penalizacion
        guardarCambiosSesionActual()
    }

    func cambiarOrdenTiempos(_ criterio: OrdenTiempos) {
        let cambiaCriterio = criterio != ordenTiempos.criterio
        ordenTiempos.seleccionar(criterio)
        if cambiaCriterio {
            actualizarTiempos()
        } else {
            publicarTiemposOrdenados()
        }
    }

    func cambiarOrdenSesiones(_ criterio: OrdenSesiones) {
        ordenSesiones.seleccionar(criterio)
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
        guard scrambleListo, !timerState.estaCorriendo,
              timerState.enInspeccion == desdeInspeccion else { return }

        var penalizacion = PenalizacionTiempo.ninguna
        if case .inspeccion(let inicio) = timerState.fase {
            let transcurrido = inicio.duration(to: ContinuousClock().now)
            guard let resultado = TimerState.penalizacionInspeccion(transcurrido: transcurrido) else {
                vencerInspeccion(inicio: inicio)
                return
            }
            penalizacion = resultado
            cancelarVencimientoInspeccion()
        }

        idTiempoMostrado = nil
        timerState = TimerState(fase: .resolucion(ContinuousClock().now, penalizacion))
    }

    func detenerResolucion() {
        guard case .resolucion(let inicio, let penalizacion) = timerState.fase else { return }
        let duracion = TimerState.segundos(desde: inicio)
        timerState = TimerState(tiempoTranscurrido: duracion)
        guard duracion >= 0.01 else { return }

        registrarTiempo(duracion, penalizacion: penalizacion)
    }

    private func vencerInspeccion(inicio: ContinuousClock.Instant) {
        guard case .inspeccion(let activa) = timerState.fase, activa == inicio else { return }
        cancelarVencimientoInspeccion()
        timerState = TimerState()
        registrarTiempo(0, penalizacion: .dnf)
    }

    private func cancelarVencimientoInspeccion() {
        vencimientoInspeccion?.cancel()
        vencimientoInspeccion = nil
    }

    private func registrarTiempo(_ duracion: TimeInterval, penalizacion: PenalizacionTiempo) {
        guard case .listo(let scramble) = estadoScramble else { return }
        let tiempo = Tiempo(
            tiempo: duracion,
            scramble: scramble,
            fecha: Date(),
            categoria: sesionActual.categoria,
            penalizacion: penalizacion
        )
        sesionActual.tiempos.append(tiempo)
        idTiempoMostrado = tiempo.id
        guardarCambiosSesionActual()
        nuevoScramble()
    }

    func borrarUltimoTiempo(id: UUID) {
        guard puedeEditarHistorial, !timerState.intentoActivo, sesionActual.tiempos.last?.id == id else { return }
        sesionActual.tiempos.removeLast()
        limpiarResultadoCronometro()
        guardarCambiosSesionActual()
        nuevoScramble()
    }

    private func limpiarResultadoCronometro() {
        idTiempoMostrado = nil
        if !timerState.intentoActivo { timerState.tiempoTranscurrido = 0 }
    }

    func seleccionarSesion(_ sesion: Sesion) {
        guard puedeEditarHistorial, !timerState.intentoActivo,
              let guardada = tiemposPrincipal.first(where: { $0.id == sesion.id }) else { return }
        sesionActual = guardada
        guardarSeleccion()
        actualizarTiempos()
        nuevoScramble()
    }

    func crearSesion(nombre: String, categoria: String) -> Bool {
        let nombreLimpio = nombre.trimmingCharacters(in: .whitespacesAndNewlines)
        guard puedeEditarHistorial, !nombreLimpio.isEmpty, nombreLimpio.count <= limiteNombreSesion else { return false }
        tiemposPrincipal.append(Sesion(tiempos: [], nombre: nombreLimpio, categoria: categoria))
        guardarSesiones()
        return true
    }

    func importarSesiones(_ sesiones: [ImportacionTiempos.Sesion]) async throws -> Int {
        guard puedeEditarHistorial, !timerState.intentoActivo else { throw CocoaError(.fileWriteUnknown) }
        var ids = Set(tiemposPrincipal.map(\.id))
        let nuevas = sesiones.filter { ids.insert($0.id).inserted }.map { sesion in
            let tiempos = sesion.tiempos.map { registro in
                Tiempo(
                    tiempo: Double(registro.milisegundos) / 1000,
                    scramble: registro.scramble,
                    fecha: registro.fecha,
                    categoria: sesion.categoria,
                    penalizacion: registro.penalizacion
                )
            }
            return Sesion(id: sesion.id, tiempos: tiempos, nombre: sesion.nombre, categoria: sesion.categoria)
        }
        guard !nuevas.isEmpty else { return 0 }
        importando = true
        defer { importando = false }
        let historial = tiemposPrincipal + nuevas
        try await encolarGuardado(historial, avisarError: false).value
        tiemposPrincipal = historial
        return nuevas.count
    }

    func borrarCategoria(sesionAEliminar: Sesion) {
        guard puedeEditarHistorial, !timerState.intentoActivo, tiemposPrincipal.count > 1,
              let index = tiemposPrincipal.firstIndex(where: { $0.id == sesionAEliminar.id }) else { return }
        tiemposPrincipal.remove(at: index)
        if sesionActual.id == sesionAEliminar.id, let primeraSesion = tiemposPrincipal.first {
            seleccionarSesion(primeraSesion)
        }
        guardarSesiones()
    }

    func reintentarScramble() {
        guard estadoScramble == .error else { return }
        nuevoScramble()
    }

    private func nuevoScramble() {
        estadoScramble = ScrambleService.shared.siguiente(categoria: sesionActual.categoria)
    }
}
