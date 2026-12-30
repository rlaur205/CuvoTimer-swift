import CryptoKit
import Foundation

enum FuenteImportacion: String, Sendable {
    case cuvoTimer = "CuvoTimer"
    case csTimer
    case cubeTime = "CubeTime"
    case twistyTimer = "Twisty Timer"

    func leer(_ url: URL) throws -> ImportacionTiempos {
        let acceso = url.startAccessingSecurityScopedResource()
        defer { if acceso { url.stopAccessingSecurityScopedResource() } }
        let datos = try LectorArchivoImportacion.leer(url)
        try Task.checkCancellation()
        switch self {
        case .cuvoTimer:
            return try ImportadorCuvoTimer.interpretar(datos)
        case .csTimer:
            return try ImportadorCSTimer.interpretar(datos)
        case .cubeTime:
            let primerByte = datos
                .drop(while: { $0 == 0xEF || $0 == 0xBB || $0 == 0xBF })
                .first(where: { $0 != 0x20 && $0 != 0x09 && $0 != 0x0A && $0 != 0x0D })
            if primerByte == UInt8(ascii: "{") {
                return try ImportadorCSTimer.interpretar(datos)
            }
            return try ImportadorCubeTimeCSV.interpretar(datos, nombreArchivo: url.deletingPathExtension().lastPathComponent)
        case .twistyTimer:
            return try ImportadorTwistyTimer.interpretar(datos, nombreArchivo: url.deletingPathExtension().lastPathComponent)
        }
    }
}

enum LectorArchivoImportacion {
    private static let maximoMiB = 16
    private static let maximoBytes = maximoMiB * 1024 * 1024
    private static let tamanoBloque = 64 * 1024

    enum ErrorLectura: LocalizedError {
        case demasiadoGrande

        var errorDescription: String? { String(localized: mensaje) }

        var mensaje: LocalizedStringResource {
            "El archivo supera el límite de \(LectorArchivoImportacion.maximoMiB) MiB."
        }
    }

    static func leer(_ url: URL) throws -> Data {
        try Task.checkCancellation()
        if let tamano = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize, tamano > maximoBytes {
            throw ErrorLectura.demasiadoGrande
        }

        let archivo = try FileHandle(forReadingFrom: url)
        defer { try? archivo.close() }

        var datos = Data()
        while true {
            try Task.checkCancellation()
            let restantes = maximoBytes - datos.count
            // Un byte adicional distingue el límite exacto de un archivo demasiado grande.
            guard let bloque = try archivo.read(upToCount: min(tamanoBloque, restantes + 1)),
                  !bloque.isEmpty else { return datos }
            guard bloque.count <= restantes else { throw ErrorLectura.demasiadoGrande }
            datos.append(bloque)
        }
    }
}

struct ImportacionTiempos: Sendable {
    struct Sesion: Identifiable, Sendable {
        let id: UUID
        let nombre: String
        let categoria: String
        let tiempos: [Registro]

        init(
            fuente: FuenteImportacion,
            indice: Int,
            nombre: String,
            categoria: String,
            tiempos: [Registro],
            idExplicito: UUID? = nil
        ) throws {
            if let idExplicito {
                id = idExplicito
            } else {
                let codificador = JSONEncoder()
                codificador.outputFormatting = .sortedKeys
                // El índice distingue dos sesiones iguales dentro de un mismo respaldo.
                var identidad = SHA256()
                identidad.update(data: try codificador.encode([fuente.rawValue, String(indice), nombre, categoria]))
                identidad.update(data: try codificador.encode(tiempos))
                let bytes = Array(identidad.finalize())
                id = UUID(uuid: (
                    bytes[0], bytes[1], bytes[2], bytes[3], bytes[4], bytes[5],
                    (bytes[6] & 0x0f) | 0x80, bytes[7], (bytes[8] & 0x3f) | 0x80,
                    bytes[9], bytes[10], bytes[11], bytes[12], bytes[13], bytes[14], bytes[15]
                ))
            }
            self.nombre = nombre
            self.categoria = categoria
            self.tiempos = tiempos
        }
    }

    struct Registro: Encodable, Sendable {
        let milisegundos: Int
        let fecha: Date
        let scramble: String
        let penalizacion: PenalizacionTiempo
    }

    let sesiones: [Sesion]
    let sesionesOmitidas: Int
    let tiemposOmitidos: Int
    var requiereCategoria: Bool = false
}
