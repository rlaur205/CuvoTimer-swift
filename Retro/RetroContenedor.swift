import SwiftUI

struct RetroContenedor: View {
    @ObservedObject var vm: RubikViewModel
    let abrirCompetencia: () -> Void
    @Binding var pestana: PestanaCuvoTimer
    @Environment(\.colorScheme) private var esquema
    @Environment(\.layoutDirection) private var direccionLectura
    @State private var pestanas = MovimientoPestanas<PestanaCuvoTimer>()
    private var movimiento = Movimiento()
    private var paleta: PaletaRetro { PaletaRetro(oscura: esquema == .dark) }

    var body: some View {
        DockInferiorCuvo(anclaje: DockFlotanteCuvo<PestanaCuvoTimer>.anclaje(para: .retro),
                         oculto: vm.timerState.intentoActivo, corriendo: vm.timerState.estaCorriendo) { _ in
            ZStack {
                pantalla
                    .id(pestana)
                    .transition(movimiento.transicion(
                        pestanas.entrada(para: pestana)?.intercambio(direccionLectura: direccionLectura) ?? .opacity,
                        alternativa: .opacity.combined(with: .offset(y: 9))
                    ))
            }
            .animarMovimiento(.navegacion, valor: pestana)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } dock: {
            barra.transition(movimiento.transicion(.offset(y: 20).combined(with: .opacity)))
        }
        .animarMovimiento(.estructura, valor: vm.timerState.intentoActivo, habilitado: !vm.timerState.intentoActivo)
        .ignoresSafeArea(.container, edges: vm.timerState.estaCorriendo ? .all : [])
        .background(paleta.fondo.ignoresSafeArea())
        .foregroundStyle(paleta.texto)
        .tint(paleta.oscura ? paleta.lima : paleta.tinta)
        .environment(\.retro, paleta)
    }

    @ViewBuilder private var pantalla: some View {
        switch pestana {
        case .cronometro: RetroCronometro(vm: vm, abrirCompetencia: abrirCompetencia)
        case .tiempos: RetroTiempos(vm: vm)
        case .estadisticas: RetroEstadisticas(vm: vm)
        case .sesiones: RetroSesiones(vm: vm)
        case .ajustes: RetroAjustes(vm: vm)
        }
    }

    private var barra: some View {
        DockFlotanteCuvo(diseno: .retro, opciones: PestanaCuvoTimer.opcionesDock, seleccion: pestana) { nueva in
            pestanas.seleccionar(nueva, desde: pestana)
            pestana = nueva
        }
    }
}
