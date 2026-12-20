import Foundation
import Combine
import CryptoKit
import Security
import Network

struct EdicionResultadoSala: Codable, Equatable {
    enum Penalizacion: String, Codable {
        case correcto = "ok"
        case masDos = "plus_two"
        case dnf
    }

    let baseMilliseconds: Int
    let originalInspectionPlusTwo: Bool
    let penalty: Penalizacion
    let revision: Int

    var masDosAplicado: Bool { penalty != .dnf && (originalInspectionPlusTwo || penalty == .masDos) }
    var milisegundos: Int? { penalty == .dnf ? nil : baseMilliseconds + (masDosAplicado ? 2000 : 0) }

    func cambiando(_ penalizacion: Penalizacion) -> Self {
        Self(baseMilliseconds: baseMilliseconds, originalInspectionPlusTwo: originalInspectionPlusTwo,
             penalty: penalizacion, revision: revision + 1)
    }
}

struct ParticipanteSala: Identifiable, Equatable {
    enum Rol: String, Codable {
        case anfitrion = "host"
        case invitado = "guest"
    }

    enum ModoTorneo: String, Codable {
        case competidor = "competitor"
        case espectador = "spectator"
    }

    let id: String
    let nombre: String
    let rol: Rol
    var modoTorneo: ModoTorneo = .competidor
}

struct SalaOnline: Equatable {
    let codigo: String
    let participantes: [ParticipanteSala]
    let esAnfitrion: Bool
    let categoria: String?
    let categoriaProvisional: String?
    let ronda: RondaSala?

    var competidores: [ParticipanteSala] { participantes.filter { $0.modoTorneo == .competidor } }
}

struct JugadorRonda: Codable, Identifiable, Equatable {
    enum Estado: String, Codable {
        case listo = "ready"
        case inspeccionando = "inspecting"
        case resolviendo = "solving"
        case terminado = "finished"

        var orden: Int {
            switch self {
            case .listo: 0
            case .inspeccionando: 1
            case .resolviendo: 2
            case .terminado: 3
            }
        }
    }

    let id: String
    let nombre: String
    let rol: ParticipanteSala.Rol
    let estado: Estado
    let milisegundos: Int?
    let penalizacionInspeccionMasDos: Bool
    let solves: Int
    let mediaEnMilisegundos: Int?
    let ultimoEnMilisegundos: Int?
    let ultimoEsDNF: Bool
    let resultadosRecientes: [ResultadoHistorialSala]?
    let puntos: Int
    let ultimaRondaGanada: Int?
    let resultadoEliminado: Bool
    let edicionResultado: EdicionResultadoSala?

    enum CodingKeys: String, CodingKey {
        case id
        case nombre = "name"
        case rol = "role"
        case estado = "status"
        case milisegundos = "milliseconds"
        case penalizacionInspeccionMasDos = "inspectionPlusTwo"
        case solves = "solveCount"
        case mediaEnMilisegundos = "averageMilliseconds"
        case ultimoEnMilisegundos = "lastMilliseconds"
        case ultimoEsDNF = "lastIsDnf"
        case resultadosRecientes = "recentResults"
        case puntos = "points"
        case ultimaRondaGanada = "lastWinRound"
        case resultadoEliminado = "resultRemoved"
        case edicionResultado = "editableResult"
    }

    private enum ClaveAnterior: String, CodingKey { case edicionTorneo = "tournamentResult" }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        nombre = try container.decode(String.self, forKey: .nombre)
        rol = try container.decode(ParticipanteSala.Rol.self, forKey: .rol)
        estado = try container.decode(Estado.self, forKey: .estado)
        milisegundos = try container.decodeIfPresent(Int.self, forKey: .milisegundos)
        penalizacionInspeccionMasDos = try container.decodeIfPresent(Bool.self, forKey: .penalizacionInspeccionMasDos) ?? false
        let resultadoAnterior = estado == .terminado ? milisegundos : nil
        solves = try container.decodeIfPresent(Int.self, forKey: .solves) ?? (resultadoAnterior == nil ? 0 : 1)
        mediaEnMilisegundos = try container.decodeIfPresent(Int.self, forKey: .mediaEnMilisegundos) ?? resultadoAnterior
        ultimoEnMilisegundos = try container.decodeIfPresent(Int.self, forKey: .ultimoEnMilisegundos) ?? resultadoAnterior
        ultimoEsDNF = try container.decodeIfPresent(Bool.self, forKey: .ultimoEsDNF) ?? false
        resultadosRecientes = try container.decodeIfPresent([ResultadoHistorialSala].self, forKey: .resultadosRecientes)
        puntos = try container.decodeIfPresent(Int.self, forKey: .puntos) ?? 0
        ultimaRondaGanada = try container.decodeIfPresent(Int.self, forKey: .ultimaRondaGanada)
        resultadoEliminado = try container.decodeIfPresent(Bool.self, forKey: .resultadoEliminado) ?? false
        edicionResultado = try container.decodeIfPresent(EdicionResultadoSala.self, forKey: .edicionResultado)
            ?? decoder.container(keyedBy: ClaveAnterior.self).decodeIfPresent(EdicionResultadoSala.self, forKey: .edicionTorneo)
    }

    private init(conservando jugador: JugadorRonda, resultadosRecientes: [ResultadoHistorialSala]?, puntos: Int, ultimaRondaGanada: Int?) {
        id = jugador.id
        nombre = jugador.nombre
        rol = jugador.rol
        estado = jugador.estado
        milisegundos = jugador.milisegundos
        penalizacionInspeccionMasDos = jugador.penalizacionInspeccionMasDos
        solves = jugador.solves
        mediaEnMilisegundos = jugador.mediaEnMilisegundos
        ultimoEnMilisegundos = jugador.ultimoEnMilisegundos
        ultimoEsDNF = jugador.ultimoEsDNF
        self.resultadosRecientes = resultadosRecientes
        self.puntos = puntos
        self.ultimaRondaGanada = ultimaRondaGanada
        resultadoEliminado = jugador.resultadoEliminado
        edicionResultado = jugador.edicionResultado
    }

    func conservandoResultadosMasCompletos(de otro: JugadorRonda) -> JugadorRonda {
        let recientes = solves == otro.solves && (otro.resultadosRecientes?.count ?? 0) > (resultadosRecientes?.count ?? 0)
            ? otro.resultadosRecientes : resultadosRecientes
        let rondaGanada = [ultimaRondaGanada, otro.ultimaRondaGanada].compactMap { $0 }.max()
        return JugadorRonda(conservando: self, resultadosRecientes: recientes,
                            puntos: max(puntos, otro.puntos), ultimaRondaGanada: rondaGanada)
    }
}

struct JugadorModeracionSala: Decodable, Identifiable, Equatable {
    let id: String
    let name: String
    let connected: Bool
    let removed: Bool
    let hasStats: Bool
}

enum AccionModeracionSala: String {
    case expulsar = "remove"
    case borrar = "erase"
    case readmitir = "readmit"
}

struct RondaSala: Decodable, Identifiable, Equatable {
    let id: String
    let numero: Int
    let scramble: String
    let categoria: String
    let inspeccion: Bool
    let jugadores: [JugadorRonda]
    let jugadoresNoConvocados: [JugadorRonda]
    let ultimaRondaPuntuada: Int?
    let revisionModeracion: Int
    let torneo: TorneoOnline?
    let revisionResultado: Int?

    enum CodingKeys: String, CodingKey {
        case id, scramble
        case categoria = "category"
        case inspeccion = "inspection"
        case numero = "number"
        case jugadores = "players"
        case jugadoresNoConvocados = "nonRoundPlayers"
        case ultimaRondaPuntuada = "lastScoredRound"
        case revisionModeracion = "moderationRevision"
        case torneo = "tournament"
        case revisionResultado = "resultRevision"
        case revisionTorneoAnterior = "tournamentRevision"
    }

    init(id: String, numero: Int = 1, scramble: String, jugadores: [JugadorRonda], ultimaRondaPuntuada: Int? = nil, categoria: String = "3x3", inspeccion: Bool = false,
         jugadoresNoConvocados: [JugadorRonda] = [], revisionModeracion: Int = 0, torneo: TorneoOnline? = nil, revisionResultado: Int? = nil) {
        self.id = id
        self.numero = numero
        self.scramble = scramble
        self.categoria = categoria
        self.inspeccion = inspeccion
        self.jugadores = jugadores
        self.jugadoresNoConvocados = jugadoresNoConvocados
        self.ultimaRondaPuntuada = ultimaRondaPuntuada
        self.revisionModeracion = revisionModeracion
        self.torneo = torneo
        self.revisionResultado = revisionResultado
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        numero = try container.decodeIfPresent(Int.self, forKey: .numero) ?? 1
        let mezcla = try container.decode(String.self, forKey: .scramble)
        let evento = try container.decodeIfPresent(String.self, forKey: .categoria) ?? "3x3"
        categoria = evento
        scramble = evento == "Megaminx" ? Generadores5x5Megaminx.filasMegaminx(mezcla) : mezcla
        inspeccion = try container.decodeIfPresent(Bool.self, forKey: .inspeccion) ?? false
        jugadores = try container.decodeIfPresent([JugadorRonda].self, forKey: .jugadores) ?? []
        jugadoresNoConvocados = try container.decodeIfPresent([JugadorRonda].self, forKey: .jugadoresNoConvocados) ?? []
        ultimaRondaPuntuada = try container.decodeIfPresent(Int.self, forKey: .ultimaRondaPuntuada)
        revisionModeracion = try container.decodeIfPresent(Int.self, forKey: .revisionModeracion) ?? 0
        torneo = try container.decodeIfPresent(TorneoOnline.self, forKey: .torneo)
        revisionResultado = try container.decodeIfPresent(Int.self, forKey: .revisionResultado)
            ?? container.decodeIfPresent(Int.self, forKey: .revisionTorneoAnterior)
    }

