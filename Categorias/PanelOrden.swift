import SwiftUI

struct PanelOrden: View {
    enum Lista {
        case tiempos
        case sesiones
    }

    @ObservedObject var vm: RubikViewModel
    let lista: Lista
    var estiloRetro = false
    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @ScaledMetric(relativeTo: .subheadline) private var ancho = 176.0

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            opciones
        }
        .padding(9)
        .frame(width: min(ancho, 280))
        .fixedSize(horizontal: false, vertical: true)
        .foregroundStyle(tema.texto)
        .presentationBackground(estiloRetro ? paleta.fondo : tema.superficie)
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
                .padding(.horizontal, estiloRetro ? 0 : 9)
                .frame(minHeight: estiloRetro ? nil : 44)
                .contentShape(Rectangle())
            }
            .accessibilityAddTraits(activo ? .isSelected : [])
            .accessibilityValue(activo ? Text(ascendente ? "Ascendente" : "Descendente") : Text(verbatim: ""))

            if estiloRetro {
                boton.buttonStyle(BotonRetro(relleno: activo ? paleta.lima : nil))
            } else {
                boton.buttonStyle(.plain)
                    .background(activo ? tema.acento.opacity(0.14) : Color.clear, in: RoundedRectangle(cornerRadius: 8))
            }
        }
    }
}
