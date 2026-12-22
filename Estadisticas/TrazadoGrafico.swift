import SwiftUI

/// Conserva la geometría del gráfico mientras se anima su revelado.
struct TrazadoGrafico<Datos: Equatable, Geometria, Contenido: View>: View {
    let datos: Datos
    let preparar: (Datos, CGSize) -> Geometria
    @ViewBuilder let contenido: (Geometria) -> Contenido
    @State private var cache = Cache()

    var body: some View {
        GeometryReader { espacio in
            contenido(cache.geometria(datos: datos, tamano: espacio.size, preparar: preparar))
        }
    }

    private final class Cache {
        private var ultimo: (datos: Datos, tamano: CGSize, geometria: Geometria)?

        func geometria(datos: Datos, tamano: CGSize, preparar: (Datos, CGSize) -> Geometria) -> Geometria {
            if let ultimo, ultimo.tamano == tamano, ultimo.datos == datos {
                return ultimo.geometria
            }
            let geometria = preparar(datos, tamano)
            ultimo = (datos, tamano, geometria)
            return geometria
        }
    }
}