    var jugadoresPorPuntos: [JugadorRonda] { ordenar(jugadores, porPuntos: true) }
    var jugadoresPorMedia: [JugadorRonda] { ordenar(jugadores, porPuntos: false) }

    var clasificacion: [JugadorRonda] {
        let convocados = Set(jugadores.map(\.id))
        return jugadores + jugadoresNoConvocados.filter { !convocados.contains($0.id) }
    }

    func clasificacionOrdenada(porPuntos: Bool) -> [JugadorRonda] {
        ordenar(clasificacion, porPuntos: porPuntos)
    }

    private func ordenar(_ lista: [JugadorRonda], porPuntos: Bool) -> [JugadorRonda] {
        lista.sorted { izquierda, derecha in
            if porPuntos, izquierda.puntos != derecha.puntos { return izquierda.puntos > derecha.puntos }
            switch (izquierda.mediaEnMilisegundos, derecha.mediaEnMilisegundos) {
            case let (a?, b?) where a != b: return a < b
            case (_?, nil): return true
            case (nil, _?): return false
            default:
                let orden = izquierda.nombre.localizedCaseInsensitiveCompare(derecha.nombre)
                return orden == .orderedSame ? izquierda.id < derecha.id : orden == .orderedAscending
            }
        }
    }
}

struct ResultadoHistorialSala: Codable, Identifiable, Equatable {
    let numeroRonda: Int
    let milisegundos: Int?
    let categoria: String
    private let motivoDNF: String?
    private let inspectionPlusTwo: Bool?
    var milisegundosBase: Int? {
        guard inspectionPlusTwo == true, let milisegundos, milisegundos >= 2_010 else { return nil }
        return milisegundos - 2_000
    }
    var id: Int { numeroRonda }

    var explicacionDNF: String? {
        guard milisegundos == nil else { return nil }
        switch motivoDNF {
        case "inspection_timeout": return String(localized: "Se agotó la inspección")
        case "interrupted": return String(localized: "Intento interrumpido")
        case "manual": return String(localized: "DNF marcado por el jugador")
        case "host_closed": return String(localized: "Ronda cerrada por el anfitrión")
        case "player_removed": return String(localized: "Expulsado por el anfitrión")
        default: return nil
        }
    }

    enum CodingKeys: String, CodingKey {
        case inspectionPlusTwo
        case motivoDNF = "dnfReason"
        case numeroRonda = "roundNumber"
        case milisegundos = "milliseconds"
        case categoria = "category"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        inspectionPlusTwo = try container.decodeIfPresent(Bool.self, forKey: .inspectionPlusTwo)
        motivoDNF = try container.decodeIfPresent(String.self, forKey: .motivoDNF)
        numeroRonda = try container.decode(Int.self, forKey: .numeroRonda)
        milisegundos = try container.decodeIfPresent(Int.self, forKey: .milisegundos)
        categoria = try container.decodeIfPresent(String.self, forKey: .categoria) ?? "3x3"
    }
}

struct PaginaHistorialSala: Decodable {
    let version: Int
    let resultados: [ResultadoHistorialSala]
    let siguienteAntesDe: Int?

    enum CodingKeys: String, CodingKey {
        case version
        case resultados = "results"
        case siguienteAntesDe = "nextBefore"
    }
}

private struct ParticipanteRemoto: Decodable {
    let id: String
    let name: String
    let role: ParticipanteSala.Rol?
    let tournamentRole: ParticipanteSala.ModoTorneo?
}

private struct EstadoSalaRemoto: Decodable {
    let version: Int
    let type: String
    let managedHost: Bool?
    let presence: [String: String]?
    let hostReconnecting: Bool?
    let aliasTags: [String: Int]?
    let moderationPlayers: [JugadorModeracionSala]?
    let participants: [ParticipanteRemoto]
    let category: String?
    let round: RondaSala?
    let tournamentEdition: Int?
    let tournamentRoleRevision: Int?
    let previousTournament: TorneoOnline?
    let reason: String?
}

private struct RondaIniciada: Decodable {
    let version: Int
    let round: RondaSala
}

private struct SalaCreada: Decodable {
    let version: Int
    let code: String
    let hostToken: String
}

private struct SalaEncontrada: Decodable {
    let version: Int
    let code: String
}

private struct ErrorRemoto: Decodable {
    let error: String
    let expiresAt: Double?
}

private enum ErrorSala: Error {
    case configuracion
    case codigoInvalido
    case nombreInvalido
    case salaNoEncontrada
    case salaEnPausa(Date?)
    case salaCaducada
    case salaCerrada
    case rondaCerrada
    case intentoEnConflicto
    case accesoGuardado
    case expulsado
    case torneoIniciado
    case formatoTorneoInvalido
    case respuesta
}

@MainActor
final class SalasOnlineViewModel: ObservableObject {
    @Published private(set) var sala: SalaOnline? {
        didSet {
            if let sala, let torneo = sala.ronda?.torneo, torneo.finished, oldValue?.ronda?.torneo?.finished != true {
                guardarTorneo(torneo, codigo: sala.codigo, categoria: sala.categoria ?? "3x3")
            }
            guard oldValue?.ronda?.id != sala?.ronda?.id else { return }
            rondaListaTrasEspectar = nil
            rondaInterrumpida = nil
            rondaIntentoRechazado = nil
            intentoVivo = nil
            guard let anterior = oldValue?.ronda, let actual = sala?.ronda, let jugadorLocalID,
                  oldValue?.codigo == sala?.codigo,
                  !anterior.jugadores.contains(where: { $0.id == jugadorLocalID }),
                  actual.jugadores.contains(where: { $0.id == jugadorLocalID && $0.estado == .listo }) else { return }
            rondaListaTrasEspectar = actual.id
        }
    }
    @Published private(set) var rondaListaTrasEspectar: String?
    @Published private(set) var rondaInterrumpida: String?
    @Published private(set) var rondaIntentoRechazado: String?
    @Published private(set) var conectando = false
    @Published private(set) var error: String?
    @Published private(set) var desconectada = false
    @Published private(set) var iniciandoRonda = false
    @Published private(set) var repitiendoTorneo = false
    @Published private(set) var entradaEspectador: (codigo: String, nombre: String)?
    @Published private(set) var rolTorneoPendiente: String?
    @Published private(set) var jugadorLocalID: String?
    @Published private(set) var resultadoPendiente = false
    @Published private(set) var enviandoResultado = false
    @Published private(set) var avisoResultado: String?
    @Published private(set) var presencia: [String: String] = [:]
    @Published private(set) var aliasTags: [String: Int] = [:]
    @Published private(set) var relevoPendiente = false
    @Published var inspeccionSiguiente: Bool?
    @Published private(set) var gestionAnfitrion = false
    @Published private(set) var cediendoAnfitrion = false
    @Published private(set) var cerrandoSala = false
    @Published private(set) var errorCierreSala: String?
    @Published private(set) var jugadoresModeracion: [JugadorModeracionSala]?
    @Published private(set) var moderando = false
    @Published private(set) var codigoParaVolver: String?
    @Published private(set) var salaCaducada = false

    private struct SalaGuardada: Codable {
        let datos: Conexion
        var ofrecerVolver: Bool
    }
    let esTorneo: Bool
    private var edicionTorneo = 0
    private var revisionRolesTorneo = 0
    @Published var formatoTorneo = FormatoTorneoOnline()
    private var rutaSalas: String { esTorneo ? "v1/tournaments" : "v1/rooms" }
    private let llaveroSala: LlaveroCuenta
    private var guardada: SalaGuardada?

    init(esTorneo: Bool = false) {
        self.esTorneo = esTorneo
        llaveroSala = LlaveroCuenta(servicio: esTorneo ? "com.cuvotimer.torneos" : "com.cuvotimer.salas")
        llaveroIntento = LlaveroCuenta(servicio: esTorneo ? "com.cuvotimer.intento-torneo" : "com.cuvotimer.intento-sala")
        guardada = try? leerSalaGuardada()
        if guardada?.datos.servidor == (try? direccionServidor()), guardada?.ofrecerVolver == true {
            codigoParaVolver = guardada?.datos.codigo
        }
    }

    private func leerSalaGuardada() throws -> SalaGuardada? {
        do {
            guard let datos = try llaveroSala.leer() else { return nil }
            return try JSONDecoder().decode(SalaGuardada.self, from: datos)
        } catch {
            throw ErrorSala.accesoGuardado
        }
    }

    private func guardar(_ datos: Conexion, ofrecerVolver: Bool) throws {
        let registro = SalaGuardada(datos: datos, ofrecerVolver: ofrecerVolver)
        if let anterior = guardada?.datos, anterior.codigo != datos.codigo || anterior.servidor != datos.servidor {
            try llaveroMembresia(anterior.servidor, codigo: anterior.codigo).guardar(JSONEncoder().encode(anterior))
        }
        try llaveroSala.guardar(JSONEncoder().encode(registro))
        guardada = registro
        codigoParaVolver = ofrecerVolver ? datos.codigo : nil
    }

    func volverSalaGuardada() async {
        guard !conectando, let datos = guardada?.datos,
              datos.servidor == (try? direccionServidor()) else { return }
        let version = prepararNuevaOperacion()
        do {
            try await conectar(datos, base: datos.servidor, version: version)
        } catch {
            finalizarConError(error, version: version, codigo: datos.codigo)
        }
    }

    var candidatosAnfitrion: [ParticipanteSala] {
        guard gestionAnfitrion, sala?.esAnfitrion == true, !desconectada, !conectando else { return [] }
        return sala?.participantes.filter { $0.id != jugadorLocalID && (!esTorneo || $0.modoTorneo == .competidor) } ?? []
    }

