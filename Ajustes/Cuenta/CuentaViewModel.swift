import Foundation
import Combine
import Security

struct UsuarioCuvo: Codable, Equatable {
    let id: String
    let email: String?
    let username: String?
    let linkedProviders: [String]?

    init(id: String, email: String?, username: String?, linkedProviders: [String]? = nil) {
        self.id = id
        self.email = email
        self.username = username
        self.linkedProviders = linkedProviders
    }

    var proveedoresVinculados: Set<ProveedorCuenta>? {
        linkedProviders.map { Set($0.compactMap(ProveedorCuenta.init(rawValue:))) }
    }

    func tieneVinculado(_ proveedor: ProveedorCuenta) -> Bool {
        proveedoresVinculados?.contains(proveedor) == true
    }
}

enum ProveedorCuenta: String {
    case apple
    case google
}

struct DesafioProveedor: Decodable {
    let challengeId: String
    let nonce: String
}

private struct SesionCuenta: Codable {
    let token: String
    var user: UsuarioCuvo
    var baseURL: String? = nil
}

enum ErrorCuenta: LocalizedError {
    case cancelado
    case configuracion
    case respuesta
    case servidor(String)
    case almacenamiento

    var errorDescription: String? {
        switch self {
        case .cancelado:
            return nil
        case .configuracion:
            return String(localized: "El servicio de cuentas no está configurado.")
        case .respuesta:
            return String(localized: "No se pudo procesar la respuesta del servicio.")
        case .almacenamiento:
            return String(localized: "No se pudo guardar la sesión de forma segura.")
        case .servidor(let codigo):
            switch codigo {
            case "invalid_email": return String(localized: "Introduce un correo válido.")
            case "invalid_challenge": return String(localized: "La solicitud de inicio ha vencido. Inténtalo de nuevo.")
            case "invalid_identity": return String(localized: "No se pudo verificar tu cuenta. Inténtalo de nuevo.")
            case "invalid_recovery_code": return String(localized: "El código de recuperación es incorrecto o ya fue utilizado.")
            case "rate_limited": return String(localized: "Demasiados intentos. Inténtalo más tarde.")
            case "identity_in_use": return String(localized: "Esta cuenta ya está vinculada a otro usuario.")
            case "provider_already_linked": return String(localized: "Ya tienes una cuenta vinculada con este proveedor.")
            case "invalid_username": return String(localized: "Introduce un nombre de usuario válido.")
            case "email_unchanged": return String(localized: "Introduce un correo diferente al actual.")
            case "email_in_use": return String(localized: "Este correo ya está asociado a otra cuenta.")
            case "unauthorized": return String(localized: "Tu sesión ha vencido. Inicia sesión de nuevo.")
            default: return String(localized: "No se pudo completar la solicitud. Inténtalo de nuevo.")
            }
        }
    }
}

@MainActor
final class CuentaViewModel: ObservableObject {
    @Published private(set) var usuario: UsuarioCuvo?
    private var sesion: SesionCuenta?
    private let servicio = ServicioCuenta()
    private let llavero = LlaveroCuenta()
    private var revision = 0
    private var revisionPerfil = 0
    private var operacionEnCurso = false

    init() {
        if let datos = try? llavero.leer(), let guardada = try? JSONDecoder().decode(SesionCuenta.self, from: datos) {
            sesion = guardada
            usuario = guardada.user
        }
    }

    func iniciarSesion(con proveedor: ProveedorCuenta) async throws {
        guard !operacionEnCurso else { throw ErrorCuenta.cancelado }
        operacionEnCurso = true
        defer { operacionEnCurso = false }
        let version = revision
        let desafio = try await servicio.desafio(proveedor: proveedor, vincular: false, sesion: nil)
        let token = try await InicioProveedorCuenta.shared.autenticar(proveedor, nonce: desafio.nonce)
        let nueva = try await servicio.iniciarSesion(proveedor: proveedor, desafio: desafio, token: token)
        guard version == revision else { return }
        try guardar(nueva)
    }

