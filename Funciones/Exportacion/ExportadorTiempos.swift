import Foundation

enum FormatoExportacion {
    case cuvoTimer
    case csTimer
    case csv
    case twistyTimer
}

enum ExportadorTiempos {
    enum ErrorExportacion: LocalizedError {
        case datosFueraDeRango

        var errorDescription: String? {
            String(localized: "El historial incluye datos que el formato elegido no admite.")
        }
    }

    static func generar(_ formato: FormatoExportacion, sesiones: [Sesion]) throws -> Data {
        switch formato {
        case .cuvoTimer: try jsonCuvoTimer(sesiones)
        case .csTimer: try jsonCSTimer(sesiones)
        case .csv: csvGeneral(sesiones)
        case .twistyTimer: try respaldoTwistyTimer(sesiones)
        }
    }

    private static func jsonCuvoTimer(_ sesiones: [Sesion]) throws -> Data {
        let formatoFecha = Date.ISO8601FormatStyle(includingFractionalSeconds: true)
        let sesionesJSON: [[String: Any]] = try sesiones.map { sesion in
            guard RespaldoCuvoTimer.categoriasValidas.contains(sesion.categoria) else {
                throw ErrorExportacion.datosFueraDeRango
            }
            let solves: [[String: Any]] = try sesion.tiempos.map { tiempo in
                let timeMs = try entero(
                    (tiempo.tiempo * 1000).rounded(),
                    maximo: Int(RespaldoCuvoTimer.duracionMaximaEnMilisegundos)
                )
                let dateMs = try entero(
                    (tiempo.fecha.timeIntervalSince1970 * 1000).rounded(),
                    maximo: Int(RespaldoCuvoTimer.fechaMaximaEnMilisegundos)
                )
                let penalty = switch tiempo.penalizacion {
                case .ninguna: "none"
                case .masDos: "+2"
                case .dnf: "dnf"
                }
                return [
                    "id": tiempo.id.uuidString.lowercased(),
                    "timeMs": timeMs,
                    "scramble": tiempo.scramble,
                    "dateMs": dateMs,
                    "penalty": penalty
                ]
            }
            return [
                "id": sesion.id.uuidString.lowercased(),
                "name": sesion.nombre,
                "category": sesion.categoria,
                "solves": solves
            ]
        }
        let raiz: [String: Any] = [
            "format": RespaldoCuvoTimer.formato,
            "version": RespaldoCuvoTimer.version,
            "exportedAt": formatoFecha.format(Date()),
            "sessions": sesionesJSON
        ]
        return try JSONSerialization.data(withJSONObject: raiz, options: [.sortedKeys])
    }

    static func cantidadOmitidaTwistyTimer(en sesiones: [Sesion]) -> Int {
        sesiones.reduce(0) { total, sesion in
            total + (puzzlesTwistyTimer[sesion.categoria] == nil ? sesion.tiempos.count : 0)
        }
    }

    private static func jsonCSTimer(_ sesiones: [Sesion]) throws -> Data {
        var bloques: [String] = []
        var metadatos: [String: [String: Any]] = [:]
        for (indice, sesion) in sesiones.enumerated() {
            let numero = indice + 1
            guard let puzzle = puzzlesCSTimer[sesion.categoria] else {
                throw ErrorExportacion.datosFueraDeRango
            }
            metadatos[String(numero)] = [
                "name": sesion.nombre,
                "opt": ["scrType": puzzle],
                "rank": numero
            ]
            let intentos: [[Any]] = try sesion.tiempos.map { tiempo in
                let duracion = try entero((tiempo.tiempo * 1000).rounded(), maximo: Int.max / 2 - 1)
                let fecha = try entero(tiempo.fecha.timeIntervalSince1970.rounded(.down), maximo: 253_402_300_799)
                let penalizacion = switch tiempo.penalizacion {
                case .ninguna: 0
                case .masDos: 2000
                case .dnf: -1
                }
                return [[penalizacion, duracion], tiempo.scramble, "", fecha]
            }
            bloques.append("\"session\(numero)\":\(try textoJSON(intentos))")
        }
        let propiedades: [String: Any] = [
            "sessionN": sesiones.count,
            "session": 1,
            "sessionData": try textoJSON(metadatos)
        ]
        // El detector de archivos de csTimer busca que session1 sea la primera clave.
        bloques.append("\"properties\":\(try textoJSON(propiedades))")
        return Data("{\(bloques.joined(separator: ","))}".utf8)
    }