    func nombreVisible(_ nombre: String, id: String) -> String {
        guard let etiqueta = aliasTags[id] else { return nombre }
        return "#\(etiqueta) \(nombre)"
    }

    func cederAnfitrion(a id: String) async {
        guard !cediendoAnfitrion, let conexion, candidatosAnfitrion.contains(where: { $0.id == id }) else { return }
        let version = revision
        cediendoAnfitrion = true
        error = nil
        defer { if revision == version { cediendoAnfitrion = false } }
        do {
            struct Confirmacion: Decodable { let version: Int }
            let _: Confirmacion = try await solicitar(base: conexion.servidor, ruta: "\(rutaSalas)/\(conexion.codigo)/host",
                metodo: "POST", cuerpo: ["playerId": id], playerToken: conexion.playerToken)
        } catch {
            if revision == version { self.error = String(localized: "No se pudo ceder el rol de anfitrión.") }
        }
    }

    func cerrarSala() async {
        guard !cerrandoSala, gestionAnfitrion, conexionConfirmada, sala?.esAnfitrion == true,
              let conexion else { return }
        struct Confirmacion: Decodable { let version: Int }
        let version = revision
        cerrandoSala = true
        errorCierreSala = nil
        defer { if revision == version { cerrandoSala = false } }
        do {
            let _: Confirmacion = try await solicitar(
                base: conexion.servidor, ruta: "\(rutaSalas)/\(conexion.codigo)/close",
                metodo: "POST", cuerpo: [String: String](), playerToken: conexion.playerToken
            )
            finalizarConError(ErrorSala.salaCerrada, version: version, codigo: conexion.codigo)
        } catch ErrorSala.salaCerrada {
            finalizarConError(ErrorSala.salaCerrada, version: version, codigo: conexion.codigo)
        } catch ErrorSala.salaCaducada {
            finalizarConError(ErrorSala.salaCaducada, version: version, codigo: conexion.codigo)
        } catch {
            if revision == version { errorCierreSala = String(localized: "No se pudo cerrar la sala. Inténtalo de nuevo.") }
        }
    }

    func moderar(_ jugador: JugadorModeracionSala, accion: AccionModeracionSala, borrarEstadisticas: Bool = false) async -> Bool {
        guard !moderando, !desconectada, !conectando, sala?.esAnfitrion == true, let conexion,
              jugadoresModeracion?.contains(where: { $0.id == jugador.id }) == true else { return false }
        struct Peticion: Encodable {
            let playerId: String
            let action: String
            let eraseStats: Bool?
        }
        struct Confirmacion: Decodable { let version: Int }
        let version = revision
        moderando = true
        error = nil
        defer { if version == revision { moderando = false } }
        do {
            let peticion = Peticion(playerId: jugador.id, action: accion.rawValue, eraseStats: accion == .expulsar ? borrarEstadisticas : nil)
            let _: Confirmacion = try await solicitar(base: conexion.servidor, ruta: "\(rutaSalas)/\(conexion.codigo)/moderation",
                metodo: "POST", playerToken: conexion.playerToken, datosCuerpo: try JSONEncoder().encode(peticion))
            return version == revision
        } catch {
            if version == revision { self.error = String(localized: "No se pudo actualizar al jugador. Inténtalo de nuevo.") }
            return false
        }
    }

    enum MotivoDNF: String, Codable {
        case inspeccion = "inspection_timeout"
        case interrumpido = "interrupted"
    }

    private struct ResultadoPendiente: Codable, Equatable {
        let rondaID: String
        let milisegundos: Int?
        let motivoDNF: MotivoDNF?
        let intentoID: String?
        let penalizacionInspeccionMasDos: Bool?
        var edicionResultado: EdicionResultadoSala? = nil

        enum CodingKeys: String, CodingKey {
            case rondaID, milisegundos, motivoDNF, intentoID, penalizacionInspeccionMasDos
            case edicionResultado = "edicionTorneo"
        }
    }
    private var resultadoPorEnviar: ResultadoPendiente?
    private let llaveroIntento: LlaveroCuenta

    private struct IntentoVivo {
        let id: String
        var estado: JugadorRonda.Estado = .listo
    }
    private var intentoVivo: IntentoVivo?

    private func claveIntento(_ conexion: Conexion, rondaID: String) -> String {
        "\(conexion.servidor.absoluteString)|\(conexion.jugadorID)|\(rondaID)"
    }

    var conexionConfirmada: Bool {
        socket != nil && !conectando && !desconectada
    }

    func prepararIntento(rondaID: String) -> Bool {
        guard conexionConfirmada, let conexion, let ronda = sala?.ronda, ronda.id == rondaID,
              intentoVivo == nil, rondaIntentoRechazado != rondaID, resultadoPorEnviar == nil,
              ronda.jugadores.contains(where: { $0.id == conexion.jugadorID && $0.estado == .listo }) else { return false }
        do {
            let id = UUID().uuidString.lowercased()
            try llaveroIntento.guardar(Data("\(claveIntento(conexion, rondaID: rondaID))|\(id)".utf8))
            intentoVivo = IntentoVivo(id: id)
            return true
        } catch {
            avisoResultado = String(localized: "No se pudo guardar el intento. Vuelve a tocar para reintentar.")
            return false
        }
    }

    func interrumpirIntento(rondaID: String) {
        guard sala?.ronda?.id == rondaID else { return }
        rondaInterrumpida = rondaID
        enviarResultado(rondaID: rondaID, milisegundos: nil, motivoDNF: .interrumpido)
    }

    func resultadoGuardado(en rondaID: String) -> (milisegundos: Int?, pendiente: Bool, penalizacionInspeccionMasDos: Bool) {
        guard let resultadoPorEnviar, resultadoPorEnviar.rondaID == rondaID else { return (nil, false, false) }
        return (resultadoPorEnviar.milisegundos, true, resultadoPorEnviar.penalizacionInspeccionMasDos == true)
    }

    private struct ResultadoGuardado: Codable {
        let conexion: Conexion
        let resultado: ResultadoPendiente
    }

    private func llaveroResultado(_ servidor: URL, codigo: String) -> LlaveroCuenta {
        LlaveroCuenta(servicio: "com.cuvotimer.resultados-salas", cuenta: "\(servidor.absoluteString)/\(codigo)")
    }

    private func llaveroMembresia(_ servidor: URL, codigo: String) -> LlaveroCuenta {
        LlaveroCuenta(servicio: "com.cuvotimer.membresias-sala", cuenta: "\(servidor.absoluteString)/\(codigo)")
    }

    private func conexionGuardada(_ servidor: URL, codigo: String) throws -> Conexion? {
        if guardada == nil { guardada = try leerSalaGuardada() }
        if let datos = guardada?.datos, datos.codigo == codigo, datos.servidor == servidor { return datos }
        do {
            if let datos = try llaveroMembresia(servidor, codigo: codigo).leer() {
                return try JSONDecoder().decode(Conexion.self, from: datos)
            }
            return try leerResultado(servidor, codigo: codigo)?.conexion
        } catch {
            throw ErrorSala.accesoGuardado
        }
    }

    private func leerResultado(_ servidor: URL, codigo: String) throws -> ResultadoGuardado? {
        guard let datos = try llaveroResultado(servidor, codigo: codigo).leer() else { return nil }
        return try JSONDecoder().decode(ResultadoGuardado.self, from: datos)
    }

    private func guardarResultado(_ resultado: ResultadoPendiente, conexion: Conexion) throws {
        let registro = ResultadoGuardado(conexion: conexion, resultado: resultado)
        try llaveroResultado(conexion.servidor, codigo: conexion.codigo).guardar(JSONEncoder().encode(registro))
    }

    private struct Conexion: Codable {
        let codigo: String
        let nombre: String
        let hostToken: String?
        let categoriaInicial: String?
        let playerToken: String
        let jugadorID: String
        let servidor: URL
    }

    private let sesion = URLSession(configuration: .ephemeral)
    private var conexion: Conexion?
    private var socket: URLSessionWebSocketTask?
    private var escucha: Task<Void, Never>?
    private var latido: Task<Void, Never>?
    private var reintentoConexion: Task<Void, Never>?
    private var pasosReconexion = 0
    private var enPrimerPlano = true
    private var monitorRed: NWPathMonitor?
    private var redDisponible: Bool?
    private var envioResultadoID: UUID?
    private var reenviarTrasEnvio = false
    private var revision = 0

    func crearSala(nombre: String, categoria: String) async {
        let version = prepararNuevaOperacion()
        do {
            let nombre = try validarNombre(nombre)
            let base = try direccionServidor()
            if guardada == nil { guardada = try leerSalaGuardada() }
            let creada: SalaCreada = try await solicitar(base: base, ruta: rutaSalas, metodo: "POST", cuerpo: ["category": categoria])
            guard version == revision else { return }
            guard creada.version == 1, !creada.hostToken.isEmpty else { throw ErrorSala.respuesta }
            let (token, jugadorID) = try generarIdentidadJugador()
            let datos = Conexion(codigo: creada.code, nombre: nombre, hostToken: creada.hostToken, categoriaInicial: categoria,
                                 playerToken: token, jugadorID: jugadorID, servidor: base)
            try guardar(datos, ofrecerVolver: true)
            try await conectar(datos, base: base, version: version)
        } catch {
            finalizarConError(error, version: version)
        }
    }

