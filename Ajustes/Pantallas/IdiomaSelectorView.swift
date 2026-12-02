import SwiftUI

struct IdiomaSelectorView: View {
    @AppStorage(IdiomaAjuste.clave) private var idiomaElegido: IdiomaAjuste = .sistema
    @Environment(\.temaApp) private var temaApp

    var body: some View {
        List {
            Section {
                ForEach(IdiomaAjuste.allCases) { idioma in
                    Button {
                        idiomaElegido = idioma
                    } label: {
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(idioma.nombre)
                                    .foregroundStyle(temaApp.texto)
                                if idioma == .sistema {
                                    Text("Sigue los idiomas preferidos del iPhone")
                                        .font(.footnote)
                                        .foregroundStyle(temaApp.texto.opacity(0.65))
                                }
                            }
                            Spacer(minLength: 8)
                            if idiomaElegido == idioma {
                                Image(systemName: "checkmark")
                                    .font(.body.weight(.semibold))
                                    .foregroundStyle(temaApp.acento)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(idiomaElegido == idioma ? .isSelected : AccessibilityTraits())
                    .listRowBackground(temaApp.superficie)
                    .listRowSeparatorTint(temaApp.linea)
                }
            } footer: {
                Text("El idioma se aplica a toda la app.")
                    .foregroundStyle(temaApp.texto.opacity(0.65))
            }
        }
        .listStyle(.insetGrouped)
        .id(temaApp)
        .scrollContentBackground(.hidden)
        .background(temaApp.fondo)
        .foregroundStyle(temaApp.texto)
        .navigationTitle("Idioma")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(temaApp.fondo, for: .navigationBar)
        .toolbarColorScheme(temaApp.colorScheme, for: .navigationBar)
    }
}

#Preview {
    NavigationStack {
        IdiomaSelectorView()
    }
}
