import SwiftUI

struct AjustesDesplazables<Cabecera: View, Contenido: View>: View {
    let separacion: CGFloat
    let margenes: EdgeInsets
    var muestraIndicadores = true
    @ViewBuilder let cabecera: () -> Cabecera
    @ViewBuilder let contenido: () -> Contenido

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                cabecera()
                LazyVStack(alignment: .leading, spacing: separacion, content: contenido)
                    .padding(margenes)
            }
        }
        .scrollIndicators(muestraIndicadores ? .automatic : .hidden)
        .scrollDismissesKeyboard(.interactively)
    }
}
