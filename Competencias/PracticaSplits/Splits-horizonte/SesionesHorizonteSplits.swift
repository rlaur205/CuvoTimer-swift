import SwiftUI

struct SesionesHorizonteSplits: View {
    @ObservedObject var modelo: PracticaSplitsModelo
    let crear: () -> Void
    @Environment(\.horizonte) private var paleta
    @Namespace private var indicador
    private var disposicion = MovimientoDisposicion()
    private var movimiento = Movimiento()

    var body: some View {
        HorizontePantalla(alturaPaisaje: 118, sutil: true, margenSuperior: 13) {
            HorizonteEncabezado(titulo: "Sesiones", contador: modelo.sesiones.count) {
                HStack(spacing: 8) {
                    IconoBotonHorizonte(titulo: "Ordenar sesiones", icono: "arrow.up.arrow.down", colorAcento: paleta.lavanda) {}
                    IconoBotonHorizonte(titulo: "Nueva sesión", icono: "plus", destacado: true, accion: crear)
                        .disabled(!modelo.puedeEditar)
                }
            }
            .padding(.top, -3)
            LazyVStack(spacing: 10) {
                ForEach(modelo.sesiones) { sesion in
                    HorizonteFilaSesion(sesion: sesion.comoSesion, activa: modelo.sesion?.id == sesion.id, indicador: indicador,
                                         disposicion: disposicion, seleccionar: { modelo.seleccionar(sesion.id) }, eliminar: {})
                        .disabled(!modelo.puedeEditar)
                        .transition(movimiento.transicion(RespuestaMovimiento.elemento))
                }
            }
            .padding(.top, -4)
        }
        .animarMovimiento(.estructura, valor: modelo.sesion?.id)
        .animarMovimiento(.estructura, valor: modelo.sesiones.map(\.id))
    }
}
