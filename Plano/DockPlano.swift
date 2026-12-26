import SwiftUI

struct BarraPlano<Destino: Hashable>: View {
    private var movimiento = Movimiento()
    static var altura: CGFloat { 58 }
    let opciones: [(Destino, LocalizedStringKey, String, String, Color)]
    let seleccion: Destino
    let prefijo: String
    let seleccionar: (Destino) -> Void
    @Environment(\.temaApp) private var tema
    @Environment(\.accessibilityReduceMotion) private var reducir

    init(opciones: [OpcionDock<Destino>], seleccion: Destino, prefijo: String, paleta: PaletaPlano,
         seleccionar: @escaping (Destino) -> Void) {
        self.opciones = opciones.map { opcion in
            let tinta: Color
            switch opcion.funcion {
            case .cronometro: tinta = paleta.cian
            case .tiempos: tinta = paleta.amarillo
            case .estadisticas: tinta = paleta.esmeralda
            case .sesiones: tinta = paleta.naranja
            case .ajustes: tinta = paleta.lila
            }
            return (opcion.id, opcion.titulo, opcion.imagen(), opcion.imagen(activa: true), tinta)
        }
        self.seleccion = seleccion
        self.prefijo = prefijo
        self.seleccionar = seleccionar
    }

    var body: some View {
        let p = tema.paletaPlano
        let indice = opciones.firstIndex { $0.0 == seleccion } ?? 0
        let tinta = opciones[indice].4
        let contraste = p.sobre(tinta)
        let corteExterior: CGFloat = 13.5
        GeometryReader { geo in
            let ancho = geo.size.width / CGFloat(opciones.count)
            ZStack(alignment: .leading) {
                ChaflanPlano(corte: 8.5).fill(tinta)
                    .overlay(alignment: .top) {
                        Circle().fill(contraste.opacity(0.55)).frame(width: 3.2, height: 3.2).padding(.top, 3.4)
                    }
                    .frame(width: max(0, ancho - 4))
                    .animation(movimiento.animacion(.seleccion, alternativa: reducir ? nil : .terminalFundido(0.28)), value: tinta)
                    .offset(x: ancho * CGFloat(indice) + 2)
                    .animation(movimiento.animacion(.navegacion, alternativa: reducir ? nil : .terminalResorteRapido), value: indice)
                HStack(spacing: 0) {
                    ForEach(opciones.indices, id: \.self) { i in
                        let (destino, titulo, normal, activo, _) = opciones[i]
                        Button { seleccionar(destino) } label: {
                            GlifoTerminal(sistema: i == indice ? activo : normal, tamano: 22)
                                .foregroundStyle(i == indice ? contraste : p.texto.opacity(0.72))
                                .animation(movimiento.animacion(.seleccion, alternativa: reducir ? nil : .terminalFundido(0.28)), value: indice)
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(PulsacionIconoBarraPlano())
                        .accessibilityLabel(titulo)
                        .accessibilityAddTraits(i == indice ? .isSelected : [])
                        .accessibilityIdentifier("\(prefijo)-\(destino)")
                    }
                }
            }
        }
        .padding(.horizontal, 6).padding(.vertical, 5)
        .frame(height: Self.altura)
        .placaPlano(p, corte: corteExterior)
        .background {
            ChaflanPlano(corte: corteExterior).fill(p.superficie)
                .shadow(color: .black.opacity(p.oscura ? 0.66 : 0.29), radius: 6, y: 5)
        }
        .overlay {
            Canvas { dibujo, s in
                for (indice, x) in stride(from: CGFloat(20), to: s.width - 19, by: 10).enumerated() {
                    dibujo.lineaPlano(p.bordeSuave, 0.8, .init(x: x, y: s.height - (indice.isMultiple(of: 2) ? 4 : 2)), .init(x: x, y: s.height))
                }
            }
            .allowsHitTesting(false)
        }
        .padding(.horizontal, 16)
        .padding(.top, 4)
    }
}

private struct PulsacionIconoBarraPlano: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reducir
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.scaleEffect(configuration.isPressed && !reducir ? 0.86 : 1)
            .animarMovimiento(configuration.isPressed ? .pulsacion : .liberacion, valor: configuration.isPressed)
    }
}
