import SwiftUI

struct ConfiguracionCompetenciaView: View {
    let diseno: DisenoApp
    let iniciar: (ConfiguracionCompetencia) -> Bool

    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    private var estiloRetro: Bool { diseno == .retro }
    private var estiloHorizonte: Bool { diseno == .horizonte }
    @Environment(\.locale) private var locale
    @FocusState private var campo: Int?
    @State private var categoria = "3x3"
    @State private var cantidad = 3
    @State private var cortes: [String: String] = [:]
    @State private var mostrarError = false

    private var nombres: [String] { ConfiguracionCompetencia.nombresRondas(cantidad) }
    private var formato: FormatoCompetencia { .para(categoria: categoria) }

    var body: some View {
        Group {
            switch diseno {
            case .retro:
                PantallaRetro {
                    SeccionRetro(titulo: "Categoría", color: paleta.lavanda) { selectorCategoria }
                    SeccionRetro(titulo: "Rondas", color: paleta.amarillo) { selectorRondas }
                    SeccionRetro(titulo: "Metas en segundos", color: paleta.menta) { campos }
                    error
                    iniciarBoton.buttonStyle(BotonRetro(relleno: paleta.lima))
                }
            case .horizonte:
                HorizontePantalla(alturaPaisaje: 120, sutil: true) {
                    HorizonteSeccion(titulo: "Categoría") { selectorCategoria }
                    HorizonteSeccion(titulo: "Rondas") { selectorRondas }
                    HorizonteSeccion(titulo: "Metas en segundos") { campos }
                    error
                    iniciarBoton.buttonStyle(BotonHorizonte(estilo: .primario))
                }
            case .clasico:
                Form {
                    Section("Categoría") { selectorCategoria.filaTema(tema) }
                    Section("Rondas") { selectorRondas.filaTema(tema) }
                    Section("Metas en segundos") { campos.filaTema(tema) }
                    if mostrarError {
                        Section { error.filaTema(tema) }
                    }
                    Section { iniciarBoton.accionPrincipal().filaTema(tema) }
                }
                .scrollContentBackground(.hidden)
                .background(tema.fondo)
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                if let campo, campo + 1 < nombres.count {
                    Button("Siguiente") { self.campo = campo + 1 }
                } else {
                    Button("Listo") { campo = nil }
                }
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .onChange(of: cantidad) { campo = nil }
    }

    private var selectorCategoria: some View {
        VStack(alignment: .leading, spacing: 6) {
            Picker("Categoría", selection: $categoria) {
                ForEach(ConfiguracionCompetencia.categorias, id: \.self) { Text($0).tag($0) }
            }
            .accessibilityIdentifier("competencia-categoria")
            LabeledContent("Formato", value: formato.rawValue)
                .font(.subheadline)
        }
    }

    private var selectorRondas: some View {
        VStack(alignment: .leading, spacing: 8) {
            Picker("Cantidad de rondas", selection: $cantidad) {
                ForEach(1...4, id: \.self) { numero in Text("\(numero)").tag(numero) }
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("competencia-rondas")
            Text(nombres.map { String(localized: String.LocalizationValue($0), locale: locale) }.joined(separator: " · "))
                .font(.footnote)
                .foregroundStyle(estiloRetro ? paleta.secundario : (estiloHorizonte ? horizonte.secundario : tema.texto.opacity(0.65)))
        }
    }

    private var campos: some View {
        ForEach(nombres.indices, id: \.self) { indice in
            let titulo = tituloCorte(indice)
            let entrada = bindingCorte(indice)
            HStack(spacing: 12) {
                Text(titulo)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                TextField(ConfiguracionCompetencia.texto(0, locale: locale), text: entrada)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .monospacedDigit()
                    .frame(width: 88)
                    .focused($campo, equals: indice)
                    .accessibilityLabel(titulo)
                    .accessibilityIdentifier("competencia-corte-\(indice)")
            }
        }
    }

    @ViewBuilder
    private var error: some View {
        if mostrarError {
            Text("Escribe una meta positiva por ronda con hasta dos decimales.")
                .font(.footnote)
                .foregroundStyle(Color("DestructiveColor"))
        }
    }

    private var iniciarBoton: some View {
        Button {
            campo = nil
            let valores = nombres.indices.compactMap {
                ConfiguracionCompetencia.corte(desde: cortes[claveCorte($0), default: ""], locale: locale)
            }
            guard valores.count == cantidad,
                  let configuracion = ConfiguracionCompetencia(categoria: categoria, cortes: valores) else {
                mostrarError = true
                return
            }
            mostrarError = false
            _ = iniciar(configuracion)
        } label: {
            Label("Iniciar competencia", systemImage: "play.fill")
                .frame(maxWidth: .infinity)
                .foregroundStyle(estiloRetro ? paleta.tinta : (estiloHorizonte ? horizonte.textoSobreAcento : tema.textoSobreAcento))
        }
        .accessibilityIdentifier("competencia-iniciar")
    }

    private func claveCorte(_ indice: Int) -> String {
        indice + 1 < cantidad ? nombres[indice + 1] : ""
    }

    private func tituloCorte(_ indice: Int) -> LocalizedStringKey {
        guard indice + 1 < cantidad else { return "Para ganar la final" }
        switch nombres[indice + 1] {
        case "Segunda ronda": return "Para pasar a la segunda ronda"
        case "Semifinal": return "Para pasar a la semifinal"
        default: return "Para pasar a la final"
        }
    }

    private func bindingCorte(_ indice: Int) -> Binding<String> {
        let clave = claveCorte(indice)
        return Binding(
            get: { cortes[clave, default: ""] },
            set: {
                cortes[clave] = $0
                mostrarError = false
            }
        )
    }
}