    func vincular(_ proveedor: ProveedorCuenta) async throws {
        guard let actual = sesion else { throw ErrorCuenta.servidor("unauthorized") }
        guard !operacionEnCurso else { throw ErrorCuenta.cancelado }
        if actual.user.tieneVinculado(proveedor) {
            throw ErrorCuenta.servidor("provider_already_linked")
        }
        operacionEnCurso = true
        defer { operacionEnCurso = false }
        let version = revision
        do {
            let desafio = try await servicio.desafio(proveedor: proveedor, vincular: true, sesion: actual)
            let token = try await InicioProveedorCuenta.shared.autenticar(proveedor, nonce: desafio.nonce)
            let actualizado = try await servicio.vincular(proveedor: proveedor, desafio: desafio, token: token, sesion: actual)
            guard version == revision, let vigente = sesion, vigente.token == actual.token else { return }
            guard actualizado.id == vigente.user.id else { throw ErrorCuenta.respuesta }
            let fusionado = UsuarioCuvo(
                id: actualizado.id,
                email: actualizado.email ?? vigente.user.email,
                username: actualizado.username ?? vigente.user.username,
                linkedProviders: actualizado.linkedProviders ?? vigente.user.linkedProviders
            )
            try guardar(SesionCuenta(token: vigente.token, user: fusionado, baseURL: vigente.baseURL))
        } catch ErrorCuenta.servidor("provider_already_linked") {
            Task { await self.restaurarSesion() }
            throw ErrorCuenta.servidor("provider_already_linked")
        } catch {
            try invalidarSiCorresponde(error, token: actual.token, version: version)
            throw error
        }
    }

    func guardarUsuario(_ nombre: String) async throws {
        guard let actual = sesion else { throw ErrorCuenta.servidor("unauthorized") }
        let version = revision
        revisionPerfil += 1
        let versionPerfil = revisionPerfil
        do {
            let actualizado = try await servicio.guardarUsuario(nombre, sesion: actual)
            guard version == revision, versionPerfil == revisionPerfil,
                  let vigente = sesion, vigente.token == actual.token else { return }
            guard actualizado.id == vigente.user.id else { throw ErrorCuenta.respuesta }
            let usuario = UsuarioCuvo(
                id: vigente.user.id,
                email: vigente.user.email,
                username: actualizado.username,
                linkedProviders: actualizado.linkedProviders ?? vigente.user.linkedProviders
            )
            try guardar(SesionCuenta(token: vigente.token, user: usuario, baseURL: vigente.baseURL))
        } catch {
            try invalidarSiCorresponde(error, token: actual.token, version: version)
            throw error
        }
    }

    func restaurarSesion() async {
        guard let actual = sesion else { return }
        let version = revision
        let versionPerfil = revisionPerfil
        do {
            let actualizado = try await servicio.usuario(sesion: actual)
            guard version == revision, versionPerfil == revisionPerfil,
                  sesion?.token == actual.token, actualizado.id == actual.user.id else { return }
            try guardar(SesionCuenta(token: actual.token, user: actualizado, baseURL: actual.baseURL))
        } catch {
            try? invalidarSiCorresponde(error, token: actual.token, version: version)
        }
    }

    func cerrarSesion() async throws {
        guard let actual = sesion else { return }
        let version = revision
        do {
            try await servicio.cerrarSesion(sesion: actual)
        } catch let error as URLError where servicio.puedeCerrarSesionLocal(actual, tras: error) {
            // La sesión de prueba puede seguir en el llavero después de apagar su servidor.
        } catch {
            if case ErrorCuenta.servidor("unauthorized") = error {
                // Una sesión revocada ya está cerrada en el servidor.
            } else if case ErrorCuenta.configuracion = error {
                // Una sesión anterior sin servidor asociado puede cerrarse localmente.
            } else {
                throw error
            }
        }
        guard version == revision, sesion?.token == actual.token else { return }
        try borrarSesion()
    }

    private func invalidarSiCorresponde(_ error: Error, token: String, version: Int) throws {
        guard case ErrorCuenta.servidor("unauthorized") = error,
              version == revision, sesion?.token == token else { return }
        try borrarSesion()
    }