    private static func csvGeneral(_ sesiones: [Sesion]) -> Data {
        let encabezado = "Session,Event,Raw time (s),Final time (s),Penalty,Date,Scramble"
        let formatoFecha = Date.ISO8601FormatStyle(includingFractionalSeconds: true)
        let filas = sesiones.flatMap { sesion in
            sesion.tiempos.map { tiempo in
                let penalizacion = switch tiempo.penalizacion {
                case .ninguna: ""
                case .masDos: "+2"
                case .dnf: "DNF"
                }
                return filaCSV([
                    sesion.nombre, sesion.categoria, String(tiempo.tiempo),
                    tiempo.segundosValidos.map { String($0) } ?? "",
                    penalizacion, formatoFecha.format(tiempo.fecha),
                    tiempo.scramble
                ], separador: ",")
            }
        }
        return Data(([encabezado] + filas).joined(separator: "\r\n").utf8)
    }

    private static func respaldoTwistyTimer(_ sesiones: [Sesion]) throws -> Data {
        var filas = [RespaldoTwistyTimer.cabecera]
        var nombresPorPuzzle: [String: Set<String>] = [:]
        for sesion in sesiones where !sesion.tiempos.isEmpty {
            guard let puzzle = puzzlesTwistyTimer[sesion.categoria] else { continue }
            let variante = sesion.categoria.split(separator: " ").last
            let nombreBase = switch variante {
            case "OH", "BLD": "\(sesion.nombre) (\(variante ?? ""))"
            default: sesion.nombre
            }
            // Twisty Timer identifica las sesiones por puzzle y nombre.
            var nombre = nombreBase
            var copia = 2
            while !nombresPorPuzzle[puzzle, default: []].insert(nombre).inserted {
                nombre = "\(nombreBase) (\(copia))"
                copia += 1
            }
            for tiempo in sesion.tiempos {
                let penalizacion = switch tiempo.penalizacion {
                case .ninguna: 0
                case .masDos: 1
                case .dnf: 2
                }
                let segundos = tiempo.segundosValidos ?? tiempo.tiempo
                let duracion = try entero((segundos * 1000).rounded(), maximo: Int(Int32.max))
                let fecha = try entero(
                    (tiempo.fecha.timeIntervalSince1970 * 1000).rounded(),
                    maximo: RespaldoTwistyTimer.fechaMaximaEnMilisegundos
                )
                let campos = [puzzle, nombre, String(duracion), String(fecha), tiempo.scramble, String(penalizacion), ""]
                // El lector de Twisty Timer usa la barra invertida como carácter de escape.
                let camposEscapados = campos.map { $0.replacingOccurrences(of: "\\", with: "\\\\") }
                filas.append(filaCSV(camposEscapados, separador: ";"))
            }
        }
        return Data(filas.joined(separator: "\n").utf8)
    }

    private static func filaCSV(_ campos: [String], separador: String) -> String {
        campos.map { "\"" + $0.replacingOccurrences(of: "\"", with: "\"\"") + "\"" }
            .joined(separator: separador)
    }

    private static func entero(_ valor: Double, maximo: Int) throws -> Int {
        guard let entero = Int(exactly: valor), (0...maximo).contains(entero) else {
            throw ErrorExportacion.datosFueraDeRango
        }
        return entero
    }

    private static func textoJSON(_ valor: Any) throws -> String {
        let datos = try JSONSerialization.data(withJSONObject: valor, options: .sortedKeys)
        return String(decoding: datos, as: UTF8.self)
    }

    private static let puzzlesCSTimer = [
        "2x2": "222so", "3x3": "333", "3x3 OH": "333oh", "3x3 BLD": "333ni",
        "4x4": "444wca", "4x4 BLD": "444bld", "5x5": "555wca", "5x5 BLD": "555bld",
        "6x6": "666wca", "7x7": "777wca", "Pyraminx": "pyrso", "Megaminx": "mgmp",
        "Skewb": "skbso", "Square 1": "sqrs", "FTO": "ftoso"
    ]

    private static let puzzlesTwistyTimer = [
        "2x2": "222", "3x3": "333", "3x3 OH": "333", "3x3 BLD": "333",
        "4x4": "444", "4x4 BLD": "444", "5x5": "555", "5x5 BLD": "555",
        "6x6": "666", "7x7": "777", "Pyraminx": "pyra", "Megaminx": "mega",
        "Skewb": "skewb", "Square 1": "sq1"
    ]
}
