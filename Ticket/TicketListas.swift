import SwiftUI

func tintaPenalizacionTicket(_ penalizacion: PenalizacionTiempo) -> PaletaTicket.Tinta? {
    switch penalizacion {
    case .ninguna: nil
    case .masDos: .oro
    case .dnf: .coral
    }
}

struct FilaTiempoTicket: View {
    private static let formatoCorto = Date.FormatStyle.dateTime.day(.twoDigits).month(.twoDigits)

    let tiempo: Tiempo
    var cuadricula = false
    var mostrarScramble = false
    var cifras: Namespace.ID? = nil
    var propiedades: MatchedGeometryProperties = .position
    @Environment(\.temaApp) private var tema
    @Environment(\.parcialesSplits) private var parciales

    var body: some View {
        let paleta = tema.paletaTicket
        let tinta = tintaPenalizacionTicket(tiempo.penalizacion)
        let valor = Text(tiempo.texto(largo: false, formato: cuadricula ? .compacto : .completo))
            .font(TerminalFuente.negrita.font(cuadricula ? 22 : 23))
            .foregroundStyle(tinta.map(paleta.tinta) ?? paleta.texto)
            .lineLimit(1).minimumScaleFactor(0.52)
            .geometriaMovimiento(tiempo.id, en: cifras, propiedades: propiedades)
        if cuadricula {
            PosicionTiempoCuadricula(alturaMinima: 70, margen: 9) {
                HStack {
                    Text(tiempo.fecha, format: Self.formatoCorto)
                        .font(TerminalFuente.media.font(10)).foregroundStyle(paleta.secundario)
                    Spacer()
                    if tiempo.penalizacion == .masDos {
                        Text("+2").font(TerminalFuente.negrita.font(9.5)).foregroundStyle(paleta.tinta(.oro))
                    }
                }
            } valor: {
                valor
            }
            .marcoTicket(paleta, corte: .esquinas, fondo: tinta.map(paleta.suave), borde: tinta.map(paleta.tinta))
        } else if mostrarScramble, !tiempo.scramble.isEmpty || parciales[tiempo.id]?.isEmpty == false {
            let contorno = tinta.map(paleta.tinta) ?? paleta.tinta(.indigo).opacity(0.66)
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline) {
                    valor
                    Spacer(minLength: 8)
                    FechaFilaTiempo(fecha: tiempo.fecha)
                        .font(TerminalFuente.media.font(11.5))
                        .foregroundStyle(paleta.secundario)
                        .lineLimit(1).minimumScaleFactor(0.6)
                }
                PerforacionTicket(color: contorno.opacity(0.75))
                ParcialesTiempoSplits(tiempo: tiempo, formato: .lista)
                ScrambleFilaTiempo(scramble: tiempo.scramble, color: paleta.secundario)
            }
            .padding(.horizontal, 14).padding(.vertical, 10)
            .marcoTicket(paleta, corte: .lateral(0.5), fondo: tinta.map(paleta.suave), borde: contorno,
                          radio: 9, mordida: 7)
        } else {
            FilaTalonTicketLayout(fraccionDerecha: 0.46, altura: 55) {
                valor.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                    .padding(.horizontal, 14)
                PerforacionTicket(color: (tinta.map(paleta.tinta) ?? paleta.borde).opacity(0.7), vertical: true)
                FechaFilaTiempo(fecha: tiempo.fecha)
                    .font(TerminalFuente.media.font(11.5)).foregroundStyle(paleta.secundario)
                    .lineLimit(1).minimumScaleFactor(0.58)
                    .padding(.trailing, 12)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
            }
            .frame(height: 55)
            .marcoTicket(paleta, corte: .talon(0.54), fondo: tinta.map(paleta.suave), borde: tinta.map(paleta.tinta),
                          franjas: [(.derechaFraccion(0.46), paleta.talon)])
        }
    }
}

