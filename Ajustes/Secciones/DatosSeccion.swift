import SwiftUI

struct DatosSeccion: View {
    let abrirExportador: () -> Void
    let abrirImportador: () -> Void
    @Environment(\.temaApp) private var temaApp

    var body: some View {
        SeccionAjustes(
            titulo: "DATOS",
            acento: temaApp.esPlano ? temaApp.paletaPlano.cian : temaApp.paletaTerminal.cian,
            tintaDiario: .esmeralda
        ) {
            Button(action: abrirExportador) {
                HStack(spacing: 12) {
                    Text("Exportar tiempos")
                        .foregroundStyle(temaApp.texto)
                    Spacer(minLength: 8)
                    Text("JSON, CSV")
                        .foregroundStyle(temaApp.texto.opacity(0.65))
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(temaApp.texto.opacity(0.4))
                        .accessibilityHidden(true)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .filaAjustes(temaApp)

            Button(action: abrirImportador) {
                HStack(spacing: 12) {
                    Text("Importar tiempos")
                        .foregroundStyle(temaApp.texto)
                    Spacer(minLength: 8)
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(temaApp.texto.opacity(0.4))
                        .accessibilityHidden(true)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .filaAjustes(temaApp)
        }
    }
}

#Preview {
    NavigationStack {
        List {
            DatosSeccion(abrirExportador: {}, abrirImportador: {})
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Ajustes")
    }
}
