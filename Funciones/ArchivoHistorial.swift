import Foundation

actor ArchivoHistorial<Contenido: Sendable> {
    private let url: URL
    private let decodificar: @Sendable (Data) throws -> Contenido
    private let codificar: @Sendable (Contenido) throws -> Data
    private var abierto = false

    init(
        url: URL,
        decodificar: @escaping @Sendable (Data) throws -> Contenido,
        codificar: @escaping @Sendable (Contenido) throws -> Data
    ) {
        self.url = url
        self.decodificar = decodificar
        self.codificar = codificar
    }

    func abrir(inicial: Contenido, legado: Data? = nil) throws -> (contenido: Contenido, recuperado: Bool) {
        abierto = false
        let actual: Data?
        do {
            actual = try Data(contentsOf: url)
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
            actual = nil
        }

        let contenido: Contenido
        var recuperado = false
        if let datos = actual ?? legado {
            if let decodificado = try? decodificar(datos) {
                contenido = decodificado
                if actual == nil { try escribir(datos, en: url) }
            } else {
                let fecha = Date.ISO8601FormatStyle().format(.now).replacingOccurrences(of: ":", with: "-")
                let nombre = "\(url.deletingPathExtension().lastPathComponent)-respaldo-\(fecha)-\(UUID().uuidString).json"
                let respaldo = url.deletingLastPathComponent().appending(path: nombre)
                // El original sigue intacto hasta que el respaldo y el archivo nuevo estén escritos.
                try escribir(datos, en: respaldo)
                try escribir(codificar(inicial), en: url)
                contenido = inicial
                recuperado = true
            }
        } else {
            try escribir(codificar(inicial), en: url)
            contenido = inicial
        }
        abierto = true
        return (contenido, recuperado)
    }

    func guardar(_ contenido: Contenido) throws {
        guard abierto else { throw CocoaError(.fileWriteUnknown) }
        try escribir(codificar(contenido), en: url)
    }

    private func escribir(_ datos: Data, en destino: URL) throws {
        try FileManager.default.createDirectory(at: destino.deletingLastPathComponent(), withIntermediateDirectories: true)
        try datos.write(to: destino, options: .atomic)
    }
}

enum EstadoCargaHistorial {
    case pendiente
    case cargando
    case listo
    case error
}
