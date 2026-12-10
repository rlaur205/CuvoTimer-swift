import SwiftUI

struct AparienciaSeccion: View {
    @AppStorage(IdiomaAjuste.clave) private var idiomaElegido: IdiomaAjuste = .sistema
    let abrirSelectorTema: () -> Void
    @Environment(\.temaApp) private var temaApp
    @Environment(\.colorScheme) private var colorScheme
    @AppStorage("temaApp") private var temaElegido: TemaApp = .claro
    @AppStorage("temaDelSistema") private var temaDelSistema = true

    @AppStorage(AparienciaDiseno.claveDiseno) private var disenoApp: DisenoApp = .clasico
    @AppStorage(AparienciaRetro.claveOscura) private var retroOscuro = false
    @AppStorage(AparienciaDiseno.claveRetroSistema) private var retroDelSistema = true
    @AppStorage(AparienciaDiseno.claveVarianteHorizonte) private var varianteHorizonte: VarianteHorizonte = .sistema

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
                diseno: $disenoApp,
                esquemaClasico: temaApp.colorScheme,
                esquemaRetro: retroDelSistema ? colorScheme : (retroOscuro ? .dark : .light),
                esquemaHorizonte: varianteHorizonte.colorScheme ?? colorScheme,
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
