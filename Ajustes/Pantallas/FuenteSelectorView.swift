import SwiftUI

struct FuenteSelectorFila<Fuente: FuenteAjuste>: View {
    let titulo: LocalizedStringKey
    let ejemplo: String
    let pesoPredeterminado: Font.Weight
    let identificador: String
    @Binding var seleccion: Fuente
    @State private var mostrarSelector = false
    @Environment(\.temaApp) private var tema
    @AppStorage(AparienciaDiseno.claveDiseno) private var disenoApp: DisenoApp = .clasico

    private var disenoActual: DisenoApp {
        tema.esTerminal ? .terminal : disenoApp
    }

    var body: some View {
        Button { mostrarSelector = true } label: {
            AjustesFilaValor(
                titulo: titulo,
                valor: tema.esTerminal ? seleccion.nombreTerminal : LocalizedStringKey(seleccion.nombre),
                muestraIndicador: true
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(PulsacionPlana())
        .accessibilityIdentifier("selector-\(identificador)")
        .sheet(isPresented: Binding(
            get: { !tema.esTerminal && mostrarSelector },
            set: { if !tema.esTerminal { mostrarSelector = $0 } }
        )) {
            FuenteSelectorSheet(
                diseno: disenoActual,
                titulo: titulo,
                ejemplo: ejemplo,
                pesoPredeterminado: pesoPredeterminado,
                identificador: identificador,
                seleccion: $seleccion
            )
        }
        .hojaTerminal(presentada: Binding(
            get: { tema.esTerminal && mostrarSelector },
            set: { if tema.esTerminal { mostrarSelector = $0 } }
        ), tema: tema) {
            FuenteSelectorSheet(
                diseno: .terminal,
                titulo: titulo,
                ejemplo: ejemplo,
                pesoPredeterminado: pesoPredeterminado,
                identificador: identificador,
                seleccion: $seleccion
            )
        }
    }
}

struct FuenteSelectorSheet<Fuente: FuenteAjuste>: View {
    let diseno: DisenoApp
    let titulo: LocalizedStringKey
    let ejemplo: String
    var pesoPredeterminado: Font.Weight = .medium
    let identificador: String
    @Binding var seleccion: Fuente
    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var retro
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon
    @Environment(\.dismiss) private var cerrar
    @Environment(\.cerrarHojaTerminal) private var cerrarTerminal
    @Environment(\.dynamicTypeSize) private var tipoDinamico

    private var opciones: [Fuente] { Array(Fuente.allCases) }

    private var accionCerrar: () -> Void {
        {
            if diseno == .terminal {
                cerrarTerminal()
            } else {
                cerrar()
            }
        }
    }

    var body: some View {
        Group {
            if diseno == .terminal {
                contenidoTerminal
            } else {
                contenidoTematico
            }
        }
    }

    // MARK: - Hoja unificada para los 8 temas no-Terminal

    private var alturaHoja: PresentationDetent {
        if tipoDinamico.isAccessibilitySize {
            return .large
        }
        let base: CGFloat = switch diseno {
        case .clasico: 562
        case .retro: 576
        case .horizonte: 568
        case .plumon: 572
        case .terminal: 548
        case .diario: 568
        case .arcade: 534
        case .ticket: 572
        case .plano: 568
        }
        return .height(base)
    }

    private var radioHoja: CGFloat {
        switch diseno {
        case .arcade, .terminal: 0
        case .plano: 8
        case .diario: 12
        case .ticket: 16
        case .retro, .horizonte, .plumon: 24
        case .clasico: 28
        }
    }

    private var paddingSuperiorCabecera: CGFloat {
        switch diseno {
        case .clasico: 22
        case .retro: 24
        case .horizonte: 24
        case .plumon: 22
        case .terminal: 2
        case .diario: 10
        case .arcade: 0
        case .ticket: 22
        case .plano: 22
        }
    }

    private var contenidoTematico: some View {
        VStack(spacing: 0) {
            if diseno == .arcade {
                tema.paletaArcade.borde.frame(height: 2)
                TiradorArcade(fondo: tema.paletaArcade.fondo)
            } else if diseno == .diario {
                tema.paletaDiario.regla
                    .frame(height: 0.9)
                    .padding(.horizontal, 20)
                    .padding(.top, 18)
            }
            VStack(alignment: .leading, spacing: 12) {
                cabeceraUnificada
                    .padding(.top, paddingSuperiorCabecera)
                listaTematica
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 22)
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .foregroundStyle(colorTextoTema)
        .background { fondoHoja }
        .presentationBackground { fondoHoja }
        .presentationDetents([alturaHoja, .large])
        .presentationCornerRadius(radioHoja)
        .presentationDragIndicator(diseno == .arcade ? .hidden : .visible)
    }

    @ViewBuilder
    private var cabeceraUnificada: some View {
        HStack(alignment: .center, spacing: 12) {
            if diseno == .retro {
                Text(titulo)
                    .textCase(.uppercase)
                    .font(.system(size: 13, weight: .black, design: .monospaced))
                    .foregroundStyle(retro.tinta)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(retro.lima, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .strokeBorder(retro.linea, lineWidth: 1.6)
                    }
                    .accessibilityAddTraits(.isHeader)
            } else {
                Text(titulo)
                    .textCase(diseno == .arcade || diseno == .ticket || diseno == .plano ? .uppercase : nil)
                    .font(fuenteTitulo)
                    .foregroundStyle(colorTextoTema)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
                    .accessibilityAddTraits(.isHeader)
            }
            Spacer(minLength: 8)
            if diseno == .arcade {
                let paleta = tema.paletaArcade
                Button(action: accionCerrar) {
                    GlifoTerminal(sistema: "checkmark", tamano: 18)
                        .foregroundStyle(paleta.sobre(.cian))
                        .frame(width: 40, height: 40)
                        .marcoArcade(
                            paleta,
                            fondo: paleta.tinta(.cian),
                            borde: paleta.sombra,
                            paso: 3.5,
                            sombra: CGSize(width: 0, height: 2)
                        )
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PulsacionPlana())
                .accessibilityLabel("Listo")
                .accessibilityIdentifier("fuente-selector-cerrar")
            } else {
                BotonCerrarNuevaSesion(
                    diseno: diseno,
                    colorIcono: colorBotonCerrarTema,
                    fondoRetro: retro.lima,
                    colorPlano: tema.paletaPlano.cian,
                    icono: "checkmark",
                    etiquetaAccesibilidad: "Listo",
                    accion: accionCerrar
                )
                .accessibilityIdentifier("fuente-selector-cerrar")
            }
        }
        .frame(minHeight: 44)
    }

    @ViewBuilder
    private var listaTematica: some View {
        let usaInsetPlano = diseno == .plano
        let usaInsetFila = diseno == .arcade || diseno == .ticket
        let desplazamiento = ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(Array(opciones.enumerated()), id: \.element.id) { idx, opcion in
                    let activa = seleccion == opcion
                    let esPrimera = idx == 0
                    let esUltima = idx == opciones.count - 1
                    let padH: CGFloat = usaInsetPlano && activa ? 8 : (usaInsetFila && activa ? 12 : 16)
                    Button {
                        seleccion = opcion
                        accionCerrar()
                    } label: {
                        HStack(spacing: 10) {
                            Text(LocalizedStringKey(opcion.nombre))
                                .font(opcion.fontLista(tamano: 15, pesoPredeterminado: pesoPredeterminado))
                                .foregroundStyle(activa && diseno == .retro ? retro.tinta : (activa && diseno == .plumon ? plumon.azul : colorTextoTema))
                                .lineLimit(1)
                                .minimumScaleFactor(0.78)
                            Spacer(minLength: 6)
                            Text(ejemplo)
                                .font(fuenteMuestra(opcion))
                                .monospacedDigit()
                                .foregroundStyle(activa && diseno == .retro ? retro.tinta.opacity(0.84) : (activa && diseno == .plumon ? plumon.azul : colorSecundarioTema))
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                            if activa {
                                if diseno == .plumon {
                                    PlumonCheckForma(semilla: 890 &+ idx * 13, grosor: 2.5)
                                        .fill(plumon.verde)
                                        .frame(width: 16, height: 16)
                                } else {
                                    GlifoTerminal(sistema: "checkmark", tamano: 15)
                                        .foregroundStyle(colorCheckTema)
                                }
                            }
                        }
                        .padding(.horizontal, padH)
                        .padding(.top, usaInsetFila && esPrimera && activa ? 9 : (usaInsetPlano && activa ? 11 : 13))
                        .padding(.bottom, usaInsetFila && esUltima && activa ? 9 : (usaInsetPlano && activa ? 11 : 13))
                        .frame(maxWidth: .infinity, minHeight: usaInsetPlano && activa ? 45 : 49, alignment: .leading)
                        .background {
                            if activa {
                                if usaInsetPlano {
                                    ChaflanPlano(corte: 6).fill(fondoFilaActiva)
                                } else if diseno == .arcade {
                                    HStack(spacing: 0) {
                                        tema.paletaArcade.tinta(.cian).frame(width: 3)
                                        fondoFilaActiva
                                    }
                                } else {
                                    fondoFilaActiva
                                }
                            }
                        }
                        .padding(.horizontal, usaInsetPlano && activa ? 8 : (usaInsetFila && activa ? 4 : 0))
                        .padding(.vertical, usaInsetPlano && activa ? 2 : 0)
                        .padding(.top, usaInsetFila && esPrimera && activa ? 4 : 0)
                        .padding(.bottom, usaInsetFila && esUltima && activa ? 4 : 0)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel(LocalizedStringKey(opcion.nombre))
                    .accessibilityValue(activa ? "Seleccionado" : "")
                    .accessibilityAddTraits(activa ? .isSelected : [])
                    .accessibilityIdentifier("\(identificador)-\(opcion.id)")
                    if !esUltima {
                        divisorLista(semilla: 910 &+ idx * 17)
                    }
                }
            }
        }
        .scrollIndicators(.hidden)
        .frame(maxHeight: diseno == .arcade ? 413 : 446)

        switch diseno {
        case .clasico:
            let forma = RoundedRectangle(cornerRadius: 16, style: .continuous)
            desplazamiento
                .background(tema.superficie, in: forma)
                .clipShape(forma)
        case .retro:
            let forma = RoundedRectangle(cornerRadius: 14, style: .continuous)
            desplazamiento
                .clipShape(forma)
                .cajaRetro(retro.papel, radio: 14, desplazamiento: 3, grosor: 1.7)
                .padding(.trailing, 3)
                .padding(.bottom, 3)
        case .horizonte:
            let forma = RoundedRectangle(cornerRadius: 18, style: .continuous)
            desplazamiento
                .background(horizonte.superficieSolida.opacity(horizonte.oscura ? 0.88 : 0.92), in: forma)
                .clipShape(forma)
                .overlay { forma.strokeBorder(horizonte.borde, lineWidth: 1).allowsHitTesting(false) }
        case .plumon:
            let forma = RoundedRectangle(cornerRadius: 18, style: .continuous)
            desplazamiento
                .padding(.vertical, 2)
                .background(plumon.superficie, in: forma)
                .clipShape(forma)
                .marcoCronometroPlumon(color: plumon.tinta, grosor: 2.8, radio: 18)
        case .diario:
            let forma = RoundedRectangle(cornerRadius: 8, style: .continuous)
            desplazamiento
                .clipShape(forma)
                .panelDiarioOArcade(tema)
        case .arcade:
            desplazamiento
                .padding(.vertical, 5)
                .panelDiarioOArcade(tema)
        case .ticket, .plano:
            desplazamiento.panelDiarioOArcade(tema)
        case .terminal:
            desplazamiento
        }
    }

    @ViewBuilder
    private func divisorLista(semilla: Int) -> some View {
        switch diseno {
        case .ticket:
            PerforacionTicket(color: tema.paletaTicket.borde.opacity(0.65))
                .frame(height: 1)
                .padding(.horizontal, 14)
        case .arcade:
            DivisorPelletsArcade(color: tema.paletaArcade.borde.opacity(tema.paletaArcade.oscura ? 0.78 : 0.55))
                .padding(.horizontal, 10)
        case .plano:
            ReglaPlano(borde: tema.paletaPlano.bordeSuave, acento: tema.paletaPlano.borde)
                .frame(height: 8)
                .padding(.horizontal, 14)
        case .plumon:
            PlumonDivisorTrazo(semilla: semilla, grosor: 1.8, corto: false)
                .padding(.horizontal, 14)
        case .diario:
            tema.paletaDiario.regla.frame(height: 1)
        case .retro:
            retro.linea.opacity(0.22).frame(height: 1)
        case .horizonte:
            horizonte.borde.frame(height: 1)
        case .terminal:
            tema.paletaTerminal.divisor.frame(height: 1)
        case .clasico:
            tema.linea.opacity(0.45).frame(height: 0.7)
        }
    }

    // MARK: - Terminal

    private var contenidoTerminal: some View {
        let paleta = tema.paletaTerminal
        return VStack(spacing: 0) {
            TiradorTerminal(fondo: paleta.fondo)
            VStack(spacing: 12) {
                HStack(alignment: .center, spacing: 12) {
                    Text(titulo)
                        .font(TerminalFuente.negrita.font(19))
                        .foregroundStyle(paleta.texto)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .accessibilityAddTraits(.isHeader)
                    Spacer(minLength: 8)
                    BotonCerrarNuevaSesion(
                        diseno: .terminal,
                        colorIcono: paleta.azul,
                        icono: "checkmark",
                        etiquetaAccesibilidad: "Listo",
                        accion: cerrarTerminal
                    )
                    .accessibilityIdentifier("fuente-selector-cerrar")
                }
                .frame(minHeight: 44)
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(Array(opciones.enumerated()), id: \.element.id) { idx, opcion in
                            let activa = seleccion == opcion
                            Button {
                                seleccion = opcion
                                cerrarTerminal()
                            } label: {
                                HStack(spacing: 10) {
                                    Text(opcion.nombreTerminal)
                                        .font(opcion.fuenteTerminal(tamano: 15, pesoPredeterminado: pesoPredeterminado))
                                        .lineLimit(1)
                                    Spacer(minLength: 0)
                                    Text(ejemplo)
                                        .font(fuenteMuestra(opcion, terminal: true))
                                        .monospacedDigit()
                                        .foregroundStyle(paleta.secundario)
                                        .lineLimit(1)
                                    if activa {
                                        GlifoTerminal(sistema: "checkmark", tamano: 15)
                                            .foregroundStyle(paleta.azul)
                                    }
                                }
                                .padding(.horizontal, 16)
                                .padding(.vertical, 13)
                                .frame(minHeight: 49)
                                .background(activa ? paleta.elevada : paleta.superficie)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(activa ? .isSelected : [])
                            .accessibilityIdentifier("\(identificador)-\(opcion.id)")
                            if idx < opciones.count - 1 {
                                paleta.divisor.frame(height: 1)
                            }
                        }
                    }
                }
                .scrollIndicators(.hidden)
                .frame(maxHeight: 446)
                .panelTerminal(paleta)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 22)
        }
        .foregroundStyle(paleta.texto)
        .fondoHojaTerminal(tema, altura: 548)
    }

    // MARK: - Colores y tipografía por tema

    @ViewBuilder
    private var fondoHoja: some View {
        switch diseno {
        case .horizonte:
            HorizonteFondoPintura(paleta: horizonte, opacidadTextura: horizonte.oscura ? 0.24 : 0.34, ignorarAreasSeguras: true)
        case .retro:
            retro.fondo
        case .plumon:
            plumon.fondo
        case .terminal:
            tema.paletaTerminal.fondo
        case .diario:
            tema.paletaDiario.fondo
        case .arcade:
            tema.paletaArcade.fondo
        case .ticket:
            tema.paletaTicket.fondo
        case .plano:
            tema.paletaPlano.fondo
        case .clasico:
            tema.fondo
        }
    }

    private func fuenteMuestra(_ opcion: Fuente, terminal: Bool = false) -> Font {
        if identificador == "fuente-timer", opcion.esPredeterminado {
            return switch diseno {
            case .clasico: .system(size: 19, weight: .bold)
            case .retro: .system(size: 19, weight: .black, design: .monospaced)
            case .horizonte: .system(size: 19, weight: .semibold, design: .serif)
            case .plumon: .system(size: 19.5, weight: .heavy, design: .rounded)
            case .terminal: TerminalFuente.negrita.font(19)
            case .diario: .system(size: 19.5, weight: .bold, design: .serif)
            case .arcade: FuenteArcade.pixel(15)
            case .ticket: FuenteTicket.titulo(22)
            case .plano: FuentePlano.titulo(20)
            }
        }
        let tamano: CGFloat = identificador == "fuente-timer" ? 19 : 14
        return terminal
            ? opcion.fuenteTerminal(tamano: tamano, pesoPredeterminado: pesoPredeterminado)
            : opcion.fontLista(tamano: tamano, pesoPredeterminado: pesoPredeterminado)
    }

    private var colorTextoTema: Color {
        switch diseno {
        case .retro: retro.texto
        case .horizonte: horizonte.texto
        case .plumon: plumon.tinta
        case .terminal: tema.paletaTerminal.texto
        case .diario: tema.paletaDiario.texto
        case .arcade: tema.paletaArcade.texto
        case .ticket: tema.paletaTicket.texto
        case .plano: tema.paletaPlano.texto
        case .clasico: tema.texto
        }
    }

    private var colorSecundarioTema: Color {
        switch diseno {
        case .clasico: tema.texto.opacity(0.62)
        case .retro: retro.secundario
        case .horizonte: horizonte.secundario
        case .plumon: plumon.secundario
        case .terminal: tema.paletaTerminal.secundario
        case .diario: tema.paletaDiario.secundario
        case .arcade: tema.paletaArcade.secundario
        case .ticket: tema.paletaTicket.secundario
        case .plano: tema.paletaPlano.secundario
        }
    }

    private var colorBotonCerrarTema: Color {
        switch diseno {
        case .retro: retro.tinta
        case .horizonte: horizonte.acento
        case .plumon: plumon.azul
        case .terminal: tema.paletaTerminal.azul
        case .diario: tema.paletaDiario.acento(.cobalto)
        case .arcade: tema.paletaArcade.tinta(.cian)
        case .ticket: tema.paletaTicket.tinta(.indigo)
        case .plano: tema.paletaPlano.cian
        case .clasico: tema.acento
        }
    }

    private var colorCheckTema: Color {
        switch diseno {
        case .retro: retro.tinta
        case .horizonte: horizonte.acento
        case .plumon: plumon.verde
        case .terminal: tema.paletaTerminal.azul
        case .diario: tema.paletaDiario.acento(.cobalto)
        case .arcade: tema.paletaArcade.tinta(.cian)
        case .ticket: tema.paletaTicket.tinta(.indigo)
        case .plano: tema.paletaPlano.cian
        case .clasico: tema.acento
        }
    }

    private var fondoFilaActiva: Color {
        switch diseno {
        case .retro: retro.lima
        case .horizonte: horizonte.acento.opacity(horizonte.oscura ? 0.16 : 0.11)
        case .plumon: plumon.azul.opacity(plumon.oscura ? 0.16 : 0.10)
        case .terminal: tema.paletaTerminal.elevada
        case .diario: tema.paletaDiario.suave(.cobalto)
        case .arcade: tema.paletaArcade.tinta(.cian).opacity(tema.paletaArcade.oscura ? 0.24 : 0.16)
        case .ticket: tema.paletaTicket.suave(.indigo)
        case .plano: tema.paletaPlano.suave(tema.paletaPlano.cian)
        case .clasico: tema.texto.opacity(tema.colorScheme == .dark ? 0.08 : 0.05)
        }
    }

    private var fuenteTitulo: Font {
        switch diseno {
        case .clasico: .system(size: 20, weight: .bold)
        case .retro: .system(size: 13, weight: .black, design: .monospaced)
        case .horizonte: .system(size: 21, weight: .bold, design: .serif)
        case .plumon: .system(size: 21, weight: .bold, design: .rounded)
        case .terminal: TerminalFuente.negrita.font(19)
        case .diario: FuenteDiario.negrita.font(21)
        case .arcade: FuenteArcade.pixel(15)
        case .ticket: FuenteTicket.titulo(23)
        case .plano: FuentePlano.titulo(21)
        }
    }
}
