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

struct IdiomaSelectorTerminal: View {
    @AppStorage(IdiomaAjuste.clave) private var idiomaElegido: IdiomaAjuste = .sistema
    @Environment(\.temaApp) private var tema
    @Environment(\.cerrarHojaTerminal) private var cerrar
    private let idiomas: [IdiomaAjuste] = [.sistema, .espanol, .english, .chinoSimplificado,
                                           .chinoTradicional, .portugues, .frances]

    var body: some View {
        let paleta = tema.paletaTerminal
        VStack(spacing: 0) {
            TiradorTerminal()
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    EncabezadoHojaAjustesTerminal(titulo: "Idioma", cerrar: { cerrar() })
                    VStack(spacing: 0) {
                        ForEach(idiomas) { idioma in
                            let elegido = idiomaElegido == idioma
                            Button {
                                idiomaElegido = idioma
                                cerrar()
                            } label: {
                                HStack(spacing: 8) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(idioma.nombre)
                                            .font(TerminalFuente.seminegrita.font(15))
                                        if idioma == .sistema {
                                            Text("Usa el idioma del dispositivo")
                                                .font(TerminalFuente.media.font(12))
                                                .foregroundStyle(paleta.secundario)
                                        }
                                    }
                                    Spacer(minLength: 0)
                                    if elegido {
                                        GlifoTerminal(sistema: "checkmark", tamano: 16)
                                            .foregroundStyle(paleta.azul)
                                    }
                                }
                                .padding(.horizontal, 16)
                                .padding(.vertical, 14)
                                .frame(minHeight: idioma == .sistema ? 74 : 49)
                                .background(elegido ? paleta.elevada : paleta.superficie)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(elegido ? .isSelected : [])
                            if idioma != idiomas.last {
                                paleta.divisor.frame(height: 1)
                            }
                        }
                    }
                    .panelTerminal(paleta)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 28)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.hidden)
        }
        .foregroundStyle(paleta.texto)
        .fondoHojaTerminal(tema, altura: 477)
    }
}

struct EncabezadoHojaAjustesTerminal: View {
    let titulo: LocalizedStringKey
    let cerrar: () -> Void
    var textoCerrar: LocalizedStringKey = "Listo"
    var tamanoTitulo: CGFloat = 18
    @Environment(\.temaApp) private var tema

    var body: some View {
        HStack {
            Text(titulo)
                .font(TerminalFuente.negrita.font(tamanoTitulo))
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 8)
            Button(textoCerrar, action: cerrar)
                .buttonStyle(.plain)
                .font(TerminalFuente.negrita.font(14))
                .foregroundStyle(tema.acento)
                .padding(.horizontal, 12)
        }
        .frame(minHeight: 48)
    }
}
