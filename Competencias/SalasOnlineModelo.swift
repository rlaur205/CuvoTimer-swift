import Foundation
import Combine
import CryptoKit
import Security

struct ParticipanteSala: Identifiable, Equatable {
    enum Rol: String, Codable {
        case anfitrion = "host"
        case invitado = "guest"
    }

    let id: String
    let nombre: String
    let rol: Rol
}

struct SalaOnline: Equatable {
    let codigo: String
    let participantes: [ParticipanteSala]
    let esAnfitrion: Bool
    let categoria: String
    let categoriaConfirmada: Bool
    let ronda: RondaSala?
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
    let solves: Int
    let mediaEnMilisegundos: Int?
    let ultimoEnMilisegundos: Int?
    let ultimoEsDNF: Bool
    let resultadosRecientes: [ResultadoHistorialSala]?
    let puntos: Int
    let ultimaRondaGanada: Int?

    enum CodingKeys: String, CodingKey {
        case id
        case nombre = "name"
        case rol = "role"
        case estado = "status"
        case milisegundos = "milliseconds"
        case solves = "solveCount"
        case mediaEnMilisegundos = "averageMilliseconds"
        case ultimoEnMilisegundos = "lastMilliseconds"
        case ultimoEsDNF = "lastIsDnf"
        case resultadosRecientes = "recentResults"
        case puntos = "points"
        case ultimaRondaGanada = "lastWinRound"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        nombre = try container.decode(String.self, forKey: .nombre)
        rol = try container.decode(ParticipanteSala.Rol.self, forKey: .rol)
        estado = try container.decode(Estado.self, forKey: .estado)
        milisegundos = try container.decodeIfPresent(Int.self, forKey: .milisegundos)
        let resultadoAnterior = estado == .terminado ? milisegundos : nil
        solves = try container.decodeIfPresent(Int.self, forKey: .solves) ?? (resultadoAnterior == nil ? 0 : 1)
        mediaEnMilisegundos = try container.decodeIfPresent(Int.self, forKey: .mediaEnMilisegundos) ?? resultadoAnterior
        ultimoEnMilisegundos = try container.decodeIfPresent(Int.self, forKey: .ultimoEnMilisegundos) ?? resultadoAnterior
        ultimoEsDNF = try container.decodeIfPresent(Bool.self, forKey: .ultimoEsDNF) ?? false
        resultadosRecientes = try container.decodeIfPresent([ResultadoHistorialSala].self, forKey: .resultadosRecientes)
        puntos = try container.decodeIfPresent(Int.self, forKey: .puntos) ?? 0
        ultimaRondaGanada = try container.decodeIfPresent(Int.self, forKey: .ultimaRondaGanada)
    }

    private init(conservando jugador: JugadorRonda, resultadosRecientes: [ResultadoHistorialSala]?, puntos: Int, ultimaRondaGanada: Int?) {
        id = jugador.id
        nombre = jugador.nombre
        rol = jugador.rol
        estado = jugador.estado
        milisegundos = jugador.milisegundos
        solves = jugador.solves
        mediaEnMilisegundos = jugador.mediaEnMilisegundos
        ultimoEnMilisegundos = jugador.ultimoEnMilisegundos
        ultimoEsDNF = jugador.ultimoEsDNF
        self.resultadosRecientes = resultadosRecientes
        self.puntos = puntos
        self.ultimaRondaGanada = ultimaRondaGanada
    }

    func conservandoResultadosMasCompletos(de otro: JugadorRonda) -> JugadorRonda {
        let recientes = solves == otro.solves && (otro.resultadosRecientes?.count ?? 0) > (resultadosRecientes?.count ?? 0)
            ? otro.resultadosRecientes : resultadosRecientes
        let rondaGanada = [ultimaRondaGanada, otro.ultimaRondaGanada].compactMap { $0 }.max()
        return JugadorRonda(conservando: self, resultadosRecientes: recientes,
                            puntos: max(puntos, otro.puntos), ultimaRondaGanada: rondaGanada)
    }
}

