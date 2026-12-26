import SwiftUI

struct DockClasico<Destino: Hashable, Pantalla: View>: View {
    @Binding var seleccion: Destino
    let opciones: [OpcionDock<Destino>]
    let tema: TemaApp
    var acento: Color? = nil
    @ViewBuilder let pantalla: (Destino) -> Pantalla

    var body: some View {
        DockNativo(seleccion: $seleccion, opciones: opciones) { destino in
            pantalla(destino)
                .toolbarBackground(tema.fondo, for: .tabBar)
                .toolbarBackground(.visible, for: .tabBar)
                .toolbarColorScheme(tema.colorScheme, for: .tabBar)
        }
        .tint(acento ?? tema.acento)
    }
}
