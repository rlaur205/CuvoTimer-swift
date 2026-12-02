import SwiftUI

struct TemaSelectorView: View {
    var estiloRetro = false
    @AppStorage("temaApp") private var temaElegido: TemaApp = .claro
    @AppStorage("temaDelSistema") private var temaDelSistema = true
    @AppStorage(AparienciaRetro.claveOscura) private var retroOscuro = false
    @Environment(\.temaApp) private var temaApp
    @Environment(\.retro) private var paleta
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var tamanoTexto

    private var temaSeleccionado: TemaApp? {
        guard !temaDelSistema else { return nil }
        return estiloRetro ? (retroOscuro ? .oscuro : .claro) : temaElegido
    }

    private var temaVisible: TemaApp {
        temaSeleccionado ?? (estiloRetro ? (paleta.oscura ? .oscuro : .claro) : temaApp)
    }

    private var fondoSelector: Color {
        estiloRetro ? PaletaRetro(oscura: temaVisible == .oscuro).papel : temaVisible.superficie
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: columnas, spacing: 10) {
                    AjustesTarjetaTema(tema: nil, seleccionado: temaDelSistema) {
                        temaDelSistema = true
                    }
                    ForEach(estiloRetro ? [.claro, .oscuro] : TemaApp.allCases) { tema in
                        AjustesTarjetaTema(
                            tema: tema,
                            seleccionado: temaSeleccionado == tema
                        ) {
                            if estiloRetro {
                                retroOscuro = tema == .oscuro
                            } else {
                                temaElegido = tema
                            }
                            temaDelSistema = false
                        }
                    }
                }
                .padding()
            }
            .background(fondoSelector)
            .navigationTitle("Tema de la app")
            .navigationBarTitleDisplayMode(.inline)
            .tint(temaVisible.acento)
            .toolbarBackground(fondoSelector, for: .navigationBar)
            .toolbarColorScheme(temaVisible.colorScheme, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Listo") {
                        dismiss()
                    }
                    .accessibilityIdentifier("cerrar-selector-tema")
                }
            }
        }
        .environment(\.temaApp, temaVisible)
        .environment(\.colorScheme, temaVisible.colorScheme)
        .preferredColorScheme(temaSeleccionado?.colorScheme)
        .presentationDetents(detentes)
        .presentationDragIndicator(.visible)
        .presentationBackground(fondoSelector)
    }

    private var columnas: [GridItem] {
        Array(
            repeating: GridItem(.flexible(), spacing: 8),
            count: tamanoTexto.isAccessibilitySize ? 2 : (estiloRetro ? 3 : 4)
        )
    }

    private var detentes: Set<PresentationDetent> {
        tamanoTexto.isAccessibilitySize ? [.large] : [.height(estiloRetro ? 200 : 585), .large]
    }
}

#Preview {
    Color.clear
        .sheet(isPresented: .constant(true)) {
            TemaSelectorView()
        }
}
