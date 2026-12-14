import Foundation

enum PromedioCompetencia: Equatable {
    case pendiente
    case dnf
    case tiempo(Int)

    var centesimas: Int? {
        if case .tiempo(let valor) = self { return valor }
        return nil
    }

    func texto(locale: Locale) -> String {
        switch self {
        case .pendiente: "—"
        case .dnf: "DNF"
        case .tiempo(let valor): ConfiguracionCompetencia.texto(valor, locale: locale)
        }
    }
}

enum FormatoCompetencia: String {
    case ao5 = "Ao5"
    case mo3 = "Mo3"

    var cantidadIntentos: Int { self == .ao5 ? 5 : 3 }

    static func para(categoria: String) -> Self {
        ["6x6", "7x7"].contains(categoria) ? .mo3 : .ao5
    }

    func promedio(_ marcas: [Int?]) -> PromedioCompetencia {
        guard marcas.count == cantidadIntentos else { return .pendiente }
        let ordenadas = marcas.sorted { ($0 ?? Int.max) < ($1 ?? Int.max) }
        let cuentan = self == .ao5 ? ordenadas.dropFirst().dropLast() : ordenadas[...]
        let validas = cuentan.compactMap { $0 }
        guard validas.count == 3 else { return .dnf }
        // Los intentos se expresan en centésimas. El promedio se redondea a la centésima más próxima.
        return .tiempo((validas.reduce(0, +) + 1) / 3)
    }
}

struct ConfiguracionCompetencia: Codable, Equatable, Sendable {
    let categoria: String
    let cortes: [Int]

    static let categorias = puzzleList.flatMap(\.eventos)
        .filter { $0.badge != "BLD" }
        .map(\.id)

    var formato: FormatoCompetencia { .para(categoria: categoria) }
    var nombresRondas: [String] { Self.nombresRondas(cortes.count) }

    init?(categoria: String, cortes: [Int]) {
        guard Self.categorias.contains(categoria), (1...4).contains(cortes.count),
              cortes.allSatisfy({ (1...Int.max / 8).contains($0) }) else { return nil }
        self.categoria = categoria
        self.cortes = cortes
    }

    init(from decoder: Decoder) throws {
        let valores = try decoder.container(keyedBy: CodingKeys.self)
        let categoria = try valores.decode(String.self, forKey: .categoria)
        let cortes = try valores.decode([Int].self, forKey: .cortes)
        guard let configuracion = Self(categoria: categoria, cortes: cortes) else {
            throw DecodingError.dataCorruptedError(forKey: .cortes, in: valores, debugDescription: "Configuración de competencia no válida.")
        }
        self = configuracion
    }

    private enum CodingKeys: String, CodingKey { case categoria, cortes }

    static func nombresRondas(_ cantidad: Int) -> [String] {
        switch cantidad {
        case 1: ["Final"]
        case 2: ["Semifinal", "Final"]
        case 3: ["Primera ronda", "Semifinal", "Final"]
        case 4: ["Primera ronda", "Segunda ronda", "Semifinal", "Final"]
        default: []
        }
    }

    static func corte(desde texto: String, locale: Locale) -> Int? {
        let separador = locale.decimalSeparator ?? "."
        let entrada = texto.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: separador, with: ".")
            .replacingOccurrences(of: ",", with: ".")
        let reloj = entrada.split(separator: ":", omittingEmptySubsequences: false)
        guard (1...2).contains(reloj.count), let ultimo = reloj.last else { return nil }
        let partes = ultimo.split(separator: ".", omittingEmptySubsequences: false)
        guard (1...2).contains(partes.count), let segundos = entero(partes[0]) else { return nil }
        let minutos: Int
        if reloj.count == 2 {
            guard let valor = entero(reloj[0]), segundos < 60 else { return nil }
            minutos = valor
        } else {
            minutos = 0
        }

