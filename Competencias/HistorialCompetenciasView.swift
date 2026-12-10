import SwiftUI

struct HistorialCompetenciasView: View {
    let historial: [CompetenciaSimulada]
    let diseno: DisenoApp
    let repetir: (ConfiguracionCompetencia) -> Bool
    let eliminar: (UUID) -> Void

    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    @State private var porEliminar: UUID?

    private var estiloRetro: Bool { diseno == .retro }

    var body: some View {
        Group {
            switch diseno {
            case .retro: listaRetro
            case .horizonte: listaHorizonte
            case .clasico: listaClasica
            }
        }
        .alert("¿Eliminar competencia?", isPresented: Binding(
            get: { porEliminar != nil },
            set: { if !$0 { porEliminar = nil } }
        ), presenting: porEliminar) { id in
            Button("Eliminar", role: .destructive) { eliminar(id) }
            Button("Cancelar", role: .cancel) {}
        } message: { _ in
            Text("Se eliminará esta competencia del historial.")
        }
    }

    // MARK: Clásico

    private var listaClasica: some View {
        List {
            if historial.isEmpty {
                ContentUnavailableView(
                    "Sin competencias",
                    systemImage: "trophy",
                    description: Text("Inicia una competencia para verla aquí.")
                )
                .listRowBackground(Color.clear)
            } else {
                ForEach(historial) { competencia in
                    enlace(competencia).filaTema(tema)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(tema.fondo)
        .foregroundStyle(tema.texto)
        .tint(tema.acento)
        .navigationTitle("Historial")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func filaClasica(_ competencia: CompetenciaSimulada) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(alignment: .firstTextBaseline) {
                Text(competencia.configuracion.categoria)
                    .font(.headline)
                Spacer(minLength: 8)
                estadoClasico(competencia)
            }
            HStack {
                Text(competencia.fecha, format: .dateTime.year(.twoDigits).month(.twoDigits).day(.twoDigits).hour().minute())
                    .font(.subheadline)
                    .monospacedDigit()
                    .foregroundStyle(tema.texto.opacity(0.7))
                Spacer(minLength: 8)
                Text(rondasTexto(competencia.rondas.count))
                    .font(.caption)
                    .foregroundStyle(tema.texto.opacity(0.65))
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }

    private func estadoClasico(_ competencia: CompetenciaSimulada) -> some View {
        let color = colorEstado(competencia.resultado)
        return Text(estadoTexto(competencia))
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(color.opacity(0.16), in: Capsule())
            .foregroundStyle(color)
    }

    // MARK: Retro

    private var listaRetro: some View {
        List {
            Group {
                EncabezadoRetro(titulo: "Historial", contador: historial.count) {}

                if historial.isEmpty {
                    VacioRetro(
                        icono: "trophy",
                        titulo: "Sin competencias",
                        mensaje: "Inicia una competencia para verla aquí."
                    )
                } else {
                    ForEach(historial) { competencia in
                        enlace(competencia)
                    }
                }
            }
            .listRowInsets(EdgeInsets(top: 8, leading: 17, bottom: 9, trailing: 17))
            .listRowSeparator(.hidden)
            .listRowBackground(Color.clear)
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(paleta.fondo)
        .foregroundStyle(paleta.texto)
        .tint(paleta.oscura ? paleta.lima : paleta.tinta)
    }

    private var listaHorizonte: some View {
        List {
            Group {
                if historial.isEmpty {
                    VacioHorizonte(
                        icono: "trophy",
                        titulo: "Sin competencias",
                        mensaje: "Inicia una competencia para verla aquí."
                    )
                } else {
                    ForEach(historial) { competencia in
                        enlace(competencia)
                    }
                }
            }
            .listRowInsets(EdgeInsets(top: 6, leading: 18, bottom: 6, trailing: 18))
            .listRowSeparator(.hidden)
            .listRowBackground(Color.clear)
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background { HorizontePaisajeView(modo: .sutil(altura: 110)) }
        .foregroundStyle(horizonte.texto)
        .tint(horizonte.acento)
        .navigationTitle("Historial")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func enlace(_ competencia: CompetenciaSimulada) -> some View {
        NavigationLink {
            DetalleCompetenciaView(
                competencia: competencia,
                diseno: diseno,
                repetir: repetir
            )
        } label: {
            switch diseno {
            case .retro: filaRetro(competencia)
            case .horizonte: filaHorizonte(competencia)
            case .clasico: filaClasica(competencia)
            }
        }
        .accessibilityIdentifier("competencia-historial-fila")
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button("Eliminar", systemImage: "trash") {
                porEliminar = competencia.id
            }
            .tint(.red)
            .accessibilityIdentifier("competencia-historial-borrar")
        }
    }

    private func filaHorizonte(_ competencia: CompetenciaSimulada) -> some View {
        let color = colorEstadoHorizonte(competencia.resultado, paleta: horizonte)
        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(competencia.configuracion.categoria)
                    .font(HorizonteTipografia.titulo(.title3, peso: .bold))
                Spacer(minLength: 6)
                Text(estadoTexto(competencia))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(color)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(color.opacity(horizonte.oscura ? 0.18 : 0.12), in: Capsule())
            }
            HStack {
                Text(competencia.fecha, format: .dateTime.year(.twoDigits).month(.twoDigits).day(.twoDigits).hour().minute())
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(horizonte.secundario)
                Spacer(minLength: 6)
                Text(rondasTexto(competencia.rondas.count))
                    .font(.caption)
                    .foregroundStyle(horizonte.secundario)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .superficieHorizonte(radio: 15)
        .accessibilityElement(children: .combine)
    }

    private func filaRetro(_ competencia: CompetenciaSimulada) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(competencia.configuracion.categoria)
                    .font(.title3.weight(.black))
                Spacer(minLength: 6)
                SelloRetro(
                    texto: Text(estadoTexto(competencia)),
                    color: colorEstadoRetro(competencia.resultado, paleta: paleta)
                )
            }
            HStack {
                Text(competencia.fecha, format: .dateTime.year(.twoDigits).month(.twoDigits).day(.twoDigits).hour().minute())
                    .font(.system(.subheadline, design: .monospaced))
                    .foregroundStyle(paleta.secundario)
                Spacer(minLength: 6)
                Text(rondasTexto(competencia.rondas.count))
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(paleta.secundario)
            }
        }
        .padding(11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .cajaRetro()
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Detalle

private struct DetalleCompetenciaView: View {
    let competencia: CompetenciaSimulada
    let diseno: DisenoApp
    let repetir: (ConfiguracionCompetencia) -> Bool

    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    @Environment(\.locale) private var locale
    @State private var errorRepetir = false

    var body: some View {
        Group {
            switch diseno {
            case .retro: detalleRetro
            case .horizonte: detalleHorizonte
            case .clasico: detalleClasico
            }
        }
    }

    // MARK: Clásico

    private var detalleClasico: some View {
        List {
            Section("Competencia") {
                LabeledContent("Categoría", value: competencia.configuracion.categoria)
                LabeledContent("Formato", value: competencia.configuracion.formato.rawValue)
                LabeledContent("Fecha", value: fechaTexto)
                LabeledContent("Estado") { Text(estadoTexto(competencia)) }
            }
            Section("Resumen") {
                MarcasCompetenciaView(competencia: competencia, diseno: .clasico)
            }

            ForEach(competencia.rondas.indices, id: \.self) { indice in
                let ronda = competencia.rondas[indice]
                Section {
                    if ronda.intentos.isEmpty {
                        Text("Sin intentos registrados")
                            .font(.footnote)
                            .foregroundStyle(tema.texto.opacity(0.65))
                    } else {
                        ForEach(ronda.intentos.indices, id: \.self) { intento in
                            filaIntento(ronda.intentos[intento], indice: intento)
                        }
                    }
                    LabeledContent(competencia.configuracion.formato.rawValue, value: ronda.promedio(formato: competencia.configuracion.formato).texto(locale: locale))
                    if let corte = corteEn(competencia.configuracion, indice: indice) {
                        LabeledContent("Meta", value: "\(ConfiguracionCompetencia.texto(corte, locale: locale)) s")
                    }
                } header: {
                    HStack {
                        Text(LocalizedStringKey(nombreRonda(competencia, indice: indice)))
                        Spacer(minLength: 8)
                        if ronda.confirmada {
                            Text("Confirmada")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.green)
                        }
                    }
                }
            }

            Section {
                Button(action: repetirConfiguracion) {
                    Label("Repetir configuración", systemImage: "arrow.counterclockwise")
                }
                if errorRepetir {
                    Text("No se pudo cargar la configuración.")
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(tema.fondo)
        .foregroundStyle(tema.texto)
        .tint(tema.acento)
        .navigationTitle("Detalle")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: Retro

    private var detalleRetro: some View {
        PantallaRetro {
            EncabezadoRetro(titulo: "Detalle") {}

            SeccionRetro(titulo: "Competencia", color: paleta.amarillo) {
                LabeledContent("Categoría", value: competencia.configuracion.categoria)
                LabeledContent("Formato", value: competencia.configuracion.formato.rawValue)
                LabeledContent("Fecha", value: fechaTexto)
                HStack {
                    Text("Estado")
                    Spacer(minLength: 8)
                    SelloRetro(
                        texto: Text(estadoTexto(competencia)),
                        color: colorEstadoRetro(competencia.resultado, paleta: paleta)
                    )
                }
            }

            SeccionRetro(titulo: "Resumen", color: paleta.menta) {
                MarcasCompetenciaView(competencia: competencia, diseno: .retro)
            }

            ForEach(competencia.rondas.indices, id: \.self) { indice in
                let ronda = competencia.rondas[indice]
                SeccionRetro(titulo: LocalizedStringKey(nombreRonda(competencia, indice: indice)), color: paleta.lavanda) {
                    if ronda.confirmada {
                        SelloRetro(texto: Text("Confirmada"), color: paleta.menta)
                    }
                    if ronda.intentos.isEmpty {
                        Text("Sin intentos registrados")
                            .font(.system(.subheadline, design: .monospaced))
                            .foregroundStyle(paleta.secundario)
                    } else {
                        ForEach(ronda.intentos.indices, id: \.self) { intento in
                            filaIntento(ronda.intentos[intento], indice: intento)
                        }
                    }
                    LabeledContent(competencia.configuracion.formato.rawValue, value: ronda.promedio(formato: competencia.configuracion.formato).texto(locale: locale))
                    if let corte = corteEn(competencia.configuracion, indice: indice) {
                        LabeledContent("Meta", value: "\(ConfiguracionCompetencia.texto(corte, locale: locale)) s")
                    }
                }
            }

            SeccionRetro(titulo: "Repetir", color: paleta.coral) {
                Button(action: repetirConfiguracion) {
                    Label("Repetir configuración", systemImage: "arrow.counterclockwise")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(BotonRetro(relleno: paleta.lima))
                if errorRepetir {
                    Text("No se pudo cargar la configuración.")
                        .font(.system(.subheadline, design: .monospaced))
                        .foregroundStyle(paleta.coral)
                }
            }
        }
        .background(paleta.fondo)
        .foregroundStyle(paleta.texto)
        .tint(paleta.oscura ? paleta.lima : paleta.tinta)
    }

    private var detalleHorizonte: some View {
        HorizontePantalla(alturaPaisaje: 110, sutil: true) {
            HorizonteSeccion(titulo: "Competencia") {
                LabeledContent("Categoría", value: competencia.configuracion.categoria)
                LabeledContent("Formato", value: competencia.configuracion.formato.rawValue)
                LabeledContent("Fecha", value: fechaTexto)
                HStack {
                    Text("Estado")
                    Spacer(minLength: 8)
                    let color = colorEstadoHorizonte(competencia.resultado, paleta: horizonte)
                    Text(estadoTexto(competencia))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(color)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(color.opacity(horizonte.oscura ? 0.18 : 0.12), in: Capsule())
                }
            }

            HorizonteSeccion(titulo: "Resumen") {
                MarcasCompetenciaView(competencia: competencia, diseno: .horizonte)
            }

            ForEach(competencia.rondas.indices, id: \.self) { indice in
                let ronda = competencia.rondas[indice]
                HorizonteSeccion(titulo: LocalizedStringKey(nombreRonda(competencia, indice: indice))) {
                    if ronda.confirmada {
                        Text("Confirmada")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(horizonte.positivo)
                    }
                    if ronda.intentos.isEmpty {
                        Text("Sin intentos registrados")
                            .font(.subheadline)
                            .foregroundStyle(horizonte.secundario)
                    } else {
                        ForEach(ronda.intentos.indices, id: \.self) { intento in
                            filaIntento(ronda.intentos[intento], indice: intento)
                        }
                    }
                    LabeledContent(competencia.configuracion.formato.rawValue, value: ronda.promedio(formato: competencia.configuracion.formato).texto(locale: locale))
                    if let corte = corteEn(competencia.configuracion, indice: indice) {
                        LabeledContent("Meta", value: "\(ConfiguracionCompetencia.texto(corte, locale: locale)) s")
                    }
                }
            }

            Button(action: repetirConfiguracion) {
                Label("Repetir configuración", systemImage: "arrow.counterclockwise")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(BotonHorizonte(estilo: .primario))

            if errorRepetir {
                Text("No se pudo cargar la configuración.")
                    .font(.footnote)
                    .foregroundStyle(horizonte.peligro)
            }
        }
        .foregroundStyle(horizonte.texto)
        .tint(horizonte.acento)
        .navigationTitle("Detalle")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: Lógica

    private func filaIntento(_ intento: Tiempo, indice: Int) -> some View {
        DisclosureGroup {
            Text(intento.scramble).font(.footnote.monospaced()).textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
        } label: {
            LabeledContent("Intento \(indice + 1)", value: RondaCompetencia.textoIntento(intento, locale: locale))
                .monospacedDigit()
        }
    }

    private var fechaTexto: String {
        competencia.fecha.formatted(date: .abbreviated, time: .shortened)
    }

    private func repetirConfiguracion() {
        errorRepetir = false
        if !repetir(competencia.configuracion) {
            errorRepetir = true
        }
    }
}

// MARK: - Ayudas compartidas

private func estadoTexto(_ competencia: CompetenciaSimulada) -> LocalizedStringKey {
    guard let resultado = competencia.resultado else { return "En curso" }
    switch resultado {
    case .campeon:
        return "Campeón"
    case .finalista:
        return "Finalista"
    case .eliminado(let ronda):
        return "Eliminado en ronda \(ronda + 1)"
    }
}

private func rondasTexto(_ cantidad: Int) -> LocalizedStringKey {
    cantidad == 1 ? "1 ronda" : "\(cantidad) rondas"
}

private func nombreRonda(_ competencia: CompetenciaSimulada, indice: Int) -> String {
    let nombres = ConfiguracionCompetencia.nombresRondas(competencia.configuracion.cortes.count)
    guard nombres.indices.contains(indice) else { return "Ronda \(indice + 1)" }
    return nombres[indice]
}

private func corteEn(_ configuracion: ConfiguracionCompetencia, indice: Int) -> Int? {
    guard configuracion.cortes.indices.contains(indice) else { return nil }
    return configuracion.cortes[indice]
}

private func colorEstado(_ resultado: ResultadoCompetencia?) -> Color {
    switch resultado {
    case .campeon: .green
    case .finalista: .orange
    case .eliminado: .red
    case nil: .gray
    }
}

private func colorEstadoRetro(_ resultado: ResultadoCompetencia?, paleta: PaletaRetro) -> Color {
    switch resultado {
    case .campeon: paleta.lima
    case .finalista: paleta.amarillo
    case .eliminado: paleta.coral
    case nil: paleta.secundario
    }
}

private func colorEstadoHorizonte(_ resultado: ResultadoCompetencia?, paleta: PaletaHorizonte) -> Color {
    switch resultado {
    case .campeon: paleta.positivo
    case .finalista: paleta.advertencia
    case .eliminado: paleta.peligro
    case nil: paleta.secundario
    }
}
