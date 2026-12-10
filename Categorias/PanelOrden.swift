import SwiftUI

struct PanelOrden: View {
    enum Lista {
        case tiempos
        case sesiones
    }

    @ObservedObject var vm: RubikViewModel
    let lista: Lista
    var diseno: DisenoApp = .clasico
    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon
    @ScaledMetric(relativeTo: .subheadline) private var ancho = 176.0

    private var fondo: Color {
        switch diseno {
        case .clasico: tema.superficie
        case .retro: paleta.fondo
        case .horizonte: horizonte.superficie
        case .plumon: plumon.superficie
        }
    }

    private var texto: Color {
        switch diseno {
        case .clasico: tema.texto
        case .retro: paleta.texto
        case .horizonte: horizonte.texto
        case .plumon: plumon.tinta
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            opciones
        }
        .padding(9)
        .frame(width: min(ancho, 280))
        .fixedSize(horizontal: false, vertical: true)
        .foregroundStyle(texto)
        .presentationBackground(fondo)
        .presentationCompactAdaptation(.popover)
    }

    @ViewBuilder
    private var opciones: some View {
        switch lista {
        case .tiempos:
            filas(OrdenTiempos.allCases, orden: vm.ordenTiempos, cambiar: vm.cambiarOrdenTiempos)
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
                    Text(LocalizedStringKey(criterio.rawValue))
                    if activo {
                        Image(systemName: ascendente ? "arrow.up" : "arrow.down")
                            .font(.caption.weight(.semibold))
                            .accessibilityHidden(true)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, diseno == .retro ? 0 : 9)
                .frame(minHeight: diseno == .retro ? nil : 44)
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
            case .clasico:
                boton.buttonStyle(.plain)
                    .background(activo ? tema.acento.opacity(0.14) : Color.clear, in: RoundedRectangle(cornerRadius: 8))
            }
        }
    }
}
