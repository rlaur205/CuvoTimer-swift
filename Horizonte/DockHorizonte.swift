import SwiftUI

struct DockHorizonte<Destino: Hashable, Pantalla: View>: View {
    @Binding var seleccion: Destino
    let opciones: [OpcionDock<Destino>]
    let paleta: PaletaHorizonte
    @ViewBuilder let pantalla: (Destino) -> Pantalla

    var body: some View {
        DockNativo(seleccion: $seleccion, opciones: opciones, pantalla: pantalla)
            .tint(paleta.acento)
            .toolbarColorScheme(paleta.oscura ? .dark : .light, for: .tabBar)
    }
}
