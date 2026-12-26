import SwiftUI

struct DockNativo<Destino: Hashable, Pantalla: View>: View {
    @Binding var seleccion: Destino
    let opciones: [OpcionDock<Destino>]
    @ViewBuilder let pantalla: (Destino) -> Pantalla

    var body: some View {
        TabView(selection: $seleccion) {
            ForEach(opciones) { opcion in
                pantalla(opcion.id)
                    .tabItem {
                        let icono = Image(systemName: opcion.imagen(nativa: true))
                            .accessibilityLabel(opcion.titulo)
                        if let id = opcion.identificador {
                            icono.accessibilityIdentifier(id)
                        } else {
                            icono
                        }
                    }
                    .tag(opcion.id)
            }
        }
    }
}
