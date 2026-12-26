import SwiftUI

struct BarraTerminal<Destino: Hashable>: View {
    static var altura: CGFloat { 58 }
    let paleta: PaletaTerminal
    let opciones: [OpcionDock<Destino>]
    let seleccion: Destino
    let prefijo: String
    let seleccionar: (Destino) -> Void
    private var movimiento = Movimiento()
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento

    var body: some View {
        let marco = RoundedRectangle(cornerRadius: 22)
        GeometryReader { espacio in
            let ancho = espacio.size.width / CGFloat(max(1, opciones.count))
            ZStack(alignment: .leading) {
                if let indice = opciones.firstIndex(where: { $0.id == seleccion }) {
                    RoundedRectangle(cornerRadius: 15)
                        .fill(paleta.fondo)
                        .overlay(alignment: .bottom) {
                            Capsule()
                                .fill(paleta.azul)
                                .frame(width: 14, height: 2)
                                .padding(.bottom, 5)
                        }
                        .frame(width: max(0, ancho - 4), height: 42)
                        .offset(x: ancho * CGFloat(indice) + 2)
                        .animarMovimiento(.navegacion, valor: indice)
                        .accessibilityHidden(true)
                        .allowsHitTesting(false)
                }
                HStack(spacing: 0) {
                    ForEach(opciones) { opcion in
                        let activa = seleccion == opcion.id
                        Button { seleccionar(opcion.id) } label: {
                            GlifoTerminal(sistema: opcion.imagen(), tamano: 23)
                                .foregroundStyle(activa ? paleta.azul : paleta.secundario)
                                .animation(movimiento.animacion(
                                    .seleccion, alternativa: reducirMovimiento ? nil : .terminalFundido(0.28)
                                ), value: activa)
                                .frame(maxWidth: .infinity, minHeight: 50)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(opcion.titulo)
                        .accessibilityAddTraits(activa ? .isSelected : [])
                        .accessibilityIdentifier("\(prefijo)-\(opcion.id)")
                    }
                }
            }
        }
        .frame(height: Self.altura - 8)
        .padding(4)
        .background {
            marco.fill(paleta.superficie)
                .shadow(color: .black.opacity(paleta.oscura ? 0.45 : 0.1), radius: 10, y: 5)
        }
        .overlay { marco.strokeBorder(paleta.borde, lineWidth: 1).allowsHitTesting(false) }
        .padding(.horizontal, 16)
    }
}
