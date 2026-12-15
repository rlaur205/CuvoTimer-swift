import SwiftUI

struct AparienciaSeccion: View {
    @AppStorage(IdiomaAjuste.clave) private var idiomaElegido: IdiomaAjuste = .sistema
    let abrirSelectorTema: () -> Void
    @State private var abrirIdioma = false
    @Environment(\.temaApp) private var temaApp
    @Environment(\.colorScheme) private var colorScheme
    @AppStorage("temaApp") private var temaElegido: TemaApp = .claro
    @AppStorage("temaDelSistema") private var temaDelSistema = true

    @AppStorage(AparienciaDiseno.claveDiseno) private var disenoApp: DisenoApp = .clasico
    @AppStorage(AparienciaRetro.claveOscura) private var retroOscuro = false
    @AppStorage(AparienciaDiseno.claveRetroSistema) private var retroDelSistema = true
    @AppStorage(AparienciaDiseno.claveVarianteHorizonte) private var varianteHorizonte: VarianteHorizonte = .sistema
    @AppStorage(AparienciaDiseno.claveVariantePlumon) private var variantePlumon: VariantePlumon = .sistema

    @AppStorage(AparienciaDiseno.claveVarianteTerminal) private var varianteTerminal: VarianteHorizonte = .sistema

    var body: some View {
        if temaApp.esTerminal {
            aparienciaTerminal
        } else {
            aparienciaClasica
        }
    }

    private var aparienciaClasica: some View {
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

            selectorDisenos.filaTema(temaApp)

            if disenoApp == .plumon {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Apariencia de Plumón")
                        .font(.subheadline.weight(.semibold))
                    HStack(spacing: 8) {
                        ForEach(VariantePlumon.allCases) { variante in
                            let activa = variantePlumon == variante
                            Button {
                                variantePlumon = variante
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: variante.icono)
                                        .font(.caption)
                                    Text(variante.nombre)
                                        .font(.caption.weight(.semibold))
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.75)
                                }
                                .frame(maxWidth: .infinity, minHeight: 38)
                                .foregroundStyle(activa ? temaApp.textoSobreAcento : temaApp.texto)
                                .background(
                                    activa ? temaApp.acento : temaApp.fondo,
                                    in: RoundedRectangle(cornerRadius: 9, style: .continuous)
                                )
                                .overlay {
                                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                                        .strokeBorder(activa ? temaApp.acento : temaApp.linea, lineWidth: 1)
                                }
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(activa ? .isSelected : [])
                            .accessibilityIdentifier("plumon-variante-\(variante.rawValue)")
                        }
                    }
                }
                .padding(.vertical, 2)
                .filaTema(temaApp)
            }

            botonSelectorTema
        } header: {
            Text("APARIENCIA")
        }
        .animation(.easeInOut(duration: 0.2), value: temaDelSistema)
    }

    private var aparienciaTerminal: some View {
        let paleta = temaApp.paletaTerminal
        return SeccionAjustes(titulo: "APARIENCIA", acento: paleta.oro) {
            VStack(spacing: 0) {
                Button {
                    abrirIdioma = true
                } label: {
                    HStack(spacing: 8) {
                        Text("Idioma")
                            .font(TerminalFuente.seminegrita.font(15))
                        Spacer(minLength: 4)
                        Text(idiomaElegido.nombre)
                            .foregroundStyle(paleta.secundario)
                        GlifoTerminal(sistema: "chevron.right", tamano: 16)
                            .foregroundStyle(paleta.secundario)
                    }
                    .padding(.horizontal, 16)
                    .frame(minHeight: 50)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityValue(idiomaElegido.nombre)

                paleta.divisor.frame(height: 1)
                selectorDisenos
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
                paleta.divisor.frame(height: 1)
                VStack(alignment: .leading, spacing: 8) {
                    Text("Tema de la app")
                        .font(TerminalFuente.seminegrita.font(14))
                    SelectorVarianteTerminal(variante: $varianteTerminal)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
            }
            .hojaTerminal(presentada: $abrirIdioma, tema: temaApp) {
                IdiomaSelectorTerminal()
            }
        }
    }

    private var selectorDisenos: some View {
        SelectorDiseno(
            diseno: $disenoApp,
            esquemaClasico: temaDelSistema ? colorScheme : temaElegido.colorScheme,
            esquemaRetro: retroDelSistema ? colorScheme : (retroOscuro ? .dark : .light),
            esquemaHorizonte: varianteHorizonte.colorScheme ?? colorScheme,
            esquemaPlumon: variantePlumon.colorScheme ?? colorScheme,
            texto: temaApp.texto,
            linea: temaApp.linea,
            seleccion: temaApp.acento
        )
    }

    private var botonSelectorTema: some View {
        Button(action: abrirSelectorTema) {
            AjustesFilaValor(
                titulo: "Tema de la app",
                valor: disenoApp == .plumon ? variantePlumon.nombre : (temaDelSistema ? "Sistema" : LocalizedStringKey(temaElegido.nombre)),
                muestraIndicador: true
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("abrir-selector-tema")
        .filaTema(temaApp)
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