    func unirse(codigo: String, nombre: String, comoEspectador: Bool = false) async {
        let version = prepararNuevaOperacion()
        let entrada = codigo.trimmingCharacters(in: .whitespacesAndNewlines)
        let codigo = UUID(uuidString: entrada) == nil ? entrada.uppercased() : entrada.lowercased()
        do {
            let nombre = try validarNombre(nombre)
            guard esTorneo == codigo.hasPrefix("T-"), !codigo.isEmpty, codigo.count <= 36,
                  codigo.unicodeScalars.allSatisfy({ CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-")).contains($0) }) else {
                throw ErrorSala.codigoInvalido
            }
            let base = try direccionServidor()
            let previa = try conexionGuardada(base, codigo: codigo)
            let datos: Conexion
            if let previa {
                datos = Conexion(codigo: previa.codigo, nombre: nombre, hostToken: previa.hostToken,
                                  categoriaInicial: previa.categoriaInicial, playerToken: previa.playerToken,
                                  jugadorID: previa.jugadorID, servidor: base)
            } else {
                let (token, jugadorID) = try generarIdentidadJugador()
                datos = Conexion(codigo: codigo, nombre: nombre, hostToken: nil, categoriaInicial: nil,
                                  playerToken: token, jugadorID: jugadorID, servidor: base)
            }
            _ = try await comprobarSala(codigo, base: base, datos: comoEspectador ? datos : previa, espectador: comoEspectador)
            guard version == revision else { return }
            try guardar(datos, ofrecerVolver: true)
            try await conectar(datos, base: base, version: version, espectador: comoEspectador)
        } catch ErrorSala.torneoIniciado where !comoEspectador && version == revision {
            conectando = false
            entradaEspectador = (codigo, nombre)
        } catch {
            finalizarConError(error, version: version, codigo: codigo)
        }
    }

    func cancelarEntradaEspectador() {
        entradaEspectador = nil
    }

    func puedeCambiarRolTorneo(_ id: String) -> Bool {
        esTorneo && conexionConfirmada && sala?.ronda == nil && !iniciandoRonda &&
            rolTorneoPendiente == nil && (id == jugadorLocalID || sala?.esAnfitrion == true)
    }

    func cambiarRolTorneo(_ modo: ParticipanteSala.ModoTorneo, id: String) async {
        guard puedeCambiarRolTorneo(id), let conexion,
              let participante = sala?.participantes.first(where: { $0.id == id }),
              participante.modoTorneo != modo else { return }
        struct Peticion: Encodable {
            let playerId: String
            let role: ParticipanteSala.ModoTorneo
            let tournamentEdition: Int
        }
        struct Confirmacion: Decodable { let version: Int }
        let version = revision
        let edicion = edicionTorneo
        rolTorneoPendiente = id
        error = nil
        defer { if version == revision { rolTorneoPendiente = nil } }
        do {
            let cuerpo = try JSONEncoder().encode(Peticion(playerId: id, role: modo, tournamentEdition: edicion))
            let _: Confirmacion = try await solicitar(
                base: conexion.servidor, ruta: "\(rutaSalas)/\(conexion.codigo)/role",
                metodo: "POST", playerToken: conexion.playerToken, datosCuerpo: cuerpo
            )
        } catch {
            if revision == version && edicionTorneo == edicion && sala?.ronda == nil {
                self.error = String(localized: "No se pudo cambiar el rol. Inténtalo de nuevo.")
            }
        }
    }

    func reconectar() async {
        guard let conexion, sala != nil, desconectada, !conectando else { return }
        reintentoConexion?.cancel()
        reintentoConexion = nil
        revision += 1
        let version = revision
        detenerSocket()
        conectando = true
        iniciandoRonda = false
        error = nil
        do {
            try await conectar(conexion, base: conexion.servidor, version: version)
        } catch {
            finalizarConError(error, version: version, codigo: conexion.codigo)
            if version == revision { programarReconexion() }
        }
    }

    func actualizarPrimerPlano(_ activo: Bool) {
        guard enPrimerPlano != activo else { return }
        enPrimerPlano = activo
        if activo {
            Task { [weak self] in
                guard let self, self.enPrimerPlano else { return }
                await self.reconectar()
            }
        } else {
            reintentoConexion?.cancel()
            reintentoConexion = nil
        }
    }

    private func programarReconexion() {
        guard enPrimerPlano, desconectada, sala != nil, !conectando, reintentoConexion == nil else { return }
        let demoras = [1, 2, 4, 8, 16, 30]
        let demora = demoras[pasosReconexion]
        pasosReconexion = min(pasosReconexion + 1, demoras.count - 1)
        reintentoConexion = Task { [weak self] in
            do { try await Task.sleep(for: .seconds(demora)) }
            catch { return }
            guard let self, self.enPrimerPlano, !Task.isCancelled else { return }
            self.reintentoConexion = nil
            await self.reconectar()
        }
    }

    private func observarRed() {
        guard monitorRed == nil else { return }
        let monitor = NWPathMonitor()
        monitorRed = monitor
        monitor.pathUpdateHandler = { [weak self, weak monitor] ruta in
            let disponible = ruta.status == .satisfied
            Task { @MainActor in
                guard let self, let monitor, self.monitorRed === monitor else { return }
                let recuperada = self.redDisponible == false && disponible
                self.redDisponible = disponible
                if recuperada && self.enPrimerPlano { await self.reconectar() }
            }
        }
        monitor.start(queue: DispatchQueue(label: "com.cuvotimer.salas.conectividad"))
    }

    private func comprobarSala(_ codigo: String, base: URL, datos: Conexion?, espectador: Bool = false) async throws -> SalaEncontrada {
        let encontrada: SalaEncontrada = try await solicitar(base: base, ruta: "\(rutaSalas)/\(codigo)", metodo: "GET",
                                                               token: datos?.hostToken, playerToken: datos?.playerToken, espectador: espectador)
        guard encontrada.version == 1, encontrada.code.caseInsensitiveCompare(codigo) == .orderedSame else {
            throw ErrorSala.respuesta
        }
        return encontrada
    }

    var puedeIniciarPrimeraRonda: Bool {
        guard let sala else { return false }
        return sala.esAnfitrion && sala.ronda == nil && !desconectada && !conectando &&
            !iniciandoRonda && socket != nil && (sala.categoria != nil || sala.categoriaProvisional != nil) &&
            (!esTorneo || (sala.competidores.count >= 3 && rolTorneoPendiente == nil))
    }

    var puedeRepetirTorneo: Bool {
        esTorneo && sala?.esAnfitrion == true && sala?.ronda?.torneo?.finished == true &&
            conexionConfirmada && !repitiendoTorneo
    }

    func repetirTorneo() async {
        guard puedeRepetirTorneo, let conexion, let rondaID = sala?.ronda?.id else { return }
        struct Confirmacion: Decodable { let version: Int }
        let version = revision
        repitiendoTorneo = true
        error = nil
        defer { if version == revision { repitiendoTorneo = false } }
        do {
            let _: Confirmacion = try await solicitar(
                base: conexion.servidor, ruta: "\(rutaSalas)/\(conexion.codigo)/rematch",
                metodo: "POST", cuerpo: ["roundId": rondaID], playerToken: conexion.playerToken
            )
        } catch {
            if version == revision && sala?.ronda?.id == rondaID {
                self.error = String(localized: "No se pudo repetir el torneo. Inténtalo de nuevo.")
            }
        }
    }

    func iniciarRonda() async {
        guard puedeIniciarPrimeraRonda, let conexion, let sala,
              let categoria = sala.categoria ?? sala.categoriaProvisional else { return }
        let version = revision
        let edicion = edicionTorneo
        let revisionRoles = revisionRolesTorneo
        iniciandoRonda = true
        error = nil
        defer {
            if version == revision { iniciandoRonda = false }
        }
        do {
            let inspeccion = esTorneo || (inspeccionSiguiente ?? false)
            let cortes = esTorneo ? formatoTorneo.cortes : nil
            guard let puzzle = ScrambleEngine.Puzzle(categoria: categoria) else { throw ErrorSala.respuesta }
            let scramble = try await ScrambleEngine.shared.scramble(puzzle: puzzle)
            guard version == revision, edicion == edicionTorneo, !Task.isCancelled, !desconectada,
                  !conectando, socket != nil, self.sala?.ronda == nil else { return }
            let respuesta: RondaIniciada = try await solicitar(
                base: conexion.servidor,
                ruta: "\(rutaSalas)/\(conexion.codigo)/round",
                metodo: "POST",
                token: gestionAnfitrion ? nil : conexion.hostToken,
                playerToken: conexion.playerToken, datosCuerpo: try JSONEncoder().encode(PeticionSiguienteRonda(
                    scramble: scramble.replacingOccurrences(of: "\n", with: " "), previousRoundId: nil, force: false,
                    category: categoria, inspection: inspeccion, cuts: cortes,
                    entrantCount: esTorneo ? sala.competidores.count : nil,
                    tournamentEdition: esTorneo ? edicion : nil,
                    tournamentRoleRevision: esTorneo ? revisionRoles : nil
                ))
            )
            guard version == revision, edicion == edicionTorneo, !Task.isCancelled, let actual = self.sala else { return }
            guard respuesta.version == 1, !respuesta.round.id.isEmpty,
                  !respuesta.round.scramble.isEmpty else { throw ErrorSala.respuesta }
            let ronda = combinarRondas(actual.ronda, respuesta.round)
            self.sala = SalaOnline(codigo: actual.codigo, participantes: actual.participantes,
                                   esAnfitrion: actual.esAnfitrion, categoria: ronda?.categoria, categoriaProvisional: nil,
                                   ronda: ronda)
        } catch {
            guard version == revision, edicion == edicionTorneo, !Task.isCancelled, self.sala?.ronda == nil else { return }
            if case ErrorSala.formatoTorneoInvalido = error {
                self.error = String(localized: "Cambió la lista de competidores. Revisa el formato del torneo y vuelve a intentar.")
            } else {
                self.error = String(localized: "No se pudo iniciar la ronda. Inténtalo de nuevo.")
            }
        }
    }

    var puedeIniciarSiguienteRonda: Bool {
        guard let sala, sala.esAnfitrion, let ronda = sala.ronda,
              (!ronda.jugadores.isEmpty || ronda.revisionModeracion > 0), ronda.torneo?.finished != true,
              !desconectada, !conectando,
              !iniciandoRonda, !resultadoPendiente, !enviandoResultado,
              socket != nil else { return false }
        return true
    }

    func iniciarSiguienteRonda(forzar: Bool = false, rondaID: String? = nil) async {
        guard puedeIniciarSiguienteRonda, let conexion,
              let ronda = sala?.ronda, rondaID == nil || rondaID == ronda.id else { return }
        let version = revision
        let edicion = edicionTorneo
        iniciandoRonda = true
        error = nil
        defer {
            if version == revision { iniciandoRonda = false }
        }
        do {
            let categoria = ronda.categoria
            let inspeccion = esTorneo || (inspeccionSiguiente ?? ronda.inspeccion)
            guard let puzzle = ScrambleEngine.Puzzle(categoria: categoria) else { throw ErrorSala.respuesta }
            let scramble: String
            if let torneo = ronda.torneo, torneo.esFinal && torneo.ultimoIntento {
                scramble = ronda.scramble
            } else {
                scramble = try await ScrambleEngine.shared.scramble(puzzle: puzzle)
            }
            guard version == revision, edicion == edicionTorneo, !Task.isCancelled, !desconectada,
                  !conectando, !resultadoPendiente, !enviandoResultado,
                  socket != nil, self.sala?.ronda?.id == ronda.id else { return }
            let cuerpo = try JSONEncoder().encode(PeticionSiguienteRonda(
                scramble: scramble.replacingOccurrences(of: "\n", with: " "), previousRoundId: ronda.id, force: forzar,
                category: categoria, inspection: inspeccion
            ))
            let respuesta: RondaIniciada = try await solicitar(
                base: conexion.servidor,
                ruta: "\(rutaSalas)/\(conexion.codigo)/round",
                metodo: "POST",
                token: gestionAnfitrion ? nil : conexion.hostToken,
                playerToken: conexion.playerToken, datosCuerpo: cuerpo
            )
            guard version == revision, edicion == edicionTorneo, !Task.isCancelled, let actual = self.sala else { return }
            guard respuesta.version == 1, !respuesta.round.id.isEmpty,
                  !respuesta.round.scramble.isEmpty else { throw ErrorSala.respuesta }
            let rondaConfirmada = combinarRondas(actual.ronda, respuesta.round)
            self.sala = SalaOnline(codigo: actual.codigo, participantes: actual.participantes,
                                   esAnfitrion: actual.esAnfitrion, categoria: rondaConfirmada?.categoria, categoriaProvisional: nil,
                                   ronda: rondaConfirmada)
            confirmarResultadoSiRecibido()
        } catch {
            guard version == revision, !Task.isCancelled, self.sala?.ronda?.id == ronda.id else { return }
            self.error = String(localized: "No se pudo iniciar la ronda. Inténtalo de nuevo.")
        }
    }

    func avisarInspeccion(rondaID: String) async {
        await avisarEstado(rondaID: rondaID, estado: .inspeccionando)
    }

    func avisarInicio(rondaID: String) async {
        await avisarEstado(rondaID: rondaID, estado: .resolviendo)
    }

    private func avisarEstado(rondaID: String, estado: JugadorRonda.Estado) async {
        guard let conexion, let ronda = sala?.ronda, ronda.id == rondaID, let intento = intentoVivo,
              rondaIntentoRechazado != rondaID, resultadoPorEnviar == nil,
              intento.estado.orden <= estado.orden else { return }
        intentoVivo?.estado = estado
        guard ronda.jugadores.contains(where: { $0.id == conexion.jugadorID && $0.estado != .terminado }) else { return }
        let version = revision
        do {
            let respuesta: RondaIniciada = try await solicitarAccionRonda(
                conexion, accion: "status", cuerpo: PeticionEstado(roundId: rondaID,
                    status: estado == .inspeccionando ? "inspecting" : "solving", attemptId: intento.id)
            )
            guard version == revision, respuesta.version == 1 else { return }
            aplicarRonda(respuesta.round, conexion: conexion)
        } catch ErrorSala.intentoEnConflicto {
            guard version == revision, sala?.ronda?.id == rondaID, intentoVivo?.id == intento.id else { return }
            rechazarIntento(rondaID)
        } catch {
            // El resultado final puede enviarse aunque este aviso no haya llegado.
        }
    }

    func enviarResultado(rondaID: String, milisegundos: Int?, motivoDNF: MotivoDNF? = nil, penalizacionInspeccionMasDos: Bool = false) {
        guard milisegundos.map({ $0 > 0 }) ?? true, let conexion, let ronda = sala?.ronda, ronda.id == rondaID,
              ronda.jugadores.contains(where: { $0.id == conexion.jugadorID && $0.estado != .terminado }),
              resultadoPorEnviar == nil else { return }
        guard rondaIntentoRechazado != rondaID else { return }
        let edicion: EdicionResultadoSala?
        if let milisegundos, ronda.revisionResultado != nil {
            edicion = EdicionResultadoSala(baseMilliseconds: milisegundos - (penalizacionInspeccionMasDos ? 2000 : 0),
                                            originalInspectionPlusTwo: penalizacionInspeccionMasDos, penalty: .correcto, revision: 0)
        } else {
            edicion = nil
        }
        encolarResultado(ResultadoPendiente(rondaID: rondaID, milisegundos: milisegundos, motivoDNF: motivoDNF,
                                            intentoID: intentoVivo?.id,
                                            penalizacionInspeccionMasDos: penalizacionInspeccionMasDos ? true : nil,
                                            edicionResultado: edicion), conexion: conexion)
    }

    func edicionResultado(en rondaID: String) -> EdicionResultadoSala? {
        guard let ronda = sala?.ronda, ronda.id == rondaID, ronda.revisionResultado != nil,
              ronda.torneo?.finished != true else { return nil }
        if let pendiente = resultadoPorEnviar, pendiente.rondaID == rondaID { return pendiente.edicionResultado }
        return ronda.jugadores.first { $0.id == jugadorLocalID }?.edicionResultado
    }

    func corregirPenalizacion(_ penalizacion: EdicionResultadoSala.Penalizacion, rondaID: String) {
        guard let conexion, let edicion = edicionResultado(en: rondaID), edicion.penalty != penalizacion,
              !iniciandoRonda, rondaIntentoRechazado != rondaID,
              resultadoPorEnviar == nil || resultadoPorEnviar?.rondaID == rondaID else { return }
        let corregida = edicion.cambiando(penalizacion)
        encolarResultado(ResultadoPendiente(rondaID: rondaID, milisegundos: corregida.milisegundos, motivoDNF: nil,
                                            intentoID: resultadoPorEnviar?.intentoID ?? intentoVivo?.id,
                                            penalizacionInspeccionMasDos: corregida.masDosAplicado ? true : nil,
                                            edicionResultado: corregida), conexion: conexion)
    }

    private func encolarResultado(_ pendiente: ResultadoPendiente, conexion: Conexion) {
        resultadoPorEnviar = pendiente
        resultadoPendiente = true
        avisoResultado = nil
        do {
            try guardarResultado(pendiente, conexion: conexion)
            reenviarResultadoPendiente()
        } catch {
            avisoResultado = String(localized: "No se pudo guardar el tiempo. Puedes reintentarlo.")
        }
    }

    func reintentarResultado() async {
        guard !enviandoResultado, let pendiente = resultadoPorEnviar, let conexion else { return }
        let envio = UUID()
        envioResultadoID = envio
        enviandoResultado = true
        defer {
            if envioResultadoID == envio {
                envioResultadoID = nil
                enviandoResultado = false
                let repetir = reenviarTrasEnvio
                reenviarTrasEnvio = false
                if repetir, conexionConfirmada, resultadoPorEnviar != nil {
                    Task { await reintentarResultado() }
                }
            }
        }
        do {
            try guardarResultado(pendiente, conexion: conexion)
        } catch {
            avisoResultado = String(localized: "No se pudo guardar el tiempo. Puedes reintentarlo.")
            return
        }
        do {
            let respuesta: RondaIniciada = try await solicitarAccionRonda(
                conexion, accion: "result",
                cuerpo: PeticionResultado(roundId: pendiente.rondaID, milliseconds: pendiente.milisegundos,
                                          dnf: pendiente.milisegundos == nil, dnfReason: pendiente.motivoDNF,
                                          attemptId: pendiente.intentoID,
                                          inspectionPlusTwo: pendiente.penalizacionInspeccionMasDos,
                                          editableResult: pendiente.edicionResultado,
                                          tournamentResult: esTorneo ? pendiente.edicionResultado : nil)
            )
            guard envioResultadoID == envio, respuesta.version == 1, resultadoPorEnviar?.rondaID == pendiente.rondaID else { return }
            if respuesta.round.id != pendiente.rondaID {
                if resultadoPorEnviar == pendiente { finalizarResultado(conexion) }
            } else if sala?.ronda?.id == pendiente.rondaID {
                aplicarRonda(respuesta.round, conexion: conexion)
            } else if resultadoPorEnviar == pendiente, let jugador = respuesta.round.jugadores.first(where: { $0.id == conexion.jugadorID && $0.estado == .terminado }) {
                finalizarResultado(conexion, aviso: jugador.milisegundos == pendiente.milisegundos
                    ? nil : String(localized: "El servidor confirmó un resultado diferente."))
            }
        } catch ErrorSala.rondaCerrada {
            guard envioResultadoID == envio, resultadoPorEnviar == pendiente else { return }
            finalizarResultado(conexion, aviso: String(localized: "La ronda se cerró antes de recibir tu tiempo."))
        } catch ErrorSala.intentoEnConflicto {
            guard envioResultadoID == envio, resultadoPorEnviar == pendiente else { return }
            finalizarResultado(conexion)
            if sala?.ronda?.id == pendiente.rondaID { rechazarIntento(pendiente.rondaID) }
        } catch {
            guard envioResultadoID == envio, resultadoPorEnviar == pendiente else { return }
            avisoResultado = String(localized: "No se pudo enviar tu tiempo. Puedes reintentarlo.")
        }
    }

    private func reenviarResultadoPendiente() {
        guard resultadoPorEnviar != nil else { return }
        if enviandoResultado {
            reenviarTrasEnvio = true
        } else {
            Task { await reintentarResultado() }
        }
    }

    private func rechazarIntento(_ rondaID: String) {
        rondaInterrumpida = rondaID
        rondaIntentoRechazado = rondaID
        intentoVivo = nil
    }

    private func finalizarResultado(_ conexion: Conexion, aviso: String? = nil) {
        do {
            try llaveroResultado(conexion.servidor, codigo: conexion.codigo).borrar()
            resultadoPorEnviar = nil
            resultadoPendiente = false
            enviandoResultado = false
            envioResultadoID = nil
            reenviarTrasEnvio = false
            avisoResultado = aviso
        } catch {
            avisoResultado = String(localized: "No se pudo actualizar el registro local. Puedes reintentarlo.")
        }
    }

    private struct PeticionEstado: Encodable {
        let roundId: String
        let status: String
        let attemptId: String
    }
    private struct PeticionResultado: Encodable {
        let roundId: String
        let milliseconds: Int?
        let dnf: Bool
        let dnfReason: MotivoDNF?
        let attemptId: String?
        let inspectionPlusTwo: Bool?
        let editableResult: EdicionResultadoSala?
        let tournamentResult: EdicionResultadoSala?
    }
    private struct PeticionSiguienteRonda: Encodable {
        let scramble: String
        let previousRoundId: String?
        let force: Bool
        let category: String
        let inspection: Bool
        var cuts: [Int]? = nil
        var entrantCount: Int? = nil
        var tournamentEdition: Int? = nil
        var tournamentRoleRevision: Int? = nil
    }

    private func solicitarAccionRonda<Cuerpo: Encodable>(
        _ conexion: Conexion, accion: String, cuerpo: Cuerpo
    ) async throws -> RondaIniciada {
        let datos = try JSONEncoder().encode(cuerpo)
        return try await solicitar(base: conexion.servidor,
                                   ruta: "\(rutaSalas)/\(conexion.codigo)/round/\(accion)",
                                   metodo: "POST", playerToken: conexion.playerToken, datosCuerpo: datos)
    }

    func cargarHistorial(jugadorID: String, antesDe: Int? = nil) async throws -> PaginaHistorialSala {
        guard let conexion, let sala, sala.codigo == conexion.codigo,
              sala.ronda?.clasificacion.contains(where: { $0.id == jugadorID }) == true,
              !desconectada, !conectando, socket != nil,
              antesDe.map({ $0 > 0 }) ?? true else { throw ErrorSala.respuesta }
        let version = revision
        let query = antesDe.map { [URLQueryItem(name: "before", value: String($0))] } ?? []
        let pagina: PaginaHistorialSala = try await solicitar(
            base: conexion.servidor,
            ruta: "\(rutaSalas)/\(conexion.codigo)/history/\(jugadorID)",
            metodo: "GET", playerToken: conexion.playerToken, query: query
        )
        guard version == revision, self.sala?.codigo == conexion.codigo,
              pagina.version == 1 else { throw ErrorSala.respuesta }
        return pagina
    }

    func cargarHistorialCompleto(jugadorID: String) async throws -> [ResultadoHistorialSala] {
        var resultados: [ResultadoHistorialSala] = []
        var antesDe: Int?
        repeat {
            try Task.checkCancellation()
            let pagina = try await cargarHistorial(jugadorID: jugadorID, antesDe: antesDe)
            resultados.append(contentsOf: pagina.resultados)
            if let siguiente = pagina.siguienteAntesDe {
                guard siguiente > 0, antesDe.map({ siguiente < $0 }) ?? true else { throw ErrorSala.respuesta }
            }
            antesDe = pagina.siguienteAntesDe
        } while antesDe != nil
        return resultados
    }

    func cargarHistorialReciente(jugadorID: String, cantidad: Int, categoria: String? = nil) async throws -> [ResultadoHistorialSala] {
        guard cantidad > 0 else { return [] }
        guard let categoria = categoria ?? sala?.ronda?.categoria else { throw ErrorSala.respuesta }
        var resultados: [ResultadoHistorialSala] = []
        var antesDe: Int?
        repeat {
            try Task.checkCancellation()
            let pagina = try await cargarHistorial(jugadorID: jugadorID, antesDe: antesDe)
            guard sala?.ronda?.categoria == categoria else { throw CancellationError() }
            resultados.append(contentsOf: pagina.resultados.filter { $0.categoria == categoria }.prefix(cantidad - resultados.count))
            if let siguiente = pagina.siguienteAntesDe {
                guard siguiente > 0, antesDe.map({ siguiente < $0 }) ?? true else { throw ErrorSala.respuesta }
            }
            antesDe = pagina.siguienteAntesDe
        } while resultados.count < cantidad && antesDe != nil
        return resultados
    }

    func salir(voluntaria: Bool = true) {
        if voluntaria, let conexion {
            do { try guardar(conexion, ofrecerVolver: false) }
            catch { codigoParaVolver = nil }
        }
        gestionAnfitrion = false
        cediendoAnfitrion = false
        cerrandoSala = false
        errorCierreSala = nil
        jugadoresModeracion = nil
        moderando = false
        revision += 1
        reintentoConexion?.cancel()
        reintentoConexion = nil
        pasosReconexion = 0
        monitorRed?.cancel()
        monitorRed = nil
        redDisponible = nil
        envioResultadoID = nil
        reenviarTrasEnvio = false
        detenerSocket(voluntaria: voluntaria)
        conexion = nil
        sala = nil
        conectando = false
        desconectada = false
        iniciandoRonda = false
        repitiendoTorneo = false
        entradaEspectador = nil
        rolTorneoPendiente = nil
        edicionTorneo = 0
        revisionRolesTorneo = 0
        jugadorLocalID = nil
        resultadoPorEnviar = nil
        resultadoPendiente = false
        enviandoResultado = false
        avisoResultado = nil
        presencia = [:]
        aliasTags = [:]
        relevoPendiente = false
        inspeccionSiguiente = nil
        error = nil
    }

    func limpiarError() {
        error = nil
    }

    private func prepararNuevaOperacion() -> Int {
        salir(voluntaria: false)
        salaCaducada = false
        conectando = true
        return revision
    }

    private func detenerSocket(voluntaria: Bool = false) {
        latido?.cancel()
        latido = nil
        escucha?.cancel()
        escucha = nil
        socket?.cancel(with: voluntaria ? .normalClosure : .goingAway, reason: voluntaria ? Data("leave".utf8) : nil)
        socket = nil
    }

    private func conectar(_ datos: Conexion, base: URL, version: Int, espectador: Bool = false) async throws {
        var componentes = URLComponents(url: base.appendingPathComponent("\(rutaSalas)/\(datos.codigo)/connect"), resolvingAgainstBaseURL: false)
        componentes?.scheme = base.scheme?.lowercased() == "https" ? "wss" : "ws"
        componentes?.queryItems = [URLQueryItem(name: "name", value: datos.nombre), URLQueryItem(name: "presence", value: "1")]
        guard let url = componentes?.url else { throw ErrorSala.configuracion }
        var solicitud = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
        solicitud.setValue("CuvoTimer-iOS/1.0", forHTTPHeaderField: "User-Agent")
        if let token = datos.hostToken {
            solicitud.setValue(token, forHTTPHeaderField: "X-Cuvo-Host-Token")
        }
        solicitud.setValue(datos.playerToken, forHTTPHeaderField: "X-Cuvo-Player-Token")
        if espectador { solicitud.setValue("1", forHTTPHeaderField: "X-Cuvo-Spectator") }
        let nuevoSocket = sesion.webSocketTask(with: solicitud)
        socket = nuevoSocket
        nuevoSocket.resume()
        let limite = Task {
            try? await Task.sleep(for: .seconds(15))
            if !Task.isCancelled { nuevoSocket.cancel(with: .goingAway, reason: nil) }
        }
        defer { limite.cancel() }
        do {
            let mensaje = try await nuevoSocket.receive()
            guard version == revision, !Task.isCancelled else {
                nuevoSocket.cancel(with: .goingAway, reason: nil)
                return
            }
            let estado = try decodificar(mensaje)
            if codigoParaVolver != datos.codigo { try guardar(datos, ofrecerVolver: true) }
            conexion = datos
            jugadorLocalID = datos.jugadorID
            if resultadoPorEnviar == nil {
                do {
                    if let guardado = try leerResultado(datos.servidor, codigo: datos.codigo),
                       guardado.conexion.jugadorID == datos.jugadorID {
                        resultadoPorEnviar = guardado.resultado
                        resultadoPendiente = true
                    }
                } catch {
                    avisoResultado = String(localized: "No se pudo leer el tiempo pendiente guardado.")
                }
            }
            let restaurandoRonda = sala?.ronda == nil
            actualizarSala(estado, datos: datos)
            conectando = false
            desconectada = false
            pasosReconexion = 0
            observarRed()
            if restaurandoRonda, resultadoPorEnviar == nil, let ronda = sala?.ronda,
               let jugador = ronda.jugadores.first(where: { $0.id == datos.jugadorID }), jugador.estado != .terminado {
                let clave = claveIntento(datos, rondaID: ronda.id)
                let marca = (try? llaveroIntento.leer()).flatMap { String(data: $0, encoding: .utf8) }
                let guardado = marca.flatMap { $0.hasPrefix(clave + "|") ? UUID(uuidString: String($0.dropFirst(clave.count + 1))) : nil }
                if let guardado { intentoVivo = IntentoVivo(id: guardado.uuidString.lowercased()) }
                if jugador.estado != .listo || marca == clave || guardado != nil {
                    interrumpirIntento(rondaID: ronda.id)
                }
            } else if resultadoPorEnviar == nil, let ronda = sala?.ronda, let intento = intentoVivo, intento.estado != .listo {
                Task { await avisarEstado(rondaID: ronda.id, estado: intento.estado) }
            }
            escucha = Task { [weak self] in
                await self?.escuchar(nuevoSocket, datos: datos, version: version)
            }
            if estado.presence != nil {
                latido = Task { [weak nuevoSocket] in
                    while let nuevoSocket, !Task.isCancelled {
                        do {
                            try await nuevoSocket.send(.string("cuvo-ping"))
                            try await Task.sleep(for: .seconds(15))
                        } catch { return }
                    }
                }
            }
            reenviarResultadoPendiente()
        } catch {
            if nuevoSocket.closeCode.rawValue == 4003 { throw ErrorSala.expulsado }
            if nuevoSocket.closeCode.rawValue == 4004 { throw ErrorSala.salaCerrada }
            if nuevoSocket.closeCode.rawValue == 4005 { throw ErrorSala.salaCaducada }
            nuevoSocket.cancel(with: .goingAway, reason: nil)
            if version == revision, !Task.isCancelled {
                socket = nil
                // URLSession puede omitir el cuerpo HTTP de un upgrade rechazado.
                do {
                    _ = try await comprobarSala(datos.codigo, base: base, datos: datos, espectador: espectador)
                } catch ErrorSala.salaCaducada {
                    throw ErrorSala.salaCaducada
                } catch ErrorSala.salaCerrada {
                    throw ErrorSala.salaCerrada
                } catch ErrorSala.expulsado {
                    throw ErrorSala.expulsado
                } catch ErrorSala.torneoIniciado {
                    throw ErrorSala.torneoIniciado
                } catch ErrorSala.salaEnPausa(let limite) {
                    throw ErrorSala.salaEnPausa(limite)
                } catch {}
            }
            throw error
        }
    }

    private func escuchar(_ socket: URLSessionWebSocketTask, datos: Conexion, version: Int) async {
        do {
            while !Task.isCancelled {
                let mensaje = try await socket.receive()
                guard version == revision else { return }
                if case .string("cuvo-pong") = mensaje { continue }
                let estado = try decodificar(mensaje)
                actualizarSala(estado, datos: datos)
            }
        } catch {
            guard version == revision, !Task.isCancelled else { return }
            if case ErrorSala.salaCerrada = error {
                finalizarConError(error, version: version, codigo: datos.codigo)
                return
            }
            if case ErrorSala.salaCaducada = error {
                finalizarConError(error, version: version, codigo: datos.codigo)
                return
            }
            if socket.closeCode.rawValue == 4004 || socket.closeCode.rawValue == 4005 {
                finalizarConError(socket.closeCode.rawValue == 4004 ? ErrorSala.salaCerrada : ErrorSala.salaCaducada,
                                   version: version, codigo: datos.codigo)
                return
            }
            if socket.closeCode.rawValue == 4003 {
                finalizarConError(ErrorSala.expulsado, version: version, codigo: datos.codigo)
                return
            }
            socket.cancel(with: .goingAway, reason: nil)
            self.socket = nil
            desconectada = true
            conectando = false
            jugadoresModeracion = nil
            moderando = false
            latido?.cancel()
            programarReconexion()
        }
    }

    private func decodificar(_ mensaje: URLSessionWebSocketTask.Message) throws -> EstadoSalaRemoto {
        let datos: Data
        switch mensaje {
        case .string(let texto): datos = Data(texto.utf8)
        case .data(let contenido): datos = contenido
        @unknown default: throw ErrorSala.respuesta
        }
        let estado = try JSONDecoder().decode(EstadoSalaRemoto.self, from: datos)
        guard estado.version == 1 else { throw ErrorSala.respuesta }
        if estado.type == "room_closed" {
            throw estado.reason == "host" ? ErrorSala.salaCerrada : ErrorSala.salaCaducada
        }
        guard estado.type == "room_state" else { throw ErrorSala.respuesta }
        return estado
    }

    private func actualizarSala(_ estado: EstadoSalaRemoto, datos: Conexion) {
        let edicion = estado.tournamentEdition ?? 0
        guard edicion >= edicionTorneo else { return }
        let cambioDeTorneo = edicion > edicionTorneo
        let revisionRoles = estado.tournamentRoleRevision ?? 0
        guard cambioDeTorneo || revisionRoles >= revisionRolesTorneo else { return }
        edicionTorneo = edicion
        revisionRolesTorneo = revisionRoles
        let participantes = estado.participants.map {
            ParticipanteSala(id: $0.id, nombre: $0.name, rol: $0.role ?? .invitado, modoTorneo: $0.tournamentRole ?? .competidor)
        }
        let inscritos = participantes.filter { $0.modoTorneo == .competidor }.count
        let anterior = sala?.codigo == datos.codigo ? sala : nil
        if esTorneo, estado.round == nil, cambioDeTorneo, let previo = estado.previousTournament {
            formatoTorneo.ajustar(rondas: previo.totalRondas, inscritos: inscritos)
            for (indice, corte) in previo.cuts.dropLast().enumerated() where indice < formatoTorneo.cortes.count - 1 {
                formatoTorneo.ajustar(corte: corte, indice: indice, inscritos: inscritos)
            }
        } else if esTorneo, estado.round == nil, anterior?.competidores.count != inscritos {
            formatoTorneo.ajustar(rondas: formatoTorneo.rondas, inscritos: inscritos)
        }
        let rondaAnterior = anterior?.ronda
        if cambioDeTorneo || (rondaAnterior != nil && (estado.round?.numero ?? 0) > (rondaAnterior?.numero ?? 0)) {
            error = nil
        }
        presencia = estado.presence ?? [:]
        if let etiquetas = estado.aliasTags {
            aliasTags.merge(etiquetas) { _, entrante in entrante }
        }
        if let previo = estado.previousTournament {
            guardarTorneo(previo, codigo: datos.codigo, categoria: estado.category ?? "3x3")
        }
        relevoPendiente = estado.hostReconnecting == true
        gestionAnfitrion = estado.managedHost == true
        let esAnfitrion = gestionAnfitrion
            ? participantes.contains(where: { $0.id == datos.jugadorID && $0.rol == .anfitrion })
            : datos.hostToken != nil
        jugadoresModeracion = esAnfitrion ? estado.moderationPlayers : nil
        if sala?.esAnfitrion != esAnfitrion { inspeccionSiguiente = nil }
        let ronda = cambioDeTorneo ? estado.round : combinarRondas(rondaAnterior, estado.round)
        let categoria = ronda?.categoria ?? estado.category ?? anterior?.categoria
        sala = SalaOnline(codigo: datos.codigo, participantes: participantes, esAnfitrion: esAnfitrion,
                          categoria: categoria, categoriaProvisional: categoria == nil && esAnfitrion ? datos.categoriaInicial : nil,
                          ronda: ronda)
        confirmarResultadoSiRecibido()
        if let anterior = rondaAnterior, anterior.id != sala?.ronda?.id, conexionConfirmada {
            reenviarResultadoPendiente()
        }
    }

    private func guardarTorneo(_ torneo: TorneoOnline, codigo: String, categoria: String) {
        let nombres = torneo.completed.flatMap(\.standings).reduce(into: [String: String]()) { nombres, puesto in
            nombres[puesto.id] = nombreVisible(puesto.name, id: puesto.id)
        }
        let edicion = torneo.edition ?? 0
        let id = edicion == 0 ? codigo : "\(codigo) #\(edicion + 1)"
        HistorialTorneoOnline(id: id, categoria: categoria, torneo: torneo, nombres: nombres, fecha: Date()).guardar()
    }

    private func aplicarRonda(_ ronda: RondaSala, conexion: Conexion) {
        guard let actual = sala, actual.codigo == conexion.codigo, actual.ronda?.id == ronda.id else { return }
        sala = SalaOnline(codigo: actual.codigo, participantes: actual.participantes,
                          esAnfitrion: actual.esAnfitrion, categoria: actual.categoria, categoriaProvisional: nil,
                          ronda: combinarRondas(actual.ronda, ronda))
        confirmarResultadoSiRecibido()
    }

    private func combinarRondas(_ anterior: RondaSala?, _ nueva: RondaSala?) -> RondaSala? {
        guard let anterior else { return nueva }
        guard let nueva else { return anterior }
        if anterior.torneo?.finished == true { return anterior }
        if nueva.torneo?.finished == true { return nueva }
        if nueva.revisionModeracion < anterior.revisionModeracion { return anterior }
        if nueva.revisionModeracion > anterior.revisionModeracion && nueva.numero >= anterior.numero { return nueva }
        if nueva.id != anterior.id {
            return nueva.numero > anterior.numero ? nueva : anterior
        }
        if let nuevaRevision = nueva.revisionResultado, let anteriorRevision = anterior.revisionResultado,
           nuevaRevision != anteriorRevision {
            return nuevaRevision > anteriorRevision ? nueva : anterior
        }
        let jugadores = nueva.jugadores.map { jugador in
            guard let previo = anterior.jugadores.first(where: { $0.id == jugador.id }) else { return jugador }
            if previo.solves > jugador.solves || previo.estado.orden > jugador.estado.orden ||
                (previo.estado == .terminado && jugador.estado == .terminado) {
                return previo.conservandoResultadosMasCompletos(de: jugador)
            }
            return jugador.conservandoResultadosMasCompletos(de: previo)
        }
        return RondaSala(id: anterior.id, numero: anterior.numero, scramble: anterior.scramble,
                         jugadores: nueva.jugadores.isEmpty ? anterior.jugadores : jugadores,
                         ultimaRondaPuntuada: [anterior.ultimaRondaPuntuada, nueva.ultimaRondaPuntuada].compactMap { $0 }.max(),
                         categoria: anterior.categoria, inspeccion: anterior.inspeccion,
                         jugadoresNoConvocados: nueva.jugadoresNoConvocados, revisionModeracion: nueva.revisionModeracion,
                         torneo: torneoMasReciente(anterior.torneo, nueva.torneo), revisionResultado: nueva.revisionResultado ?? anterior.revisionResultado)
    }

    private func torneoMasReciente(_ anterior: TorneoOnline?, _ nuevo: TorneoOnline?) -> TorneoOnline? {
        guard let anterior, let nuevo else { return nuevo ?? anterior }
        let resultadosAnteriores = anterior.standings.reduce(0) { $0 + $1.results.count }
        let resultadosNuevos = nuevo.standings.reduce(0) { $0 + $1.results.count }
        return resultadosNuevos >= resultadosAnteriores ? nuevo : anterior
    }

    private func confirmarResultadoSiRecibido() {
        guard let pendiente = resultadoPorEnviar, let conexion,
              let ronda = sala?.ronda else { return }
        guard ronda.id == pendiente.rondaID,
              let jugador = ronda.jugadores.first(where: { $0.id == conexion.jugadorID && $0.estado == .terminado }) else { return }
        if jugador.resultadoEliminado {
            finalizarResultado(conexion)
            return
        }
        if let solicitada = pendiente.edicionResultado {
            guard let confirmada = jugador.edicionResultado, confirmada.revision >= solicitada.revision else { return }
            finalizarResultado(conexion, aviso: confirmada == solicitada
                ? nil : String(localized: "El servidor confirmó un resultado diferente."))
            return
        }
        finalizarResultado(conexion, aviso: jugador.milisegundos == pendiente.milisegundos
            ? nil : String(localized: "El servidor confirmó un resultado diferente."))
    }

    private func generarIdentidadJugador() throws -> (String, String) {
        var bytes = [UInt8](repeating: 0, count: 32)
        guard SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes) == errSecSuccess else { throw ErrorSala.respuesta }
        let token = bytes.map { String(format: "%02x", $0) }.joined()
        let digest = SHA256.hash(data: Data(token.utf8))
        let identificador = digest.map { String(format: "%02x", $0) }.joined()
        return (token, identificador)
    }

