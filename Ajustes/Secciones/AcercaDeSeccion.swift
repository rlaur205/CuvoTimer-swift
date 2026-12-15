import SwiftUI

struct AcercaDeSeccion: View {
    let version: String
    var abrirRestablecerTerminal: (() -> Void)? = nil
    let restablecer: () -> Void

    @Environment(\.temaApp) private var temaApp
    @State private var confirmarRestablecer = false
    @State private var abrirLicencias = false

    var body: some View {
        SeccionAjustes(titulo: "ACERCA DE", acento: temaApp.paletaTerminal.oro, tintaDiario: .ocre) {
            AjustesFilaValor(
                titulo: "Versión",
                valor: LocalizedStringKey(version)
            )
            .filaAjustes(temaApp)

            if temaApp.esTerminal || temaApp.esPlano {
                Button {
                    abrirLicencias = true
                } label: {
                    HStack {
                        Text("Licencias de terceros")
                        Spacer(minLength: 4)
                        GlifoTerminal(sistema: "chevron.right", tamano: 16)
                            .foregroundStyle(temaApp.paletaTerminal.secundario)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .filaAjustes(temaApp)
            } else {
                NavigationLink {
                    LicenciasView()
                } label: {
                    Text("Licencias de terceros")
                }
                .filaAjustes(temaApp)
            }

            Button {
                if (temaApp.esTerminal || temaApp.esPlano), let abrirRestablecerTerminal {
                    abrirRestablecerTerminal()
                } else {
                    confirmarRestablecer = true
                }
            } label: {
                HStack(spacing: 12) {
                    Text("Restablecer ajustes")
                        .foregroundStyle(.red)
                }
                .frame(maxWidth: .infinity)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint("Pide confirmación antes de restablecer los ajustes de esta pantalla")
            .filaAjustes(temaApp)
        }
        .hojaTerminal(presentada: $abrirLicencias, tema: temaApp) {
            if temaApp.esPlano { LicenciasPlano() } else { LicenciasTerminal() }
        }
        .confirmationDialog(
            "¿Restablecer los ajustes?",
            isPresented: $confirmarRestablecer,
            titleVisibility: .visible
        ) {
            Button("Restablecer ajustes", role: .destructive) {
                restablecer()
            }
            Button("Cancelar", role: .cancel) { }
        } message: {
            Text("Se restaurarán los valores predeterminados de esta pantalla. No se modifican tus tiempos ni tus sesiones.")
        }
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
