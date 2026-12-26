import SwiftUI

struct TicketContenedor: View {
    @ObservedObject var vm: RubikViewModel
    let abrirCompetencia: () -> Void
    @Binding var pestana: PestanaCuvoTimer
    @Environment(\.temaApp) private var tema
    @Environment(\.accessibilityReduceMotion) private var reducir
    @State private var movimientoPestanas = MovimientoPestanas<PestanaCuvoTimer>()
    private var movimiento = Movimiento()

    var body: some View {
        let activo = pestana == .cronometro && vm.timerState.intentoActivo
        DockInferiorCuvo(altura: 56) { reserva in
            ZStack {
                pantalla
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(.bottom, pestana == .cronometro && !activo ? reserva + 6 : 0)
                    .intercambiarPestana(pestana, movimiento: movimientoPestanas)
            }
            .animarMovimiento(.navegacion, valor: pestana)
            .background { FondoTicket(paleta: tema.paletaTicket, activo: activo).ignoresSafeArea() }
        } dock: {
            ZStack {
                if !activo {
                    DockTicket(opciones: [
                        (.cronometro, "Cronómetro", "stopwatch", "stopwatch.fill", .coral),
                        (.tiempos, "Tiempos", "tray", "tray.fill", .indigo),
                        (.estadisticas, "Estadísticas", "chart.bar.xaxis", "chart.bar.fill", .teal),
                        (.sesiones, "Sesiones", "archivebox", "archivebox.fill", .oro),
                        (.ajustes, "Ajustes", "gearshape", "gearshape.fill", .violeta),
                    ], seleccion: pestana, prefijo: "ticket-tab") { nueva in
                        movimientoPestanas.seleccionar(nueva, desde: pestana)
                        pestana = nueva
                    }
                    .transition(movimiento.transicion(RespuestaMovimiento.barraCronometro))
                }
            }
            .animarMovimiento(.estructura, valor: activo, habilitado: !activo)
        }
        .animation(reducir ? nil : .terminalFundido(0.28), value: tema)
        .overlay {
            if activo && vm.timerState.estaCorriendo {
                Color.clear.contentShape(Rectangle()).onTapGesture(perform: vm.detenerResolucion)
                    .ignoresSafeArea().accessibilityHidden(true)
            }
        }
        .foregroundStyle(tema.texto)
        .tint(tema.acento)
    }

    @ViewBuilder private var pantalla: some View {
        switch pestana {
        case .cronometro: TicketCronometro(vm: vm, abrirCompetencia: abrirCompetencia)
        case .tiempos: ListaTiemposView(vm: vm)
        case .estadisticas: TicketEstadisticas(vm: vm)
        case .sesiones: CategoriasView(vm: vm)
        case .ajustes: AjustesView(vm: vm)
        }
    }
}

struct DockTicket<Destino: Hashable>: View {
    private var movimiento = Movimiento()
    let opciones: [(Destino, LocalizedStringKey, String, String, PaletaTicket.Tinta)]
    let seleccion: Destino
    let prefijo: String
    let seleccionar: (Destino) -> Void
    @Environment(\.temaApp) private var tema
    @Environment(\.accessibilityReduceMotion) private var reducir

    var body: some View {
        let paleta = tema.paletaTicket
        let indice = opciones.firstIndex { $0.0 == seleccion } ?? 0
        let cantidad = max(1, opciones.count)
        let silueta = BoletoDockTicket(segmentos: cantidad)
        GeometryReader { espacio in
            let ancho = (espacio.size.width - 8) / CGFloat(cantidad)
            ZStack(alignment: .leading) {
                paleta.tinta(opciones[indice].4)
                    .frame(width: ancho + ((indice == 0 || indice == cantidad - 1) ? 4 : 0))
                    .offset(x: indice == 0 ? 0 : 4 + CGFloat(indice) * ancho)
                    .animation(movimiento.animacion(.navegacion, alternativa: reducir ? nil : .terminalResorteRapido), value: indice)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                    .clipShape(silueta)
                HStack(spacing: 0) {
                    ForEach(opciones.indices, id: \.self) { i in
                        let (destino, titulo, normal, activo, tinta) = opciones[i]
                        Button { seleccionar(destino) } label: {
                            GlifoTerminal(sistema: i == indice ? activo : normal, tamano: 19)
                                .foregroundStyle(i == indice ? paleta.sobre(tinta) : paleta.texto.opacity(0.8))
                                .animarMovimiento(.seleccion, valor: i == indice)
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                                .contentShape(Rectangle())
                                .overlay(alignment: .top) {
                                    if i == indice {
                                        Circle().fill(paleta.sobre(tinta).opacity(0.55)).frame(width: 3, height: 3)
                                            .padding(.top, 5).allowsHitTesting(false)
                                    }
                                }
                        }
                        .buttonStyle(.plain)
                        .overlay(alignment: .trailing) {
                            if i < cantidad - 1 { PerforacionTicket(color: paleta.borde.opacity(0.45), vertical: true).padding(.vertical, 6) }
                        }
                        .accessibilityLabel(titulo)
                        .accessibilityAddTraits(i == indice ? .isSelected : [])
                        .accessibilityIdentifier("\(prefijo)-\(destino)")
                    }
                }.padding(.horizontal, 4)
            }
        }
        .frame(height: 56)
        .background {
            silueta
                .fill(paleta.superficie)
                .shadow(color: .black.opacity(paleta.oscura ? 0.66 : 0.27), radius: 6, y: 5)
        }
        .overlay { silueta.stroke(paleta.borde, lineWidth: 1.1).allowsHitTesting(false) }
        .padding(.horizontal, 14)
    }
}

private struct BoletoDockTicket: Shape {
    let segmentos: Int

    func path(in rect: CGRect) -> Path {
        let anchoSegmento = max(0, rect.width - 8) / CGFloat(segmentos)
        let muescas = Path { ruta in
            for indice in 1..<segmentos {
                let x = rect.minX + 4 + CGFloat(indice) * anchoSegmento
                for y in [rect.minY, rect.maxY] {
                    ruta.addEllipse(in: CGRect(x: x - 3.5, y: y - 3.5, width: 7, height: 7))
                }
            }
            for (borde, entrada) in [(rect.minX, CGFloat(1)), (rect.maxX, CGFloat(-1))] {
                for paso in -1...1 {
                    let y = rect.midY + CGFloat(paso) * 10
                    ruta.move(to: CGPoint(x: borde - entrada, y: y - 5))
                    ruta.addLine(to: CGPoint(x: borde + entrada * 6, y: y))
                    ruta.addLine(to: CGPoint(x: borde - entrada, y: y + 5))
                    ruta.closeSubpath()
                }
            }
        }
        return RoundedRectangle(cornerRadius: 22).path(in: rect).subtracting(muescas)
    }
}
