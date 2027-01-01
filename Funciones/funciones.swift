import Foundation

enum EstadoTiempoReciente {
    case mejor
    case peor
    case normal
}

func estadoTiempoReciente(_ tiempo: Tiempo, entre tiempos: [Tiempo]) -> EstadoTiempoReciente {
    guard let segundos = tiempo.segundosValidos else { return .peor }
    let validos = tiempos.compactMap(\.segundosValidos)
    guard let mejor = validos.min(), let peor = validos.max() else { return .normal }
    if segundos == mejor { return .mejor }
    if segundos == peor && !tiempos.contains(where: { $0.segundosValidos == nil }) { return .peor }
    return .normal
}

/// Presentación del tiempo según el espacio de la vista.
enum FormatoVisualTiempo {
    case completo
    case compacto

    func aplicar(_ texto: String) -> String {
        guard self == .compacto else { return texto }
        let abreviado = texto
            .replacingOccurrences(of: " (+2)", with: "+")
            .replacingOccurrences(of: "(+2)", with: "+")
        guard let dosPuntos = abreviado.firstIndex(of: ":") else { return abreviado }
        let decimales = abreviado[abreviado.index(after: dosPuntos)...].drop(while: \.isNumber)
        guard let separador = decimales.first, ".,٫".contains(separador),
              decimales.dropFirst().first?.isNumber == true else { return abreviado }
        let sufijo = decimales.dropFirst().drop(while: \.isNumber)
        return String(abreviado[..<decimales.startIndex]) + sufijo
    }
}

func formatoTiempo(_ segundosTotales: Double) -> String {
    // Corrige el error de representación binaria al caer justo en un milisegundo.
    let milisegundos = Int((segundosTotales * 1000).nextUp)
    let minutos = milisegundos / 60_000
    let segundos = milisegundos / 1000 % 60
    let decimas = milisegundos % 1000
    
    if minutos > 0 {
        return String(format: "%d:%02d.%03d", minutos, segundos, decimas)
    } else {
        return String(format: "%d.%03d", segundos, decimas)
    }
}



func ft(_ segundosTotales: Double) -> String {
    let minutos = Int(segundosTotales) / 60
    let segundos = Int(segundosTotales) % 60
    let decimas = Int((segundosTotales * 1000).truncatingRemainder(dividingBy: 1000))
    
    if minutos > 0 {
        return String(format: "%d:%02d.%03d", minutos, segundos, decimas)
    } else {
        return String(format: "%d.%03d", segundos, decimas)
    }
}



func convertirAHoras(_ horaTexto: String) -> Double {
    let partes = horaTexto.components(separatedBy: ":")
    var minutos = 0
    var segundos = 0.0

    if partes.count == 2 {
        if let mins = Int(partes[0]), let secs = Double(partes[1]) {
            minutos = mins
            segundos = secs
        }
    } else if partes.count == 1 {
        if let secs = Double(partes[0]) {
            segundos = secs
        }
    } else {
        fatalError("El formato de la hora no es válido.")
    }

    return Double(minutos) * 60 + segundos
}


func ordenarTiempos(_ tiempos: [Tiempo], por orden: OrdenLista<OrdenTiempos>) -> [Tiempo] {
    guard tiempos.count > 1 else { return tiempos }
    switch orden.criterio {
    case .fecha:
        var yaOrdenado = true
        for i in 1..<tiempos.count {
            if tiempos[i].fecha < tiempos[i - 1].fecha {
                yaOrdenado = false
                break
            }
        }
        if yaOrdenado {
            return orden.direccion == .ascendente ? tiempos : Array(tiempos.reversed())
        }
        var claves = tiempos.enumerated().map { ($0.element.fecha.timeIntervalSinceReferenceDate, $0.offset) }
        claves.sort { $0.0 == $1.0 ? $0.1 < $1.1 : $0.0 < $1.0 }
        let ascendentes = claves.map { tiempos[$0.1] }
        return orden.direccion == .ascendente ? ascendentes : Array(ascendentes.reversed())
    case .tiempo:
        var claves = tiempos.enumerated().map { ($0.element.segundosValidos ?? .infinity, $0.offset) }
        claves.sort { $0.0 == $1.0 ? $0.1 < $1.1 : $0.0 < $1.0 }
        let ascendentes = claves.map { tiempos[$0.1] }
        return orden.direccion == .ascendente ? ascendentes : Array(ascendentes.reversed())
    }
}

func ordenarSesiones(_ sesiones: [Sesion], por orden: OrdenLista<OrdenSesiones>) -> [Sesion] {
    switch orden.criterio {
    case .fecha:
        // Las sesiones más antiguas no guardaban su fecha. Se conserva su orden de alta.
        orden.ordenar(sesiones) { ($0.fechaCreacion ?? .distantPast) < ($1.fechaCreacion ?? .distantPast) }
    case .categoria:
        orden.ordenar(sesiones) { $0.categoria.localizedStandardCompare($1.categoria) == .orderedAscending }
    case .cantidad:
        orden.ordenar(sesiones) { $0.tiempos.count < $1.tiempos.count }
    }
}