    private func finalizarConError(_ fallo: Error, version: Int, codigo: String? = nil) {
        guard version == revision else { return }
        conectando = false
        desconectada = sala != nil
        switch fallo {
        case ErrorSala.configuracion:
            error = String(localized: "El servicio de salas no está configurado.")
        case ErrorSala.codigoInvalido:
            error = String(localized: "Introduce un código de sala válido.")
        case ErrorSala.nombreInvalido:
            error = String(localized: "Introduce un nombre de jugador válido.")
        case ErrorSala.accesoGuardado:
            error = String(localized: "No se pudo leer el acceso guardado a la sala. Inténtalo de nuevo.")
        case ErrorSala.expulsado:
            salir(voluntaria: false)
            if let acceso = guardada?.datos, acceso.codigo.caseInsensitiveCompare(codigo ?? "") == .orderedSame {
                try? guardar(acceso, ofrecerVolver: false)
                codigoParaVolver = nil
            }
            error = String(localized: "El anfitrión te expulsó de la sala.")
        case ErrorSala.torneoIniciado:
            error = String(localized: "El torneo ya empezó. Solo pueden volver los jugadores inscritos.")
        case ErrorSala.salaNoEncontrada:
            error = String(localized: "No se encontró la sala. Revisa el código.")
        case ErrorSala.salaEnPausa(let limite):
            if let limite {
                error = String(localized: "Sala en pausa hasta el \(limite.formatted(date: .abbreviated, time: .shortened)). Solo puede reabrirla un participante anterior.")
            } else {
                error = String(localized: "Sala en pausa. Solo puede reabrirla un participante anterior.")
            }
        case ErrorSala.salaCaducada, ErrorSala.salaCerrada:
            let caducada = codigo ?? sala?.codigo
            salir(voluntaria: false)
            salaCaducada = true
            if let caducada, let servidor = try? direccionServidor() {
                try? llaveroMembresia(servidor, codigo: caducada).borrar()
                try? llaveroResultado(servidor, codigo: caducada).borrar()
            }
            if let anterior = guardada?.datos, anterior.codigo.caseInsensitiveCompare(caducada ?? "") == .orderedSame,
               anterior.servidor == (try? direccionServidor()) {
                try? llaveroSala.borrar()
                guardada = nil
                codigoParaVolver = nil
            }
            if case ErrorSala.salaCerrada = fallo {
                error = String(localized: "El anfitrión cerró la sala.")
            } else {
                error = String(localized: "Sala caducada. Crea una sala o introduce otro código.")
            }
        default:
            error = String(localized: "No se pudo conectar a la sala. Inténtalo de nuevo.")
        }
    }

