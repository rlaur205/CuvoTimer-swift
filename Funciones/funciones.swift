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
        guard let dosPuntos = texto.firstIndex(of: ":") else { return texto }
        let decimales = texto[texto.index(after: dosPuntos)...].drop(while: \.isNumber)
        guard let separador = decimales.first, ".,٫".contains(separador),
              decimales.dropFirst().first?.isNumber == true else { return texto }
        let sufijo = decimales.dropFirst().drop(while: \.isNumber)
        return String(texto[..<decimales.startIndex]) + sufijo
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
    switch orden.criterio {
    case .fecha:
        orden.ordenar(tiempos) { $0.fecha < $1.fecha }
    case .tiempo:
        orden.ordenar(tiempos) { ($0.segundosValidos ?? .infinity) < ($1.segundosValidos ?? .infinity) }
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
