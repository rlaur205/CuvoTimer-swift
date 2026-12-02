import SwiftUI

struct DatosSeccion: View {
    let abrirExportador: () -> Void
    let abrirImportador: () -> Void
    @Environment(\.temaApp) private var temaApp

    var body: some View {
        Section {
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
            .filaTema(temaApp)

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
            .filaTema(temaApp)
        } header: {
            Text("DATOS")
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
