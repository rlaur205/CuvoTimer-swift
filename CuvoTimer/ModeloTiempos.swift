import Foundation

class Sesion: Codable, Identifiable, Equatable {
    var id: UUID
    var tiempos: [Tiempo]
    var nombre: String
    var categoria: String
    let fechaCreacion: Date?
    
    init(id: UUID = UUID(), tiempos: [Tiempo], nombre: String, categoria: String, fechaCreacion: Date = Date()) {
        self.id = id
        self.tiempos = tiempos
        self.nombre = nombre
        self.categoria = categoria
        self.fechaCreacion = fechaCreacion
    }
    
    // Implementación de Equatable
    static func == (lhs: Sesion, rhs: Sesion) -> Bool {
        return lhs.id == rhs.id &&
               lhs.nombre == rhs.nombre &&
               lhs.categoria == rhs.categoria &&
               lhs.fechaCreacion == rhs.fechaCreacion &&
               lhs.tiempos == rhs.tiempos
    }
}

enum PenalizacionTiempo: String, Codable, CaseIterable, Identifiable, Sendable {
    case dnf
    case masDos
    case ninguna

    var id: Self { self }

    var titulo: String {
        switch self {
        case .dnf: "DNF"
        case .masDos: "+2"
        case .ninguna: "Sin penalización"
        }
    }
}

struct Tiempo: Codable, Identifiable, Equatable {
    var id: UUID
    var tiempo: Double
    var scramble: String
    var fecha: Date
    var categoria: String?
    private var penalizacionGuardada: PenalizacionTiempo?

    // Los tiempos guardados antes de esta función no tienen una penalización.
    var penalizacion: PenalizacionTiempo {
        get { penalizacionGuardada ?? .ninguna }
        set { penalizacionGuardada = newValue == .ninguna ? nil : newValue }
    }

    var esDNFDeInspeccion: Bool { tiempo == 0 && penalizacion == .dnf }

    var segundosValidos: Double? {
        switch penalizacion {
        case .ninguna: tiempo
        case .masDos: tiempo + 2
        case .dnf: nil
        }
    }
    
    init(
        tiempo: Double,
        scramble: String,
        fecha: Date,
        categoria: String? = nil,
        penalizacion: PenalizacionTiempo = .ninguna
    ) {
        self.id = UUID()
        self.tiempo = tiempo
        self.scramble = scramble
        self.fecha = fecha
        self.categoria = categoria
        self.penalizacion = penalizacion
    }
    
    func texto(largo: Bool) -> String {
        let valor = String(formatoTiempo(segundosValidos ?? tiempo).dropLast())
        switch penalizacion {
        case .ninguna: return valor
        case .masDos: return valor + (largo ? "(+2)" : "+")
        case .dnf: return largo ? valor + "(DNF)" : "DNF"
        }
    }

    private enum CodingKeys: String, CodingKey {
        case id, tiempo, scramble, fecha, categoria
        case penalizacionGuardada = "penalizacion"
    }
}

enum OrdenTiempos: String, CaseIterable {
    case fecha = "Fecha"
    case tiempo = "Tiempo"
}

enum OrdenSesiones: String, CaseIterable {
    case fecha = "Fecha"
    case categoria = "Categoría"
    case cantidad = "Cantidad"
}

enum DireccionOrden {
    case ascendente
    case descendente
}

struct OrdenLista<Criterio: Equatable> {
    private(set) var criterio: Criterio
    private(set) var direccion: DireccionOrden

    mutating func seleccionar(_ nuevoCriterio: Criterio) {
        if criterio == nuevoCriterio {
            direccion = direccion == .ascendente ? .descendente : .ascendente
        } else {
            criterio = nuevoCriterio
            direccion = .ascendente
        }
    }

    func ordenar<Elemento>(_ elementos: [Elemento], por precede: (Elemento, Elemento) -> Bool) -> [Elemento] {
        let ascendentes = elementos.sorted(by: precede)
        return direccion == .ascendente ? ascendentes : Array(ascendentes.reversed())
    }
}

struct TimerState {
    enum Fase {
        case reposo
        case inspeccion(ContinuousClock.Instant)
        case resolucion(ContinuousClock.Instant, PenalizacionTiempo)
    }

    static let inspeccionSinPenalizacion = Duration.seconds(15)
    static let finInspeccion = Duration.seconds(17)

    static func penalizacionInspeccion(transcurrido: Duration) -> PenalizacionTiempo? {
        guard transcurrido < finInspeccion else { return nil }
        return transcurrido >= inspeccionSinPenalizacion ? .masDos : .ninguna
    }

    static func segundos(desde inicio: ContinuousClock.Instant) -> TimeInterval {
        let partes = inicio.duration(to: ContinuousClock().now).components
        return Double(partes.seconds) + Double(partes.attoseconds) / 1e18
    }

    var fase: Fase = .reposo
    var tiempoTranscurrido: TimeInterval = 0

    var estaCorriendo: Bool {
        if case .resolucion = fase { return true }
        return false
    }

    var enInspeccion: Bool {
        if case .inspeccion = fase { return true }
        return false
    }

    var intentoActivo: Bool { enInspeccion || estaCorriendo }
}
