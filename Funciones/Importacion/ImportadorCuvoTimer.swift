import Foundation

enum RespaldoCuvoTimer {
    static let formato = "cuvotimer"
    static let version = 1
    static let duracionMaximaEnMilisegundos: Int64 = Int64(Int32.max / 2 - 1)
    static let fechaMaximaEnMilisegundos: Int64 = 253_402_300_799_999

    static let categoriasValidas: Set<String> = [
        "2x2", "3x3", "3x3 OH", "3x3 BLD",
        "4x4", "4x4 BLD", "5x5", "5x5 BLD",
        "6x6", "7x7", "Pyraminx", "Megaminx",
        "Skewb", "Square 1", "FTO"
    ]
}

enum ImportadorCuvoTimer {
    enum ErrorLectura: LocalizedError {
        case formato
        case versionNoCompatible(Int)
        case sesion(Int)

        var errorDescription: String? { String(localized: mensaje) }

        var mensaje: LocalizedStringResource {
            switch self {
            case .formato:
                "El archivo no tiene el formato de un respaldo de CuvoTimer."
            case .versionNoCompatible(let version):
                "Este respaldo de CuvoTimer usa la versión \(version), que esta app aún no admite."
            case .sesion(let numero):
                "Hay datos de tiempo no válidos en la sesión \(numero) del respaldo de CuvoTimer."
            }
        }
    }

    static func interpretar(_ datos: Data) throws -> ImportacionTiempos {
        let sinBom: Data
        if datos.starts(with: [0xEF, 0xBB, 0xBF]) {
            sinBom = datos.dropFirst(3)
        } else {
            sinBom = datos
        }

        guard let raiz = try? JSONSerialization.jsonObject(with: sinBom) as? [String: Any],
              let formato = raiz["format"] as? String,
              formato == RespaldoCuvoTimer.formato,
              let version = enteroExacto(raiz["version"]),
              let sesionesRaw = raiz["sessions"] as? [Any] else {
            throw ErrorLectura.formato
        }

        guard version == RespaldoCuvoTimer.version else {
            throw ErrorLectura.versionNoCompatible(Int(version))
        }

        var sesiones: [ImportacionTiempos.Sesion] = []
        var sesionesOmitidas = 0
        var tiemposOmitidos = 0

        for (indice, elemento) in sesionesRaw.enumerated() {
            try Task.checkCancellation()
            let numero = indice + 1
            guard let objeto = elemento as? [String: Any],
                  let nombreRaw = objeto["name"] as? String,
                  let categoria = objeto["category"] as? String,
                  let solvesRaw = objeto["solves"] as? [Any] else {
                throw ErrorLectura.sesion(numero)
            }

            guard RespaldoCuvoTimer.categoriasValidas.contains(categoria) else {
                sesionesOmitidas += 1
                tiemposOmitidos += solvesRaw.count
                continue
            }

            let tiempos = try solvesRaw.map { try registro($0, sesion: numero) }
            let nombre = nombreRaw.trimmingCharacters(in: .whitespacesAndNewlines)
            let idExplicito = (objeto["id"] as? String).flatMap(UUID.init(uuidString:))
            sesiones.append(try .init(
                fuente: .cuvoTimer,
                indice: numero,
                nombre: nombre.isEmpty ? categoria : nombre,
                categoria: categoria,
                tiempos: tiempos,
                idExplicito: idExplicito
            ))
        }

        return ImportacionTiempos(
            sesiones: sesiones,
            sesionesOmitidas: sesionesOmitidas,
            tiemposOmitidos: tiemposOmitidos
        )
    }

    private static func registro(_ elemento: Any, sesion: Int) throws -> ImportacionTiempos.Registro {
        guard let objeto = elemento as? [String: Any],
              let timeMs = enteroExacto(objeto["timeMs"]),
              (0...RespaldoCuvoTimer.duracionMaximaEnMilisegundos).contains(timeMs),
              let scramble = objeto["scramble"] as? String,
              let dateMs = enteroExacto(objeto["dateMs"]),
              (0...RespaldoCuvoTimer.fechaMaximaEnMilisegundos).contains(dateMs),
              let penaltyTexto = objeto["penalty"] as? String else {
            throw ErrorLectura.sesion(sesion)
        }

        let penalizacion: PenalizacionTiempo
        switch penaltyTexto {
        case "none": penalizacion = .ninguna
        case "+2": penalizacion = .masDos
        case "dnf": penalizacion = .dnf
        default: throw ErrorLectura.sesion(sesion)
        }

        return .init(
            milisegundos: Int(timeMs),
            fecha: Date(timeIntervalSince1970: Double(dateMs) / 1000.0),
            scramble: scramble,
            penalizacion: penalizacion
        )
    }

    /// Distingue enteros JSON reales de booleanos o números con decimales.
    private static func enteroExacto(_ valor: Any?) -> Int64? {
        guard let numero = valor as? NSNumber,
              CFGetTypeID(numero) != CFBooleanGetTypeID() else {
            return nil
        }
        let tipo = String(cString: numero.objCType)
        if tipo == "d" || tipo == "f" {
            let doble = numero.doubleValue
            guard doble.isFinite, doble.rounded(.towardZero) == doble,
                  doble >= 0, doble <= Double(Int64.max - 1024) else {
                return nil
            }
            return Int64(doble)
        }
        return numero.int64Value
    }
}
