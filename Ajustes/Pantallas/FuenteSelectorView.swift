import SwiftUI

struct FuenteSelectorFila<Fuente: FuenteAjuste>: View {
    let titulo: LocalizedStringKey
    let ejemplo: String
    let pesoPredeterminado: Font.Weight
    let identificador: String
    @Binding var seleccion: Fuente
    @State private var mostrarSelector = false
    @Environment(\.temaApp) private var tema

    var body: some View {
        Button { mostrarSelector = true } label: {
            AjustesFilaValor(titulo: titulo, valor: tema.esTerminal ? seleccion.nombreTerminal : LocalizedStringKey(seleccion.nombre),
                            muestraIndicador: true)
                .contentShape(Rectangle())
        }
        .buttonStyle(PulsacionPlana())
        .accessibilityIdentifier("selector-\(identificador)")
        .popover(isPresented: Binding(
            get: { !tema.esTerminal && mostrarSelector },
            set: { if !tema.esTerminal { mostrarSelector = $0 } }
        )) {
            FuenteSelectorView(
                ejemplo: ejemplo,
                pesoPredeterminado: pesoPredeterminado,
                identificadorLista: identificador,
                seleccion: $seleccion
            )
        }
        .hojaTerminal(presentada: Binding(
            get: { tema.esTerminal && mostrarSelector },
            set: { if tema.esTerminal { mostrarSelector = $0 } }
        ), tema: tema) {
            FuenteSelectorTerminal(
                titulo: titulo,
                ejemplo: ejemplo,
                pesoPredeterminado: pesoPredeterminado,
                identificador: identificador,
                seleccion: $seleccion
            )
        }
    }
}

private struct FuenteSelectorView<Fuente: FuenteAjuste>: View {
    let ejemplo: String
    let pesoPredeterminado: Font.Weight
    let identificadorLista: String
    @Binding var seleccion: Fuente
    @Environment(\.dismiss) private var cerrar
    @Environment(\.temaApp) private var temaApp

    var body: some View {
        List {
            ForEach(Fuente.allCases) { opcion in
                Button {
                    seleccion = opcion
                    cerrar()
                } label: {
                    HStack(spacing: 12) {
                        Text(LocalizedStringKey(opcion.nombre))
                            .font(opcion.fontLista(tamano: 17, pesoPredeterminado: pesoPredeterminado))
                            .foregroundStyle(temaApp.texto)

                        Spacer(minLength: 8)

                        Text(ejemplo)
                            .font(opcion.fontLista(tamano: 16, pesoPredeterminado: pesoPredeterminado))
                            .monospacedDigit()
                            .foregroundStyle(temaApp.texto.opacity(0.75))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)

                        if seleccion == opcion {
                            Image(systemName: "checkmark")
                                .font(.body.weight(.semibold))
                                .foregroundStyle(temaApp.acento)
                                .accessibilityHidden(true)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(PulsacionPlana())
                .accessibilityElement(children: .combine)
                .accessibilityLabel(LocalizedStringKey(opcion.nombre))
                .accessibilityValue(seleccion == opcion ? "Seleccionado" : "")
                .accessibilityAddTraits(seleccion == opcion ? .isSelected : [])
                .accessibilityIdentifier("\(identificadorLista)-\(opcion.id)")
                .filaTema(temaApp)
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .frame(idealWidth: 320, maxWidth: 320, idealHeight: 420, maxHeight: 420)
        .presentationBackground(temaApp.superficie)
        .presentationCompactAdaptation(.popover)
    }
}


private struct FuenteSelectorTerminal<Fuente: FuenteAjuste>: View {
    let titulo: LocalizedStringKey
    let ejemplo: String
    let pesoPredeterminado: Font.Weight
    let identificador: String
    @Binding var seleccion: Fuente
    @Environment(\.temaApp) private var tema
    @Environment(\.cerrarHojaTerminal) private var cerrar

    var body: some View {
        let paleta = tema.paletaTerminal
        VStack(spacing: 0) {
            TiradorTerminal()
            VStack(spacing: 12) {
                PantallaConCabeceraDesplazable {
                    EncabezadoHojaAjustesTerminal(titulo: titulo, cerrar: cerrar, textoCerrar: "Cerrar", tamanoTitulo: 22)
                        .padding(.bottom, 12)
                } contenido: {
                    LazyVStack(spacing: 0) {
                        ForEach(Fuente.allCases) { opcion in
                            let activa = seleccion == opcion
                            Button {
                                seleccion = opcion
                                cerrar()
                            } label: {
                                HStack(spacing: 10) {
                                    Text(opcion.nombreTerminal)
                                        .font(opcion.fuenteTerminal(tamano: 15, pesoPredeterminado: pesoPredeterminado))
                                        .lineLimit(1)
                                    Spacer(minLength: 0)
                                    Text(ejemplo)
                                        .font(opcion.fuenteTerminal(tamano: identificador == "fuente-timer" ? 20 : 14,
                                                                   pesoPredeterminado: pesoPredeterminado))
                                        .monospacedDigit()
                                        .foregroundStyle(paleta.secundario)
                                        .lineLimit(1)
                                    if activa {
                                        GlifoTerminal(sistema: "checkmark", tamano: 16)
                                            .foregroundStyle(paleta.azul)
                                    }
                                }
                                .padding(.horizontal, 16)
                                .padding(.vertical, 13)
                                .background(activa ? paleta.elevada : paleta.superficie)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(activa ? .isSelected : [])
                            .accessibilityIdentifier("\(identificador)-\(opcion.id)")
                            if opcion != Fuente.allCases.last { paleta.divisor.frame(height: 1) }
                        }
                    }
                    .padding(.vertical, 4)
                    .panelTerminal(paleta)
                }
                .scrollIndicators(.hidden)
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 24)
        }
        .foregroundStyle(paleta.texto)
        .fondoHojaTerminal(tema, altura: 528)
    }
}
