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
            Section("Noto Serif") {
                aviso("SIL Open Font License 1.1", archivo: "NotoSerif-OFL", carpeta: nil)
            }
            Section("Barlow y Barlow Condensed") {
                aviso("SIL Open Font License 1.1", archivo: "Barlow-OFL", carpeta: nil)
            }
            Section("Jost") {
                aviso("SIL Open Font License 1.1", archivo: "Jost-OFL", carpeta: nil)
            }
            Section("Silkscreen") {
                aviso("SIL Open Font License 1.1", archivo: "Silkscreen-OFL", carpeta: nil)
            }
            Section("JetBrains Mono") {
                aviso("SIL Open Font License 1.1", archivo: "JetBrainsMono-OFL", carpeta: nil)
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

    private func aviso(_ titulo: LocalizedStringKey, archivo: String, carpeta: String? = "ScrambleEngine/Licencias") -> some View {
        NavigationLink {
            let url = Bundle.main.url(forResource: archivo, withExtension: "txt", subdirectory: carpeta)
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

struct LicenciasTerminal: View {
    @Environment(\.temaApp) private var tema
    @Environment(\.cerrarHojaTerminal) private var cerrar

    private let avisos = [
        ("MPL-2.0", "ScrambleEngine/Licencias"),
        ("JetBrainsMono-OFL", nil),
        ("Avisos", "ScrambleEngine/Licencias"),
    ]

    var body: some View {
        VStack(spacing: 0) {
            TiradorTerminal()
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    EncabezadoHojaAjustesTerminal(titulo: "Licencias de terceros", cerrar: { cerrar() })
                    ForEach(avisos, id: \.0) { archivo, carpeta in
                        if let url = Bundle.main.url(forResource: archivo, withExtension: "txt", subdirectory: carpeta),
                           let texto = try? String(contentsOf: url, encoding: .utf8) {
                            Text(verbatim: texto)
                                .font(TerminalFuente.media.font(13))
                                .lineSpacing(5)
                                .textSelection(.enabled)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        } else {
                            Text("No se pudo abrir la licencia.")
                                .font(TerminalFuente.media.font(13))
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 28)
            }
            .scrollIndicators(.hidden)
        }
        .foregroundStyle(tema.texto)
        .fondoHojaTerminal(tema, altura: .greatestFiniteMagnitude)
    }
}


struct LicenciasPlano: View {
    @Environment(\.dismiss) private var cerrar
    @Environment(\.temaApp) private var tema
    private let archivos = [
        ("MPL-2.0", "ScrambleEngine/Licencias"),
        ("JetBrainsMono-OFL", nil),
        ("Barlow-OFL", nil),
        ("Jost-OFL", nil),
        ("Avisos", "ScrambleEngine/Licencias"),
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Licencias de terceros").textCase(.uppercase).font(FuentePlano.titulo(22))
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                    Button("Listo") { cerrar() }.font(FuentePlano.titulo(14)).foregroundStyle(tema.acento)
                }
                ForEach(archivos, id: \.0) { archivo, carpeta in
                    if let url = Bundle.main.url(forResource: archivo, withExtension: "txt", subdirectory: carpeta),
                       let texto = try? String(contentsOf: url, encoding: .utf8) {
                        Text(verbatim: texto)
                            .font(FuentePlano.cuerpo(13)).textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
            .padding(.horizontal, 20).padding(.vertical, 12)
        }
        .foregroundStyle(tema.texto)
        .presentationBackground(tema.fondo)
        .presentationCornerRadius(8)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }
}