    private func validarNombre(_ nombre: String) throws -> String {
        let nombre = nombre.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !nombre.isEmpty, nombre.unicodeScalars.count <= 30 else { throw ErrorSala.nombreInvalido }
        return nombre
    }

    private func direccionServidor() throws -> URL {
        var texto = Bundle.main.object(forInfoDictionaryKey: "CuvoRoomsBaseURL") as? String
        #if DEBUG
        if let configurada = ProcessInfo.processInfo.environment["CUVO_ROOMS_BASE_URL"], !configurada.isEmpty {
            texto = configurada
        }
        #if targetEnvironment(simulator)
        if texto == nil || texto?.isEmpty == true { texto = "http://localhost:8787" }
        #endif
        #endif
        guard let texto, let url = URL(string: texto), let host = url.host,
              url.user == nil, url.password == nil, url.query == nil, url.fragment == nil else {
            throw ErrorSala.configuracion
        }
        if url.scheme?.lowercased() == "https" { return url }
        #if DEBUG && targetEnvironment(simulator)
        if url.scheme?.lowercased() == "http" && ["localhost", "127.0.0.1", "::1"].contains(host.lowercased()) { return url }
        #endif
        throw ErrorSala.configuracion
    }

    private func solicitar<Respuesta: Decodable>(base: URL, ruta: String, metodo: String,
                                                  token: String? = nil, cuerpo: [String: String]? = nil,
                                                  playerToken: String? = nil, datosCuerpo: Data? = nil,
                                                  query: [URLQueryItem] = [], espectador: Bool = false) async throws -> Respuesta {
        var componentes = URLComponents(url: base.appendingPathComponent(ruta), resolvingAgainstBaseURL: false)
        if !query.isEmpty { componentes?.queryItems = query }
        guard let url = componentes?.url else { throw ErrorSala.configuracion }
        var solicitud = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
        solicitud.httpMethod = metodo
        solicitud.setValue("CuvoTimer-iOS/1.0", forHTTPHeaderField: "User-Agent")
        solicitud.setValue("application/json", forHTTPHeaderField: "Accept")
        if espectador { solicitud.setValue("1", forHTTPHeaderField: "X-Cuvo-Spectator") }
        if let token { solicitud.setValue(token, forHTTPHeaderField: "X-Cuvo-Host-Token") }
        if let playerToken { solicitud.setValue(playerToken, forHTTPHeaderField: "X-Cuvo-Player-Token") }
        if let datosCuerpo {
            solicitud.httpBody = datosCuerpo
            solicitud.setValue("application/json", forHTTPHeaderField: "Content-Type")
        } else if let cuerpo {
            solicitud.httpBody = try JSONEncoder().encode(cuerpo)
            solicitud.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        let (datos, respuesta) = try await sesion.data(for: solicitud)
        guard let respuesta = respuesta as? HTTPURLResponse else { throw ErrorSala.respuesta }
        guard (200..<300).contains(respuesta.statusCode) else {
            let remoto = try? JSONDecoder().decode(ErrorRemoto.self, from: datos)
            if remoto?.error == "tournament_started" { throw ErrorSala.torneoIniciado }
            if remoto?.error == "invalid_tournament_format" { throw ErrorSala.formatoTorneoInvalido }
            if remoto?.error == "room_expired" { throw ErrorSala.salaCaducada }
            if remoto?.error == "room_closed" { throw ErrorSala.salaCerrada }
            if remoto?.error == "player_removed" { throw ErrorSala.expulsado }
            if remoto?.error == "room_paused" { throw ErrorSala.salaEnPausa(remoto?.expiresAt.map { Date(timeIntervalSince1970: $0 / 1000) }) }
            if remoto?.error == "round_closed" { throw ErrorSala.rondaCerrada }
            if remoto?.error == "attempt_conflict" || remoto?.error == "attempt_required" { throw ErrorSala.intentoEnConflicto }
            if respuesta.statusCode == 404 || remoto?.error == "room_not_found" { throw ErrorSala.salaNoEncontrada }
            if remoto?.error == "invalid_room_code" { throw ErrorSala.codigoInvalido }
            throw ErrorSala.respuesta
        }
        return try JSONDecoder().decode(Respuesta.self, from: datos)
    }
}
