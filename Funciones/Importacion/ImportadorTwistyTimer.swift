import Foundation

enum RespaldoTwistyTimer {
    static let cabecera = "Puzzle,Category,Time(millis),Date(millis),Scramble,Penalty,Comment"
    static let fechaMaximaEnMilisegundos = 253_402_300_799_999
}

enum ImportadorTwistyTimer {
    enum ErrorLectura: LocalizedError {
        case nombreArchivo
        case formato
        case fila(Int)

        var errorDescription: String? { String(localized: mensaje) }

        var mensaje: LocalizedStringResource {
            switch self {
            case .nombreArchivo:
                "Conserva el nombre original del archivo Solves de Twisty Timer. Ahí vienen el puzzle y la sesión."
            case .formato:
                "Elige un archivo de Twisty Timer con tiempos."
            case .fila(let numero):
                "El tiempo de la línea \(numero) del archivo de Twisty Timer no es válido."
            }
        }
    }

    static func interpretar(_ datos: Data, nombreArchivo: String) throws -> ImportacionTiempos {
        guard let texto = String(data: datos, encoding: .utf8) else { throw ErrorLectura.formato }
        let contenido = texto.drop(while: { $0 == "\u{FEFF}" })
        guard let primera = contenido.split(maxSplits: 1, whereSeparator: \.isNewline).first else { throw ErrorLectura.formato }
        if primera.filter({ !$0.isWhitespace }).caseInsensitiveCompare(RespaldoTwistyTimer.cabecera) == .orderedSame {
            return try interpretarRespaldo(contenido)
        }
        guard primera.hasPrefix("\"") else { throw ErrorLectura.formato }
        return try interpretarSesion(contenido, nombreArchivo: nombreArchivo)
    }

    private static func interpretarSesion(_ contenido: Substring, nombreArchivo: String) throws -> ImportacionTiempos {
        // Algunas descargas añaden un prefijo, guiones bajos en la fecha o un sufijo de copia.
        let patronNombre = #/(?:.*[^A-Za-z0-9])?Solves_([^_]+)_(.*?)_\d{4}[-_]\d{2}[-_]\d{2}[-_]\d{2}[-_]\d{2}(?: \(\d+\))?/#
        guard let nombre = nombreArchivo.wholeMatch(of: patronNombre) else { throw ErrorLectura.nombreArchivo }
        let lineas = contenido.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline)
        guard let puzzle = categoria(para: nombre.1) else {
            return .init(sesiones: [], sesionesOmitidas: 1, tiemposOmitidos: lineas.count { !$0.isEmpty })
        }

