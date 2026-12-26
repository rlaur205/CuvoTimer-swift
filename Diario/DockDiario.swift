import SwiftUI

struct BarraDiario<Destino: Hashable>: View {
    private var movimiento = Movimiento()
    let opciones: [(Destino, LocalizedStringKey, String, PaletaDiario.Tinta)]
    let pestana: Destino
    let prefijo: String
    let seleccionar: (Destino) -> Void
    @Environment(\.temaApp) private var tema
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento

    static var altura: CGFloat { 58 }

    init(opciones: [OpcionDock<Destino>], pestana: Destino, prefijo: String,
         seleccionar: @escaping (Destino) -> Void) {
        self.opciones = opciones.map { opcion in
            let tinta: PaletaDiario.Tinta
            switch opcion.funcion {
            case .cronometro: tinta = .bermellon
            case .tiempos: tinta = .cobalto
            case .estadisticas: tinta = .esmeralda
            case .sesiones: tinta = .ocre
            case .ajustes: tinta = .ciruela
            }
            return (opcion.id, opcion.titulo, opcion.imagen(), tinta)
        }
        self.pestana = pestana
        self.prefijo = prefijo
        self.seleccionar = seleccionar
    }

    var body: some View {
        let paleta = tema.paletaDiario
        let seleccion = opciones.firstIndex { $0.0 == pestana } ?? 0
        return GeometryReader { espacio in
            let ancho = espacio.size.width / CGFloat(opciones.count)
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(paleta.acento(opciones[seleccion].3))
                    .animation(movimiento.animacion(.seleccion, alternativa: reducirMovimiento ? nil : .terminalFundido(0.28)), value: opciones[seleccion].3)
                    .frame(width: ancho)
                    .offset(x: ancho * CGFloat(seleccion))
                    .animation(movimiento.animacion(.navegacion, alternativa: reducirMovimiento ? nil : .terminalResorteRapido), value: seleccion)
                    .allowsHitTesting(false)
                HStack(spacing: 0) {
                    ForEach(opciones.indices, id: \.self) { indice in
                        let (opcion, titulo, icono, tinta) = opciones[indice]
                        let activa = opcion == pestana
                        Button {
                            seleccionar(opcion)
                        } label: {
                            GlifoTerminal(sistema: icono, tamano: 22)
                                .foregroundStyle(activa ? paleta.sobre(tinta) : paleta.texto.opacity(0.76))
                                .animation(movimiento.animacion(.seleccion, alternativa: reducirMovimiento ? nil : .terminalFundido(0.28)), value: activa)
                        }
                        .buttonStyle(PestanaDiarioBoton())
                        .accessibilityLabel(titulo)
                        .accessibilityAddTraits(activa ? .isSelected : [])
                        .accessibilityIdentifier("\(prefijo)-\(opcion)")
                    }
                }
            }
        }
        .frame(height: Self.altura - 10)
        .padding(5)
        .recorteDiario(paleta, radio: 28, sombra: 3.5)
        .padding(.leading, 16)
        .padding(.trailing, 19.5)
    }
}

struct PestanaDiarioBoton: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reducirMovimiento ? 0.88 : 1)
            .animarMovimiento(configuration.isPressed ? .pulsacion : .liberacion, valor: configuration.isPressed)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
    }
}