    private func guardar(_ nueva: SesionCuenta) throws {
        let datos = try JSONEncoder().encode(nueva)
        try llavero.guardar(datos)
        if sesion?.token != nueva.token { revision += 1 }
        sesion = nueva
        usuario = nueva.user
    }

    private func borrarSesion() throws {
        try llavero.borrar()
        revision += 1
        sesion = nil
        usuario = nil
    }
}

struct LlaveroCuenta {
    var servicio = "com.cuvotimer.cuenta"
    var cuenta = "sesion"

    private var consulta: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: servicio,
         kSecAttrAccount as String: cuenta]
    }

    func leer() throws -> Data? {
        var busqueda = consulta
        busqueda[kSecReturnData as String] = true
        busqueda[kSecMatchLimit as String] = kSecMatchLimitOne
        var resultado: CFTypeRef?
        let estado = SecItemCopyMatching(busqueda as CFDictionary, &resultado)
        if estado == errSecItemNotFound { return nil }
        guard estado == errSecSuccess, let datos = resultado as? Data else { throw ErrorCuenta.almacenamiento }
        return datos
    }

    func guardar(_ datos: Data) throws {
        let cambios = [kSecValueData as String: datos]
        let estado = SecItemUpdate(consulta as CFDictionary, cambios as CFDictionary)
        if estado == errSecItemNotFound {
            var item = consulta
            item[kSecValueData as String] = datos
            item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
            guard SecItemAdd(item as CFDictionary, nil) == errSecSuccess else { throw ErrorCuenta.almacenamiento }
        } else if estado != errSecSuccess {
            throw ErrorCuenta.almacenamiento
        }
    }

    func borrar() throws {
        let estado = SecItemDelete(consulta as CFDictionary)
        guard estado == errSecSuccess || estado == errSecItemNotFound else { throw ErrorCuenta.almacenamiento }
    }
}

private struct ServicioCuenta {
    private struct RespuestaUsuario: Decodable {
        let user: UsuarioCuvo
    }

    private struct RespuestaError: Decodable {
        let error: String
    }

    private struct Vacia: Decodable {}

    private var baseURL: URL? {
        var configurada = Bundle.main.object(forInfoDictionaryKey: "CuvoAuthBaseURL") as? String
        #if DEBUG
        if let urlPrueba = ProcessInfo.processInfo.environment["CUVO_AUTH_BASE_URL"], !urlPrueba.isEmpty {
            configurada = urlPrueba
        }
        #if targetEnvironment(simulator)
        if configurada == nil || configurada?.isEmpty == true {
            configurada = "http://localhost:8787"
        }
        #endif
        #endif
        guard let configurada else { return nil }
        return urlValida(configurada)
    }

    private func urlValida(_ texto: String) -> URL? {
        guard let url = URL(string: texto), let host = url.host,
              url.user == nil, url.password == nil, url.query == nil, url.fragment == nil else { return nil }
        if url.scheme?.lowercased() == "https" { return url }
        #if DEBUG && targetEnvironment(simulator)
        if url.scheme?.lowercased() == "http" && ["localhost", "127.0.0.1", "::1"].contains(host.lowercased()) { return url }
        #endif
        return nil
    }

    private func urlSesion(_ sesion: SesionCuenta) -> URL? {
        guard let texto = sesion.baseURL, let url = urlValida(texto) else { return nil }
        #if !DEBUG
        guard url == baseURL else { return nil }
        #endif
        return url
    }

    func desafio(proveedor: ProveedorCuenta, vincular: Bool, sesion: SesionCuenta?) async throws -> DesafioProveedor {
        let servidor = try sesion.map { sesion in
            guard let url = urlSesion(sesion) else { throw ErrorCuenta.configuracion }
            return url
        }
        return try await solicitar("challenge", metodo: "POST", token: sesion?.token, servidor: servidor,
                                  cuerpo: ["provider": proveedor.rawValue, "purpose": vincular ? "link" : "signin"])
    }

