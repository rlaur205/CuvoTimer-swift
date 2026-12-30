import SwiftUI

struct RetroContenedor: View {
    @ObservedObject var vm: RubikViewModel
    let abrirCompetencia: () -> Void
    @Binding var pestana: PestanaCuvoTimer
    var body: some View {
        DockRetro(seleccion: $pestana, opciones: PestanaCuvoTimer.opcionesDock,
                  intentoActivo: vm.timerState.intentoActivo, corriendo: vm.timerState.estaCorriendo) { destino in
            switch destino {
            case .cronometro: RetroCronometro(vm: vm, abrirCompetencia: abrirCompetencia)
            case .tiempos: RetroTiempos(vm: vm)
            case .estadisticas: RetroEstadisticas(vm: vm)
            case .sesiones: RetroSesiones(vm: vm)
            case .ajustes: RetroAjustes(vm: vm)
            }
        }
    }
}

struct DockRetro<Destino: Hashable & CaseIterable & Sendable, Pantalla: View>: View {
    @Binding var seleccion: Destino
    let opciones: [OpcionDock<Destino>]
    let intentoActivo: Bool
    let corriendo: Bool
    @ViewBuilder let pantalla: (Destino) -> Pantalla
    @Environment(\.colorScheme) private var esquema
    @Environment(\.layoutDirection) private var direccionLectura
    @State private var pestanas = MovimientoPestanas<Destino>()
    private var movimiento = Movimiento()
    private var paleta: PaletaRetro { PaletaRetro(oscura: esquema == .dark) }

    var body: some View {
        DockInferiorCuvo(anclaje: DockFlotanteCuvo<Destino>.anclaje(para: .retro),
                         oculto: intentoActivo, corriendo: corriendo) { _ in
            ZStack {
                pantalla(seleccion)
                    .id(seleccion)
                    .transition(movimiento.transicion(
                        pestanas.entrada(para: seleccion)?.intercambio(direccionLectura: direccionLectura) ?? .opacity,
                        alternativa: .opacity.combined(with: .offset(y: 9))
                    ))
            }
            .animarMovimiento(.navegacion, valor: seleccion)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } dock: {
            DockFlotanteCuvo(diseno: .retro, opciones: opciones, seleccion: seleccion) { nueva in
                pestanas.seleccionar(nueva, desde: seleccion)
                seleccion = nueva
            }
            .transition(movimiento.transicion(.offset(y: 20).combined(with: .opacity)))
        }
        .animarMovimiento(.estructura, valor: intentoActivo, habilitado: !intentoActivo)
        .ignoresSafeArea(.container, edges: corriendo ? .all : [])
        .background(paleta.fondo.ignoresSafeArea())
        .foregroundStyle(paleta.texto)
        .tint(paleta.oscura ? paleta.lima : paleta.tinta)
        .environment(\.retro, paleta)
    }
}
