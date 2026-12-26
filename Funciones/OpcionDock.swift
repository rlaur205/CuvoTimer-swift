import SwiftUI

enum FuncionDock {
    case cronometro, tiempos, estadisticas, sesiones, ajustes

    var titulo: LocalizedStringKey {
        switch self {
        case .cronometro: "Cronómetro"
        case .tiempos: "Tiempos"
        case .estadisticas: "Estadísticas"
        case .sesiones: "Sesiones"
        case .ajustes: "Ajustes"
        }
    }

    var icono: String {
        switch self {
        case .cronometro: "stopwatch"
        case .tiempos: "tray"
        case .estadisticas: "chart.bar.xaxis"
        case .sesiones: "archivebox"
        case .ajustes: "gearshape"
        }
    }

    var iconoNativo: String {
        switch self {
        case .cronometro: "stopwatch.fill"
        case .estadisticas: "chart.bar"
        default: icono
        }
    }
}

struct OpcionDock<Destino: Hashable>: Identifiable {
    let id: Destino
    let funcion: FuncionDock
    var etiqueta: LocalizedStringKey?
    var icono: String?
    var iconoActivo: String?
    var identificador: String?

    var titulo: LocalizedStringKey { etiqueta ?? funcion.titulo }

    func imagen(activa: Bool = false, nativa: Bool = false) -> String {
        if activa, let iconoActivo { return iconoActivo }
        if let icono { return icono }
        if nativa { return funcion.iconoNativo }
        guard activa else { return funcion.icono }
        switch funcion {
        case .cronometro: return "stopwatch.fill"
        case .tiempos: return "tray.fill"
        case .estadisticas: return "chart.bar.fill"
        case .sesiones: return "archivebox.fill"
        case .ajustes: return "gearshape.fill"
        }
    }
}

extension PestanaCuvoTimer {
    static var opcionesDock: [OpcionDock<Self>] {
        [
            OpcionDock(id: .cronometro, funcion: .cronometro),
            OpcionDock(id: .tiempos, funcion: .tiempos),
            OpcionDock(id: .estadisticas, funcion: .estadisticas),
            OpcionDock(id: .sesiones, funcion: .sesiones),
            OpcionDock(id: .ajustes, funcion: .ajustes, identificador: "tab-ajustes"),
        ]
    }
}
