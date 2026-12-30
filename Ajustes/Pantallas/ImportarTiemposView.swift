import SwiftUI
import UniformTypeIdentifiers

struct ImportarTiemposView: View {
    @ScaledMetric(relativeTo: .footnote) private var textoPlumon: CGFloat = 14.95
    @ScaledMetric(relativeTo: .subheadline) private var subtituloPlumon: CGFloat = 17.25
    @ObservedObject var vm: RubikViewModel
    var diseno: DisenoApp = .clasico
    @Environment(\.dismiss) private var cerrar
    @Environment(\.cerrarHojaTerminal) private var cerrarTerminal
    @Environment(\.dynamicTypeSize) private var tipoDinamico
    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var retro
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon
    @State private var mostrarArchivos = false
    @State private var fuente: FuenteImportacion = .cuvoTimer
    @State private var archivo: URL?
    @State private var importacion: ImportacionTiempos?
    @State private var leyendo = false
    @State private var guardando = false
    @State private var error: LocalizedStringResource?
    @State private var sesionesCreadas: Int?
    @State private var categoriaElegida = "3x3"
    @State private var alturaVistaPrevia: CGFloat = 560
    @State private var alturaEstado: CGFloat = 340

    private var sesionesAjustadas: [ImportacionTiempos.Sesion] {
        guard let importacion else { return [] }
        guard importacion.requiereCategoria else { return importacion.sesiones }
        return importacion.sesiones.enumerated().compactMap { indice, sesion in
            try? ImportacionTiempos.Sesion(
                fuente: .cubeTime,
                indice: indice + 1,
                nombre: sesion.nombre,
                categoria: categoriaElegida,
                tiempos: sesion.tiempos
            )
        }
    }

    private var sesionesNuevas: [ImportacionTiempos.Sesion] {
        let ids = Set(vm.tiemposPrincipal.map(\.id))
        return sesionesAjustadas.filter { !ids.contains($0.id) }
    }

    private var accionCerrar: () -> Void {
        diseno == .terminal ? cerrarTerminal : { cerrar() }
    }

    private var enSeleccionInicial: Bool {
        sesionesCreadas == nil && !guardando && !leyendo && importacion == nil
    }

