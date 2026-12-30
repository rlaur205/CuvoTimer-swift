import Foundation

enum ImportadorCubeTimeCSV {
    static let categoriasDisponibles: [String] = [
        "2x2", "3x3", "3x3 OH", "3x3 BLD",
        "4x4", "4x4 BLD", "5x5", "5x5 BLD",
        "6x6", "7x7", "Pyraminx", "Megaminx",
        "Skewb", "Square 1", "FTO"
    ]

    enum ErrorLectura: LocalizedError {
        case formato
        case vacio
        case fila(Int)

        var errorDescription: String? { String(localized: mensaje) }

        var mensaje: LocalizedStringResource {
            switch self {
            case .formato:
                "El archivo no tiene el formato CSV de CubeTime (Time, Comment, Scramble, Date)."
            case .vacio:
                "El archivo CSV de CubeTime no contiene tiempos."
            case .fila(let numero):
                "El tiempo de la línea \(numero) del archivo CSV de CubeTime no es válido."
            }
        }
    }

    static func interpretar(_ datos: Data, nombreArchivo: String) throws -> ImportacionTiempos {
        guard let texto = String(data: datos, encoding: .utf8) else { throw ErrorLectura.formato }
        let limpio = texto.drop(while: { $0 == "\u{FEFF}" })
        let filas = try parsearCSV(String(limpio))

        guard let primera = filas.first else { throw ErrorLectura.formato }
        let cabecera = primera.map { $0.trimmingCharacters(in: .whitespaces).lowercased() }
        guard cabecera.count >= 4,
              cabecera[0] == "time",
              cabecera[1] == "comment",
              cabecera[2] == "scramble",
              cabecera[3] == "date" else {
            throw ErrorLectura.formato
        }

        var tiempos: [ImportacionTiempos.Registro] = []
        for (indice, campos) in filas.dropFirst().enumerated() {
            try Task.checkCancellation()
            // Ignora filas completamente vacías (por ejemplo salto de línea final).
            if campos.count == 1 && campos[0].trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                continue
            }
            let numeroLinea = indice + 2
            guard campos.count >= 4 else { throw ErrorLectura.fila(numeroLinea) }
            tiempos.append(try parsearRegistro(campos, linea: numeroLinea))
        }

        guard !tiempos.isEmpty else { throw ErrorLectura.vacio }
        tiempos.sort { $0.fecha < $1.fecha }

