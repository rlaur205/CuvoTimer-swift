import SwiftUI

@MainActor
protocol FuenteOrdenListas: ObservableObject {
    var ordenTiempos: OrdenLista<OrdenTiempos> { get }
    var ordenSesiones: OrdenLista<OrdenSesiones> { get }
    func cambiarOrdenTiempos(_ criterio: OrdenTiempos)
    func cambiarOrdenSesiones(_ criterio: OrdenSesiones)
}

extension RubikViewModel: FuenteOrdenListas {}

enum ListaPanelOrden {
    case tiempos, sesiones
}

struct PanelOrden<Fuente: FuenteOrdenListas>: View {
    @ObservedObject var vm: Fuente
    let lista: ListaPanelOrden
    var diseno: DisenoApp = .clasico
    var cambiarTiempos: ((OrdenTiempos) -> Void)? = nil
    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon
    @ScaledMetric(relativeTo: .subheadline) private var ancho = 176.0
    @Namespace private var indicador
    private var movimiento = Movimiento()

    private var fondo: Color {
        switch diseno {
        case .clasico, .terminal, .diario, .arcade, .ticket, .plano: tema.superficie
        case .retro: paleta.fondo
        case .horizonte: horizonte.superficie
        case .plumon: plumon.superficie
        }
    }

    private var texto: Color {
        switch diseno {
        case .clasico, .terminal, .diario, .arcade, .ticket, .plano: tema.texto
        case .retro: paleta.texto
        case .horizonte: horizonte.texto
        case .plumon: plumon.tinta
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: diseno == .terminal ? 0 : 6) {
            opciones
        }
        .padding(diseno == .terminal ? 8 : diseno == .diario ? 11 : 9)
        .frame(width: min(ancho, diseno == .terminal ? 112 : diseno == .diario ? 132 : 280))
        .fixedSize(horizontal: false, vertical: true)
        .foregroundStyle(texto)
        .background(fondo, in: RoundedRectangle(cornerRadius: diseno == .diario ? 8 : diseno == .plano ? 4 : 0))
        .overlay {
            if diseno == .plano {
                RoundedRectangle(cornerRadius: 4).strokeBorder(tema.paletaPlano.borde, lineWidth: 1.5).allowsHitTesting(false)
            } else if diseno == .diario {
                RoundedRectangle(cornerRadius: 8).strokeBorder(tema.linea.opacity(0.72), lineWidth: 1.5).allowsHitTesting(false)
            } else if diseno == .terminal {
                Rectangle().strokeBorder(tema.linea, lineWidth: 1)
            }
        }
        .presentationBackground(fondo)
        .presentationCompactAdaptation(.popover)
        .entradaPanelMovimiento(habilitada: diseno != .clasico && diseno != .terminal)
    }

    @ViewBuilder
    private var opciones: some View {
        switch lista {
        case .tiempos:
            filas(OrdenTiempos.allCases, orden: vm.ordenTiempos, cambiar: cambiarTiempos ?? vm.cambiarOrdenTiempos)
        case .sesiones:
            filas(OrdenSesiones.allCases, orden: vm.ordenSesiones, cambiar: vm.cambiarOrdenSesiones)
        }
    }

