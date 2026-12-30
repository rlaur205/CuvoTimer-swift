import SwiftUI

struct AcercaDeSeccion: View {
    let version: String
    let restablecer: () -> Void

    @Environment(\.temaApp) private var temaApp
    @State private var confirmarRestablecer = false

    var body: some View {
        SeccionAjustes(
            titulo: "ACERCA DE",
            acento: temaApp.esPlano ? temaApp.paletaPlano.amarillo : temaApp.paletaTerminal.oro,
            tintaDiario: .ocre
        ) {
            AjustesFilaValor(
                titulo: "Versión",
                valor: LocalizedStringKey(version)
            )
            .filaAjustes(temaApp)

            Button {
                confirmarRestablecer = true
            } label: {
                HStack(spacing: 12) {
                    Text("Restablecer ajustes")
                        .foregroundStyle(EstiloVisual.peligro)
                }
                .frame(maxWidth: .infinity)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint("Pide confirmación antes de restablecer los ajustes de esta pantalla")
            .filaAjustes(temaApp)
        }
        .confirmacionAccion(
            presentada: $confirmarRestablecer,
            estilo: EstiloBorradoTiempo(tema: temaApp),
            titulo: "¿Restablecer los ajustes?",
            mensaje: "Se restaurarán los valores predeterminados de esta pantalla. No se modifican tus tiempos ni tus sesiones.",
            accionTitulo: "Restablecer",
            confirmar: restablecer
        )
    }
}

#Preview {
    NavigationStack {
        List {
            AcercaDeSeccion(version: "1.0 (1)", restablecer: { })
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Ajustes")
    }
}