        let nombreSesion = extraerNombreSesion(nombreArchivo)
        let sesion = try ImportacionTiempos.Sesion(
            fuente: .cubeTime,
            indice: 1,
            nombre: nombreSesion,
            categoria: "3x3",
            tiempos: tiempos
        )
        return ImportacionTiempos(
            sesiones: [sesion],
            sesionesOmitidas: 0,
            tiemposOmitidos: 0,
            requiereCategoria: true
        )
    }

    private static func extraerNombreSesion(_ nombreArchivo: String) -> String {
        var base = nombreArchivo.trimmingCharacters(in: .whitespacesAndNewlines)
        if let rangoCopia = base.range(of: #"\s+\(\d+\)$"#, options: .regularExpression) {
            base.removeSubrange(rangoCopia)
        }
        if base.lowercased().hasPrefix("cubetime - ") {
            base = String(base.dropFirst("cubetime - ".count))
        }
        base = base.trimmingCharacters(in: .whitespacesAndNewlines)
        return base.isEmpty ? "CubeTime" : base
    }

    private static func parsearRegistro(_ campos: [String], linea: Int) throws -> ImportacionTiempos.Registro {
        let tiempoRaw = campos[0].trimmingCharacters(in: .whitespaces)
        let scramble = campos[2].trimmingCharacters(in: .whitespaces)
        let fechaRaw = campos[3].trimmingCharacters(in: .whitespaces)

        guard let fecha = parsearFecha(fechaRaw) else { throw ErrorLectura.fila(linea) }

        let (milisegundos, penalizacion) = try parsearTiempo(tiempoRaw, linea: linea)
        return .init(
            milisegundos: milisegundos,
            fecha: fecha,
            scramble: scramble,
            penalizacion: penalizacion
        )
    }

    private static func parsearTiempo(_ raw: String, linea: Int) throws -> (Int, PenalizacionTiempo) {
        let texto = raw.trimmingCharacters(in: .whitespaces)
        if texto.uppercased() == "DNF" {
            return (0, .dnf)
        }
        if let match = texto.wholeMatch(of: #/(?i)DNF\((.+)\)/#),
           let ms = parsearDuracionMs(String(match.1)) {
            return (ms, .dnf)
        }
        if texto.hasSuffix("+"),
           let ms = parsearDuracionMs(String(texto.dropLast())) {
            // El sufijo '+' en exportaciones de cronómetros suele indicar el tiempo ya penalizado (+2 s).
            return (max(0, ms - 2000), .masDos)
        }
        if let ms = parsearDuracionMs(texto) {
            return (ms, .ninguna)
        }
        throw ErrorLectura.fila(linea)
    }

    private static func parsearDuracionMs(_ raw: String) -> Int? {
        let texto = raw.trimmingCharacters(in: .whitespaces)
        guard !texto.isEmpty else { return nil }
        let limite = Int64(RespaldoCuvoTimer.duracionMaximaEnMilisegundos)

        // Soporta segundos decimales ("12.387909...") o h:mm:ss.fff / mm:ss.fff
        if let segundosDirectos = Double(texto), !texto.contains(":") {
            guard segundosDirectos.isFinite, segundosDirectos >= 0 else { return nil }
            let ms = Int64((segundosDirectos * 1000.0).rounded())
            return ms <= limite ? Int(ms) : nil
        }

        let partes = texto.split(separator: ":")
        guard partes.count == 2 || partes.count == 3 else { return nil }
        guard let segundos = Double(partes.last!), segundos.isFinite, segundos >= 0, segundos < 60 else { return nil }
        let minutos: Int64
        let horas: Int64
        if partes.count == 2 {
            guard let m = Int64(partes[0]), m >= 0 else { return nil }
            horas = 0; minutos = m
        } else {
            guard let h = Int64(partes[0]), h >= 0,
                  let m = Int64(partes[1]), (0..<60).contains(m) else { return nil }
            horas = h; minutos = m
        }
        let total = Double((horas * 60 + minutos) * 60) + segundos
        let ms = Int64((total * 1000.0).rounded())
        return ms <= limite ? Int(ms) : nil
    }

    private static func parsearFecha(_ raw: String) -> Date? {
        let formateadores: [String] = [
            "yyyy-MM-dd HH:mm:ss Z",
            "yyyy-MM-dd HH:mm:ss.SSS Z",
            "yyyy-MM-dd HH:mm:ssXXXXX",
            "yyyy-MM-dd HH:mm:ss.SSSXXXXX",
            "yyyy-MM-dd HH:mm:ss",
        ]
        for patron in formateadores {
            let fmt = DateFormatter()
            fmt.locale = Locale(identifier: "en_US_POSIX")
            fmt.timeZone = TimeZone(secondsFromGMT: 0)
            fmt.dateFormat = patron
            if let fecha = fmt.date(from: raw) {
                return fecha
            }
        }
        return (try? Date.ISO8601FormatStyle(includingFractionalSeconds: true).parse(raw))
            ?? (try? Date.ISO8601FormatStyle().parse(raw))
    }

    /// Parser RFC 4180: respeta comillas dobles, comas y saltos de línea dentro de comentarios.
    private static func parsearCSV(_ texto: String) throws -> [[String]] {
        var filas: [[String]] = []
        var fila: [String] = []
        var campo = ""
        var enComillas = false
        let chars = Array(texto)
        var i = 0

        while i < chars.count {
            let c = chars[i]
            if enComillas {
                if c == "\"" {
                    if i + 1 < chars.count && chars[i + 1] == "\"" {
                        campo.append("\"")
                        i += 1
                    } else {
                        enComillas = false
                    }
                } else {
                    campo.append(c)
                }
            } else {
                if c == "\"" && campo.isEmpty {
                    enComillas = true
                } else if c == "," {
                    fila.append(campo)
                    campo = ""
                } else if c == "\r" || c == "\n" {
                    if c == "\r" && i + 1 < chars.count && chars[i + 1] == "\n" {
                        i += 1
                    }
                    fila.append(campo)
                    campo = ""
                    filas.append(fila)
                    fila = []
                } else {
                    campo.append(c)
                }
            }
            i += 1
        }
        if enComillas { throw ErrorLectura.formato }
        if !campo.isEmpty || !fila.isEmpty {
            fila.append(campo)
            filas.append(fila)
        }
        return filas
    }
}
