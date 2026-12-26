import SwiftUI

enum AnclajeDock {
    case pantalla(altura: CGFloat)
    case contenidoConInset(ajusteBorde: CGFloat)
}

struct DockInferiorCuvo<Pantalla: View, Dock: View>: View {
    private let margenInferior: CGFloat = 21
    let anclaje: AnclajeDock
    var oculto = false
    var corriendo = false
    @ViewBuilder let pantalla: (CGFloat) -> Pantalla
    @ViewBuilder let dock: () -> Dock

    var body: some View {
        GeometryReader { espacio in
            let zonaSegura = espacio.safeAreaInsets.bottom
            switch anclaje {
            case .pantalla(let altura):
                let reserva = max(0, altura + margenInferior - zonaSegura)
                ZStack(alignment: .bottom) {
                    pantalla(reserva)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .padding(.bottom, zonaSegura)

                    dock()
                        .padding(.bottom, margenInferior)
                }
                .ignoresSafeArea(.container, edges: .bottom)
            case .contenidoConInset(let ajusteBorde):
                pantalla(0)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .safeAreaInset(edge: .bottom, spacing: 0) {
                        if oculto {
                            Color.clear
                                .frame(height: corriendo ? 0 : zonaSegura)
                                .allowsHitTesting(false)
                        } else {
                            dock()
                                .padding(.bottom, margenInferior + ajusteBorde)
                        }
                    }
                    .ignoresSafeArea(.container, edges: .bottom)
            }
        }
    }
}
