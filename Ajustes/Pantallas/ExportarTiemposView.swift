import SwiftUI
import UniformTypeIdentifiers

struct ExportarTiemposView: View {
    @ScaledMetric(relativeTo: .footnote) private var textoPlumon: CGFloat = 14.95
    @ScaledMetric(relativeTo: .subheadline) private var subtituloPlumon: CGFloat = 17.25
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
    @State private var formatoElegido = FormatoExportacion.csTimer
    @State private var error: LocalizedStringKey?
    @State private var confirmacion: LocalizedStringKey?

    private var totalTiempos: Int {
        vm.tiemposPrincipal.reduce(0) { $0 + $1.tiempos.count }
    }

    private var tiemposOmitidosTwisty: Int {
        ExportadorTiempos.cantidadOmitidaTwistyTimer(en: vm.tiemposPrincipal)
    }

    var body: some View {
        let destino = destino(para: formatoElegido)
        Group {
            if diseno == .terminal {
                contenidoTerminal
            } else {
                contenidoClasico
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

    private var contenidoClasico: some View {
        NavigationStack {
            List {
                Section {
                    if totalTiempos == 0 {
                        Text("No hay tiempos para exportar.")
                    } else {
                        Text("Historial completo de \(totalTiempos.formatted()) tiempos")
                    }
                }
                .font(diseno == .plumon ? .system(size: textoPlumon) : .footnote)
                .foregroundStyle(.secondary)

                Section("Formato") {
                    botonFormato(.csTimer, titulo: "csTimer", detalle: "JSON (.txt)")
                    botonFormato(.csv, titulo: "Hoja de cálculo", detalle: "CSV")
                    botonFormato(.twistyTimer, titulo: "Respaldo Twisty Timer", detalle: "CSV (.txt)")
                        .disabled(tiemposOmitidosTwisty == totalTiempos)
                    if tiemposOmitidosTwisty > 0 {
                        Text("El respaldo de Twisty Timer omite \(tiemposOmitidosTwisty.formatted()) tiempos de puzzles incompatibles.")
                            .font(diseno == .plumon ? .system(size: textoPlumon) : .footnote)
                            .foregroundStyle(.secondary)
                    }
                }
                .disabled(totalTiempos == 0)

                if let error {
                    Text(error)
                        .font(diseno == .plumon ? .system(size: textoPlumon) : .footnote)
                        .foregroundStyle(.red)
                }

                if let confirmacion {
                    Text(confirmacion)
                        .font(diseno == .plumon ? .system(size: textoPlumon) : .footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Exportar tiempos")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar") { cerrar() }
                }
            }
            .tint(diseno == .retro ? (retro.oscura ? retro.lima : retro.tinta) : (diseno == .horizonte ? horizonte.acento : (diseno == .plumon ? plumon.azul : tema.acento)))
        }
        .presentationBackground(diseno == .plumon ? plumon.fondo : tema.fondo)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private var contenidoTerminal: some View {
        let paleta = tema.paletaTerminal
        return VStack(spacing: 0) {
            TiradorTerminal()
            PestanaTerminal(titulo: Text("Exportar tiempos"), marcoPestana: false) {
                Button("Cerrar", action: cerrarTerminal)
                    .font(TerminalFuente.media.font(12))
                    .padding(.horizontal, 14)
                    .frame(minHeight: 46)
                    .foregroundStyle(paleta.azul)
                    .buttonStyle(.plain)
                    .overlay(alignment: .leading) { paleta.borde.frame(width: 1) }
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Group {
                        if totalTiempos == 0 {
                            Text("No hay tiempos para exportar.")
                        } else {
                            Text("Historial completo de \(totalTiempos.formatted()) tiempos")
                        }
                    }
                    .font(TerminalFuente.media.font(12))
                    .foregroundStyle(paleta.secundario)

                    VStack(spacing: 0) {
                        FilaArchivoTerminal(titulo: "csTimer · JSON (.txt)", icono: "chevron.right") { exportar(.csTimer) }
                        paleta.divisor.frame(height: 1)
                        FilaArchivoTerminal(titulo: "Hoja de cálculo · CSV", icono: "chevron.right") { exportar(.csv) }
                        paleta.divisor.frame(height: 1)
                        FilaArchivoTerminal(titulo: "Respaldo Twisty Timer · CSV (.txt)", icono: "chevron.right") { exportar(.twistyTimer) }
                            .disabled(tiemposOmitidosTwisty == totalTiempos)
                    }
                    .panelTerminal(paleta)
                    .disabled(totalTiempos == 0)
                    if tiemposOmitidosTwisty > 0 {
                        Text("El respaldo de Twisty Timer omite \(tiemposOmitidosTwisty.formatted()) tiempos de puzzles incompatibles.")
                            .foregroundStyle(paleta.secundario)
                    }
                    if let error { Text(error).foregroundStyle(paleta.rojo) }
                    if let confirmacion { Text(confirmacion).foregroundStyle(paleta.secundario) }
                }
                .font(TerminalFuente.media.font(12))
                .padding(14)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.hidden)
        }
        .foregroundStyle(paleta.texto)
        .fondoHojaTerminal(tema, altura: error != nil || confirmacion != nil || tiemposOmitidosTwisty > 0 ? 352 : 285)
    }

    private func botonFormato(
        _ formato: FormatoExportacion,
        titulo: LocalizedStringKey,
        detalle: LocalizedStringKey
    ) -> some View {
        Button {
            exportar(formato)
        } label: {
            HStack {
                Text(titulo)
                Spacer(minLength: 8)
                Text(detalle)
                    .font(diseno == .plumon ? .system(size: textoPlumon) : .footnote)
                    .foregroundStyle(.secondary)
                Image(systemName: "square.and.arrow.up")
                    .accessibilityHidden(true)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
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
        case .csTimer: ("CuvoTimer-csTimer.txt", .plainText)
        case .csv: ("CuvoTimer-tiempos.csv", .commaSeparatedText)
        case .twistyTimer: ("CuvoTimer-TwistyTimer.txt", .plainText)
        }
    }
}

private struct DocumentoExportacion: FileDocument {
    static var readableContentTypes: [UTType] { [.commaSeparatedText, .plainText] }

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


struct FilaArchivoTerminal: View {
    let titulo: LocalizedStringKey
    let icono: String
    let accion: () -> Void
    @Environment(\.temaApp) private var tema
    @Environment(\.isEnabled) private var habilitada

    var body: some View {
        Button(action: accion) {
            HStack(spacing: 8) {
                Text(titulo)
                Spacer(minLength: 0)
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
