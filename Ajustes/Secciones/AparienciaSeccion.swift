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
    @AppStorage(AparienciaDiseno.claveVariantePlumon) private var variantePlumon: VariantePlumon = .sistema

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
                esquemaPlumon: variantePlumon.colorScheme ?? colorScheme,
                texto: temaApp.texto,
                linea: temaApp.linea,
                seleccion: temaApp.acento
            )
            .filaTema(temaApp)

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
