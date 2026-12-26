import SwiftUI

struct BarraRetro<Destino: Hashable>: View {
    let opciones: [(Destino, LocalizedStringKey, String)]
    let pestana: Destino
    let prefijo: String
    let seleccionar: (Destino) -> Void
    @Environment(\.retro) private var paleta
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    private var movimiento = Movimiento()
    private let separacionPestanas: CGFloat = 2

    // El relieve y su trazo sobresalen del marco del dock.
    static var anclaje: AnclajeDock { .contenidoConInset(ajusteBorde: 4) }

    init(opciones: [OpcionDock<Destino>], pestana: Destino, prefijo: String,
         seleccionar: @escaping (Destino) -> Void) {
        self.opciones = opciones.map { opcion in
            let icono: String
            switch opcion.funcion {
            case .tiempos: icono = "list.bullet.rectangle"
            case .sesiones: icono = "square.stack"
            case .ajustes: icono = "slider.horizontal.3"
            default: icono = opcion.funcion.icono
            }
            return (opcion.id, opcion.titulo, opcion.icono ?? icono)
        }
        self.pestana = pestana
        self.prefijo = prefijo
        self.seleccionar = seleccionar
    }

    var body: some View {
        HStack(spacing: separacionPestanas) {
            ForEach(opciones.indices, id: \.self) { indice in
                let (opcion, titulo, icono) = opciones[indice]
                let elegida = pestana == opcion
                Button {
                    if movimiento.habilitado {
                        seleccionar(opcion)
                    } else {
                        withAnimation(reducirMovimiento ? nil : .spring(response: 0.40, dampingFraction: 0.78)) {
                            seleccionar(opcion)
                        }
                    }
                } label: {
                    Image(systemName: icono)
                        .font(.system(size: 21, weight: .bold))
                        .scaleEffect(elegida && !reducirMovimiento ? 1.15 : 1)
                        .offset(y: elegida && !reducirMovimiento ? -1 : 0)
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                        .foregroundStyle(elegida ? paleta.tinta : paleta.texto)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PulsacionPlana())
                .accessibilityLabel(titulo)
                .accessibilityAddTraits(elegida ? .isSelected : [])
                .accessibilityIdentifier("\(prefijo)-\(opcion)")
            }
        }
        .background {
            GeometryReader { espacio in
                let pestanas = opciones.map { $0.0 }
                let ancho = (espacio.size.width - separacionPestanas * CGFloat(pestanas.count - 1)) / CGFloat(pestanas.count)
                let indice = CGFloat(pestanas.firstIndex(of: pestana) ?? 0)
                Capsule()
                    .fill(paleta.lima)
                    .frame(width: max(0, ancho), height: espacio.size.height)
                    .offset(x: indice * (ancho + separacionPestanas))
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
        .animarMovimiento(.navegacion, valor: pestana)
        .padding(4)
        .cajaRetro(radio: 28)
        .padding(.horizontal, 16)
        .padding(.top, 7)
    }
}
