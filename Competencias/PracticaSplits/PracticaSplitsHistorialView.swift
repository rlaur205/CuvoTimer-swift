import SwiftUI

func nombreFaseSplits(_ nombre: String, indice: Int) -> String {
    nombre.isEmpty ? String(localized: "Fase \(indice + 1)") : nombre
}

func textoTiempoSplits(_ segundos: TimeInterval) -> String {
    String(formatoTiempo(segundos).dropLast())
}

struct SesionesSplitsView: View {
    @ObservedObject var modelo: PracticaSplitsModelo
    let crear: () -> Void
    let editar: (SesionSplits) -> Void
    let seleccionar: (UUID) -> Void
    @Environment(\.temaApp) private var tema

    var body: some View {
        if modelo.sesiones.isEmpty {
            ContentUnavailableView {
                Label("Sin sesiones de splits", systemImage: "archivebox")
            } actions: {
                Button("Crear sesión de splits", action: crear)
                    .buttonStyle(.bordered)
            }
        } else {
            List(modelo.sesiones) { sesion in
                HStack {
                    Button {
                        seleccionar(sesion.id)
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(sesion.nombre).font(.headline)
                                Text("\(sesion.categoria) · \(sesion.fases.count) fases")
                                    .font(.subheadline)
                                    .foregroundStyle(tema.texto.opacity(0.8))
                            }
                            Spacer()
                            if sesion.id == modelo.sesion?.id {
                                Image(systemName: "checkmark").accessibilityLabel("Sesión activa")
                            }
                        }
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    Button("Editar sesión", systemImage: "pencil") { editar(sesion) }
                        .labelStyle(.iconOnly)
                        .buttonStyle(.borderless)
                        .frame(minWidth: 44, minHeight: 44)
                }
                .disabled(!modelo.puedeEditar)
                .filaTema(tema)
            }
            .scrollContentBackground(.hidden)
        }
    }
}

struct FormularioSesionSplits: View {
    let sesion: SesionSplits?
    let guardar: (SesionSplits) -> Void
    @Environment(\.dismiss) private var cerrar
    @Environment(\.temaApp) private var tema
    @State private var nombre: String
    @State private var categoria: String
    @State private var cantidad: Int
    @State private var nombres: [String]

    init(sesion: SesionSplits?, guardar: @escaping (SesionSplits) -> Void) {
        self.sesion = sesion
        self.guardar = guardar
        let fases = sesion?.fases ?? ["", "", ""]
        _nombre = State(initialValue: sesion?.nombre ?? "")
        _categoria = State(initialValue: sesion?.categoria ?? "3x3")
        _cantidad = State(initialValue: fases.count)
        _nombres = State(initialValue: fases + Array(repeating: "", count: SesionSplits.cantidadFases.upperBound - fases.count))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Sesión de splits") {
                    TextField("Nombre de la sesión", text: $nombre)
                        .accessibilityIdentifier("splits-nombre-sesion")
                        .filaTema(tema)
                    if let sesion {
                        LabeledContent("Categoría", value: sesion.categoria)
                            .filaTema(tema)
                    } else {
                        Picker("Categoría", selection: $categoria) {
                            ForEach(puzzleList.flatMap(\.eventos)) { evento in
                                Text(evento.id).tag(evento.id)
                            }
                        }
                        .filaTema(tema)
                    }
                }
                Section {
                    Stepper("Fases: \(cantidad)", value: $cantidad, in: SesionSplits.cantidadFases)
                        .filaTema(tema)
                    ForEach(0..<cantidad, id: \.self) { indice in
                        TextField("Fase \(indice + 1)", text: $nombres[indice])
                            .accessibilityIdentifier("splits-nombre-fase-\(indice + 1)")
                            .filaTema(tema)
                    }
                } header: {
                    Text("Fases")
                } footer: {
                    Text("Los nombres son opcionales. El toque de la última fase detiene el cronómetro.")
                }
            }
            .scrollContentBackground(.hidden)
            .background(tema.fondo.ignoresSafeArea())
            .foregroundStyle(tema.texto)
            .tint(acentoLegibleSplits(tema))
            .navigationTitle(sesion == nil ? "Crear sesión" : "Editar sesión")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(tema.fondo, for: .navigationBar)
            .toolbarColorScheme(tema.colorScheme, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { cerrar() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        let nombreLimpio = nombre.trimmingCharacters(in: .whitespacesAndNewlines)
                        let fases = nombres.prefix(cantidad).map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                        let titulo = nombreLimpio.isEmpty ? "\(categoria) · Splits" : nombreLimpio
                        guardar(SesionSplits(id: sesion?.id ?? UUID(), nombre: titulo, categoria: categoria, fases: fases))
                        cerrar()
                    }
                    .accessibilityIdentifier("splits-guardar-sesion")
                }
            }
        }
        .presentationBackground(tema.fondo)
    }
}