    private var detalleFuente: (FuenteImportacion) -> String? {
        { opcion in
            switch opcion {
            case .cuvoTimer: "JSON"
            case .cubeTime: "JSON / CSV"
            case .csTimer, .twistyTimer: nil
            }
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

    var body: some View {
        Group {
            if diseno == .terminal {
                contenidoTerminal
            } else if importacion != nil && sesionesCreadas == nil && !guardando {
                contenidoVistaPrevia
            } else {
                contenidoTematico
            }
        }
        .fileImporter(
            isPresented: $mostrarArchivos,
            allowedContentTypes: fuente == .cuvoTimer
                ? [.json, .plainText]
                : (fuente == .cubeTime
                    ? [.json, .commaSeparatedText, .plainText]
                    : (fuente == .twistyTimer ? [.plainText, .commaSeparatedText] : [.plainText, .json]))
        ) { resultado in
            switch resultado {
            case .success(let url):
                error = nil
                importacion = nil
                categoriaElegida = "3x3"
                leyendo = true
                archivo = url
            case .failure(let fallo):
                error = "No se pudo abrir el archivo. \(fallo.localizedDescription)"
            }
        }
        .task(id: archivo) {
            guard let archivo else { return }
            await leer(archivo, desde: fuente)
        }
    }

    // MARK: - Hoja unificada para los 8 temas no-Terminal

    private var alturaHoja: PresentationDetent {
        if tipoDinamico.isAccessibilitySize {
            return .large
        }
        let extraCabecera: CGFloat = diseno == .arcade ? 24 : (diseno == .diario ? 19 : 0)
        let ajusteTema: CGFloat = switch diseno {
        case .clasico, .horizonte, .plumon, .plano: -4
        case .retro: -1
        case .diario, .arcade, .ticket: -2
        case .terminal: 0
        }
        if sesionesCreadas != nil || guardando || leyendo {
            let estimada = alturaEstado + extraCabecera + ajusteTema
            return estimada > 740 ? .large : .height(max(estimada, 220))
        }
        if importacion != nil {
            let estimada = alturaVistaPrevia + extraCabecera + ajusteTema
            return estimada > 740 ? .large : .height(max(estimada, 400))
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
        return error == nil ? .height(base) : .height(base + 54)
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

                    if let sesionesCreadas {
                        vistaCompletada(sesionesCreadas)
                    } else if guardando {
                        vistaCargando("Guardando sesiones…")
                    } else if leyendo {
                        vistaCargando("Leyendo respaldo…")
                    } else {
                        listaFuentesTematica
                    }

                    if let error {
                        Text(error)
                            .font(diseno == .plumon ? .system(size: textoPlumon) : .footnote)
                            .foregroundStyle(colorErrorTema)
                            .padding(.horizontal, 4)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, (sesionesCreadas != nil || guardando || leyendo) ? 25 : 18)
                .background {
                    GeometryReader { geo in
                        Color.clear.preference(key: AlturaVistaPreviaKey.self, value: geo.size.height)
                    }
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.hidden)
            .onPreferenceChange(AlturaVistaPreviaKey.self) { nuevaAltura in
                if (sesionesCreadas != nil || guardando || leyendo), nuevaAltura > 100, abs(alturaEstado - nuevaAltura) > 1 {
                    alturaEstado = nuevaAltura
                }
            }
        }
        .foregroundStyle(colorTextoTema)
        .background { fondoHoja }
        .presentationBackground { fondoHoja }
        .presentationDetents([alturaHoja])
        .presentationCornerRadius(radioHoja)
        .presentationDragIndicator(diseno == .arcade ? .hidden : .visible)
        .interactiveDismissDisabled(guardando)
    }

    private var cabeceraUnificada: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                Text("Importar desde")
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
                    .disabled(guardando)
            }
            if diseno == .diario {
                tema.paletaDiario.regla.frame(height: 1)
            }
        }
    }

    @ViewBuilder
    private var listaFuentesTematica: some View {
        if diseno == .retro {
            VStack(spacing: 10) {
                filaRetro(.cuvoTimer, fondo: retro.papel, tinta: retro.texto, secundario: retro.secundario)
                filaRetro(.csTimer, fondo: retro.amarillo, tinta: retro.tinta, secundario: retro.tinta.opacity(0.68))
                filaRetro(.cubeTime, fondo: retro.lavanda, tinta: retro.tinta, secundario: retro.tinta.opacity(0.68))
                filaRetro(.twistyTimer, fondo: retro.menta, tinta: retro.tinta, secundario: retro.tinta.opacity(0.68))
            }
        } else {
            let lista = VStack(spacing: 0) {
                filaFuente(.cuvoTimer)
                divisorLista(semilla: 43)
                filaFuente(.csTimer)
                divisorLista(semilla: 44)
                filaFuente(.cubeTime)
                divisorLista(semilla: 45)
                filaFuente(.twistyTimer)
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

    private func filaRetro(_ opcion: FuenteImportacion, fondo: Color, tinta: Color, secundario: Color) -> some View {
        Button {
            fuente = opcion
            mostrarArchivos = true
        } label: {
            HStack(spacing: 10) {
                if opcion == .cuvoTimer {
                    LogoCuvoTimerView(tamano: 26, esquina: 6, borde: retro.linea)
                }
                Text(opcion.rawValue)
                    .font(.system(size: 15, weight: .black, design: .monospaced))
                    .foregroundStyle(tinta)
                Spacer(minLength: 8)
                if let detalle = detalleFuente(opcion) {
                    Text(verbatim: detalle)
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundStyle(secundario)
                }
                Image(systemName: "folder")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(tinta)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 14)
            .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(PulsacionPlana())
        .cajaRetro(fondo, radio: 14, desplazamiento: 2.5, grosor: 1.7)
    }

    private func filaFuente(_ opcion: FuenteImportacion) -> some View {
        Button {
            fuente = opcion
            mostrarArchivos = true
        } label: {
            HStack(spacing: 10) {
                if opcion == .cuvoTimer {
                    LogoCuvoTimerView(
                        tamano: 26,
                        esquina: esquinaLogoTema,
                        borde: bordeLogoTema
                    )
                }
                Text(opcion.rawValue)
                    .font(fuenteFila(15, peso: .semibold))
                    .foregroundStyle(colorTextoTema)
                Spacer(minLength: 8)
                if let detalle = detalleFuente(opcion) {
                    Text(verbatim: detalle)
                        .font(fuenteDetalle)
                        .foregroundStyle(colorSecundarioTema)
                }
                GlifoTerminal(sistema: "folder", tamano: 18)
                    .foregroundStyle(colorIconoTema)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, diseno == .plumon ? 19 : 16)
            .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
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
                        Text("Importar desde")
                            .font(TerminalFuente.negrita.font(20))
                            .foregroundStyle(paleta.texto)
                            .accessibilityAddTraits(.isHeader)
                        Spacer(minLength: 8)
                        BotonCerrarNuevaSesion(
                            diseno: .terminal,
                            colorIcono: paleta.rojo,
                            accion: cerrarTerminal
                        )
                            .disabled(guardando)
                    }
                    if let sesionesCreadas {
                        vistaCompletada(sesionesCreadas)
                    } else if guardando {
                        vistaCargando("Guardando sesiones…")
                    } else if let importacion {
                        vistaPrevia(importacion)
                    } else if leyendo {
                        vistaCargando("Leyendo respaldo…")
                    } else {
                        VStack(spacing: 0) {
                            fuenteTerminal(.cuvoTimer)
                            paleta.divisor.frame(height: 1)
                            fuenteTerminal(.csTimer)
                            paleta.divisor.frame(height: 1)
                            fuenteTerminal(.cubeTime)
                            paleta.divisor.frame(height: 1)
                            fuenteTerminal(.twistyTimer)
                        }
                        .panelTerminal(paleta)
                    }
                    if let error { Text(error).foregroundStyle(paleta.rojo) }
                }
                .font(TerminalFuente.media.font(14))
                .padding(.horizontal, 18)
                .padding(.top, 2)
                .padding(.bottom, 25)
                .background {
                    GeometryReader { geo in
                        Color.clear.preference(key: AlturaVistaPreviaKey.self, value: geo.size.height)
                    }
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.hidden)
            .onPreferenceChange(AlturaVistaPreviaKey.self) { nuevaAltura in
                if nuevaAltura > 100 {
                    if sesionesCreadas != nil || guardando || leyendo {
                        if abs(alturaEstado - nuevaAltura) > 1 { alturaEstado = nuevaAltura }
                    } else if abs(alturaVistaPrevia - nuevaAltura) > 1 {
                        alturaVistaPrevia = nuevaAltura
                    }
                }
            }
        }
        .foregroundStyle(paleta.texto)
        .fondoHojaTerminal(
            tema,
            altura: (sesionesCreadas != nil || guardando || leyendo)
                ? min(alturaEstado + 24, 760)
                : (importacion != nil ? min(alturaVistaPrevia + 24, 760) : (error != nil ? 370 : 316)),
            permiteCerrar: !guardando
        )
    }

    private func fuenteTerminal(_ opcion: FuenteImportacion) -> some View {
        FilaArchivoTerminal(
            titulo: LocalizedStringKey(opcion.rawValue),
            icono: "folder",
            detalle: detalleFuente(opcion),
            conLogo: opcion == .cuvoTimer
        ) {
            fuente = opcion
            mostrarArchivos = true
        }
    }

    // MARK: - Vista previa tras leer archivo

    private var contenidoVistaPrevia: some View {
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

                    if let importacion {
                        vistaPrevia(importacion)
                    }

                    if let error {
                        Text(error)
                            .font(diseno == .plumon ? .system(size: textoPlumon) : .footnote)
                            .foregroundStyle(colorErrorTema)
                            .padding(.horizontal, 4)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 25)
                .background {
                    GeometryReader { geo in
                        Color.clear.preference(key: AlturaVistaPreviaKey.self, value: geo.size.height)
                    }
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.hidden)
            .onPreferenceChange(AlturaVistaPreviaKey.self) { nuevaAltura in
                if nuevaAltura > 100 && abs(alturaVistaPrevia - nuevaAltura) > 1 {
                    alturaVistaPrevia = nuevaAltura
                }
            }
        }
        .foregroundStyle(colorTextoTema)
        .background { fondoHoja }
        .presentationBackground { fondoHoja }
        .presentationDetents([alturaHoja])
        .presentationCornerRadius(radioHoja)
        .presentationDragIndicator(diseno == .arcade ? .hidden : .visible)
        .interactiveDismissDisabled(guardando)
    }

    private func vistaPrevia(_ importacion: ImportacionTiempos) -> some View {
        let nuevas = sesionesNuevas
        let repetidas = sesionesAjustadas.count - nuevas.count
        let cantidad = nuevas.reduce(0) { $0 + $1.tiempos.count }

        return VStack(alignment: .leading, spacing: 14) {
            // Bloque 1: Resumen del archivo
            VStack(alignment: .leading, spacing: 8) {
                let tituloArchivo = "Archivo de \(fuente.rawValue)"
                if diseno != .terminal {
                    encabezadoSeccionPrevia(tituloArchivo, esSesiones: false)
                }

                let filasResumen = VStack(spacing: 0) {
                    if diseno == .terminal {
                        EncabezadoPanelTerminal(titulo: LocalizedStringKey(tituloArchivo), acento: tema.acento)
                    }
                    if importacion.requiereCategoria {
                        HStack {
                            Text("Categoría")
                                .font(fuenteResumenEtiqueta)
                                .foregroundStyle(colorSecundarioTema)
                            Spacer(minLength: 8)
                            Menu {
                                ForEach(ImportadorCubeTimeCSV.categoriasDisponibles, id: \.self) { categoria in
                                    Button(categoria) { categoriaElegida = categoria }
                                }
                            } label: {
                                HStack(spacing: 5) {
                                    Text(categoriaElegida)
                                        .font(fuenteResumenValor)
                                        .foregroundStyle(colorIconoTema)
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundStyle(colorIconoTema)
                                }
                            }
                            .accessibilityIdentifier("categoria-importacion-csv")
                        }
                        .padding(.horizontal, diseno == .plumon ? 19 : 16)
                        .frame(minHeight: 46)
                        divisorLista(semilla: 51)
                    }

                    filaResumenPrevia("Sesiones nuevas", valor: nuevas.count.formatted())
                    divisorLista(semilla: 52)
                    filaResumenPrevia("Tiempos a importar", valor: cantidad.formatted())

                    if importacion.sesionesOmitidas > 0 {
                        divisorLista(semilla: 53)
                        filaResumenPrevia("Puzzles no compatibles", valor: importacion.sesionesOmitidas.formatted())
                        divisorLista(semilla: 54)
                        filaResumenPrevia("Tiempos omitidos", valor: importacion.tiemposOmitidos.formatted())
                    }
                    if repetidas > 0 {
                        divisorLista(semilla: 55)
                        filaResumenPrevia("Sesiones ya importadas", valor: repetidas.formatted())
                    }
                }
                contenedorTarjetaPrevia(filasResumen)

                if importacion.requiereCategoria {
                    Text("CubeTime no incluye la categoría ni las penalizaciones (+2 / DNF) al exportar en CSV. Para conservarlas, exporta en JSON desde CubeTime.")
                        .font(diseno == .plumon ? .system(size: textoPlumon) : (diseno == .terminal ? TerminalFuente.media.font(11.5) : .footnote))
                        .foregroundStyle(colorSecundarioTema)
                        .padding(.horizontal, 4)
                } else if fuente == .twistyTimer && !nuevas.isEmpty {
                    Text("Los +2 se conservan si el archivo identifica la penalización.")
                        .font(diseno == .plumon ? .system(size: textoPlumon) : (diseno == .terminal ? TerminalFuente.media.font(11.5) : .footnote))
                        .foregroundStyle(colorSecundarioTema)
                        .padding(.horizontal, 4)
                }
            }

            // Bloque 2: Botones con exactamente la misma forma y distinto color
            VStack(spacing: 10) {
                botonAccionPrevia("Importar sesiones", primario: true, habilitado: !nuevas.isEmpty) {
                    guardando = true
                    error = nil
                    Task {
                        defer { guardando = false }
                        do {
                            sesionesCreadas = try await vm.importarSesiones(nuevas)
                        } catch {
                            self.error = "No se pudieron guardar las sesiones. \(error.localizedDescription)"
                        }
                    }
                }
                botonAccionPrevia("Elegir otro archivo", primario: false, habilitado: true) {
                    mostrarArchivos = true
                }
            }

            // Bloque 3: Sesiones
            if !nuevas.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    let tituloSesiones = "Sesiones (\(nuevas.count.formatted()))"
                    if diseno != .terminal {
                        encabezadoSeccionPrevia(tituloSesiones, esSesiones: true)
                    }

                    let listaSesiones = VStack(spacing: 0) {
                        if diseno == .terminal {
                            EncabezadoPanelTerminal(titulo: LocalizedStringKey(tituloSesiones), acento: tema.acento)
                        }
                        ForEach(Array(nuevas.enumerated()), id: \.element.id) { indice, sesion in
                            if indice > 0 {
                                divisorLista(semilla: 61 + indice)
                            }
                            filaSesionPrevia(sesion)
                        }
                    }
                    contenedorTarjetaPrevia(listaSesiones)
                }
            }
        }
    }

    @ViewBuilder
    private func contenedorTarjetaPrevia<Contenido: View>(_ contenido: Contenido) -> some View {
        switch diseno {
        case .clasico:
            contenido
                .background(tema.superficie, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(tema.linea.opacity(0.45), lineWidth: 0.7)
                }
        case .retro:
            contenido
                .cajaRetro(retro.papel, radio: 14, desplazamiento: 2.5, grosor: 1.8)
        case .horizonte:
            let forma = RoundedRectangle(cornerRadius: 18, style: .continuous)
            contenido
                .background(horizonte.superficieSolida.opacity(horizonte.oscura ? 0.88 : 0.90), in: forma)
                .overlay { forma.strokeBorder(horizonte.borde, lineWidth: 1) }
        case .plumon:
            contenido
                .padding(.vertical, 4)
                .background(plumon.superficie, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .marcoCronometroPlumon(color: plumon.tinta, grosor: 2.8, radio: 18)
        case .terminal:
            contenido
                .background(tema.paletaTerminal.superficie)
                .overlay { Rectangle().strokeBorder(tema.paletaTerminal.borde, lineWidth: 1) }
        case .diario, .arcade, .ticket, .plano:
            contenido.panelDiarioOArcade(tema)
        }
    }

    @ViewBuilder
    private func encabezadoSeccionPrevia(_ titulo: String, esSesiones: Bool, esCompletado: Bool = false) -> some View {
        switch diseno {
        case .clasico:
            let acento = esCompletado ? colorExitoTema : tema.acento
            HStack(spacing: 6) {
                Circle().fill(acento).frame(width: 5.5, height: 5.5)
                Text(titulo)
                    .font(.system(size: 11, weight: .bold))
                    .tracking(0.8)
                    .textCase(.uppercase)
                    .foregroundStyle(acento)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(tema.superficie, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(acento.opacity(0.35), lineWidth: 1)
            }
            .accessibilityAddTraits(.isHeader)
        case .retro:
            let fondo = esCompletado
                ? retro.menta
                : (esSesiones ? retro.lavanda : Color(red: 171.0/255.0, green: 211.0/255.0, blue: 247.0/255.0))
            Text(titulo)
                .font(.system(size: 11, weight: .black, design: .monospaced))
                .tracking(0.7)
                .textCase(.uppercase)
                .foregroundStyle(retro.tinta)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .cajaRetro(fondo, radio: 8, desplazamiento: 2, grosor: 1.7)
                .accessibilityAddTraits(.isHeader)
        case .horizonte:
            HorizonteEtiquetaSeccion(titulo: LocalizedStringKey(titulo), tono: (esSesiones || esCompletado) ? .teal : .coral)
        case .plumon:
            let tintaEtiqueta = (esSesiones || esCompletado) ? plumon.verde : plumon.azul
            HStack(spacing: 6) {
                Circle().fill(tintaEtiqueta).frame(width: 6, height: 6)
                Text(titulo)
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .tracking(0.7)
                    .textCase(.uppercase)
                    .foregroundStyle(tintaEtiqueta)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(plumon.superficie, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .marcoCronometroPlumon(color: plumon.tinta, grosor: 1.6, radio: 8)
            .accessibilityAddTraits(.isHeader)
        case .diario:
            EncabezadoSeccionDiario(
                titulo: LocalizedStringKey(titulo),
                tinta: (esSesiones || esCompletado) ? .esmeralda : .cobalto,
                mostrarReglas: false
            )
        case .arcade:
            let paleta = tema.paletaArcade
            let tinta: PaletaArcade.Tinta = (esSesiones || esCompletado) ? .verde : .cian
            HStack(spacing: 10) {
                Text(titulo)
                    .font(FuenteArcade.pixel(11))
                    .tracking(0.8)
                    .textCase(.uppercase)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                    .foregroundStyle(paleta.sobre(tinta))
                    .padding(.horizontal, 11)
                    .padding(.vertical, 5)
                    .marcoArcade(paleta, fondo: paleta.tinta(tinta), borde: paleta.sombra,
                                 paso: 3.5, doble: false, sombra: CGSize(width: 2, height: 2.5))
                LineaPunteadaArcade(color: paleta.tinta(tinta).opacity(0.6))
                    .frame(minWidth: 0, maxWidth: .infinity)
                    .frame(height: 4)
            }
            .accessibilityAddTraits(.isHeader)
        case .ticket:
            CorteSeccionTicket(titulo: LocalizedStringKey(titulo), tinta: esCompletado ? .teal : (esSesiones ? .coral : .indigo))
        case .plano:
            let p = tema.paletaPlano
            let color = esCompletado ? p.esmeralda : p.cian
            HStack(spacing: 8) {
                TestigoCotaPlano(color: color, borde: p.borde, izquierda: true)
                    .frame(height: 18)
                Text(titulo)
                    .font(FuentePlano.titulo(12))
                    .tracking(1.1)
                    .textCase(.uppercase)
                    .foregroundStyle(color)
                    .fixedSize(horizontal: true, vertical: false)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 5)
                    .placaPlano(p, fondo: p.suave(color), borde: color, corte: 6, grosor: 1.4)
                TestigoCotaPlano(color: color, borde: p.borde, izquierda: false)
                    .frame(height: 18)
            }
            .accessibilityAddTraits(.isHeader)
        case .terminal:
            EmptyView()
        }
    }

    private func filaResumenPrevia(_ etiqueta: LocalizedStringKey, valor: String) -> some View {
        HStack {
            Text(etiqueta)
                .font(fuenteResumenEtiqueta)
                .foregroundStyle(colorSecundarioTema)
            Spacer(minLength: 8)
            Text(verbatim: valor)
                .font(fuenteResumenValor)
                .monospacedDigit()
                .foregroundStyle(colorTextoTema)
        }
        .padding(.horizontal, diseno == .plumon ? 19 : 16)
        .frame(maxWidth: .infinity, minHeight: 46, alignment: .leading)
    }

    private func filaSesionPrevia(_ sesion: ImportacionTiempos.Sesion) -> some View {
        HStack(spacing: 12) {
            insigniaIconoSesion(sesion.categoria)
            VStack(alignment: .leading, spacing: 2) {
                Text(sesion.nombre)
                    .font(fuenteFila(15, peso: .semibold))
                    .foregroundStyle(colorTextoTema)
                    .lineLimit(1)
                Text(sesion.categoria)
                    .font(diseno == .retro ? .system(size: 12, weight: .bold, design: .monospaced) : (diseno == .terminal ? TerminalFuente.media.font(11.5) : .system(size: 12, weight: .semibold)))
                    .foregroundStyle(colorSecundarioTema)
            }
            Spacer(minLength: 8)
            Text(sesion.tiempos.count.formatted())
                .font(diseno == .retro || diseno == .terminal ? .system(size: 14, weight: .black, design: .monospaced) : .system(size: 14, weight: .bold).monospacedDigit())
                .foregroundStyle(colorTextoTema)
                .accessibilityLabel("\(sesion.tiempos.count) tiempos")
        }
        .padding(.horizontal, diseno == .plumon ? 19 : 14)
        .padding(.vertical, 11)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private func insigniaIconoSesion(_ categoria: String) -> some View {
        let baseIcono = IconoPuzzle(categoria: categoria, size: 21)
        switch diseno {
        case .clasico:
            baseIcono
                .foregroundStyle(tema.acento)
                .frame(width: 38, height: 38)
                .background(tema.acento.opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(tema.acento.opacity(0.28), lineWidth: 0.9)
                }
        case .retro:
            baseIcono
                .foregroundStyle(retro.tinta)
                .frame(width: 38, height: 38)
                .background(retro.lavanda, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(retro.linea, lineWidth: 1.4)
                }
        case .horizonte:
            let teal = horizonte.positivo
            baseIcono
                .foregroundStyle(teal)
                .frame(width: 38, height: 38)
                .background(horizonte.superficieSolida.opacity(horizonte.oscura ? 0.92 : 0.95), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(teal.opacity(0.42), lineWidth: 1)
                }
        case .plumon:
            baseIcono
                .foregroundStyle(plumon.azul)
                .frame(width: 38, height: 38)
                .background(plumon.superficie, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .marcoCronometroPlumon(color: plumon.tinta, grosor: 1.5, radio: 10)
        case .terminal:
            baseIcono
                .foregroundStyle(tema.acento)
                .frame(width: 36, height: 36)
                .background(tema.paletaTerminal.fondo)
                .overlay { Rectangle().strokeBorder(tema.paletaTerminal.borde, lineWidth: 1) }
        case .diario:
            let p = tema.paletaDiario
            baseIcono
                .foregroundStyle(p.acento(.esmeralda))
                .frame(width: 38, height: 38)
                .background(p.fondo, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .strokeBorder(p.regla, lineWidth: 1)
                }
        case .arcade:
            let p = tema.paletaArcade
            baseIcono
                .foregroundStyle(p.tinta(.amarillo))
                .frame(width: 38, height: 38)
                .marcoArcade(p, fondo: p.suave(.amarillo), borde: p.borde, paso: 3, doble: false, grosor: 1.4)
        case .ticket:
            let p = tema.paletaTicket
            baseIcono
                .foregroundStyle(p.tinta(.coral))
                .frame(width: 38, height: 38)
                .marcoTicket(p, corte: .esquinas, fondo: p.fondo, borde: p.borde, mordida: 3.5)
        case .plano:
            let p = tema.paletaPlano
            baseIcono
                .foregroundStyle(p.cian)
                .frame(width: 38, height: 38)
                .placaPlano(p, fondo: p.fondo, borde: p.borde, corte: 5, grosor: 1.2)
        }
    }

    @ViewBuilder
    private func botonAccionPrevia(_ titulo: LocalizedStringKey, primario: Bool, habilitado: Bool, accion: @escaping () -> Void) -> some View {
        switch diseno {
        case .clasico:
            let forma = RoundedRectangle(cornerRadius: 14, style: .continuous)
            Button(action: accion) {
                Text(titulo)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(primario ? tema.textoSobreAcento : tema.acento)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .background(primario ? tema.acento : tema.superficie, in: forma)
                    .overlay {
                        forma.strokeBorder(primario ? tema.acento : tema.acento.opacity(0.55), lineWidth: 1.3)
                    }
            }
            .buttonStyle(.plain)
            .disabled(!habilitado)
            .opacity(habilitado ? 1 : 0.45)
        case .retro:
            Button(action: accion) {
                Text(titulo)
                    .textCase(.uppercase)
                    .font(.system(size: 14, weight: .black, design: .monospaced))
                    .tracking(0.8)
                    .foregroundStyle(primario ? retro.tinta : retro.texto)
                    .frame(maxWidth: .infinity, minHeight: 52)
            }
            .buttonStyle(PulsacionPlana())
            .cajaRetro(primario ? retro.lima : retro.papel, radio: 14, desplazamiento: 3, grosor: 1.8)
            .disabled(!habilitado)
            .opacity(habilitado ? 1 : 0.45)
        case .horizonte:
            let forma = RoundedRectangle(cornerRadius: 12, style: .continuous)
            Button(action: accion) {
                Text(titulo)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(primario ? horizonte.textoSobreAcento : horizonte.acento)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .background(primario ? horizonte.acento : horizonte.superficieSolida.opacity(horizonte.oscura ? 0.92 : 0.95), in: forma)
                    .overlay {
                        forma.strokeBorder(primario ? horizonte.acento : horizonte.acento.opacity(0.6), lineWidth: 1.3)
                    }
            }
            .buttonStyle(.plain)
            .disabled(!habilitado)
            .opacity(habilitado ? 1 : 0.45)
        case .plumon:
            let forma = RoundedRectangle(cornerRadius: 14, style: .continuous)
            Button(action: accion) {
                Text(titulo)
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(primario ? Color.white : plumon.azul)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .background(primario ? plumon.azul : plumon.superficie, in: forma)
                    .marcoCronometroPlumon(color: primario ? plumon.tinta : plumon.azul, grosor: 2.3, radio: 14)
            }
            .buttonStyle(.plain)
            .disabled(!habilitado)
            .opacity(habilitado ? 1 : 0.45)
        case .terminal:
            let p = tema.paletaTerminal
            Button(action: accion) {
                Text(titulo)
                    .textCase(.uppercase)
                    .font(TerminalFuente.negrita.font(13))
                    .tracking(0.8)
                    .foregroundStyle(primario ? tema.textoSobreAcento : p.azul)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .background(primario ? tema.acento : p.superficie)
                    .overlay {
                        Rectangle().strokeBorder(primario ? tema.acento : p.azul.opacity(0.75), lineWidth: 1)
                    }
            }
            .buttonStyle(.plain)
            .disabled(!habilitado)
            .opacity(habilitado ? 1 : 0.42)
        case .diario:
            let p = tema.paletaDiario
            let forma = RoundedRectangle(cornerRadius: 6, style: .continuous)
            Button(action: accion) {
                Text(titulo)
                    .textCase(.uppercase)
                    .font(.system(size: 13, weight: .heavy, design: .monospaced))
                    .tracking(0.9)
                    .foregroundStyle(primario ? p.sobre(.bermellon) : p.texto)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .background(primario ? p.acento(.bermellon) : p.superficie, in: forma)
                    .overlay {
                        forma.strokeBorder(primario ? p.acento(.bermellon) : p.borde.opacity(0.72), lineWidth: 1.5)
                    }
                    .background {
                        TramaDiario(color: (primario ? p.acento(.bermellon) : p.borde).opacity(0.38), paso: 2.9)
                            .clipShape(forma)
                            .offset(x: 3, y: 3)
                    }
                    .padding(.trailing, 3)
                    .padding(.bottom, 3)
            }
            .buttonStyle(.plain)
            .disabled(!habilitado)
            .opacity(habilitado ? 1 : 0.42)
        case .arcade:
            let p = tema.paletaArcade
            Button(action: accion) {
                Text(titulo)
                    .textCase(.uppercase)
                    .font(FuenteArcade.pixel(13))
                    .tracking(0.7)
                    .foregroundStyle(primario ? p.sobre(.amarillo) : p.tinta(.cian))
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .marcoArcade(
                        p,
                        fondo: primario ? p.tinta(.amarillo) : p.superficie,
                        borde: primario ? p.sombra : p.tinta(.cian),
                        paso: 4.5,
                        doble: false,
                        sombra: CGSize(width: 2, height: 3.5)
                    )
            }
            .buttonStyle(.plain)
            .disabled(!habilitado)
            .opacity(habilitado ? 1 : 0.45)
        case .ticket:
            let p = tema.paletaTicket
            Button(action: accion) {
                Text(titulo)
                    .textCase(.uppercase)
                    .font(FuenteTicket.titulo(15.5))
                    .tracking(0.8)
                    .foregroundStyle(primario ? p.sobre(.coral) : p.tinta(.indigo))
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .marcoTicket(
                        p,
                        corte: .esquinas,
                        fondo: primario ? p.tinta(.coral) : p.superficie,
                        borde: primario ? p.borde : p.tinta(.indigo),
                        mordida: 5.5
                    )
                    .background {
                        FormaBoleto(mordida: 5.5, corte: .esquinas)
                            .fill(p.sombra)
                            .offset(x: 1.5, y: 3)
                    }
                    .padding(.trailing, 1.5)
                    .padding(.bottom, 3)
            }
            .buttonStyle(.plain)
            .disabled(!habilitado)
            .opacity(habilitado ? 1 : 0.45)
        case .plano:
            let p = tema.paletaPlano
            let fondoPrimario = p.oscura ? p.cian : p.hero
            Button(action: accion) {
                Text(titulo)
                    .textCase(.uppercase)
                    .font(FuentePlano.titulo(14.5))
                    .tracking(0.8)
                    .foregroundStyle(primario ? (p.oscura ? p.sobre(p.cian) : Color.white) : p.cian)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .placaPlano(
                        p,
                        fondo: primario ? fondoPrimario : p.superficie,
                        borde: primario ? p.borde : p.cian,
                        corte: 8,
                        grosor: 1.5
                    )
            }
            .buttonStyle(.plain)
            .disabled(!habilitado)
            .opacity(habilitado ? 1 : 0.42)
        }
    }

    private func vistaCompletada(_ cantidad: Int) -> some View {
        let tituloSeccion = String(localized: "Importación completada")
        let cuerpo = VStack(spacing: 12) {
            emblemaExitoTema
            VStack(spacing: 5) {
                Text("Sesiones creadas: \(cantidad.formatted())")
                    .font(fuenteTituloCompletado)
                    .monospacedDigit()
                    .foregroundStyle(colorTextoTema)
                    .multilineTextAlignment(.center)
                Text("Ya puedes seleccionarlas en la pestaña Sesiones.")
                    .font(fuenteSubtituloCompletado)
                    .foregroundStyle(colorSecundarioTema)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 18)
        .padding(.vertical, diseno == .terminal ? 22 : 24)

        return VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 8) {
                if diseno != .terminal {
                    encabezadoSeccionPrevia(tituloSeccion, esSesiones: true, esCompletado: true)
                }
                if diseno == .terminal {
                    VStack(spacing: 0) {
                        EncabezadoPanelTerminal(titulo: LocalizedStringKey(tituloSeccion), acento: colorExitoTema)
                        tema.paletaTerminal.divisor.frame(height: 1)
                        cuerpo
                    }
                    .panelTerminal(tema.paletaTerminal)
                } else {
                    contenedorTarjetaPrevia(cuerpo)
                }
            }

            botonAccionPrevia("Listo", primario: true, habilitado: true, accion: accionCerrar)
        }
    }

    private func vistaCargando(_ mensaje: LocalizedStringKey) -> some View {
        let fila = HStack(spacing: 14) {
            ProgressView()
                .tint(colorExitoTema)
            Text(mensaje)
                .font(fuenteResumenEtiqueta)
                .foregroundStyle(colorTextoTema)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 20)
        .padding(.vertical, 28)

        return contenedorTarjetaPrevia(fila)
    }

    @ViewBuilder
    private var emblemaExitoTema: some View {
        let exito = colorExitoTema
        switch diseno {
        case .clasico:
            Image(systemName: "checkmark")
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(exito)
                .frame(width: 58, height: 58)
                .background(exito.opacity(0.14), in: Circle())
                .overlay { Circle().strokeBorder(exito.opacity(0.38), lineWidth: 1) }
        case .retro:
            Image(systemName: "checkmark")
                .font(.system(size: 25, weight: .black))
                .foregroundStyle(retro.tinta)
                .frame(width: 58, height: 58)
                .cajaRetro(retro.menta, radio: 14, desplazamiento: 2.5, grosor: 1.8)
        case .horizonte:
            Image(systemName: "checkmark")
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(exito)
                .frame(width: 58, height: 58)
                .background(exito.opacity(0.15), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(exito.opacity(0.45), lineWidth: 1.1)
                }
        case .plumon:
            Image(systemName: "checkmark")
                .font(.system(size: 25, weight: .bold))
                .foregroundStyle(exito)
                .frame(width: 58, height: 58)
                .background(exito.opacity(0.14), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .marcoCronometroPlumon(color: plumon.tinta, grosor: 2.2, radio: 16)
        case .terminal:
            Image(systemName: "checkmark")
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(exito)
                .frame(width: 54, height: 54)
                .background(exito.opacity(0.14))
                .overlay { Rectangle().strokeBorder(exito, lineWidth: 1) }
        case .diario:
            Image(systemName: "checkmark")
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(exito)
                .frame(width: 58, height: 58)
                .background(exito.opacity(0.12), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .strokeBorder(exito, lineWidth: 1.4)
                }
                .background {
                    TramaDiario(color: exito.opacity(0.28), paso: 2.9)
                        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                        .offset(x: 2.5, y: 2.5)
                }
                .padding(.trailing, 2.5)
                .padding(.bottom, 2.5)
        case .arcade:
            let p = tema.paletaArcade
            let fondoPlaca = p.oscura
                ? Color(red: 18.0/255.0, green: 62.0/255.0, blue: 76.0/255.0)
                : Color(red: 212.0/255.0, green: 234.0/255.0, blue: 210.0/255.0)
            Image(systemName: "checkmark")
                .font(.system(size: 24, weight: .black))
                .foregroundStyle(exito)
                .frame(width: 58, height: 58)
                .marcoArcade(p, fondo: fondoPlaca, borde: exito,
                             paso: 4, doble: false, sombra: .zero)
        case .ticket:
            let p = tema.paletaTicket
            Image(systemName: "checkmark")
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(exito)
                .frame(width: 58, height: 58)
                .marcoTicket(p, corte: .esquinas, fondo: exito.opacity(0.15), borde: exito, mordida: 4.5)
        case .plano:
            let p = tema.paletaPlano
            Image(systemName: "checkmark")
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(exito)
                .frame(width: 58, height: 58)
                .placaPlano(p, fondo: exito.opacity(0.14), borde: exito, corte: 8, grosor: 1.3)
        }
    }

    private var colorExitoTema: Color {
        switch diseno {
        case .clasico: tema.colorScheme == .dark ? Color(red: 48.0/255.0, green: 209.0/255.0, blue: 88.0/255.0) : Color(red: 52.0/255.0, green: 199.0/255.0, blue: 89.0/255.0)
        case .retro: retro.menta
        case .horizonte: horizonte.positivo
        case .plumon: plumon.verde
        case .terminal: tema.paletaTerminal.verde
        case .diario: tema.paletaDiario.acento(.esmeralda)
        case .arcade: tema.paletaArcade.tinta(.verde)
        case .ticket: tema.paletaTicket.tinta(.teal)
        case .plano: tema.paletaPlano.esmeralda
        }
    }

    private var fuenteTituloCompletado: Font {
        switch diseno {
        case .arcade: FuenteArcade.pixel(15)
        case .ticket: FuenteTicket.titulo(22)
        case .plano: FuentePlano.titulo(20)
        case .terminal: TerminalFuente.negrita.font(18)
        case .retro: .system(size: 19, weight: .black, design: .monospaced)
        case .plumon: .system(size: 20, weight: .bold, design: .rounded)
        case .horizonte, .diario: .system(size: 21, weight: .bold, design: .serif)
        case .clasico: .system(size: 20, weight: .bold)
        }
    }

    private var fuenteSubtituloCompletado: Font {
        switch diseno {
        case .terminal: TerminalFuente.media.font(12.5)
        case .retro: .system(size: 12.5, weight: .medium, design: .monospaced)
        case .plumon: .system(size: 14, weight: .medium, design: .rounded)
        default: .system(size: 13.5, weight: .regular)
        }
    }

    private var fuenteResumenEtiqueta: Font {
        switch diseno {
        case .retro: .system(size: 14, weight: .bold, design: .monospaced)
        case .terminal: TerminalFuente.media.font(13.5)
        case .plumon: .system(size: 14, weight: .semibold, design: .rounded)
        default: .system(size: 14, weight: .medium)
        }
    }

    private var fuenteResumenValor: Font {
        switch diseno {
        case .retro, .terminal: .system(size: 15, weight: .bold, design: .monospaced)
        case .plumon: .system(size: 15, weight: .bold, design: .rounded)
        default: .system(size: 15, weight: .bold)
        }
    }

    // MARK: - Tipografía y colores por tema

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

    private var radioBoton: CGFloat {
        switch diseno {
        case .arcade, .terminal: 0
        case .plano: 4
        case .diario, .ticket: 8
        default: 12
        }
    }

    private func leer(_ url: URL, desde fuente: FuenteImportacion) async {
        let lectura = Task.detached(priority: .userInitiated) { try fuente.leer(url) }
        do {
            let resultado = try await withTaskCancellationHandler {
                try await lectura.value
            } onCancel: {
                lectura.cancel()
            }
            try Task.checkCancellation()
            importacion = resultado
        } catch is CancellationError {
            return
        } catch let fallo as LectorArchivoImportacion.ErrorLectura {
            error = fallo.mensaje
        } catch let fallo as ImportadorCuvoTimer.ErrorLectura {
            error = fallo.mensaje
        } catch let fallo as ImportadorCubeTimeCSV.ErrorLectura {
            error = fallo.mensaje
        } catch let fallo as ImportadorCSTimer.ErrorLectura {
            error = fallo.mensaje
        } catch let fallo as ImportadorTwistyTimer.ErrorLectura {
            error = fallo.mensaje
        } catch {
            self.error = "No se pudo abrir el archivo. \(error.localizedDescription)"
        }
        leyendo = false
        archivo = nil
    }
}

struct DivisorPlumonImportar: View {
    let color: Color
    let semilla: Int

    var body: some View {
        Canvas { context, size in
            var rng = SemillaPlumon(semilla)
            let inicio = size.width * (0.08 + rng.unidad() * 0.06)
            let final = size.width * (0.81 + rng.unidad() * 0.08)
            let centro = size.height / 2
            let signo: CGFloat = (rng.siguienteUInt64() & 1) == 0 ? 1 : -1
            let curva = (3.1 + rng.unidad()) * signo
            let ancho = final - inicio
            var trazo = Path()
            trazo.move(to: CGPoint(x: inicio, y: centro + curva * 0.45))
            trazo.addCurve(
                to: CGPoint(x: final, y: centro - curva * 0.22),
                control1: CGPoint(x: inicio + ancho * 0.24, y: centro - curva),
                control2: CGPoint(x: inicio + ancho * 0.67, y: centro + curva * 0.82)
            )
            context.stroke(trazo, with: .color(color), style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
        }
        .accessibilityHidden(true)
    }
}

private struct AlturaVistaPreviaKey: PreferenceKey {
    static let defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        let v = nextValue()
        if v > 0 { value = v }
    }
}

private struct LineaPunteadaArcade: View {
    let color: Color
    var body: some View {
        Canvas { ctx, size in
            var x: CGFloat = 0
            let lado: CGFloat = 3.5
            let y = (size.height - lado) / 2
            while x + lado <= size.width {
                ctx.fill(Path(CGRect(x: x, y: y, width: lado, height: lado)), with: .color(color))
                x += lado * 2.2
            }
        }
        .accessibilityHidden(true)
    }
}

private struct TestigoCotaPlano: View {
    let color: Color
    let borde: Color
    let izquierda: Bool

    var body: some View {
        Canvas { ctx, size in
            let cy = size.height / 2
            let tx = izquierda ? CGFloat(2) : size.width - 2
            var linea = Path()
            linea.move(to: CGPoint(x: 0, y: cy))
            linea.addLine(to: CGPoint(x: size.width, y: cy))
            ctx.stroke(linea, with: .color(borde.opacity(0.85)), lineWidth: 1.4)

            var testigo = Path()
            testigo.move(to: CGPoint(x: tx, y: cy - 8))
            testigo.addLine(to: CGPoint(x: tx, y: cy + 8))
            ctx.stroke(testigo, with: .color(color), lineWidth: 1.8)

            var diagonal = Path()
            diagonal.move(to: CGPoint(x: tx - 2.5, y: cy + 5))
            diagonal.addLine(to: CGPoint(x: tx + 4, y: cy - 5))
            ctx.stroke(diagonal, with: .color(color), lineWidth: 2.0)
        }
        .accessibilityHidden(true)
    }
}