struct RondaSala: Decodable, Identifiable, Equatable {
    let id: String
    let numero: Int
    let scramble: String
    let categoria: String
    let inspeccion: Bool
    let jugadores: [JugadorRonda]
    let ultimaRondaPuntuada: Int?

    enum CodingKeys: String, CodingKey {
        case id, scramble
        case categoria = "category"
        case inspeccion = "inspection"
        case numero = "number"
        case jugadores = "players"
        case ultimaRondaPuntuada = "lastScoredRound"
    }

    init(id: String, numero: Int = 1, scramble: String, jugadores: [JugadorRonda], ultimaRondaPuntuada: Int? = nil, categoria: String = "3x3", inspeccion: Bool = false) {
        self.id = id
        self.numero = numero
        self.scramble = scramble
        self.categoria = categoria
        self.inspeccion = inspeccion
        self.jugadores = jugadores
        self.ultimaRondaPuntuada = ultimaRondaPuntuada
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
        ultimaRondaPuntuada = try container.decodeIfPresent(Int.self, forKey: .ultimaRondaPuntuada)
    }

    var jugadoresPorPuntos: [JugadorRonda] {
        jugadores.sorted { izquierda, derecha in
            if izquierda.puntos != derecha.puntos { return izquierda.puntos > derecha.puntos }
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
    var id: Int { numeroRonda }

    enum CodingKeys: String, CodingKey {
        case numeroRonda = "roundNumber"
        case milisegundos = "milliseconds"
        case categoria = "category"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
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
}

private struct EstadoSalaRemoto: Decodable {
    let version: Int
    let type: String
    let participants: [ParticipanteRemoto]
    let category: String?
    let round: RondaSala?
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
}

private enum ErrorSala: Error {
    case configuracion
    case codigoInvalido
    case nombreInvalido
    case salaNoEncontrada
    case respuesta
}

@MainActor
final class SalasOnlineViewModel: ObservableObject {
    @Published private(set) var sala: SalaOnline?
    @Published private(set) var conectando = false
    @Published private(set) var error: String?
    @Published private(set) var desconectada = false
    @Published private(set) var iniciandoRonda = false
    @Published private(set) var jugadorLocalID: String?
    @Published private(set) var resultadoPendiente = false
    @Published private(set) var enviandoResultado = false
    @Published var inspeccionSiguiente: Bool?

    private struct ResultadoPendiente {
        let rondaID: String
        let milisegundos: Int?
    }
    private var resultadoPorEnviar: ResultadoPendiente?

    private struct Conexion {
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
    private var revision = 0

    func crearSala(nombre: String, categoria: String) async {
        let version = prepararNuevaOperacion()
        do {
            let nombre = try validarNombre(nombre)
            let base = try direccionServidor()
            let creada: SalaCreada = try await solicitar(base: base, ruta: "v1/rooms", metodo: "POST", cuerpo: ["category": categoria])
            guard version == revision else { return }
            guard creada.version == 1, !creada.hostToken.isEmpty else { throw ErrorSala.respuesta }
            let (token, jugadorID) = try generarIdentidadJugador()
            let datos = Conexion(codigo: creada.code, nombre: nombre, hostToken: creada.hostToken, categoriaInicial: categoria,
                                 playerToken: token, jugadorID: jugadorID, servidor: base)
            try await conectar(datos, base: base, version: version)
        } catch {
            finalizarConError(error, version: version)
        }
    }

    func unirse(codigo: String, nombre: String) async {
        let version = prepararNuevaOperacion()
        do {
            let nombre = try validarNombre(nombre)
            let codigo = codigo.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
            guard !codigo.isEmpty, codigo.count <= 36,
                  codigo.unicodeScalars.allSatisfy({ CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-")).contains($0) }) else {
                throw ErrorSala.codigoInvalido
            }
            let base = try direccionServidor()
            let encontrada: SalaEncontrada = try await solicitar(base: base, ruta: "v1/rooms/\(codigo)", metodo: "GET")
            guard version == revision else { return }
            guard encontrada.version == 1 else { throw ErrorSala.respuesta }
            let (token, jugadorID) = try generarIdentidadJugador()
            let datos = Conexion(codigo: encontrada.code, nombre: nombre, hostToken: nil, categoriaInicial: nil,
                                 playerToken: token, jugadorID: jugadorID, servidor: base)
            try await conectar(datos, base: base, version: version)
        } catch {
            finalizarConError(error, version: version)
        }
    }

    func reconectar() async {
        guard let conexion, sala != nil, !conectando else { return }
        revision += 1
        let version = revision
        detenerSocket()
        conectando = true
        iniciandoRonda = false
        enviandoResultado = false
        error = nil
        do {
            try await conectar(conexion, base: conexion.servidor, version: version)
            if version == revision, resultadoPorEnviar != nil { await reintentarResultado() }
        } catch {
            finalizarConError(error, version: version)
        }
    }

    func iniciarRonda() async {
        guard let conexion, let token = conexion.hostToken, let sala,
              sala.esAnfitrion, sala.ronda == nil, !desconectada,
              !conectando, !iniciandoRonda, socket != nil else { return }
        let version = revision
        iniciandoRonda = true
        error = nil
        defer {
            if version == revision { iniciandoRonda = false }
        }
        do {
            let categoria = sala.categoria
            let inspeccion = inspeccionSiguiente ?? false
            guard let puzzle = ScrambleEngine.Puzzle(categoria: categoria) else { throw ErrorSala.respuesta }
            let scramble = try await ScrambleEngine.shared.scramble(puzzle: puzzle)
            guard version == revision, !Task.isCancelled, !desconectada,
                  !conectando, socket != nil, self.sala?.ronda == nil else { return }
            let respuesta: RondaIniciada = try await solicitar(
                base: conexion.servidor,
                ruta: "v1/rooms/\(conexion.codigo)/round",
                metodo: "POST",
                token: token,
                datosCuerpo: try JSONEncoder().encode(PeticionSiguienteRonda(
                    scramble: scramble.replacingOccurrences(of: "\n", with: " "), previousRoundId: nil, force: false,
                    category: categoria, inspection: inspeccion
                ))
            )
            guard version == revision, !Task.isCancelled, let actual = self.sala else { return }
            guard respuesta.version == 1, !respuesta.round.id.isEmpty,
                  !respuesta.round.scramble.isEmpty else { throw ErrorSala.respuesta }
            self.sala = SalaOnline(codigo: actual.codigo, participantes: actual.participantes,
                                   esAnfitrion: actual.esAnfitrion, categoria: actual.categoria, categoriaConfirmada: true,
                                   ronda: combinarRondas(actual.ronda, respuesta.round))
        } catch {
            guard version == revision, !Task.isCancelled, self.sala?.ronda == nil else { return }
            self.error = String(localized: "No se pudo iniciar la ronda. Inténtalo de nuevo.")
        }
    }

    var puedeIniciarSiguienteRonda: Bool {
        guard let sala, sala.esAnfitrion, let ronda = sala.ronda,
              !ronda.jugadores.isEmpty, !desconectada, !conectando,
              !iniciandoRonda, !resultadoPendiente, !enviandoResultado,
              socket != nil else { return false }
        return true
    }

    func iniciarSiguienteRonda(forzar: Bool = false, rondaID: String? = nil) async {
        guard puedeIniciarSiguienteRonda, let conexion, let token = conexion.hostToken,
              let ronda = sala?.ronda, rondaID == nil || rondaID == ronda.id else { return }
        let version = revision
        iniciandoRonda = true
        error = nil
        defer {
            if version == revision { iniciandoRonda = false }
        }
        do {
            let categoria = ronda.categoria
            let inspeccion = inspeccionSiguiente ?? ronda.inspeccion
            guard let puzzle = ScrambleEngine.Puzzle(categoria: categoria) else { throw ErrorSala.respuesta }
            let scramble = try await ScrambleEngine.shared.scramble(puzzle: puzzle)
            guard version == revision, !Task.isCancelled, !desconectada,
                  !conectando, !resultadoPendiente, !enviandoResultado,
                  socket != nil, self.sala?.ronda?.id == ronda.id else { return }
            let cuerpo = try JSONEncoder().encode(PeticionSiguienteRonda(
                scramble: scramble.replacingOccurrences(of: "\n", with: " "), previousRoundId: ronda.id, force: forzar,
                category: categoria, inspection: inspeccion
            ))
            let respuesta: RondaIniciada = try await solicitar(
                base: conexion.servidor,
                ruta: "v1/rooms/\(conexion.codigo)/round",
                metodo: "POST",
                token: token,
                datosCuerpo: cuerpo
            )
            guard version == revision, !Task.isCancelled, let actual = self.sala else { return }
            guard respuesta.version == 1, !respuesta.round.id.isEmpty,
                  !respuesta.round.scramble.isEmpty else { throw ErrorSala.respuesta }
            self.sala = SalaOnline(codigo: actual.codigo, participantes: actual.participantes,
                                   esAnfitrion: actual.esAnfitrion, categoria: actual.categoria, categoriaConfirmada: true,
                                   ronda: combinarRondas(actual.ronda, respuesta.round))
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
        guard let conexion, let ronda = sala?.ronda, ronda.id == rondaID,
              ronda.jugadores.contains(where: { $0.id == conexion.jugadorID && $0.estado.orden < estado.orden }) else { return }
        let version = revision
        do {
            let respuesta: RondaIniciada = try await solicitarAccionRonda(
                conexion, accion: "status", cuerpo: PeticionEstado(roundId: rondaID, status: estado == .inspeccionando ? "inspecting" : "solving")
            )
            guard version == revision, respuesta.version == 1 else { return }
            aplicarRonda(respuesta.round, conexion: conexion)
        } catch {
            // El resultado final puede enviarse aunque este aviso no haya llegado.
        }
    }

    func enviarResultado(rondaID: String, milisegundos: Int?) async {
        guard milisegundos.map({ $0 > 0 }) ?? true, let conexion, let ronda = sala?.ronda, ronda.id == rondaID,
              ronda.jugadores.contains(where: { $0.id == conexion.jugadorID && $0.estado != .terminado }),
              resultadoPorEnviar == nil else { return }
        resultadoPorEnviar = ResultadoPendiente(rondaID: rondaID, milisegundos: milisegundos)
        resultadoPendiente = true
        await reintentarResultado()
    }

    func reintentarResultado() async {
        guard !enviandoResultado, let pendiente = resultadoPorEnviar, let conexion,
              sala?.ronda?.id == pendiente.rondaID else { return }
        let version = revision
        enviandoResultado = true
        defer {
            if version == revision, resultadoPorEnviar?.rondaID == pendiente.rondaID {
                enviandoResultado = false
            }
        }
        do {
            let respuesta: RondaIniciada = try await solicitarAccionRonda(
                conexion, accion: "result",
                cuerpo: PeticionResultado(roundId: pendiente.rondaID, milliseconds: pendiente.milisegundos, dnf: pendiente.milisegundos == nil)
            )
            guard version == revision, respuesta.version == 1 else { return }
            aplicarRonda(respuesta.round, conexion: conexion)
            confirmarResultadoSiRecibido()
            if resultadoPorEnviar?.rondaID == pendiente.rondaID {
                self.error = String(localized: "No se pudo enviar tu tiempo. Puedes reintentarlo.")
            }
        } catch {
            guard version == revision, resultadoPorEnviar?.rondaID == pendiente.rondaID else { return }
            self.error = String(localized: "No se pudo enviar tu tiempo. Puedes reintentarlo.")
        }
    }

    private struct PeticionEstado: Encodable { let roundId: String; let status: String }
    private struct PeticionResultado: Encodable { let roundId: String; let milliseconds: Int?; let dnf: Bool }
    private struct PeticionSiguienteRonda: Encodable {
        let scramble: String
        let previousRoundId: String?
        let force: Bool
        let category: String
        let inspection: Bool
    }

    private func solicitarAccionRonda<Cuerpo: Encodable>(
        _ conexion: Conexion, accion: String, cuerpo: Cuerpo
    ) async throws -> RondaIniciada {
        let datos = try JSONEncoder().encode(cuerpo)
        return try await solicitar(base: conexion.servidor,
                                   ruta: "v1/rooms/\(conexion.codigo)/round/\(accion)",
                                   metodo: "POST", playerToken: conexion.playerToken, datosCuerpo: datos)
    }

    func cargarHistorial(jugadorID: String, antesDe: Int? = nil) async throws -> PaginaHistorialSala {
        guard let conexion, let sala, sala.codigo == conexion.codigo,
              sala.ronda?.jugadores.contains(where: { $0.id == jugadorID }) == true,
              !desconectada, !conectando, socket != nil,
              antesDe.map({ $0 > 0 }) ?? true else { throw ErrorSala.respuesta }
        let version = revision
        let query = antesDe.map { [URLQueryItem(name: "before", value: String($0))] } ?? []
        let pagina: PaginaHistorialSala = try await solicitar(
            base: conexion.servidor,
            ruta: "v1/rooms/\(conexion.codigo)/history/\(jugadorID)",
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

    func salir() {
        revision += 1
        detenerSocket()
        conexion = nil
        sala = nil
        conectando = false
        desconectada = false
        iniciandoRonda = false
        jugadorLocalID = nil
        resultadoPorEnviar = nil
        resultadoPendiente = false
        enviandoResultado = false
        inspeccionSiguiente = nil
        error = nil
    }

    func limpiarError() {
        error = nil
    }

    private func prepararNuevaOperacion() -> Int {
        salir()
        conectando = true
        return revision
    }

    private func detenerSocket() {
        escucha?.cancel()
        escucha = nil
        socket?.cancel(with: .goingAway, reason: nil)
        socket = nil
    }

    private func conectar(_ datos: Conexion, base: URL, version: Int) async throws {
        var componentes = URLComponents(url: base.appendingPathComponent("v1/rooms/\(datos.codigo)/connect"), resolvingAgainstBaseURL: false)
        componentes?.scheme = base.scheme?.lowercased() == "https" ? "wss" : "ws"
        componentes?.queryItems = [URLQueryItem(name: "name", value: datos.nombre)]
        guard let url = componentes?.url else { throw ErrorSala.configuracion }
        var solicitud = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
        solicitud.setValue("CuvoTimer-iOS/1.0", forHTTPHeaderField: "User-Agent")
        if let token = datos.hostToken {
            solicitud.setValue(token, forHTTPHeaderField: "X-Cuvo-Host-Token")
        }
        solicitud.setValue(datos.playerToken, forHTTPHeaderField: "X-Cuvo-Player-Token")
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
            conexion = datos
            jugadorLocalID = datos.jugadorID
            actualizarSala(estado, datos: datos)
            conectando = false
            desconectada = false
            escucha = Task { [weak self] in
                await self?.escuchar(nuevoSocket, datos: datos, version: version)
            }
        } catch {
            nuevoSocket.cancel(with: .goingAway, reason: nil)
            if version == revision { socket = nil }
            throw error
        }
    }

    private func escuchar(_ socket: URLSessionWebSocketTask, datos: Conexion, version: Int) async {
        do {
            while !Task.isCancelled {
                let mensaje = try await socket.receive()
                guard version == revision else { return }
                let estado = try decodificar(mensaje)
                actualizarSala(estado, datos: datos)
            }
        } catch {
            guard version == revision, !Task.isCancelled else { return }
            socket.cancel(with: .goingAway, reason: nil)
            self.socket = nil
            desconectada = true
            conectando = false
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
        guard estado.version == 1, estado.type == "room_state" else { throw ErrorSala.respuesta }
        return estado
    }

    private func actualizarSala(_ estado: EstadoSalaRemoto, datos: Conexion) {
        let participantes = estado.participants.map {
            ParticipanteSala(id: $0.id, nombre: $0.name, rol: $0.role ?? .invitado)
        }
        let rondaAnterior = sala?.codigo == datos.codigo ? sala?.ronda : nil
        if let rondaAnterior, let nueva = estado.round,
           nueva.id != rondaAnterior.id, nueva.numero > rondaAnterior.numero {
            error = nil
        }
        sala = SalaOnline(codigo: datos.codigo, participantes: participantes,
                          esAnfitrion: datos.hostToken != nil, categoria: estado.category ?? estado.round?.categoria ?? datos.categoriaInicial ?? "3x3",
                          categoriaConfirmada: estado.category != nil || estado.round != nil,
                          ronda: combinarRondas(rondaAnterior, estado.round))
        confirmarResultadoSiRecibido()
    }

    private func aplicarRonda(_ ronda: RondaSala, conexion: Conexion) {
        guard let actual = sala, actual.codigo == conexion.codigo, actual.ronda?.id == ronda.id else { return }
        sala = SalaOnline(codigo: actual.codigo, participantes: actual.participantes,
                          esAnfitrion: actual.esAnfitrion, categoria: actual.categoria, categoriaConfirmada: actual.categoriaConfirmada,
                          ronda: combinarRondas(actual.ronda, ronda))
        confirmarResultadoSiRecibido()
    }

    private func combinarRondas(_ anterior: RondaSala?, _ nueva: RondaSala?) -> RondaSala? {
        guard let anterior else { return nueva }
        guard let nueva else { return anterior }
        if nueva.id != anterior.id {
            return nueva.numero > anterior.numero ? nueva : anterior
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
                         categoria: anterior.categoria, inspeccion: anterior.inspeccion)
    }

    private func confirmarResultadoSiRecibido() {
        guard let pendiente = resultadoPorEnviar, let conexion,
              let ronda = sala?.ronda else { return }
        let confirmada = ronda.id == pendiente.rondaID &&
            ronda.jugadores.contains(where: { $0.id == conexion.jugadorID && $0.estado == .terminado })
        guard confirmada || ronda.id != pendiente.rondaID else { return }
        resultadoPorEnviar = nil
        resultadoPendiente = false
        enviandoResultado = false
    }

    private func generarIdentidadJugador() throws -> (String, String) {
        var bytes = [UInt8](repeating: 0, count: 32)
        guard SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes) == errSecSuccess else { throw ErrorSala.respuesta }
        let token = bytes.map { String(format: "%02x", $0) }.joined()
        let digest = SHA256.hash(data: Data(token.utf8))
        let identificador = digest.map { String(format: "%02x", $0) }.joined()
        return (token, identificador)
    }

    private func finalizarConError(_ fallo: Error, version: Int) {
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
        case ErrorSala.salaNoEncontrada:
            error = String(localized: "No se encontró la sala. Revisa el código.")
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
                                                  query: [URLQueryItem] = []) async throws -> Respuesta {
        var componentes = URLComponents(url: base.appendingPathComponent(ruta), resolvingAgainstBaseURL: false)
        if !query.isEmpty { componentes?.queryItems = query }
        guard let url = componentes?.url else { throw ErrorSala.configuracion }
        var solicitud = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
        solicitud.httpMethod = metodo
        solicitud.setValue("CuvoTimer-iOS/1.0", forHTTPHeaderField: "User-Agent")
        solicitud.setValue("application/json", forHTTPHeaderField: "Accept")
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
            if respuesta.statusCode == 404 || remoto?.error == "room_not_found" { throw ErrorSala.salaNoEncontrada }
            if remoto?.error == "invalid_room_code" { throw ErrorSala.codigoInvalido }
            throw ErrorSala.respuesta
        }
        return try JSONDecoder().decode(Respuesta.self, from: datos)
    }
}