struct TiemposSplitsView: View {
    let sesion: SesionSplits?
    @Environment(\.temaApp) private var tema

    var body: some View {
        if let sesion, !sesion.intentos.isEmpty {
            List {
                Section(sesion.nombre) {
                    ForEach(sesion.intentos.reversed()) { intento in
                        NavigationLink {
                            detalle(intento)
                        } label: {
                            HStack {
                                Text(intento.tiempo.texto(largo: false))
                                    .font(.headline.monospacedDigit())
                                Spacer()
                                Text(intento.tiempo.fecha, format: .dateTime.day().month().hour().minute())
                                    .font(.subheadline)
                                    .foregroundStyle(tema.texto.opacity(0.8))
                            }
                        }
                        .filaTema(tema)
                    }
                }
            }
            .scrollContentBackground(.hidden)
        } else {
            ContentUnavailableView("Sin tiempos de splits", systemImage: "tray",
                                   description: Text("Tus resoluciones aparecerán aquí."))
        }
    }

    private func detalle(_ intento: IntentoSplits) -> some View {
        List {
            Section("Resolución") {
                LabeledContent("Tiempo total", value: intento.tiempo.texto(largo: false))
                    .filaTema(tema)
                if !intento.tiempo.scramble.isEmpty {
                    Text(intento.tiempo.scramble)
                        .font(.subheadline)
                        .textSelection(.enabled)
                        .filaTema(tema)
                }
            }
            Section("Parciales") {
                if intento.parciales.isEmpty {
                    Text("Sin parciales registrados.")
                        .filaTema(tema)
                } else {
                    ForEach(intento.parciales.indices, id: \.self) { indice in
                        LabeledContent(nombreFaseSplits(intento.fases[indice], indice: indice),
                                       value: textoTiempoSplits(intento.parciales[indice]))
                            .monospacedDigit()
                            .filaTema(tema)
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(tema.fondo.ignoresSafeArea())
        .navigationTitle("Detalle del intento")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct EstadisticasSplitsView: View {
    let sesion: SesionSplits?
    @Environment(\.temaApp) private var tema

    var body: some View {
        if let sesion, !sesion.intentos.isEmpty {
            let comparables = sesion.intentosComparables
            let mejorTotal = mejorTiempo(tiempos: sesion.intentos.map(\.tiempo))
            List {
                Section(sesion.nombre) {
                    LabeledContent("Resoluciones", value: sesion.intentos.count.formatted())
                        .filaTema(tema)
                    LabeledContent("Mejor tiempo", value: mejorTotal?.texto(largo: false) ?? "—")
                        .monospacedDigit()
                        .filaTema(tema)
                }
                Section {
                    ForEach(sesion.fases.indices, id: \.self) { indice in
                        let parciales = comparables.map { $0.parciales[indice] }
                        VStack(alignment: .leading, spacing: 8) {
                            Text(nombreFaseSplits(sesion.fases[indice], indice: indice)).font(.headline)
                            LabeledContent("Promedio", value: parciales.isEmpty ? "—" : textoTiempoSplits(parciales.reduce(0, +) / Double(parciales.count)))
                            LabeledContent("Mejor", value: parciales.min().map(textoTiempoSplits) ?? "—")
                        }
                        .monospacedDigit()
                        .filaTema(tema)
                    }
                } header: {
                    Text("Por fase")
                } footer: {
                    Text("Los parciales se calculan con los intentos válidos que usan las fases actuales.")
                }
            }
            .scrollContentBackground(.hidden)
        } else {
            ContentUnavailableView("Sin estadísticas de splits", systemImage: "chart.bar",
                                   description: Text("Completa una resolución para comparar tus parciales."))
        }
    }
}