        var fraccion = 0
        if partes.count == 2 {
            guard (1...2).contains(partes[1].count), let valor = entero(partes[1]) else { return nil }
            fraccion = partes[1].count == 1 ? valor * 10 : valor
        }
        // Evita desbordamientos sin recortar un corte introducido por el usuario.
        let (enSegundos, excesoMinutos) = minutos.multipliedReportingOverflow(by: 60)
        let (total, excesoSegundos) = enSegundos.addingReportingOverflow(segundos)
        guard !excesoMinutos, !excesoSegundos, total <= (Int.max / 8 - fraccion) / 100 else { return nil }
        let centesimas = total * 100 + fraccion
        return centesimas > 0 ? centesimas : nil
    }

    private static func entero(_ texto: Substring) -> Int? {
        guard !texto.isEmpty, texto.allSatisfy({ $0 >= "0" && $0 <= "9" }) else { return nil }
        return Int(texto)
    }

    static func texto(_ centesimas: Int, locale: Locale) -> String {
        let segundosTotales = centesimas / 100
        let fraccion = String(format: "%02d", centesimas % 100)
        let separador = locale.decimalSeparator ?? "."
        if segundosTotales < 60 { return "\(segundosTotales)\(separador)\(fraccion)" }
        let segundos = String(format: "%02d", segundosTotales % 60)
        return "\(segundosTotales / 60):\(segundos)\(separador)\(fraccion)"
    }
}

struct RondaCompetencia: Codable, Identifiable, Sendable {
    let indice: Int
    fileprivate(set) var intentos: [Tiempo] = []
    fileprivate(set) var confirmada = false

    var id: Int { indice }

    func promedio(formato: FormatoCompetencia) -> PromedioCompetencia {
        formato.promedio(intentos.map(Self.marca))
    }

    func descartes(formato: FormatoCompetencia) -> Set<UUID> {
        guard formato == .ao5, intentos.count == formato.cantidadIntentos else { return [] }
        let ordenados = intentos.enumerated().sorted {
            let a = Self.marca($0.element) ?? Int.max
            let b = Self.marca($1.element) ?? Int.max
            return (a, $0.offset) < (b, $1.offset)
        }
        return [ordenados[0].element.id, ordenados[4].element.id]
    }

    static func marca(_ tiempo: Tiempo) -> Int? {
        guard let segundos = tiempo.segundosValidos else { return nil }
        return centesimas(segundos)
    }

    static func textoIntento(_ tiempo: Tiempo, locale: Locale) -> String {
        guard let valor = marca(tiempo) else { return "DNF" }
        let texto = ConfiguracionCompetencia.texto(valor, locale: locale)
        return tiempo.penalizacion == .masDos ? texto + " (+2)" : texto
    }

    static func centesimas(_ segundos: Double) -> Int? {
        let valor = (segundos * 100).nextUp.rounded(.down)
        guard valor >= 0, valor < Double(Int.max / 8) else { return nil }
        return Int(valor)
    }
}

enum ResultadoCompetencia: Equatable {
    case campeon
    case finalista
    case eliminado(ronda: Int)
}

enum MetaUltimoIntento: Equatable {
    case asegurada
    case inalcanzable
    case tiempo(Int)
}

struct CompetenciaSimulada: Codable, Identifiable, Sendable {
    let id: UUID
    let fecha: Date
    let configuracion: ConfiguracionCompetencia
    private(set) var rondas: [RondaCompetencia]
    private(set) var scramblePendiente: String?

    init(configuracion: ConfiguracionCompetencia) {
        id = UUID()
        fecha = Date()
        self.configuracion = configuracion
        rondas = [RondaCompetencia(indice: 0)]
        scramblePendiente = nil
    }

    var resultado: ResultadoCompetencia? {
        guard let ultima = rondas.last, ultima.confirmada else { return nil }
        if ultima.indice == configuracion.cortes.count - 1 {
            return clasifica(ronda: ultima) ? .campeon : .finalista
        }
        return clasifica(ronda: ultima) ? nil : .eliminado(ronda: ultima.indice)
    }

    var rondaActual: RondaCompetencia? {
        guard let ronda = rondas.last, !ronda.confirmada else { return nil }
        return ronda
    }

    var rondaListaParaConfirmar: Bool { rondaActual?.intentos.count == configuracion.formato.cantidadIntentos }

