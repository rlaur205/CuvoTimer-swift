import SwiftUI
import UniformTypeIdentifiers

struct ExportarTiemposView: View {
    @ScaledMetric(relativeTo: .footnote) private var textoPlumon: CGFloat = 14.95
    @ObservedObject var vm: RubikViewModel
    var diseno: DisenoApp = .clasico
    @Environment(\.dismiss) private var cerrar
    @Environment(\.cerrarHojaTerminal) private var cerrarTerminal
    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var retro
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon
    @State private var mostrarExportador = false
    @State private var documento: DocumentoExportacion?
    @State private var formatoElegido = FormatoExportacion.cuvoTimer
    @State private var error: LocalizedStringKey?
    @State private var confirmacion: LocalizedStringKey?

    private var totalTiempos: Int {
        vm.tiemposPrincipal.reduce(0) { $0 + $1.tiempos.count }
    }

    private var tiemposOmitidosTwisty: Int {
        ExportadorTiempos.cantidadOmitidaTwistyTimer(en: vm.tiemposPrincipal)
    }

    private var tieneMensajeInferior: Bool {
        totalTiempos == 0 || tiemposOmitidosTwisty > 0 || error != nil || confirmacion != nil
    }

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
        let destino = destino(para: formatoElegido)
        Group {
            if diseno == .terminal {
                contenidoTerminal
            } else {
                contenidoTematico
            }
        }
        .fileExporter(
            isPresented: $mostrarExportador,
            document: documento,
            contentType: destino.tipo,
            defaultFilename: destino.nombre
        ) { resultado in
            documento = nil
            switch resultado {
            case .success(let url):
                confirmacion = "Se guardó \(url.lastPathComponent)"
            case .failure(let fallo):
                error = "No se pudo guardar el archivo. \(fallo.localizedDescription)"
            }
        }
    }

    // MARK: - Hoja unificada para los 8 temas no-Terminal

    private var alturaHoja: PresentationDetent {
        if tipoDinamico.isAccessibilitySize {
            return .large
        }
        let base: CGFloat = switch diseno {
        case .clasico: 315
        case .retro: 347
        case .horizonte: 317
        case .plumon: 330
        case .terminal: 316
        case .diario: 332
        case .arcade: 316
        case .ticket: 318
        case .plano: 315
        }
        return tieneMensajeInferior ? .height(base + 54) : .height(base)
    }

    @Environment(\.dynamicTypeSize) private var tipoDinamico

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
        case .clasico: 27
        case .retro: 28
        case .horizonte: 28
        case .plumon: 27
        case .terminal: 2
        case .diario: 10
        case .arcade: 0
        case .ticket: 27
        case .plano: 26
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
                VStack(alignment: .leading, spacing: 14) {
                    cabeceraUnificada
                        .padding(.top, paddingSuperiorCabecera)

                    listaFormatosTematica

                    mensajesInferiores
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 18)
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

    private var cabeceraUnificada: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                Text("Exportar tiempos")
                    .font(fuenteTitulo)
                    .textCase(diseno == .arcade ? .uppercase : nil)
                    .foregroundStyle(colorTextoTema)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 8)
                BotonCerrarNuevaSesion(
                    diseno: diseno,
                    colorIcono: diseno == .retro ? retro.tinta : colorErrorTema,
                    fondoRetro: retro.coral,
                    colorPlano: tema.paletaPlano.coral,
                    accion: accionCerrar
                )
            }
            if diseno == .diario {
                tema.paletaDiario.regla.frame(height: 1)
            }
        }
    }

    @ViewBuilder
    private var listaFormatosTematica: some View {
        if diseno == .retro {
            VStack(spacing: 10) {
                filaRetro(.cuvoTimer, titulo: "CuvoTimer", detalle: "JSON", fondo: retro.papel, tinta: retro.texto, secundario: retro.secundario, conLogo: true)
                    .disabled(totalTiempos == 0)
                filaRetro(.csTimer, titulo: "csTimer", detalle: "JSON (.txt)", fondo: retro.amarillo, tinta: retro.tinta, secundario: retro.tinta.opacity(0.68))
                    .disabled(totalTiempos == 0)
                filaRetro(.csv, titulo: "Hoja de cálculo", detalle: "CSV", fondo: retro.lavanda, tinta: retro.tinta, secundario: retro.tinta.opacity(0.68))
                    .disabled(totalTiempos == 0)
                filaRetro(.twistyTimer, titulo: "Twisty Timer", detalle: "CSV (.txt)", fondo: retro.menta, tinta: retro.tinta, secundario: retro.tinta.opacity(0.68))
                    .disabled(tiemposOmitidosTwisty == totalTiempos)
            }
        } else {
            let lista = VStack(spacing: 0) {
                filaFormato(.cuvoTimer, titulo: "CuvoTimer", detalle: "JSON", conLogo: true)
                    .disabled(totalTiempos == 0)
                divisorLista(semilla: 43)
                filaFormato(.csTimer, titulo: "csTimer", detalle: "JSON (.txt)")
                    .disabled(totalTiempos == 0)
                divisorLista(semilla: 44)
                filaFormato(.csv, titulo: "Hoja de cálculo", detalle: "CSV")
                    .disabled(totalTiempos == 0)
                divisorLista(semilla: 45)
                filaFormato(.twistyTimer, titulo: "Twisty Timer", detalle: "CSV (.txt)")
                    .disabled(tiemposOmitidosTwisty == totalTiempos)
            }
            switch diseno {
            case .clasico:
                lista
                    .background(tema.superficie, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            case .horizonte:
                let forma = RoundedRectangle(cornerRadius: 18, style: .continuous)
                lista
                    .background(horizonte.superficieSolida.opacity(horizonte.oscura ? 0.88 : 0.9), in: forma)
                    .overlay { forma.strokeBorder(horizonte.borde, lineWidth: 1) }
            case .plumon:
                lista
                    .padding(.vertical, 4)
                    .background(plumon.superficie, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .marcoCronometroPlumon(color: plumon.tinta, grosor: 2.8, radio: 18)
            case .diario, .arcade, .ticket, .plano:
                lista.panelDiarioOArcade(tema)
            case .retro, .terminal:
                lista
            }
        }
    }

    private func filaRetro(
        _ formato: FormatoExportacion,
        titulo: LocalizedStringKey,
        detalle: String,
        fondo: Color,
        tinta: Color,
        secundario: Color,
        conLogo: Bool = false
    ) -> some View {
        Button {
            exportar(formato)
        } label: {
            HStack(spacing: 10) {
                if conLogo {
                    LogoCuvoTimerView(tamano: 26, esquina: 6, borde: retro.linea)
                }
                Text(titulo)
                    .font(.system(size: 15, weight: .black, design: .monospaced))
                    .foregroundStyle(tinta)
                Spacer(minLength: 8)
                Text(verbatim: detalle)
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .foregroundStyle(secundario)
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(tinta)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 14)
            .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(PulsacionPlana())
        .cajaRetro(fondo, radio: 14, desplazamiento: 2.5, grosor: 1.7)
        .opacity(estaHabilitado(formato) ? 1 : 0.48)
    }

    private func filaFormato(
        _ formato: FormatoExportacion,
        titulo: LocalizedStringKey,
        detalle: String,
        conLogo: Bool = false
    ) -> some View {
        Button {
            exportar(formato)
        } label: {
            HStack(spacing: 10) {
                if conLogo {
                    LogoCuvoTimerView(
                        tamano: 26,
                        esquina: esquinaLogoTema,
                        borde: bordeLogoTema
                    )
                }
                Text(titulo)
                    .font(fuenteFila(15, peso: .semibold))
                    .foregroundStyle(colorTextoTema)
                Spacer(minLength: 8)
                Text(verbatim: detalle)
                    .font(fuenteDetalle)
                    .foregroundStyle(colorSecundarioTema)
                GlifoTerminal(sistema: "square.and.arrow.up", tamano: 17)
                    .foregroundStyle(colorIconoTema)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, diseno == .plumon ? 19 : 16)
            .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
            .contentShape(Rectangle())
            .opacity(estaHabilitado(formato) ? 1 : 0.45)
        }
        .buttonStyle(.plain)
    }

    private func estaHabilitado(_ formato: FormatoExportacion) -> Bool {
        formato == .twistyTimer ? tiemposOmitidosTwisty < totalTiempos : totalTiempos > 0
    }

    @ViewBuilder
    private func divisorLista(semilla: Int) -> some View {
        switch diseno {
        case .ticket:
            PerforacionTicket(color: tema.paletaTicket.borde.opacity(0.65))
                .frame(height: 1)
                .padding(.horizontal, 14)
        case .plumon:
            DivisorPlumonImportar(color: plumon.tinta.opacity(0.35), semilla: semilla)
                .frame(height: 3)
                .padding(.horizontal, 14)
        case .clasico:
            colorDivisorTema.frame(height: 0.7).padding(.leading, 16)
        default:
            colorDivisorTema.frame(height: 1).padding(.horizontal, 14)
        }
    }

    @ViewBuilder
    private var mensajesInferiores: some View {
        let fuenteNota: Font = diseno == .plumon ? .system(size: textoPlumon) : (diseno == .terminal ? TerminalFuente.media.font(12) : .footnote)
        if totalTiempos == 0 {
            Text("No hay tiempos para exportar.")
                .font(fuenteNota)
                .foregroundStyle(colorSecundarioTema)
                .padding(.horizontal, 4)
        } else if tiemposOmitidosTwisty > 0 {
            Text("Twisty Timer omite \(tiemposOmitidosTwisty.formatted()) tiempos de puzzles incompatibles.")
                .font(fuenteNota)
                .foregroundStyle(colorSecundarioTema)
                .padding(.horizontal, 4)
        }
        if let error {
            Text(error)
                .font(fuenteNota)
                .foregroundStyle(colorErrorTema)
                .padding(.horizontal, 4)
        }
        if let confirmacion {
            Text(confirmacion)
                .font(fuenteNota)
                .foregroundStyle(colorSecundarioTema)
                .padding(.horizontal, 4)
        }
    }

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

    // MARK: - Terminal

    private var contenidoTerminal: some View {
        let paleta = tema.paletaTerminal
        return VStack(spacing: 0) {
            TiradorTerminal(fondo: paleta.fondo)
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 12) {
                        Text("Exportar tiempos")
                            .font(TerminalFuente.negrita.font(20))
                            .foregroundStyle(paleta.texto)
                            .accessibilityAddTraits(.isHeader)
                        Spacer(minLength: 8)
                        BotonCerrarNuevaSesion(
                            diseno: .terminal,
                            colorIcono: paleta.rojo,
                            accion: cerrarTerminal
                        )
                    }

                    VStack(spacing: 0) {
                        FilaArchivoTerminal(titulo: "CuvoTimer", icono: "square.and.arrow.up", detalle: "JSON", conLogo: true) { exportar(.cuvoTimer) }
                            .disabled(totalTiempos == 0)
                        paleta.divisor.frame(height: 1)
                        FilaArchivoTerminal(titulo: "csTimer", icono: "square.and.arrow.up", detalle: "JSON (.txt)") { exportar(.csTimer) }
                            .disabled(totalTiempos == 0)
                        paleta.divisor.frame(height: 1)
                        FilaArchivoTerminal(titulo: "Hoja de cálculo", icono: "square.and.arrow.up", detalle: "CSV") { exportar(.csv) }
                            .disabled(totalTiempos == 0)
                        paleta.divisor.frame(height: 1)
                        FilaArchivoTerminal(titulo: "Twisty Timer", icono: "square.and.arrow.up", detalle: "CSV (.txt)") { exportar(.twistyTimer) }
                            .disabled(tiemposOmitidosTwisty == totalTiempos)
                    }
                    .panelTerminal(paleta)

                    mensajesInferiores
                }
                .font(TerminalFuente.media.font(14))
                .padding(.horizontal, 18)
                .padding(.top, 2)
                .padding(.bottom, 22)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.hidden)
        }
        .foregroundStyle(paleta.texto)
        .fondoHojaTerminal(tema, altura: tieneMensajeInferior ? 370 : 316)
    }

    // MARK: - Colores y tipografía por tema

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
        case .clasico: tema.texto.opacity(0.6)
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

    private var colorIconoTema: Color {
        switch diseno {
        case .clasico: tema.acento
        case .retro: retro.texto
        case .horizonte: horizonte.acento
        case .plumon: plumon.azul
        case .terminal: tema.paletaTerminal.azul
        case .diario: tema.paletaDiario.acento(.bermellon)
        case .arcade: tema.paletaArcade.tinta(.amarillo)
        case .ticket: tema.paletaTicket.tinta(.coral)
        case .plano: tema.paletaPlano.cian
        }
    }

    private var colorDivisorTema: Color {
        switch diseno {
        case .clasico: tema.linea.opacity(0.45)
        case .retro: retro.linea.opacity(0.3)
        case .horizonte: horizonte.borde
        case .plumon: plumon.trazoSuave
        case .terminal: tema.paletaTerminal.divisor
        case .diario: tema.paletaDiario.regla
        case .arcade: tema.paletaArcade.borde.opacity(0.65)
        case .ticket: tema.paletaTicket.borde
        case .plano: tema.paletaPlano.borde
        }
    }

    private var colorErrorTema: Color {
        switch diseno {
        case .arcade: tema.paletaArcade.tinta(.rojo)
        case .terminal: tema.paletaTerminal.rojo
        case .diario: tema.paletaDiario.acento(.bermellon)
        case .ticket: tema.paletaTicket.tinta(.coral)
        case .plano: tema.paletaPlano.coral
        case .plumon: plumon.rojo
        case .horizonte: horizonte.oscura ? Color(red: 1.0, green: 0.553, blue: 0.631) : Color(red: 0.659, green: 0.114, blue: 0.227)
        case .retro: retro.coral
        case .clasico: tema.colorScheme == .dark ? Color(red: 1.0, green: 0.502, blue: 0.525) : Color(red: 0.706, green: 0.137, blue: 0.173)
        }
    }

    private var esquinaLogoTema: CGFloat {
        switch diseno {
        case .arcade, .terminal: 0
        case .plano: 3
        case .diario, .ticket: 6
        case .clasico, .retro, .horizonte, .plumon: 7
        }
    }

    private var bordeLogoTema: Color {
        switch diseno {
        case .retro: retro.linea
        case .plumon: plumon.tinta
        case .terminal: tema.paletaTerminal.borde
        case .arcade: tema.paletaArcade.borde
        case .ticket: tema.paletaTicket.borde
        case .plano: tema.paletaPlano.borde
        case .horizonte: horizonte.borde
        case .diario: tema.paletaDiario.regla
        case .clasico: tema.linea.opacity(0.6)
        }
    }

    private var fuenteTitulo: Font {
        switch diseno {
        case .clasico: .system(size: 22, weight: .bold)
        case .retro: .system(size: 24, weight: .black)
        case .horizonte: .system(size: 23, weight: .bold, design: .serif)
        case .plumon: .system(size: 23, weight: .bold, design: .rounded)
        case .terminal: TerminalFuente.negrita.font(20)
        case .diario: FuenteDiario.negrita.font(23)
        case .arcade: FuenteArcade.pixel(17)
        case .ticket: FuenteTicket.titulo(24)
        case .plano: FuentePlano.titulo(22)
        }
    }

    private func fuenteFila(_ tamano: CGFloat, peso: Font.Weight) -> Font {
        switch diseno {
        case .clasico: .system(size: tamano, weight: peso)
        case .retro: .system(size: tamano, weight: .black, design: .monospaced)
        case .horizonte: .system(size: tamano, weight: peso)
        case .plumon: .system(size: tamano, weight: peso, design: .rounded)
        case .terminal: TerminalFuente.media.font(14)
        case .diario: .system(size: tamano, weight: peso)
        case .arcade: .system(size: tamano, weight: .semibold)
        case .ticket: FuenteTicket.titulo(tamano + 1)
        case .plano: FuentePlano.titulo(tamano)
        }
    }

    private var fuenteDetalle: Font {
        switch diseno {
        case .terminal: TerminalFuente.media.font(12)
        case .retro: .system(size: 12, weight: .bold, design: .monospaced)
        case .plumon: .system(size: textoPlumon)
        default: .footnote
        }
    }

    private func exportar(_ formato: FormatoExportacion) {
        error = nil
        confirmacion = nil
        do {
            let datos = try ExportadorTiempos.generar(formato, sesiones: vm.tiemposPrincipal)
            formatoElegido = formato
            documento = DocumentoExportacion(datos: datos)
            mostrarExportador = true
        } catch {
            self.error = "No se pudo generar el archivo. \(error.localizedDescription)"
        }
    }

    private func destino(para formato: FormatoExportacion) -> (nombre: String, tipo: UTType) {
        switch formato {
        case .cuvoTimer: ("CuvoTimer-respaldo.json", .json)
        case .csTimer: ("CuvoTimer-csTimer.txt", .plainText)
        case .csv: ("CuvoTimer-tiempos.csv", .commaSeparatedText)
        case .twistyTimer: ("CuvoTimer-TwistyTimer.txt", .plainText)
        }
    }
}

