import SwiftUI

struct ArcadeContenedor: View {
    @ObservedObject var vm: RubikViewModel
    let abrirCompetencia: () -> Void
    @Binding var pestana: PestanaCuvoTimer
    @Environment(\.temaApp) private var tema
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    @State private var movimientoPestanas = MovimientoPestanas<PestanaCuvoTimer>()
    private var movimiento = Movimiento()

    private static let opciones: [(PestanaCuvoTimer, LocalizedStringKey, String, String, PaletaArcade.Tinta)] = [
        (.cronometro, "Cronómetro", "stopwatch", "stopwatch.fill", .rojo),
        (.tiempos, "Tiempos", "tray", "tray.fill", .cian),
        (.estadisticas, "Estadísticas", "chart.bar.xaxis", "chart.bar.fill", .amarillo),
        (.sesiones, "Sesiones", "archivebox", "archivebox.fill", .verde),
        (.ajustes, "Ajustes", "gearshape", "gearshape.fill", .magenta)
    ]

    var body: some View {
        let enCurso = pestana == .cronometro && vm.timerState.intentoActivo
        return DockInferiorCuvo(altura: BarraArcade<PestanaCuvoTimer>.altura) { reserva in
            ZStack {
                pantalla
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(.bottom, pestana == .cronometro && !enCurso ? reserva : 0)
                    .intercambiarPestana(pestana, movimiento: movimientoPestanas)
            }
            .animarMovimiento(.navegacion, valor: pestana)
            .background { FondoArcade(paleta: tema.paletaArcade, intentoActivo: enCurso).ignoresSafeArea() }
        } dock: {
            ZStack {
                if !enCurso {
                    barra
                        .padding(.bottom, BarraArcade<PestanaCuvoTimer>.relieve.height)
                        .transition(movimiento.transicion(RespuestaMovimiento.barraCronometro))
                }
            }
            .animarMovimiento(.estructura, valor: enCurso, habilitado: !enCurso)
        }
        .overlay {
            if enCurso && vm.timerState.estaCorriendo {
                Color.clear.contentShape(Rectangle()).onTapGesture(perform: vm.detenerResolucion)
                    .ignoresSafeArea().accessibilityHidden(true)
            }
        }
        .foregroundStyle(tema.texto)
        .tint(tema.acento)
        .animation(reducirMovimiento ? nil : .terminalFundido(0.28), value: tema)
    }

    @ViewBuilder private var pantalla: some View {
        switch pestana {
        case .cronometro: ArcadeCronometro(vm: vm, abrirCompetencia: abrirCompetencia)
        case .tiempos: ListaTiemposView(vm: vm)
        case .estadisticas: ArcadeEstadisticas(vm: vm)
        case .sesiones: CategoriasView(vm: vm)
        case .ajustes: AjustesView(vm: vm)
        }
    }

    private var barra: some View {
        BarraArcade(opciones: Self.opciones, pestana: pestana, prefijo: "arcade-tab") { nueva in
            movimientoPestanas.seleccionar(nueva, desde: pestana)
            pestana = nueva
        }
    }
}

struct BarraArcade<Destino: Hashable>: View {
    private var movimiento = Movimiento()
    static var altura: CGFloat { altoIconos + 2 * rellenoVertical + relieve.height }
    static var relieve: CGSize { CGSize(width: 2, height: 4) }
    private static var altoIconos: CGFloat { 48 }
    private static var rellenoVertical: CGFloat { 6 }
    let opciones: [(Destino, LocalizedStringKey, String, String, PaletaArcade.Tinta)]
    let pestana: Destino
    let prefijo: String
    let seleccionar: (Destino) -> Void
    @Environment(\.temaApp) private var tema
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento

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
