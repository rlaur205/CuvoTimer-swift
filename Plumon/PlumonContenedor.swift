import SwiftUI

struct PlumonContenedor: View {
    @ObservedObject var vm: RubikViewModel
    let abrirCompetencia: () -> Void
    @Binding var pestana: PestanaCuvoTimer

    var body: some View {
        DockPlumon(seleccion: $pestana, opciones: PestanaCuvoTimer.opcionesDock,
                   intentoActivo: vm.timerState.intentoActivo, corriendo: vm.timerState.estaCorriendo,
                   pantalla: pantalla)
    }

    @ViewBuilder
    private func pantalla(_ destino: PestanaCuvoTimer) -> some View {
        switch destino {
        case .cronometro:
            PlumonCronometro(vm: vm, abrirCompetencia: abrirCompetencia)
        case .tiempos:
            PlumonTiempos(vm: vm)
        case .estadisticas:
            PlumonEstadisticas(vm: vm)
        case .sesiones:
            PlumonSesiones(vm: vm)
        case .ajustes:
            PlumonAjustes(vm: vm)
        }
    }

}

struct DockPlumon<Destino: Hashable & CaseIterable & Sendable, Pantalla: View>: View {
    @Binding var seleccion: Destino
    let opciones: [OpcionDock<Destino>]
    let intentoActivo: Bool
    let corriendo: Bool
    @ViewBuilder let pantalla: (Destino) -> Pantalla
    @State private var movimientoPestanas = MovimientoPestanas<Destino>()
    private var movimiento = Movimiento()
    @Environment(\.colorScheme) private var esquema
    private var paleta: PaletaPlumon { PaletaPlumon(oscura: esquema == .dark) }

    var body: some View {
        DockInferiorCuvo(anclaje: DockFlotanteCuvo<Destino>.anclaje(para: .plumon),
                         oculto: intentoActivo, corriendo: corriendo) { _ in
            ZStack { pantalla(seleccion).intercambiarPestana(seleccion, movimiento: movimientoPestanas) }
                .animarMovimiento(.navegacion, valor: seleccion)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } dock: {
            DockFlotanteCuvo(diseno: .plumon, opciones: opciones, seleccion: seleccion) { nueva in
                movimientoPestanas.seleccionar(nueva, desde: seleccion)
                seleccion = nueva
            }
            .transition(movimiento.transicion(RespuestaMovimiento.barraCronometro))
        }
        .animarMovimiento(.estructura, valor: intentoActivo, habilitado: !intentoActivo)
        .ignoresSafeArea(.container, edges: corriendo ? .all : [])
        .background(paleta.fondo.ignoresSafeArea())
        .foregroundStyle(paleta.tinta)
        .tint(paleta.azul)
        .environment(\.plumon, paleta)
        .environment(\.temaApp, paleta.oscura ? .oscuro : .claro)
        .environment(\.colorScheme, paleta.oscura ? .dark : .light)
    }
}
