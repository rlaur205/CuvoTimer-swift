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

    @AppStorage(AparienciaDiseno.claveVariantePlano) private var variantePlano: VarianteHorizonte = .sistema
    @AppStorage(AparienciaDiseno.claveVarianteTicket) private var varianteTicket: VarianteHorizonte = .sistema
    @AppStorage(AparienciaDiseno.claveVarianteArcade) private var varianteArcade: VarianteHorizonte = .sistema
    @AppStorage(AparienciaDiseno.claveVarianteDiario) private var varianteDiario: VarianteHorizonte = .sistema
    @AppStorage(AparienciaDiseno.claveVarianteTerminal) private var varianteTerminal: VarianteHorizonte = .sistema

    var body: some View {
        if temaApp.esTerminal {
            aparienciaTerminal
        } else if temaApp.esPlano {
            aparienciaPlano
        } else if temaApp.esTicket {
            aparienciaTicket
        } else if temaApp.esArcade {
            aparienciaArcade
        } else if temaApp.esDiario {
            aparienciaDiario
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

    private var aparienciaPlano: some View {
        let paleta = temaApp.paletaPlano
        return SeccionAjustes(titulo: "APARIENCIA", acento: paleta.esmeralda) {
            Button { abrirIdioma = true } label: {
                AjustesFilaValor(titulo: "Idioma", valor: idiomaElegido.nombre, muestraIndicador: true)
                    .filaAjustes(temaApp)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            selectorDisenos.padding(.horizontal, 16).padding(.vertical, 14)
            ReglaPlano(borde: paleta.bordeSuave, acento: paleta.bordeSuave).padding(.horizontal, 16)
            VStack(alignment: .leading, spacing: 10) {
                Text("Tema de la app").textCase(.uppercase).font(FuentePlano.titulo(14)).tracking(0.75)
                HStack(spacing: 8) {
                    ForEach(VarianteHorizonte.allCases) { opcion in
                        let activa = variantePlano == opcion
                        Button { variantePlano = opcion } label: {
                            Text(opcion.nombre).frame(maxWidth: .infinity).lineLimit(1).minimumScaleFactor(0.72)
                        }
                        .buttonStyle(BotonPlano(relleno: activa))
                        .accessibilityAddTraits(activa ? .isSelected : [])
                        .accessibilityIdentifier("plano-variante-\(opcion.rawValue)")
                    }
                }
            }
            .padding(14)
        }
        .hojaTerminal(presentada: $abrirIdioma, tema: temaApp) { IdiomaSelectorPlano() }
    }

    private var aparienciaTicket: some View {
        let paleta = temaApp.paletaTicket
        return SeccionAjustes(titulo: "APARIENCIA", acento: paleta.tinta(.teal), tintaDiario: .esmeralda) {
            NavigationLink { IdiomaSelectorView() } label: {
                AjustesFilaValor(titulo: "Idioma", valor: idiomaElegido.nombre, muestraIndicador: true)
                    .filaAjustes(temaApp)
            }
            .buttonStyle(.plain)
            selectorDisenos.padding(.horizontal, 15).padding(.vertical, 14)
            PerforacionTicket(color: paleta.borde.opacity(0.48)).padding(.horizontal, 14)
            VStack(alignment: .leading, spacing: 10) {
                Text("Tema de la app").textCase(.uppercase).font(FuenteTicket.titulo(14)).tracking(0.75)
                HStack(spacing: 8) {
                    ForEach(VarianteHorizonte.allCases) { opcion in
                        let activa = varianteTicket == opcion
                        Button { varianteTicket = opcion } label: {
                            Text(opcion.nombre).textCase(.uppercase).frame(maxWidth: .infinity)
                        }
                        .buttonStyle(BotonTicket(tinta: .coral, relleno: activa))
                        .accessibilityAddTraits(activa ? .isSelected : [])
                        .accessibilityIdentifier("ticket-variante-\(opcion.rawValue)")
                    }
                }
            }
            .padding(14)
        }
    }

    private var aparienciaArcade: some View {
        let paleta = temaApp.paletaArcade
        return SeccionAjustes(titulo: "APARIENCIA", acento: paleta.tinta(.verde), tintaDiario: .esmeralda) {
            Button { abrirIdioma = true } label: {
                HStack(spacing: 10) {
                    Text("Idioma")
                    Spacer()
                    Text(idiomaElegido.nombre).foregroundStyle(paleta.secundario)
                    GlifoTerminal(sistema: "chevron.right", tamano: 12).foregroundStyle(paleta.secundario)
                }
                .font(.system(size: 15, weight: .semibold))
                .filaAjustes(temaApp)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            selectorDisenos.padding(.horizontal, 16).padding(.vertical, 14)
            paleta.borde.opacity(0.44).frame(height: 1).padding(.horizontal, 16)
            VStack(alignment: .leading, spacing: 9) {
                Text("Tema de la app").font(.system(size: 15, weight: .semibold))
                HStack(spacing: 7) {
                    ForEach(VarianteHorizonte.allCases) { opcion in
                        let activa = varianteArcade == opcion
                        Button { varianteArcade = opcion } label: {
                            Label(opcion.nombre, systemImage: opcion.icono)
                                .font(TerminalFuente.negrita.font(12))
                                .lineLimit(1).minimumScaleFactor(0.6)
                                .foregroundStyle(activa ? paleta.sobre(.amarillo) : paleta.texto)
                                .frame(maxWidth: .infinity, minHeight: 40)
                                .marcoArcade(paleta, fondo: activa ? paleta.tinta(.amarillo) : paleta.profunda,
                                             borde: activa ? paleta.tinta(.amarillo) : paleta.borde, escalones: false, grosor: 1.3)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(activa ? .isSelected : [])
                        .accessibilityIdentifier("arcade-variante-\(opcion.rawValue)")
                    }
                }
            }
            .padding(16)
        }
        .sheet(isPresented: $abrirIdioma) { IdiomaSelectorView() }
    }

    private var aparienciaDiario: some View {
        let paleta = temaApp.paletaDiario
        return SeccionAjustes(titulo: "APARIENCIA", acento: paleta.acento(.esmeralda), tintaDiario: .esmeralda) {
            Button { abrirIdioma = true } label: {
                HStack(spacing: 10) {
                    Text("Idioma")
                    Spacer()
                    Text(idiomaElegido.nombre).foregroundStyle(paleta.secundario)
                    GlifoTerminal(sistema: "chevron.right", tamano: 12).foregroundStyle(paleta.secundario)
                }
                .font(.system(size: 15, weight: .semibold))
                .padding(.horizontal, 16)
                .frame(minHeight: 50)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            paleta.regla.frame(height: 1).padding(.horizontal, 16)
            selectorDisenos.padding(.horizontal, 16).padding(.vertical, 14)
            paleta.regla.frame(height: 1).padding(.horizontal, 16)
            VStack(alignment: .leading, spacing: 9) {
                Text("Tema de la app").font(.system(size: 15, weight: .semibold))
                HStack(spacing: 7) {
                    ForEach(VarianteHorizonte.allCases) { opcion in
                        let activa = varianteDiario == opcion
                        Button { varianteDiario = opcion } label: {
                            Label(opcion.nombre, systemImage: opcion.icono)
                                .font(.system(size: 13, weight: .semibold))
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                                .foregroundStyle(activa ? paleta.sobre(.bermellon) : paleta.texto)
                                .frame(maxWidth: .infinity, minHeight: 41)
                                .background(activa ? paleta.acento(.bermellon) : paleta.superficie, in: RoundedRectangle(cornerRadius: 6))
                                .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(activa ? paleta.acento(.bermellon) : paleta.borde) }
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(activa ? .isSelected : [])
                        .accessibilityIdentifier("diario-variante-\(opcion.rawValue)")
                    }
                }
            }
            .padding(16)
        }
        .sheet(isPresented: $abrirIdioma) { IdiomaSelectorView() }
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
