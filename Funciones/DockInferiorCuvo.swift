import SwiftUI

struct DockInferiorCuvo<Pantalla: View, Dock: View>: View {
    let altura: CGFloat
    @ViewBuilder let pantalla: (CGFloat) -> Pantalla
    @ViewBuilder let dock: () -> Dock

    var body: some View {
        GeometryReader { espacio in
            let margen: CGFloat = 21
            let zonaSegura = espacio.safeAreaInsets.bottom
            let reserva = max(0, altura + margen - zonaSegura)
            ZStack(alignment: .bottom) {
                pantalla(reserva)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(.bottom, zonaSegura)

                dock()
                    .padding(.bottom, margen)
            }
            .ignoresSafeArea(.container, edges: .bottom)
        }
    }
}
