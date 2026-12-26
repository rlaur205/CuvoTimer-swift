import SwiftUI

struct BarraArcade<Destino: Hashable>: View {
    private var movimiento = Movimiento()
    static var altura: CGFloat { altoIconos + 2 * rellenoVertical + relieve.height }
    private static var relieve: CGSize { CGSize(width: 2, height: 4) }
    private static var altoIconos: CGFloat { 48 }
    private static var rellenoVertical: CGFloat { 6 }
    let opciones: [(Destino, LocalizedStringKey, String, String, PaletaArcade.Tinta)]
    let pestana: Destino
    let prefijo: String
    let seleccionar: (Destino) -> Void
    @Environment(\.temaApp) private var tema
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento

    init(opciones: [OpcionDock<Destino>], pestana: Destino, prefijo: String,
         seleccionar: @escaping (Destino) -> Void) {
        self.opciones = opciones.map { opcion in
            let tinta: PaletaArcade.Tinta
            switch opcion.funcion {
            case .cronometro: tinta = .rojo
            case .tiempos: tinta = .cian
            case .estadisticas: tinta = .amarillo
            case .sesiones: tinta = .verde
            case .ajustes: tinta = .magenta
            }
            return (opcion.id, opcion.titulo, opcion.imagen(), opcion.imagen(activa: true), tinta)
        }
        self.pestana = pestana
        self.prefijo = prefijo
        self.seleccionar = seleccionar
    }

    var body: some View {
        let paleta = tema.paletaArcade
        let seleccion = opciones.firstIndex { $0.0 == pestana } ?? 0
        return GeometryReader { espacio in
            let ancho = espacio.size.width / CGFloat(opciones.count)
            ZStack(alignment: .leading) {
                BrilloArcade(paleta: paleta, color: paleta.tinta(opciones[seleccion].4))
                    .animation(movimiento.animacion(.seleccion, alternativa: reducirMovimiento ? nil : .terminalFundido(0.28)), value: opciones[seleccion].4)
                    .frame(width: 44, height: 42)
                    .offset(x: ancho * CGFloat(seleccion) + (ancho - 44) / 2)
                    .animation(movimiento.animacion(.navegacion, alternativa: reducirMovimiento ? nil : .terminalResorteRapido), value: seleccion)
                HStack(spacing: 0) {
                    ForEach(opciones.indices, id: \.self) { indice in
                        let (tab, titulo, icono, activo, tinta) = opciones[indice]
                        Button {
                            seleccionar(tab)
                        } label: {
                            GlifoTerminal(sistema: indice == seleccion ? activo : icono, tamano: 22)
                                .foregroundStyle(indice == seleccion ? paleta.sobre(tinta) : paleta.texto.opacity(0.78))
                                .animation(movimiento.animacion(.seleccion, alternativa: reducirMovimiento ? nil : .terminalFundido(0.28)), value: seleccion)
                        }
                        .buttonStyle(IconoDockArcade())
                        .accessibilityLabel(titulo)
                        .accessibilityAddTraits(indice == seleccion ? .isSelected : [])
                        .accessibilityIdentifier("\(prefijo)-\(tab)")
                    }
                }
            }
        }
        .frame(height: Self.altoIconos)
        .padding(.horizontal, 8)
        .padding(.vertical, Self.rellenoVertical)
        .marcoArcade(paleta, paso: 6, doble: true, sombra: Self.relieve)
        .padding(.leading, 16)
        .padding(.trailing, 18)
        .padding(.bottom, Self.relieve.height)
    }
}

private struct IconoDockArcade: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reducirMovimiento ? 0.86 : 1)
            .animarMovimiento(configuration.isPressed ? .pulsacion : .liberacion, valor: configuration.isPressed)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
    }
}
