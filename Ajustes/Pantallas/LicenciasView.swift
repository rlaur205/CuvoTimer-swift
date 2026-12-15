import SwiftUI

struct LicenciasView: View {
    @Environment(\.temaApp) private var temaApp

    var body: some View {
        List {
            Section("cubing.js 0.66.1") {
                Link("Código fuente de cubing.js", destination: URL(string: "https://github.com/cubing/cubing.js/tree/v0.66.1")!)
                    .filaTema(temaApp)
                Link("Código fuente de Twips", destination: URL(string: "https://github.com/cubing/twips/tree/2bde869a68254163a1cf16300d1ce7d98c4f8493")!)
                    .filaTema(temaApp)
                aviso("Licencia MPL 2.0", archivo: "MPL-2.0")
            }
            Section {
                aviso("Avisos de los generadores y diagramas", archivo: "Avisos")
            }
        }
        .listStyle(.insetGrouped)
        .id(temaApp)
        .scrollContentBackground(.hidden)
        .background(temaApp.fondo)
        .foregroundStyle(temaApp.texto)
        .navigationTitle("Licencias de terceros")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(temaApp.fondo, for: .navigationBar)
        .toolbarColorScheme(temaApp.colorScheme, for: .navigationBar)
    }

    private func aviso(_ titulo: LocalizedStringKey, archivo: String) -> some View {
        NavigationLink {
            let url = Bundle.main.url(forResource: archivo, withExtension: "txt", subdirectory: "ScrambleEngine/Licencias")
            ScrollView {
                if let url, let texto = try? String(contentsOf: url, encoding: .utf8) {
                    Text(verbatim: texto)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                } else {
                    Text("No se pudo abrir la licencia.")
                }
            }
            .background(temaApp.fondo)
            .foregroundStyle(temaApp.texto)
            .navigationTitle(titulo)
            .navigationBarTitleDisplayMode(.inline)
        } label: {
            Text(titulo)
        }
        .filaTema(temaApp)
    }
}

#Preview {
    NavigationStack {
        LicenciasView()
    }
}
