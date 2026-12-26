import SwiftUI

struct DockFlotanteCuvo<Destino: Hashable>: View {
    let diseno: DisenoApp
    let opciones: [OpcionDock<Destino>]
    let seleccion: Destino
    var prefijo: String? = nil
    let seleccionar: (Destino) -> Void
    @Environment(\.temaApp) private var tema

    static func anclaje(para diseno: DisenoApp) -> AnclajeDock {
        switch diseno {
        case .retro: BarraRetro<Destino>.anclaje
        case .plumon: BarraPlumon<Destino>.anclaje
        case .diario: .pantalla(altura: BarraDiario<Destino>.altura)
        case .arcade: .pantalla(altura: BarraArcade<Destino>.altura)
        case .ticket: .pantalla(altura: DockTicket<Destino>.altura)
        case .plano: .pantalla(altura: BarraPlano<Destino>.altura)
        case .terminal: .pantalla(altura: BarraTerminal<Destino>.altura)
        case .clasico, .horizonte: .pantalla(altura: 0)
        }
    }

    var body: some View {
        if !opciones.isEmpty {
            let prefijo = prefijo ?? "\(diseno.rawValue)-tab"
            switch diseno {
            case .retro:
                BarraRetro(opciones: opciones, pestana: seleccion, prefijo: prefijo, seleccionar: seleccionar)
            case .plumon:
                BarraPlumon(opciones: opciones, pestana: seleccion, seleccionar: seleccionar)
            case .diario:
                BarraDiario(opciones: opciones, pestana: seleccion, prefijo: prefijo, seleccionar: seleccionar)
            case .arcade:
                BarraArcade(opciones: opciones, pestana: seleccion, prefijo: prefijo, seleccionar: seleccionar)
            case .ticket:
                DockTicket(opciones: opciones, seleccion: seleccion, prefijo: prefijo, seleccionar: seleccionar)
            case .plano:
                BarraPlano(opciones: opciones, seleccion: seleccion, prefijo: prefijo,
                           paleta: tema.paletaPlano, seleccionar: seleccionar)
            case .terminal:
                BarraTerminal(paleta: tema.paletaTerminal, opciones: opciones, seleccion: seleccion,
                              prefijo: prefijo, seleccionar: seleccionar)
            case .clasico, .horizonte:
                EmptyView()
            }
        }
    }
}