private struct DocumentoExportacion: FileDocument {
    static var readableContentTypes: [UTType] { [.json, .commaSeparatedText, .plainText] }

    let datos: Data

    init(datos: Data) {
        self.datos = datos
    }

    init(configuration: ReadConfiguration) throws {
        guard let datos = configuration.file.regularFileContents else {
            throw CocoaError(.fileReadCorruptFile)
        }
        self.datos = datos
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: datos)
    }
}


struct LogoCuvoTimerView: View {
    var tamano: CGFloat = 26
    var esquina: CGFloat = 6
    var borde: Color = .clear
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Image(colorScheme == .dark ? "LogoCuvoTimerOscuro" : "LogoCuvoTimerClaro")
            .resizable()
            .scaledToFill()
            .frame(width: tamano, height: tamano)
            .clipShape(RoundedRectangle(cornerRadius: esquina, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: esquina, style: .continuous)
                    .strokeBorder(borde, lineWidth: borde == .clear ? 0 : 1)
            }
            .accessibilityHidden(true)
    }
}

struct FilaArchivoTerminal: View {
    let titulo: LocalizedStringKey
    let icono: String
    var detalle: String? = nil
    var conLogo = false
    let accion: () -> Void
    @Environment(\.temaApp) private var tema
    @Environment(\.isEnabled) private var habilitada

    var body: some View {
        Button(action: accion) {
            HStack(spacing: 10) {
                if conLogo {
                    LogoCuvoTimerView(tamano: 24, esquina: 0, borde: tema.paletaTerminal.borde)
                }
                Text(titulo)
                Spacer(minLength: 0)
                if let detalle {
                    Text(verbatim: detalle)
                        .font(TerminalFuente.media.font(12))
                        .foregroundStyle(tema.paletaTerminal.secundario)
                }
                GlifoTerminal(sistema: icono, tamano: 16)
                    .foregroundStyle(tema.acento)
            }
            .font(TerminalFuente.media.font(14))
            .padding(.horizontal, 14)
            .frame(minHeight: 51)
            .contentShape(Rectangle())
            .opacity(habilitada ? 1 : 0.45)
        }
        .buttonStyle(.plain)
    }
}