        let tiempos = try lineas.enumerated().compactMap { indice, linea in
            try Task.checkCancellation()
            return linea.isEmpty ? nil : try registro(linea, numero: indice + 1)
        }
        // El nombre original forma parte de la identidad de las sesiones ya importadas.
        let sesion = try ImportacionTiempos.Sesion(
            fuente: .twistyTimer, indice: 1, nombre: nombre.2.isEmpty ? puzzle : String(nombre.2),
            categoria: puzzle, tiempos: tiempos
        )
        return .init(sesiones: [sesion], sesionesOmitidas: 0, tiemposOmitidos: 0)
    }

    private static func registro(_ linea: Substring, numero: Int) throws -> ImportacionTiempos.Registro {
        let patron = #/"([^"]*)";"((?:[^"]|"")*)";"([^"]*)"(?:;"(DNF|\+2)")?/#
        guard let campos = linea.wholeMatch(of: patron) else { throw ErrorLectura.fila(numero) }
        let fechaTexto = campos.3.trimmingCharacters(in: .whitespaces)
        guard let fecha = (try? Date.ISO8601FormatStyle(includingFractionalSeconds: true).parse(fechaTexto))
                ?? (try? Date.ISO8601FormatStyle().parse(fechaTexto)) else {
            throw ErrorLectura.fila(numero)
        }

        let masDosIncluido = campos.1.hasSuffix("+")
        let penalizacion: PenalizacionTiempo
        if campos.4 == "DNF" {
            penalizacion = .dnf
        } else {
            penalizacion = masDosIncluido || campos.4 == "+2" ? .masDos : .ninguna
        }
        let duracion: Int
        if penalizacion == .dnf && (campos.1 == "--" || campos.1 == "DNF") {
            duracion = 0
        } else {
            guard let valor = milisegundos(campos.1) else { throw ErrorLectura.fila(numero) }
            let ajuste = penalizacion == .masDos && masDosIncluido ? 2000 : 0
            duracion = valor - ajuste
            guard duracion >= 0, penalizacion != .masDos || duracion <= Int(Int32.max) - 2000 else {
                throw ErrorLectura.fila(numero)
            }
        }

        return .init(
            milisegundos: duracion, fecha: fecha,
            scramble: campos.2.replacingOccurrences(of: "\"\"", with: "\""),
            penalizacion: penalizacion
        )
    }

    private static func milisegundos(_ texto: Substring) -> Int? {
        let patron = #/(?:(\d{1,6})h )?(?:(\d{1,2}):)?(\d{1,2})\.(\d{2,3})\+?/#
        guard let partes = texto.wholeMatch(of: patron),
              let segundos = Int64(partes.3), segundos < 60,
              let fraccion = Int64(partes.4) else { return nil }
        let horas = partes.1.flatMap { Int64($0) } ?? 0
        let minutos = partes.2.flatMap { Int64($0) } ?? 0
        guard minutos < 60 else { return nil }
        let total = ((horas * 60 + minutos) * 60 + segundos) * 1000 + fraccion * (partes.4.count == 2 ? 10 : 1)
        return total <= Int32.max ? Int(total) : nil
    }

    private struct ClaveSesion: Hashable {
        let categoria: String
        let nombre: String
    }

    private static func interpretarRespaldo(_ contenido: Substring) throws -> ImportacionTiempos {
        var lector = LectorRespaldo(texto: contenido)
        _ = try lector.siguiente()
        var registros: [ClaveSesion: [ImportacionTiempos.Registro]] = [:]
        var orden: [ClaveSesion] = []
        var omitidas = Set<ClaveSesion>()
        var tiemposOmitidos = 0

        while let fila = try lector.siguiente() {
            try Task.checkCancellation()
            let campos = fila.campos
            guard (6...7).contains(campos.count) else { throw ErrorLectura.fila(fila.numero) }
            let tipo = campos[0].trimmingCharacters(in: .whitespaces)
            let nombre = campos[1]
            guard let puzzle = categoria(para: tipo[...]) else {
                omitidas.insert(ClaveSesion(categoria: tipo, nombre: nombre))
                tiemposOmitidos += 1
                continue
            }
            guard let ms = Int32(campos[2].trimmingCharacters(in: .whitespaces)), ms >= 0,
                  let fecha = Int(campos[3].trimmingCharacters(in: .whitespaces)),
                  (0...RespaldoTwistyTimer.fechaMaximaEnMilisegundos).contains(fecha) else {
                throw ErrorLectura.fila(fila.numero)
            }
            let penalizacion: PenalizacionTiempo
            let duracion: Int
            switch campos[5].trimmingCharacters(in: .whitespaces) {
            case "0": (penalizacion, duracion) = (.ninguna, Int(ms))
            case "1":
                guard ms >= 2000 else { throw ErrorLectura.fila(fila.numero) }
                (penalizacion, duracion) = (.masDos, Int(ms) - 2000)
            case "2": (penalizacion, duracion) = (.dnf, Int(ms))
            default: throw ErrorLectura.fila(fila.numero)
            }
            let clave = ClaveSesion(categoria: puzzle, nombre: nombre)
            if registros[clave] == nil { orden.append(clave) }
            registros[clave, default: []].append(.init(
                milisegundos: duracion, fecha: Date(timeIntervalSince1970: Double(fecha) / 1000),
                scramble: campos[4], penalizacion: penalizacion
            ))
        }

        guard !orden.isEmpty || !omitidas.isEmpty else { throw ErrorLectura.formato }
        let sesiones = try orden.enumerated().map { indice, clave in
            try Task.checkCancellation()
            let destino = claveSesion(puzzle: clave.categoria, nombre: clave.nombre)
            return try ImportacionTiempos.Sesion(
                fuente: .twistyTimer, indice: indice + 1, nombre: destino.nombre,
                categoria: destino.categoria, tiempos: registros[clave, default: []]
            )
        }
        return .init(sesiones: sesiones, sesionesOmitidas: omitidas.count, tiemposOmitidos: tiemposOmitidos)
    }

    private static func claveSesion(puzzle: String, nombre: String) -> ClaveSesion {
        // El exportador añade un número después de la variante si el nombre está repetido.
        let patron = #/([\s\S]*?)( \(\d+\))?/#
        let partes = nombre.wholeMatch(of: patron)
        let base = partes.map { String($0.1) } ?? nombre
        let copia = partes?.2.map(String.init) ?? ""
        let categoria: String
        let nombreSesion: String
        if puzzle == "3x3", base.hasSuffix(" (OH)") {
            (categoria, nombreSesion) = ("3x3 OH", String(base.dropLast(5)) + copia)
        } else if ["3x3", "4x4", "5x5"].contains(puzzle), base.hasSuffix(" (BLD)") {
            (categoria, nombreSesion) = (puzzle + " BLD", String(base.dropLast(6)) + copia)
        } else {
            (categoria, nombreSesion) = (puzzle, nombre)
        }
        return ClaveSesion(categoria: categoria, nombre: nombreSesion.isEmpty ? categoria : nombreSesion)
    }

    private static func categoria(para tipo: Substring) -> String? {
        switch tipo {
        case "222": "2x2"
        case "333": "3x3"
        case "444": "4x4"
        case "555": "5x5"
        case "666": "6x6"
        case "777": "7x7"
        case "pyra": "Pyraminx"
        case "mega": "Megaminx"
        case "skewb": "Skewb"
        case "sq1": "Square 1"
        case "fto": "FTO"
        default: nil
        }
    }

    private struct LectorRespaldo {
        let texto: Substring
        private var posicion: Substring.Index
        private var linea = 1

        init(texto: Substring) {
            self.texto = texto
            posicion = texto.startIndex
        }

        private var actual: Character? { posicion == texto.endIndex ? nil : texto[posicion] }

        mutating func siguiente() throws -> (campos: [String], numero: Int)? {
            while actual?.isNewline == true { avanzar() }
            guard actual != nil else { return nil }
            let numero = linea
            var campos: [String] = []
            repeat {
                campos.append(try leerCampo(numero: numero))
                guard let separador = actual else { return (campos, numero) }
                if separador.isNewline {
                    avanzar()
                    return (campos, numero)
                }
                guard separador == ";" else { throw ErrorLectura.fila(numero) }
                avanzar()
            } while true
        }

        private mutating func leerCampo(numero: Int) throws -> String {
            guard actual == "\"" else {
                let inicio = posicion
                while let c = actual, c != ";", !c.isNewline { avanzar() }
                return String(texto[inicio..<posicion])
            }
            avanzar()
            var campo = ""
            while let c = actual {
                avanzar()
                if c == "\"" {
                    guard actual == "\"" else { return campo }
                    avanzar()
                } else if c == "\\", let escapado = actual, escapado == "\\" || escapado == "\"" {
                    campo.append(escapado)
                    avanzar()
                    continue
                }
                campo.append(c)
            }
            throw ErrorLectura.fila(numero)
        }

        private mutating func avanzar() {
            if texto[posicion].isNewline { linea += 1 }
            texto.formIndex(after: &posicion)
        }
    }
}