    func iniciarSesion(proveedor: ProveedorCuenta, desafio: DesafioProveedor, token: String) async throws -> SesionCuenta {
        guard let baseURL else { throw ErrorCuenta.configuracion }
        var sesion: SesionCuenta = try await solicitar("provider", metodo: "POST", servidor: baseURL,
            cuerpo: ["provider": proveedor.rawValue, "challengeId": desafio.challengeId, "idToken": token])
        sesion.baseURL = baseURL.absoluteString
        return sesion
    }

    func vincular(proveedor: ProveedorCuenta, desafio: DesafioProveedor, token: String, sesion: SesionCuenta) async throws -> UsuarioCuvo {
        guard let servidor = urlSesion(sesion) else { throw ErrorCuenta.configuracion }
        let respuesta: RespuestaUsuario = try await solicitar("link", metodo: "POST", token: sesion.token, servidor: servidor,
            cuerpo: ["provider": proveedor.rawValue, "challengeId": desafio.challengeId, "idToken": token])
        return respuesta.user
    }

    func usuario(sesion: SesionCuenta) async throws -> UsuarioCuvo {
        guard let url = urlSesion(sesion) else { throw ErrorCuenta.configuracion }
        let respuesta: RespuestaUsuario = try await solicitar("me", metodo: "GET", token: sesion.token, servidor: url)
        return respuesta.user
    }

    func guardarUsuario(_ nombre: String, sesion: SesionCuenta) async throws -> UsuarioCuvo {
        guard let url = urlSesion(sesion) else { throw ErrorCuenta.configuracion }
        let respuesta: RespuestaUsuario = try await solicitar("profile", metodo: "PATCH", token: sesion.token, servidor: url, cuerpo: ["username": nombre])
        return respuesta.user
    }

    func cerrarSesion(sesion: SesionCuenta) async throws {
        guard let url = urlSesion(sesion) else { throw ErrorCuenta.configuracion }
        let _: Vacia = try await solicitar("logout", metodo: "POST", token: sesion.token, servidor: url)
    }

    func puedeCerrarSesionLocal(_ sesion: SesionCuenta, tras error: URLError) -> Bool {
        #if DEBUG && targetEnvironment(simulator)
        guard let servidor = urlSesion(sesion),
              ["localhost", "127.0.0.1", "::1"].contains(servidor.host?.lowercased() ?? "") else { return false }
        return [.cannotConnectToHost, .cannotFindHost, .networkConnectionLost, .notConnectedToInternet, .timedOut]
            .contains(error.code)
        #else
        return false
        #endif
    }

    private func solicitar<Respuesta: Decodable>(
        _ ruta: String,
        metodo: String,
        token: String? = nil,
        servidor: URL? = nil,
        cuerpo: [String: String]? = nil
    ) async throws -> Respuesta {
        guard let baseURL = servidor ?? baseURL else { throw ErrorCuenta.configuracion }
        let url = baseURL.appendingPathComponent("v1/auth").appendingPathComponent(ruta)
        var solicitud = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
        solicitud.httpMethod = metodo
        solicitud.setValue("application/json", forHTTPHeaderField: "Accept")
        solicitud.setValue("CuvoTimer-iOS/1.0", forHTTPHeaderField: "User-Agent")
        if let token { solicitud.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization") }
        if let cuerpo {
            solicitud.httpBody = try JSONEncoder().encode(cuerpo)
            solicitud.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        let (datos, respuesta) = try await URLSession.shared.data(for: solicitud)
        guard let respuesta = respuesta as? HTTPURLResponse else { throw ErrorCuenta.respuesta }
        guard (200..<300).contains(respuesta.statusCode) else {
            let codigo = (try? JSONDecoder().decode(RespuestaError.self, from: datos).error) ?? "unknown"
            if respuesta.statusCode == 401 && codigo == "unknown" { throw ErrorCuenta.servidor("unauthorized") }
            throw ErrorCuenta.servidor(codigo)
        }
        if respuesta.statusCode == 204, Respuesta.self == Vacia.self {
            return Vacia() as! Respuesta
        }
        do {
            return try JSONDecoder().decode(Respuesta.self, from: datos)
        } catch {
            throw ErrorCuenta.respuesta
        }
    }
}