private struct FilaTalonTicketLayout: Layout {
    let fraccionDerecha: CGFloat
    let altura: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        CGSize(width: proposal.width ?? 0, height: proposal.height ?? altura)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard subviews.count == 3 else { return }
        let anchoDerecha = bounds.width * fraccionDerecha
        let anchoDivisor: CGFloat = 1
        let anchoIzquierda = max(0, bounds.width - anchoDerecha - anchoDivisor)
        subviews[0].place(at: CGPoint(x: bounds.minX, y: bounds.minY), anchor: .topLeading,
                          proposal: ProposedViewSize(width: anchoIzquierda, height: bounds.height))
        subviews[1].place(at: CGPoint(x: bounds.minX + anchoIzquierda, y: bounds.minY), anchor: .topLeading,
                          proposal: ProposedViewSize(width: anchoDivisor, height: bounds.height))
        subviews[2].place(at: CGPoint(x: bounds.maxX - anchoDerecha, y: bounds.minY), anchor: .topLeading,
                          proposal: ProposedViewSize(width: anchoDerecha, height: bounds.height))
    }
}

struct FilaSesionTicket: View {
    let sesion: Sesion
    let indice: Int
    let seleccionada: Bool
    var indicadorSesion: Namespace.ID? = nil
    @Environment(\.temaApp) private var tema

    var body: some View {
        let paleta = tema.paletaTicket
        let tinta: PaletaTicket.Tinta = seleccionada ? .coral : PaletaTicket.Tinta.allCases[indice % PaletaTicket.Tinta.allCases.count]
        GeometryReader { espacio in
            HStack(spacing: 13) {
                IconoPuzzle(categoria: sesion.categoria, size: 38.5, multiplicadorTrazo: 1.55)
                    .foregroundStyle(paleta.sobre(tinta))
                    .frame(width: espacio.size.width * 0.24, height: 74)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text(sesion.nombre).font(FuenteTicket.titulo(21)).lineLimit(1)
                    Text("\(sesion.categoria) · \(sesion.tiempos.count) resoluciones")
                        .font(TerminalFuente.media.font(13))
                        .foregroundStyle(paleta.secundario)
                        .lineLimit(1).minimumScaleFactor(0.7)
                }
                Spacer(minLength: 3)
                EspacioIndicadorSesion {
                    if seleccionada {
                        Image(systemName: "checkmark")
                            .font(.system(size: 14, weight: .bold)).foregroundStyle(paleta.sobre(.teal))
                            .frame(width: 28, height: 28).background(paleta.tinta(.teal), in: Circle())
                            .indicadorSesionMovimiento(en: indicadorSesion)
                    }
                }
                .padding(.trailing, 13)
            }
        }
        .frame(height: 74)
        .marcoTicket(paleta, corte: .talon(0.24), borde: seleccionada ? paleta.acento : nil,
                     franjas: [(.izquierdaFraccion(0.24), paleta.tinta(tinta))])
        .contentShape(Rectangle())
    }
}

struct InterruptorTicket: ToggleStyle {
    @Environment(\.temaApp) private var tema
    @Environment(\.accessibilityReduceMotion) private var reducir
    func makeBody(configuration: Configuration) -> some View {
        let paleta = tema.paletaTicket
        Button { configuration.isOn.toggle() } label: {
            HStack {
                configuration.label
                Spacer()
                ZStack(alignment: configuration.isOn ? .trailing : .leading) {
                    Capsule().fill(configuration.isOn ? paleta.suave(.teal) : paleta.talon)
                    Capsule().strokeBorder(configuration.isOn ? paleta.tinta(.teal) : paleta.borde, lineWidth: 1.2)
                    Circle().fill(configuration.isOn ? paleta.tinta(.teal) : paleta.secundario)
                        .frame(width: 15, height: 15).padding(3)
                }
                .frame(width: 40, height: 22)
                .animation(reducir ? nil : .terminalResorteRapido, value: configuration.isOn)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(configuration.isOn ? .isSelected : [])
    }
}
