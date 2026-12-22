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
    @State private var fuente: FuenteImportacion = .csTimer
    @State private var archivo: URL?
    @State private var importacion: ImportacionTiempos?
    @State private var leyendo = false
    @State private var guardando = false
    @State private var error: LocalizedStringResource?
    @State private var sesionesCreadas: Int?

    private var alturaPanel: PresentationDetent {
        if tipoDinamico.isAccessibilitySize || (importacion != nil && sesionesCreadas == nil) {
            return .large
        }
        return error == nil ? .height(285) : .medium
    }

    private var sesionesNuevas: [ImportacionTiempos.Sesion] {
        let ids = Set(vm.tiemposPrincipal.map(\.id))
        return importacion?.sesiones.filter { !ids.contains($0.id) } ?? []
    }

    var body: some View {
        Group {
            if diseno == .diario || diseno == .arcade || diseno == .ticket || diseno == .plano {
                contenidoDiario
            } else if diseno == .terminal {
                contenidoTerminal
            } else {
                contenidoClasico
            }
        }
        .fileImporter(
            isPresented: $mostrarArchivos,
            allowedContentTypes: fuente == .twistyTimer ? [.plainText, .commaSeparatedText] : [.plainText, .json]
        ) { resultado in
            switch resultado {
            case .success(let url):
                error = nil
                importacion = nil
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

    private var contenidoDiario: some View {
        let paleta = tema.paletaDiario
        let altura: PresentationDetent = importacion != nil && sesionesCreadas == nil ? .large : .height(332)
        return Group {
            if let importacion, sesionesCreadas == nil, !guardando {
                List {
                    cabeceraImportacionTematica
                        .padding(.horizontal, 18)
                        .filaCabeceraDesplazable()
                    vistaPrevia(importacion)
                    if let error {
                        Text(error).font(.footnote)
                            .foregroundStyle(diseno == .arcade ? tema.paletaArcade.tinta(.rojo) : paleta.acento(.bermellon))
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            } else {
                PantallaConCabeceraDesplazable {
                    cabeceraImportacionTematica.padding(.horizontal, 18)
                } contenido: {
                    VStack(spacing: 10) {
                        if let sesionesCreadas {
                            Text("Sesiones creadas: \(sesionesCreadas.formatted())")
                            Button("Listo") { cerrar() }.buttonStyle(BotonDiario(anchoCompleto: true))
                        } else if guardando {
                            ProgressView("Guardando sesiones…")
                        } else if leyendo {
                            ProgressView("Leyendo respaldo…")
                        } else {
                            if diseno == .plano { CotaPlano(titulo: "Importar desde") }
                            else if diseno == .ticket { CorteSeccionTicket(titulo: "Importar desde") }
                            else if diseno == .arcade { SelloArcade(titulo: "Importar desde", tinta: .cian) }
                            else { EncabezadoSeccionDiario(titulo: "Importar desde", tinta: .cobalto) }
                            VStack(spacing: 0) {
                                fuenteDiario(.csTimer)
                                paleta.regla.frame(height: 1).padding(.horizontal, 14)
                                fuenteDiario(.cubeTime)
                                paleta.regla.frame(height: 1).padding(.horizontal, 14)
                                fuenteDiario(.twistyTimer)
                            }
                            .panelDiarioOArcade(tema)
                        }
                        if let error { Text(error).font(.footnote).foregroundStyle(diseno == .arcade ? tema.paletaArcade.tinta(.rojo) : paleta.acento(.bermellon)) }
                    }
                    .padding(.horizontal, 18)
                    .padding(.bottom, 12)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
        }
        .foregroundStyle(tema.texto)
        .presentationBackground(tema.fondo)
        .presentationDetents([altura])
        .presentationCornerRadius(diseno == .plano ? 8 : diseno == .arcade ? 0 : diseno == .ticket ? 16 : 12)
        .presentationDragIndicator(diseno == .arcade ? .hidden : .visible)
        .interactiveDismissDisabled(guardando)
    }

    private var cabeceraImportacionTematica: some View {
        let paleta = tema.paletaDiario
        return VStack(spacing: 10) {
            if diseno == .arcade { TiradorArcade() }
            if diseno != .plano { paleta.regla.frame(height: 1) }
            HStack {
                Text("Importar tiempos").font(diseno == .plano ? FuentePlano.titulo(22) : diseno == .ticket ? FuenteTicket.titulo(24) : diseno == .arcade ? FuenteArcade.pixel(18) : .system(size: 20, weight: .bold))
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Button("Cerrar") { cerrar() }
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(diseno == .plano ? tema.acento : diseno == .arcade ? tema.paletaArcade.tinta(.rojo) : paleta.acento(.bermellon))
                    .padding(.horizontal, 12)
                    .frame(minHeight: 40)
                    .buttonStyle(.plain)
                    .disabled(guardando)
            }
        }
        .padding(.top, 4)
    }

    private func fuenteDiario(_ opcion: FuenteImportacion) -> some View {
        Button {
            fuente = opcion
            mostrarArchivos = true
        } label: {
            HStack {
                Text(opcion.rawValue).font(diseno == .plano ? FuentePlano.titulo(15) : .system(size: 15, weight: .medium))
                Spacer()
                GlifoTerminal(sistema: "folder", tamano: 18).foregroundStyle(tema.acento)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 51)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var contenidoClasico: some View {
        NavigationStack {
            List {
                CabeceraNativaDesplazable(titulo: Text("Importar tiempos")) {
                    BotonCabeceraClasica(titulo: "Cerrar", icono: "xmark") { cerrar() }
                        .disabled(guardando)
                }
                .filaCabeceraDesplazable()
                if let sesionesCreadas {
                    Section {
                        Text("Sesiones creadas: \(sesionesCreadas.formatted())")
                        Button("Listo") { cerrar() }
                    }
                } else if guardando {
                    ProgressView("Guardando sesiones…")
                } else if let importacion {
                    vistaPrevia(importacion)
                } else if leyendo {
                    ProgressView("Leyendo respaldo…")
                } else {
                    Section("Importar desde") {
                        botonFuente(.csTimer)
                        botonFuente(.cubeTime)
                        botonFuente(.twistyTimer)
                    }
                }
                if let error {
                    Text(error)
                        .font(diseno == .plumon ? .system(size: textoPlumon) : .footnote)
                        .foregroundStyle(.red)
                }
            }
            .animarMovimiento(.contenido, valor: leyendo || guardando)
            .animarMovimiento(.contenido, valor: error != nil)
            .listStyle(.insetGrouped)
            .toolbar(.hidden, for: .navigationBar)
            .tint(diseno == .retro ? (retro.oscura ? retro.lima : retro.tinta) : (diseno == .horizonte ? horizonte.acento : (diseno == .plumon ? plumon.azul : tema.acento)))
        }
        .presentationBackground(diseno == .plumon ? plumon.fondo : tema.fondo)
        .presentationDetents([alturaPanel])
        .presentationDragIndicator(.visible)
        .interactiveDismissDisabled(guardando)
    }

    private var contenidoTerminal: some View {
        let paleta = tema.paletaTerminal
        return VStack(spacing: 0) {
            TiradorTerminal()
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    EncabezadoHojaAjustesTerminal(titulo: "Importar tiempos", cerrar: cerrarTerminal, textoCerrar: "Cerrar", tamanoTitulo: 20)
                        .disabled(guardando)
                    if let sesionesCreadas {
                        Text("Sesiones creadas: \(sesionesCreadas.formatted())")
                        FilaArchivoTerminal(titulo: "Listo", icono: "checkmark", accion: cerrarTerminal)
                            .panelTerminal(paleta)
                    } else if guardando {
                        ProgressView("Guardando sesiones…")
                    } else if let importacion {
                        vistaPrevia(importacion)
                    } else if leyendo {
                        ProgressView("Leyendo respaldo…")
                    } else {
                        EncabezadoPanelTerminal(titulo: "Importar desde", acento: paleta.azul)
                        VStack(spacing: 0) {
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
                .padding(.bottom, 22)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.hidden)
        }
        .foregroundStyle(paleta.texto)
        .fondoHojaTerminal(tema, altura: importacion != nil ? .greatestFiniteMagnitude : error != nil ? 380 : 315,
                          permiteCerrar: !guardando)
    }

    private func fuenteTerminal(_ opcion: FuenteImportacion) -> some View {
        FilaArchivoTerminal(titulo: LocalizedStringKey(opcion.rawValue), icono: "folder") {
            fuente = opcion
            mostrarArchivos = true
        }
    }

    private func botonFuente(_ opcion: FuenteImportacion) -> some View {
        Button {
            fuente = opcion
            mostrarArchivos = true
        } label: {
            HStack {
                Text(opcion.rawValue)
                Spacer()
                if opcion == .cubeTime {
                    Text(verbatim: "JSON (csTimer)")
                        .font(diseno == .plumon ? .system(size: textoPlumon) : .footnote)
                        .foregroundStyle(.secondary)
                }
                Image(systemName: "folder").accessibilityHidden(true)
            }
        }
    }

    private func vistaPrevia(_ importacion: ImportacionTiempos) -> some View {
        let nuevas = sesionesNuevas
        let repetidas = importacion.sesiones.count - nuevas.count
        let cantidad = nuevas.reduce(0) { $0 + $1.tiempos.count }

        return Group {
            Section {
                LabeledContent("Sesiones nuevas", value: nuevas.count.formatted())
                LabeledContent("Tiempos a importar", value: cantidad.formatted())
                if importacion.sesionesOmitidas > 0 {
                    LabeledContent("Sesiones de puzzles no compatibles", value: importacion.sesionesOmitidas.formatted())
                    LabeledContent("Tiempos omitidos", value: importacion.tiemposOmitidos.formatted())
                }
                if repetidas > 0 {
                    LabeledContent("Sesiones ya importadas", value: repetidas.formatted())
                }
                Button("Importar sesiones") {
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
                .disabled(nuevas.isEmpty)
                Button("Elegir otro archivo") { mostrarArchivos = true }
            } header: {
                Text("Archivo de \(fuente.rawValue)")
            } footer: {
                if fuente == .twistyTimer && !nuevas.isEmpty {
                    Text("Los +2 se conservan si el archivo identifica la penalización.")
                }
            }
            if !nuevas.isEmpty {
                Section("Sesiones") {
                    ForEach(nuevas) { sesion in
                        LabeledContent {
                            Text(sesion.tiempos.count.formatted())
                                .monospacedDigit()
                                .accessibilityLabel("\(sesion.tiempos.count) tiempos")
                        } label: {
                            VStack(alignment: .leading) {
                                Text(sesion.nombre)
                                Text(sesion.categoria)
                                    .font(diseno == .plumon ? .system(size: subtituloPlumon) : .subheadline)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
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
