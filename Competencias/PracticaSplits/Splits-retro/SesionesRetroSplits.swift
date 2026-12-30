import SwiftUI

struct SesionesRetroSplits: View {
    @ObservedObject var modelo: PracticaSplitsModelo
    let crear: () -> Void
    @Environment(\.retro) private var paleta
    @Namespace private var selloActivo
    private var movimiento = Movimiento()

    var body: some View {
        PantallaRetro(margenSuperior: 13) {
            EncabezadoRetro(titulo: "Sesiones", contador: modelo.sesiones.count) {
                HStack(spacing: 6) {
                    IconoBotonRetro(titulo: "Ordenar sesiones", icono: "arrow.up.arrow.down", relleno: paleta.lavanda) {}
                    IconoBotonRetro(titulo: "Nueva sesión", icono: "plus", relleno: paleta.lima, accion: crear)
                        .disabled(!modelo.puedeEditar)
                }
            }
            .padding(.top, -1)
            ForEach(Array(modelo.sesiones.enumerated()), id: \.element.id) { indice, sesion in
                RetroFilaSesion(sesion: sesion.comoSesion, activa: modelo.sesion?.id == sesion.id, selloActivo: selloActivo,
                                seleccionar: { modelo.seleccionar(sesion.id) }, eliminar: {})
                    .disabled(!modelo.puedeEditar)
                    .padding(.top, indice == 0 ? -1 : 0)
                    .transition(movimiento.transicion(RespuestaMovimiento.elemento))
            }
        }
        .animarMovimiento(.estructura, valor: modelo.sesion?.id)
        .animarMovimiento(.estructura, valor: modelo.sesiones.map(\.id))
    }
}