    private func filas<Criterio: Hashable & RawRepresentable>(
        _ criterios: [Criterio],
        orden: OrdenLista<Criterio>,
        cambiar: @escaping (Criterio) -> Void
    ) -> some View where Criterio.RawValue == String {
        ForEach(criterios, id: \.self) { criterio in
            let activo = criterio == orden.criterio
            let ascendente = orden.direccion == .ascendente
            let boton = Button {
                cambiar(criterio)
            } label: {
                HStack(spacing: 6) {
                    Text(LocalizedStringKey(criterio.rawValue)).textCase(diseno == .plano ? .uppercase : nil)
                    if activo {
                        flecha(ascendente: ascendente)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, diseno == .retro ? 0 : 9)
                .frame(minHeight: diseno == .retro ? nil : diseno == .terminal ? 32 : 44)
                .background(diseno == .terminal && activo ? tema.paletaTerminal.elevada : .clear)
                .overlay {
                    if diseno == .terminal && activo { Rectangle().strokeBorder(tema.acento, lineWidth: 1) }
                }
                .contentShape(Rectangle())
            }
            .accessibilityAddTraits(activo ? .isSelected : [])
            .accessibilityValue(activo ? Text(ascendente ? "Ascendente" : "Descendente") : Text(verbatim: ""))

            switch diseno {
            case .retro:
                boton.buttonStyle(BotonRetro(relleno: activo ? paleta.lima : nil))
            case .horizonte:
                boton.buttonStyle(.plain)
                    .foregroundStyle(activo ? horizonte.acento : horizonte.texto)
                    .background(activo ? horizonte.acento.opacity(0.14) : Color.clear, in: RoundedRectangle(cornerRadius: 10))
            case .plumon:
                boton.buttonStyle(.plain)
                    .foregroundStyle(activo ? plumon.azul : plumon.tinta)
                    .overlay(alignment: .bottomLeading) {
                        if activo {
                            PlumonSubrayadoForma(semilla: 611, grosor: 2.2)
                                .fill(plumon.azul)
                                .frame(width: 46, height: 3)
                                .padding(.leading, 9)
                                .padding(.bottom, 6)
                                .allowsHitTesting(false)
                        }
                    }
            case .terminal:
                boton
                    .font((activo ? TerminalFuente.negrita : .seminegrita).font(12))
                    .foregroundStyle(activo ? tema.acento : tema.texto)
                    .padding(.horizontal, 4)
                    .padding(.vertical, 8)
                    .buttonStyle(.plain)
            case .plano:
                boton.font(FuentePlano.titulo(16))
                    .foregroundStyle(activo ? tema.paletaPlano.cian : tema.texto)
                    .background {
                        if activo {
                            let p = tema.paletaPlano
                            Color.clear.placaPlano(p, fondo: p.suave(p.cian), borde: p.cian, corte: 5, grosor: 1.3)
                        }
                    }
                    .buttonStyle(PulsacionPlano())
            case .ticket:
                boton.font(FuenteTicket.titulo(17))
                    .foregroundStyle(activo ? tema.acento : tema.texto)
                    .background(activo ? tema.paletaTicket.suave(.coral) : .clear)
                    .buttonStyle(PulsacionTicket())
            case .arcade:
                boton.font(FuenteArcade.pixel(12))
                    .foregroundStyle(activo ? tema.paletaArcade.tinta(.cian) : tema.texto)
                    .background(activo ? tema.paletaArcade.suave(.cian) : .clear)
                    .buttonStyle(.plain)
            case .diario:
                let paleta = tema.paletaDiario
                boton
                    .font(FuenteDiario.negrita.font(14))
                    .foregroundStyle(activo ? paleta.acento(.cobalto) : paleta.texto)
                    .background(activo ? paleta.suave(.cobalto) : .clear, in: RoundedRectangle(cornerRadius: 6))
                    .overlay {
                        if activo { RoundedRectangle(cornerRadius: 6).strokeBorder(paleta.acento(.cobalto).opacity(0.65)) }
                    }
                    .buttonStyle(.plain)
            case .clasico:
                boton.buttonStyle(PulsacionPlana())
                    .background(activo ? tema.acento.opacity(0.14) : Color.clear, in: RoundedRectangle(cornerRadius: 8))
            }
        }
        .animarMovimiento(.estructura, valor: orden.criterio)
    }

    @ViewBuilder
    private func flecha(ascendente: Bool) -> some View {
        let imagen = Image(systemName: ascendente ? "arrow.up" : "arrow.down")
            .font(.caption.weight(.semibold))
            .accessibilityHidden(true)
        if movimiento.activo {
            imagen
                .sustituirContenido(alCambiar: ascendente)
                .matchedGeometryEffect(id: "orden", in: indicador, properties: .position)
                .transition(.identity)
        } else {
            imagen
        }
    }
}

extension View {
    func menuOrdenHistorial<Fuente: FuenteOrdenListas>(
        visible: Bool,
        vm: Fuente,
        diseno: DisenoApp = .clasico,
        cambiarTiempos: ((OrdenTiempos) -> Void)? = nil,
        cerrar: @escaping () -> Void
    ) -> some View {
        accessibilityHidden(visible)
            .panelAncladoTerminal(visible: visible, margen: 12, cerrar: cerrar) {
                PanelOrden(vm: vm, lista: .tiempos, diseno: diseno, cambiarTiempos: cambiarTiempos)
                    .clipShape(.rect(cornerRadius: 26))
                    .overlay {
                        RoundedRectangle(cornerRadius: 26)
                            .strokeBorder(.primary.opacity(0.12), lineWidth: 1)
                            .allowsHitTesting(false)
                    }
                    .shadow(color: diseno == .horizonte ? .clear : .black.opacity(0.15), radius: 9, y: 3)
            }
    }
}
