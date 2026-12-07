import Foundation
import Combine
import Security

struct UsuarioCuvo: Codable, Equatable {
    let id: String
    let email: String
    let username: String?
}

struct DesafioCuenta: Decodable {
    let challengeId: String
    #if DEBUG
    let debugCode: String?
    #endif
}

private struct SesionCuenta: Codable {
    let token: String
    var user: UsuarioCuvo
    var baseURL: String? = nil
}

enum ErrorCuenta: LocalizedError {
    case configuracion
    case respuesta
    case servidor(String)
    case almacenamiento

    var errorDescription: String? {
        switch self {
        case .configuracion:
            return String(localized: "El servicio de cuentas no está configurado.")
        case .respuesta:
            return String(localized: "No se pudo procesar la respuesta del servicio.")
        case .almacenamiento:
            return String(localized: "No se pudo guardar la sesión de forma segura.")
        case .servidor(let codigo):
            switch codigo {
            case "invalid_email": return String(localized: "Introduce un correo válido.")
            case "invalid_code", "invalid_challenge": return String(localized: "El código es incorrecto o ha vencido.")
            case "invalid_recovery_code": return String(localized: "El código de recuperación es incorrecto o ya fue utilizado.")
            case "rate_limited": return String(localized: "Demasiados intentos. Inténtalo más tarde.")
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
    private var revisionCorreo = 0

    init() {
        if let datos = try? llavero.leer(), let guardada = try? JSONDecoder().decode(SesionCuenta.self, from: datos) {
            sesion = guardada
            usuario = guardada.user
        }
    }

    func solicitarCodigo(correo: String) async throws -> DesafioCuenta {
        try await servicio.solicitarCodigo(correo: correo)
    }

    func verificarCodigo(desafio: DesafioCuenta, codigo: String) async throws {
        let version = revision
        let nueva = try await servicio.verificarCodigo(desafio: desafio, codigo: codigo)
        guard version == revision else { return }
        try guardar(nueva)
    }

    func generarCodigoRecuperacion() async throws -> String {
        guard let actual = sesion else { throw ErrorCuenta.servidor("unauthorized") }
        let version = revision
        do {
            let codigo = try await servicio.generarCodigoRecuperacion(sesion: actual)
            guard version == revision, sesion?.token == actual.token else {
                throw ErrorCuenta.servidor("unauthorized")
            }
            return codigo
        } catch {
            try invalidarSiCorresponde(error, token: actual.token, version: version)
            throw error
        }
    }

    func solicitarRecuperacion(codigo: String, correo: String) async throws -> DesafioCuenta {
        let version = revision
        let desafio = try await servicio.solicitarRecuperacion(codigo: codigo, correo: correo)
        guard version == revision else { throw ErrorCuenta.servidor("unauthorized") }
        return desafio
    }

    func verificarRecuperacion(desafio: DesafioCuenta, codigo: String) async throws {
        let version = revision
        let nueva = try await servicio.verificarRecuperacion(desafio: desafio, codigo: codigo)
        guard version == revision else { throw ErrorCuenta.servidor("unauthorized") }
        try guardar(nueva)
    }

    func solicitarCambioCorreo(correo: String) async throws -> DesafioCuenta {
        guard let actual = sesion else { throw ErrorCuenta.servidor("unauthorized") }
        let version = revision
        do {
            let desafio = try await servicio.solicitarCambioCorreo(correo: correo, sesion: actual)
            guard version == revision, sesion?.token == actual.token else {
                throw ErrorCuenta.servidor("unauthorized")
            }
            return desafio
        } catch {
            try invalidarSiCorresponde(error, token: actual.token, version: version)
            throw error
        }
    }

    func verificarCambioCorreo(desafio: DesafioCuenta, codigo: String) async throws {
        guard let actual = sesion else { throw ErrorCuenta.servidor("unauthorized") }
        let version = revision
        revisionCorreo += 1
        let versionCorreo = revisionCorreo
        do {
            let actualizado = try await servicio.verificarCambioCorreo(desafio: desafio, codigo: codigo, sesion: actual)
            guard version == revision, versionCorreo == revisionCorreo,
                  let vigente = sesion, vigente.token == actual.token else { return }
            guard actualizado.id == vigente.user.id else { throw ErrorCuenta.respuesta }
            let usuario = UsuarioCuvo(id: vigente.user.id, email: actualizado.email, username: vigente.user.username)
            try guardar(SesionCuenta(token: vigente.token, user: usuario, baseURL: vigente.baseURL))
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
            let usuario = UsuarioCuvo(id: vigente.user.id, email: vigente.user.email, username: actualizado.username)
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
        let versionCorreo = revisionCorreo
        do {
            let actualizado = try await servicio.usuario(sesion: actual)
            guard version == revision, versionPerfil == revisionPerfil, versionCorreo == revisionCorreo,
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

private struct LlaveroCuenta {
    private let servicio = "com.cuvotimer.cuenta"
    private let cuenta = "sesion"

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

    private struct RespuestaCodigoRecuperacion: Decodable {
        let recoveryCode: String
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

    func solicitarCodigo(correo: String) async throws -> DesafioCuenta {
        try await solicitar("code", metodo: "POST", cuerpo: ["email": correo])
    }

    func verificarCodigo(desafio: DesafioCuenta, codigo: String) async throws -> SesionCuenta {
        guard let baseURL else { throw ErrorCuenta.configuracion }
        var sesion: SesionCuenta = try await solicitar(
            "verify", metodo: "POST", servidor: baseURL,
            cuerpo: ["challengeId": desafio.challengeId, "code": codigo]
        )
        sesion.baseURL = baseURL.absoluteString
        return sesion
    }

    func generarCodigoRecuperacion(sesion: SesionCuenta) async throws -> String {
        guard let url = urlSesion(sesion) else { throw ErrorCuenta.configuracion }
        let respuesta: RespuestaCodigoRecuperacion = try await solicitar(
            "recovery/generate", metodo: "POST", token: sesion.token, servidor: url
        )
        return respuesta.recoveryCode
    }

    func solicitarRecuperacion(codigo: String, correo: String) async throws -> DesafioCuenta {
        try await solicitar("recovery/code", metodo: "POST", cuerpo: ["recoveryCode": codigo, "email": correo])
    }

    func verificarRecuperacion(desafio: DesafioCuenta, codigo: String) async throws -> SesionCuenta {
        guard let baseURL else { throw ErrorCuenta.configuracion }
        var sesion: SesionCuenta = try await solicitar(
            "recovery/verify", metodo: "POST", servidor: baseURL,
            cuerpo: ["challengeId": desafio.challengeId, "code": codigo]
        )
        sesion.baseURL = baseURL.absoluteString
        return sesion
    }

    func solicitarCambioCorreo(correo: String, sesion: SesionCuenta) async throws -> DesafioCuenta {
        guard let url = urlSesion(sesion) else { throw ErrorCuenta.configuracion }
        return try await solicitar("email/code", metodo: "POST", token: sesion.token, servidor: url, cuerpo: ["email": correo])
    }

    func verificarCambioCorreo(desafio: DesafioCuenta, codigo: String, sesion: SesionCuenta) async throws -> UsuarioCuvo {
        guard let url = urlSesion(sesion) else { throw ErrorCuenta.configuracion }
        let respuesta: RespuestaUsuario = try await solicitar(
            "email/verify", metodo: "POST", token: sesion.token, servidor: url,
            cuerpo: ["challengeId": desafio.challengeId, "code": codigo]
        )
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
            if respuesta.statusCode == 401 && codigo != "invalid_recovery_code" { throw ErrorCuenta.servidor("unauthorized") }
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
