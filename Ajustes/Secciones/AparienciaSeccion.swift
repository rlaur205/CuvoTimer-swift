import SwiftUI

struct AparienciaSeccion: View {
    @AppStorage(IdiomaAjuste.clave) private var idiomaElegido: IdiomaAjuste = .sistema
    let abrirSelectorTema: () -> Void
    @Environment(\.temaApp) private var temaApp
    @AppStorage("temaApp") private var temaElegido: TemaApp = .claro
    @AppStorage("temaDelSistema") private var temaDelSistema = true

    @AppStorage(AparienciaRetro.claveActivada) private var retroActivo = false
    @AppStorage(AparienciaRetro.claveOscura) private var retroOscuro = false

    var body: some View {
        Section {
            NavigationLink {
                IdiomaSelectorView()
            } label: {
                HStack(spacing: 12) {
                    Text("Idioma")
                    Spacer(minLength: 8)
                    Text(idiomaElegido.nombre)
                        .foregroundStyle(temaApp.texto.opacity(0.65))
                }
                .accessibilityElement(children: .combine)
                .accessibilityValue(idiomaElegido.nombre)
            }
            .filaTema(temaApp)

            SelectorDiseno(
                retroActivo: $retroActivo,
                esquemaClasico: temaApp.colorScheme,
                esquemaRetro: temaDelSistema ? temaApp.colorScheme : retroOscuro ? .dark : .light,
                texto: temaApp.texto,
                linea: temaApp.linea,
                seleccion: temaApp.acento
            )
            .filaTema(temaApp)

            Button(action: abrirSelectorTema) {
                AjustesFilaValor(
                    titulo: "Tema de la app",
                    valor: temaDelSistema ? "Sistema" : LocalizedStringKey(temaElegido.nombre),
                    muestraIndicador: true
                )
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("abrir-selector-tema")
            .filaTema(temaApp)
        } header: {
            Text("APARIENCIA")
        }
        .animation(.easeInOut(duration: 0.2), value: temaDelSistema)
    }
}

#Preview {
    NavigationStack {
        List {
            AparienciaSeccion(abrirSelectorTema: {})
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Ajustes")
    }
}