    private var tiempos: [Tiempo] { rondas.flatMap(\.intentos) }
    var mejorTiempo: Tiempo? { tiempos.filter { $0.segundosValidos != nil }.min { ($0.segundosValidos ?? 0) < ($1.segundosValidos ?? 0) } }
    var peorTiempo: Tiempo? { tiempos.filter { $0.segundosValidos != nil }.max { ($0.segundosValidos ?? 0) < ($1.segundosValidos ?? 0) } }
    var cantidadDNF: Int { tiempos.count { $0.penalizacion == .dnf } }
    var mejorPromedio: Int? {
        rondas.compactMap { $0.promedio(formato: configuracion.formato).centesimas }.min()
    }

    func clasifica(ronda: RondaCompetencia) -> Bool {
        guard configuracion.cortes.indices.contains(ronda.indice),
              let valor = ronda.promedio(formato: configuracion.formato).centesimas else { return false }
        return valor < configuracion.cortes[ronda.indice]
    }

    var metaUltimoIntento: MetaUltimoIntento? {
        guard let ronda = rondaActual, ronda.intentos.count == configuracion.formato.cantidadIntentos - 1 else { return nil }
        let marcas = ronda.intentos.map(RondaCompetencia.marca)
        let formato = configuracion.formato
        let corte = configuracion.cortes[ronda.indice]

        func alcanza(_ siguiente: Int?) -> Bool {
            guard let valor = formato.promedio(marcas + [siguiente]).centesimas else { return false }
            return valor < corte
        }

        if alcanza(nil) { return .asegurada }
        guard alcanza(1) else { return .inalcanzable }

        var inferior = 1
        var superior = corte * 3
        while inferior < superior {
            let medio = inferior + (superior - inferior + 1) / 2
            if alcanza(medio) { inferior = medio } else { superior = medio - 1 }
        }
        return .tiempo(inferior)
    }

    mutating func preparar(scramble: String) -> Bool {
        guard rondaActual != nil, !rondaListaParaConfirmar,
              scramblePendiente == nil, !scramble.isEmpty else { return false }
        scramblePendiente = scramble
        return true
    }

    mutating func registrar(_ tiempo: Tiempo) -> Bool {
        guard let scramblePendiente, tiempo.scramble == scramblePendiente,
              let ronda = rondaActual, !rondaListaParaConfirmar,
              !ronda.intentos.contains(where: { $0.id == tiempo.id }) else { return false }
        rondas[ronda.indice].intentos.append(tiempo)
        self.scramblePendiente = nil
        return true
    }

    mutating func penalizar(_ id: UUID, penalizacion: PenalizacionTiempo) -> Bool {
        guard rondaListaParaConfirmar, let ronda = rondaActual,
              let indice = ronda.intentos.firstIndex(where: { $0.id == id }),
              !ronda.intentos[indice].esDNFDeInspeccion else { return false }
        rondas[ronda.indice].intentos[indice].penalizacion = penalizacion
        return true
    }

    mutating func confirmarRonda() -> Bool {
        guard rondaListaParaConfirmar, let ronda = rondaActual else { return false }
        rondas[ronda.indice].confirmada = true
        if clasifica(ronda: ronda), ronda.indice + 1 < configuracion.cortes.count {
            rondas.append(RondaCompetencia(indice: ronda.indice + 1))
        }
        return true
    }

    var esValida: Bool {
        guard (1...configuracion.cortes.count).contains(rondas.count) else { return false }
        for (indice, ronda) in rondas.enumerated() {
            guard ronda.indice == indice, ronda.intentos.count <= configuracion.formato.cantidadIntentos,
                  !ronda.confirmada || ronda.intentos.count == configuracion.formato.cantidadIntentos,
                  indice == rondas.count - 1 || (ronda.confirmada && clasifica(ronda: ronda)) else { return false }
        }
        if let scramblePendiente {
            guard !scramblePendiente.isEmpty, rondaActual != nil, !rondaListaParaConfirmar else { return false }
        }
        return rondaActual != nil || resultado != nil
    }
}
