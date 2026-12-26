import SwiftUI

struct BarraPlumon<Destino: Hashable>: View {
    let opciones: [(Destino, LocalizedStringKey, String, String?)]
    let pestana: Destino
    let seleccionar: (Destino) -> Void
    @State private var animarSeleccion = false
    @Environment(\.plumon) private var paleta
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento

    // El contorno de tinta queda dentro del marco del dock.
    static var anclaje: AnclajeDock { .contenidoConInset(ajusteBorde: -1.3) }

    init(opciones: [OpcionDock<Destino>], pestana: Destino,
         seleccionar: @escaping (Destino) -> Void) {
        self.opciones = opciones.map { opcion in
            let icono = opcion.funcion == .estadisticas ? "chart.bar" : opcion.funcion.icono
            return (opcion.id, opcion.titulo, opcion.icono ?? icono, opcion.identificador)
        }
        self.pestana = pestana
        self.seleccionar = seleccionar
    }

    var body: some View {
        HStack(spacing: 2) {
            ForEach(opciones.indices, id: \.self) { idx in
                let (opcion, titulo, icono, id) = opciones[idx]
                let elegida = pestana == opcion
                let boton = Button {
                    guard opcion != pestana else { return }
                    animarSeleccion = true
                    seleccionar(opcion)
                } label: {
                    ZStack {
                        if elegida {
                            CirculoPestanaPlumon(
                                semilla: 730 + idx,
                                color: paleta.azul,
                                animarAlAparecer: animarSeleccion,
                                reducirMovimiento: reducirMovimiento
                            )
                        }
                        Image(systemName: icono)
                            .font(.system(size: 19, weight: elegida ? .bold : .semibold))
                            .foregroundStyle(elegida ? paleta.azul : paleta.tinta.opacity(0.82))
                    }
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(titulo)
                .accessibilityAddTraits(elegida ? .isSelected : [])

                if let id {
                    boton.accessibilityIdentifier(id)
                } else {
                    boton
                }
            }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 8)
        .background {
            RoundedRectangle(cornerRadius: 29)
                .fill(paleta.fondo)
                .shadow(color: .black.opacity(paleta.oscura ? 0.40 : 0.22), radius: 8, x: 0, y: 4)
        }
        .marcoCronometroPlumon(color: paleta.tinta, grosor: 3.7, radio: 29)
        .padding(.horizontal, 18)
        .padding(.top, 4)
    }
}

struct CirculoPestanaPlumon: View {
    private var movimiento = Movimiento()
    let semilla: Int
    let color: Color
    let animarAlAparecer: Bool
    let reducirMovimiento: Bool

    @State private var progreso: CGFloat

    init(semilla: Int, color: Color, animarAlAparecer: Bool, reducirMovimiento: Bool) {
        self.semilla = semilla
        self.color = color
        self.animarAlAparecer = animarAlAparecer
        self.reducirMovimiento = reducirMovimiento
        _progreso = State(initialValue: (animarAlAparecer && !reducirMovimiento) ? 0 : 1)
    }

    var body: some View {
        PlumonCirculoForma(semilla: semilla, grosor: 2.5, vueltasExtra: 0.09, progreso: progreso)
            .fill(color)
            .frame(width: 44, height: 36)
            .accessibilityHidden(true)
            .onAppear {
                guard animarAlAparecer, !reducirMovimiento, progreso < 1 else { return }
                withAnimation(movimiento.animacion(.panel, alternativa: .easeOut(duration: 0.25))) {
                    progreso = 1
                }
            }
    }
}
