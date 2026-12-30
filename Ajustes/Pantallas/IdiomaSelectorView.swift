import SwiftUI

struct IdiomaSelectorView: View {
    var diseno: DisenoApp = .clasico
    @AppStorage(IdiomaAjuste.clave) private var idiomaElegido: IdiomaAjuste = .sistema
    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var retro
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon
    @Environment(\.dismiss) private var cerrar
    @Environment(\.cerrarHojaTerminal) private var cerrarTerminal
    @Environment(\.dynamicTypeSize) private var tipoDinamico

    private let idiomas = IdiomaAjuste.ordenSelector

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
        case .clasico: 472
        case .retro: 492
        case .horizonte: 478
        case .plumon: 486
        case .terminal: 478
        case .diario: 482
        case .arcade: 478
        case .ticket: 486
        case .plano: 482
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
        case .clasico: 24
        case .retro: 26
        case .horizonte: 26
        case .plumon: 24
        case .terminal: 2
        case .diario: 10
        case .arcade: 0
        case .ticket: 24
        case .plano: 24
        }
    }

    private var contenidoTematico: some View {
        VStack(spacing: 0) {
            if diseno == .arcade {
                TiradorArcade(fondo: tema.paletaArcade.fondo)
            } else if diseno == .diario {
                tema.paletaDiario.regla
                    .frame(height: 0.9)
                    .padding(.horizontal, 20)
                    .padding(.top, 18)
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    cabeceraUnificada
                        .padding(.top, paddingSuperiorCabecera)
                    listaTematica
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 22)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.hidden)
        }
        .foregroundStyle(colorTextoTema)
        .background { fondoHoja }
        .presentationBackground { fondoHoja }
        .presentationDetents([alturaHoja])
        .presentationCornerRadius(radioHoja)
        .presentationDragIndicator(diseno == .arcade ? .hidden : .visible)
    }

    @ViewBuilder
    private var cabeceraUnificada: some View {
        HStack(alignment: .center, spacing: 12) {
            if diseno == .retro {
                Text("Idioma")
                    .textCase(.uppercase)
                    .font(.system(size: 13, weight: .black, design: .monospaced))
                    .foregroundStyle(retro.tinta)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(retro.lima, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .strokeBorder(retro.linea, lineWidth: 1.6)
                    }
                    .accessibilityAddTraits(.isHeader)
            } else {
                Text("Idioma")
                    .textCase(diseno == .arcade || diseno == .ticket || diseno == .plano ? .uppercase : nil)
                    .font(fuenteTitulo)
                    .foregroundStyle(colorTextoTema)
                    .accessibilityAddTraits(.isHeader)
            }
            Spacer(minLength: 8)
            BotonCerrarNuevaSesion(
                diseno: diseno,
                colorIcono: colorBotonListoTema,
                fondoRetro: retro.lima,
                colorPlano: tema.paletaPlano.cian,
                icono: "checkmark",
                etiquetaAccesibilidad: "Listo",
                accion: accionCerrar
            )
            .accessibilityIdentifier("idioma-selector-listo")
        }
        .frame(minHeight: 44)
    }

    @ViewBuilder
    private var listaTematica: some View {
        let usaInsetPlano = diseno == .plano
        let usaInsetFila = diseno == .arcade || diseno == .ticket
        let filas = VStack(spacing: 0) {
            ForEach(Array(idiomas.enumerated()), id: \.element.id) { idx, idioma in
                let elegido = idiomaElegido == idioma
                let esPrimera = idx == 0
                let esUltima = idx == idiomas.count - 1
                let padH: CGFloat = usaInsetPlano && elegido ? 8 : (usaInsetFila && elegido ? 12 : 16)
                Button {
                    idiomaElegido = idioma
                } label: {
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(idioma.nombre)
                                .font(fuenteFila(activo: elegido))
                                .foregroundStyle(elegido && diseno == .retro ? retro.tinta : (elegido && diseno == .plumon ? plumon.azul : colorTextoTema))
                            if idioma == .sistema {
                                Text("Usa el idioma del dispositivo")
                                    .font(fuenteDetalle)
                                    .foregroundStyle(elegido && diseno == .retro ? retro.tinta.opacity(0.76) : colorSecundarioTema)
                            }
                        }
                        Spacer(minLength: 8)
                        if elegido {
                            if diseno == .plumon {
                                PlumonCheckForma(semilla: 865 &+ idx * 13, grosor: 2.7)
                                    .fill(plumon.verde)
                                    .frame(width: 16, height: 16)
                            } else {
                                GlifoTerminal(sistema: "checkmark", tamano: 15)
                                    .foregroundStyle(colorCheckTema)
                            }
                        }
                    }
                    .padding(.horizontal, padH)
                    .padding(.top, idioma == .sistema ? (usaInsetFila && esPrimera && elegido ? 8 : (usaInsetPlano && elegido ? 10 : 12)) : (usaInsetPlano && elegido ? 11 : 13))
                    .padding(.bottom, idioma == .sistema ? (usaInsetPlano && elegido ? 10 : 12) : (usaInsetFila && esUltima && elegido ? 9 : (usaInsetPlano && elegido ? 11 : 13)))
                    .frame(maxWidth: .infinity, minHeight: idioma == .sistema ? (usaInsetPlano && elegido ? 60 : 64) : (usaInsetPlano && elegido ? 45 : 49), alignment: .leading)
                    .background {
                        if elegido {
                            if usaInsetPlano {
                                ChaflanPlano(corte: 6).fill(fondoFilaActiva)
                            } else {
                                fondoFilaActiva
                            }
                        }
                    }
                    .padding(.horizontal, usaInsetPlano && elegido ? 8 : (usaInsetFila && elegido ? 4 : 0))
                    .padding(.vertical, usaInsetPlano && elegido ? 2 : 0)
                    .padding(.top, usaInsetFila && esPrimera && elegido ? 4 : 0)
                    .padding(.bottom, usaInsetFila && esUltima && elegido ? 4 : 0)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(elegido ? .isSelected : [])
                if !esUltima {
                    divisorLista(semilla: 890 &+ idx * 17)
                }
            }
        }

        switch diseno {
        case .clasico:
            let forma = RoundedRectangle(cornerRadius: 16, style: .continuous)
            filas
                .background(tema.superficie, in: forma)
                .clipShape(forma)
        case .retro:
            let forma = RoundedRectangle(cornerRadius: 14, style: .continuous)
            filas
                .clipShape(forma)
                .cajaRetro(retro.papel, radio: 14, desplazamiento: 3, grosor: 1.7)
                .padding(.trailing, 3)
                .padding(.bottom, 3)
        case .horizonte:
            let forma = RoundedRectangle(cornerRadius: 18, style: .continuous)
            filas
                .background(horizonte.superficieSolida.opacity(horizonte.oscura ? 0.88 : 0.92), in: forma)
                .clipShape(forma)
                .overlay { forma.strokeBorder(horizonte.borde, lineWidth: 1).allowsHitTesting(false) }
        case .plumon:
            let forma = RoundedRectangle(cornerRadius: 18, style: .continuous)
            filas
                .padding(.vertical, 2)
                .background(plumon.superficie, in: forma)
                .clipShape(forma)
                .marcoCronometroPlumon(color: plumon.tinta, grosor: 2.8, radio: 18)
        case .diario:
            let forma = RoundedRectangle(cornerRadius: 8, style: .continuous)
            filas
                .clipShape(forma)
                .panelDiarioOArcade(tema)
        case .arcade, .ticket, .plano:
            filas.panelDiarioOArcade(tema)
        case .terminal:
            filas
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
            DivisorPelletsArcade(color: tema.paletaArcade.borde.opacity(0.5))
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
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .center, spacing: 12) {
                        Text("Idioma")
                            .font(TerminalFuente.negrita.font(19))
                            .foregroundStyle(paleta.texto)
                            .accessibilityAddTraits(.isHeader)
                        Spacer(minLength: 8)
                        BotonCerrarNuevaSesion(
                            diseno: .terminal,
                            colorIcono: paleta.azul,
                            icono: "checkmark",
                            etiquetaAccesibilidad: "Listo",
                            accion: cerrarTerminal
                        )
                        .accessibilityIdentifier("idioma-selector-listo")
                    }
                    .frame(minHeight: 44)
                    VStack(spacing: 0) {
                        ForEach(Array(idiomas.enumerated()), id: \.element.id) { idx, idioma in
                            let elegido = idiomaElegido == idioma
                            Button {
                                idiomaElegido = idioma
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
                                        GlifoTerminal(sistema: "checkmark", tamano: 15)
                                            .foregroundStyle(paleta.azul)
                                    }
                                }
                                .padding(.horizontal, 16)
                                .padding(.vertical, idioma == .sistema ? 12 : 13)
                                .frame(minHeight: idioma == .sistema ? 64 : 49)
                                .background(elegido ? paleta.elevada : paleta.superficie)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(elegido ? .isSelected : [])
                            if idx < idiomas.count - 1 {
                                paleta.divisor.frame(height: 1)
                            }
                        }
                    }
                    .panelTerminal(paleta)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 22)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.hidden)
        }
        .foregroundStyle(paleta.texto)
        .fondoHojaTerminal(tema, altura: 472)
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

    private var colorBotonListoTema: Color {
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
        case .arcade: tema.paletaArcade.suave(.cian)
        case .ticket: tema.paletaTicket.suave(.indigo)
        case .plano: tema.paletaPlano.suave(tema.paletaPlano.cian)
        case .clasico: tema.texto.opacity(tema.colorScheme == .dark ? 0.08 : 0.05)
        }
    }

    private var fuenteTitulo: Font {
        switch diseno {
        case .clasico: .system(size: 20, weight: .bold)
        case .retro: .system(size: 13, weight: .black, design: .monospaced)
        case .horizonte: .system(size: 22, weight: .bold, design: .serif)
        case .plumon: .system(size: 22, weight: .bold, design: .rounded)
        case .terminal: TerminalFuente.negrita.font(19)
        case .diario: FuenteDiario.negrita.font(22)
        case .arcade: FuenteArcade.pixel(17)
        case .ticket: FuenteTicket.titulo(24)
        case .plano: FuentePlano.titulo(22)
        }
    }

    private func fuenteFila(activo: Bool) -> Font {
        switch diseno {
        case .retro: .system(size: 15, weight: activo ? .black : .bold, design: .monospaced)
        case .plumon: .system(size: 15, weight: activo ? .bold : .semibold, design: .rounded)
        case .terminal: TerminalFuente.seminegrita.font(15)
        case .ticket: FuenteTicket.titulo(16)
        case .plano: FuentePlano.titulo(15)
        default: .system(size: 15, weight: activo ? .bold : .semibold)
        }
    }

    private var fuenteDetalle: Font {
        switch diseno {
        case .terminal: TerminalFuente.media.font(12)
        case .retro: .system(size: 12, weight: .bold, design: .monospaced)
        case .plano: FuentePlano.cuerpo(12)
        default: .system(size: 12)
        }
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
                .accessibilityIdentifier("idioma-selector-listo")
        }
        .frame(minHeight: 48)
    }
}

#Preview {
    Text("Vista previa")
        .sheet(isPresented: .constant(true)) {
            IdiomaSelectorView(diseno: .clasico)
        }
}
