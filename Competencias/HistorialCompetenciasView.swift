import SwiftUI

struct HistorialCompetenciasView: View {
    let historial: [CompetenciaSimulada]
    let diseno: DisenoApp
    let repetir: (ConfiguracionCompetencia) async -> Bool
    let eliminar: (UUID) -> Void

    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon
    @State private var porEliminar: UUID?
    @State private var detalleTerminal: CompetenciaSimulada?
    let cerrar: () -> Void

    private var estiloRetro: Bool { diseno == .retro }

    var body: some View {
        Group {
            switch diseno {
            case .retro: listaRetro
            case .horizonte: listaHorizonte
            case .plumon: listaPlumon
            case .terminal: listaTerminal
            case .diario, .arcade, .ticket, .plano: listaTematica
            case .clasico: listaClasica
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .alert("¿Eliminar competencia?", isPresented: Binding(
            get: { diseno != .terminal && porEliminar != nil },
            set: { if diseno != .terminal && !$0 { porEliminar = nil } }
        ), presenting: porEliminar) { id in
            Button("Eliminar", role: .destructive) { eliminar(id) }
            Button("Cancelar", role: .cancel) {}
        } message: { _ in
            Text("Se eliminará esta competencia del historial.")
        }
    }

    private var listaTematica: some View {
        let paleta = tema.paletaDiario
        return PantallaConCabeceraDesplazable {
            switch diseno {
            case .arcade:
                CabeceraArcade(titulo: "Historial", volver: { cerrar() }) {}
                    .background { FondoArcade(paleta: tema.paletaArcade).ignoresSafeArea(edges: .top) }
            case .ticket:
                CabeceraTicket(titulo: "Historial", volver: { cerrar() }) {}
            case .plano:
                CabeceraPlano(titulo: "Historial", volver: { cerrar() }) {}
            default:
                CabeceraDiario(titulo: "Historial", volver: { cerrar() }, iconoVolver: "chevron.left", tintaVolver: .cobalto) {}
                    .background { FondoPapelDiario(paleta: paleta).ignoresSafeArea(edges: .top) }
            }
        } contenido: {
            if historial.isEmpty {
                VStack(spacing: 12) {
                    insigniaHistorial
                        .accessibilityHidden(true)
                    Text("Sin competencias").font(fuenteEstadoVacio)
                    Text("Inicia una competencia para verla aquí.")
                        .font(.system(size: 13.5))
                        .foregroundStyle(colorEstadoVacio)
                }
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
                .padding(.vertical, 28)
                .frame(maxWidth: .infinity)
                .panelDiarioOArcade(tema)
                .padding(.horizontal, 32)
                .padding(.vertical, 44)
                .entradaPanelMovimiento()
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(historial) { competencia in
                        enlace(competencia)
                            .padding(12)
                            .panelDiarioOArcade(tema)
                    }
                }
                .padding(16)
            }
        }
        .foregroundStyle(tema.texto)
        .background {
            switch diseno {
            case .ticket: FondoTicket(paleta: tema.paletaTicket).ignoresSafeArea()
            case .plano: FondoPlano(paleta: tema.paletaPlano).ignoresSafeArea()
            default: tema.fondo.ignoresSafeArea()
            }
        }
        .toolbar(.hidden, for: .navigationBar)
    }

    private var fuenteEstadoVacio: Font {
        switch diseno {
        case .ticket: FuenteTicket.titulo(22)
        case .plano: FuentePlano.titulo(20)
        default: FuenteDiario.negrita.font(18)
        }
    }

    private var colorEstadoVacio: Color {
        switch diseno {
        case .ticket: tema.paletaTicket.secundario
        case .plano: tema.paletaPlano.secundario
        default: tema.paletaDiario.secundario
        }
    }

    @ViewBuilder
    private var insigniaHistorial: some View {
        let icono = GlifoTerminal(sistema: "trophy", tamano: 22).frame(width: 48, height: 48)
        switch diseno {
        case .ticket:
            let paleta = tema.paletaTicket
            icono.foregroundStyle(paleta.tinta(.indigo))
                .marcoTicket(paleta, corte: .esquinas, fondo: paleta.suave(.indigo))
        case .plano:
            let paleta = tema.paletaPlano
            icono.foregroundStyle(paleta.cian)
                .placaPlano(paleta, fondo: paleta.suave(paleta.cian), borde: paleta.cian, corte: 6)
        default:
            let paleta = tema.paletaDiario
            icono.foregroundStyle(paleta.acento(.cobalto))
                .recorteDiario(paleta, tinta: .cobalto, radio: 6, sombra: 0)
        }
    }

    private var listaTerminal: some View {
        let paleta = tema.paletaTerminal
        return Group {
            if historial.isEmpty {
                PantallaConCabeceraDesplazable {
                    tituloTerminal
                } contenido: {
                    VacioTerminal(icono: "trophy", titulo: "Sin competencias",
                                  descripcion: "Inicia una competencia para verla aquí.")
                        .padding(.horizontal, 32)
                        .padding(.vertical, 44)
                }
            } else {
                List {
                    tituloTerminal.filaCabeceraDesplazable()
                    ForEach(historial) { competencia in
                        Button { detalleTerminal = competencia } label: { filaTerminal(competencia) }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("competencia-historial-fila")
                            .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button("Eliminar", systemImage: "trash") { porEliminar = competencia.id }
                                    .tint(paleta.rojo)
                                    .accessibilityIdentifier("competencia-historial-borrar")
                            }
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            }
        }
        .background(paleta.fondo)
        .foregroundStyle(paleta.texto)
        .toolbar(.hidden, for: .navigationBar)
        .hojaTerminal(item: $detalleTerminal, tema: tema) { competencia in
            DialogoHistorialTerminal(competencia: competencia, repetir: repetir)
        }
        .hojaTerminal(presentada: Binding(
            get: { porEliminar != nil }, set: { if !$0 { porEliminar = nil } }
        ), tema: tema) {
            if let porEliminar {
                DialogoTerminal(titulo: "Eliminar competencia",
                                mensaje: "¿Eliminar esta competencia del historial?",
                                accion: "Eliminar", destructiva: true, superficie: true) {
                    self.porEliminar = nil
                } confirmar: {
                    eliminar(porEliminar)
                    self.porEliminar = nil
                }
            }
        }
    }

    private var tituloTerminal: some View {
        PestanaTerminal(titulo: Text("Historial"), volver: { cerrar() }) {}
    }

    private func filaTerminal(_ competencia: CompetenciaSimulada) -> some View {
        let paleta = tema.paletaTerminal
        let color = switch competencia.resultado {
        case .campeon: paleta.verde
        case .eliminado: paleta.rojo
        case .finalista, nil: paleta.oro
        }
        return HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(competencia.configuracion.categoria)
                        .font(TerminalFuente.negrita.font(16))
                    Spacer(minLength: 6)
                    Text(estadoTexto(competencia))
                        .font(TerminalFuente.negrita.font(11))
                        .foregroundStyle(color)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(color.opacity(0.16))
                        .overlay { Rectangle().strokeBorder(color.opacity(0.6), lineWidth: 1) }
                        .lineLimit(1)
                }
                HStack {
                    Text(competencia.fecha, format: .dateTime.year(.twoDigits).month(.twoDigits).day(.twoDigits).hour().minute())
                    Spacer(minLength: 8)
                    Text(rondasTexto(competencia.rondas.count))
                }
                .font(TerminalFuente.media.font(12))
                .foregroundStyle(paleta.secundario)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 9)
            .panelTerminal(paleta)
            GlifoTerminal(sistema: "chevron.right", tamano: 20)
                .foregroundStyle(paleta.secundario)
        }
        .contentShape(Rectangle())
    }

    // MARK: Clásico

    private var listaClasica: some View {
        List {
            CabeceraNativaDesplazable(titulo: Text("Historial"), alineacion: .leading) {
                BotonCabeceraClasica(titulo: "Volver", icono: "chevron.left") { cerrar() }
            }
            .filaCabeceraDesplazable()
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
                EncabezadoRetro(titulo: "Historial", contador: historial.count) {
                    IconoBotonRetro(titulo: "Volver", icono: "chevron.left", relleno: paleta.naranja) { cerrar() }
                }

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
        .animarMovimiento(.estructura, valor: historial.map(\.id))
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(paleta.fondo)
        .foregroundStyle(paleta.texto)
        .tint(paleta.oscura ? paleta.lima : paleta.tinta)
    }

    private var listaHorizonte: some View {
        List {
            HorizonteEncabezado(titulo: "Historial") {
                IconoBotonHorizonte(titulo: "Volver", icono: "chevron.left") { cerrar() }
            }
            .filaCabeceraDesplazable()
            .padding(.horizontal, 18)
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
    }

    // MARK: Plumón

    private var listaPlumon: some View {
        List {
            PlumonEncabezado(titulo: "Historial") {
                IconoBotonPlumon(titulo: "Volver", icono: "chevron.left", semilla: 1401) { cerrar() }
            }
            .filaCabeceraDesplazable()
            .padding(.horizontal, 18)
            Group {
                if historial.isEmpty {
                    VacioPlumon(
                        icono: "trophy",
                        titulo: "Sin competencias",
                        mensaje: "Inicia una competencia para verla aquí.",
                        semilla: 1401
                    )
                } else {
                    ForEach(Array(historial.enumerated()), id: \.element.id) { idx, competencia in
                        VStack(spacing: 0) {
                            if idx > 0 {
                                PlumonDivisorCorto(semilla: semillaPlumonEstable(competencia.id, salto: 41))
                            }
                            enlace(competencia)
                        }
                    }
                }
            }
            .listRowInsets(EdgeInsets(top: 4, leading: 18, bottom: 4, trailing: 18))
            .listRowSeparator(.hidden)
            .listRowBackground(Color.clear)
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(plumon.fondo)
        .foregroundStyle(plumon.tinta)
        .tint(plumon.azul)
        .toolbarBackground(plumon.fondo, for: .navigationBar)
        .toolbarColorScheme(plumon.oscura ? .dark : .light, for: .navigationBar)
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
            case .plumon: filaPlumon(competencia)
            case .clasico, .terminal, .diario, .arcade, .ticket, .plano: filaClasica(competencia)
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

    private func filaPlumon(_ competencia: CompetenciaSimulada) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .center, spacing: 10) {
                Text(competencia.configuracion.categoria)
                    .font(PlumonTipografia.titulo(.title3, peso: .bold))
                    .foregroundStyle(plumon.tinta)
                Spacer(minLength: 8)
                MarcaEstadoCompetenciaPlumon(
                    estado: .desde(competencia.resultado),
                    semilla: semillaPlumonEstable(competencia.id, salto: 43)
                )
            }
            HStack {
                Text(competencia.fecha, format: .dateTime.year(.twoDigits).month(.twoDigits).day(.twoDigits).hour().minute())
                    .font(PlumonTipografia.cifra(.caption, peso: .medium))
                    .monospacedDigit()
                    .foregroundStyle(plumon.secundario)
                Spacer(minLength: 8)
                Text(rondasTexto(competencia.rondas.count))
                    .font(PlumonTipografia.etiqueta(.caption, peso: .semibold))
                    .foregroundStyle(plumon.secundario)
            }
        }
        .padding(.horizontal, 2)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Detalle

private struct DetalleCompetenciaView: View {
    let competencia: CompetenciaSimulada
    let diseno: DisenoApp
    let repetir: (ConfiguracionCompetencia) async -> Bool

    @Environment(\.dismiss) private var cerrar
    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon
    @Environment(\.locale) private var locale
    @State private var errorRepetir = false

    var body: some View {
        Group {
            switch diseno {
            case .retro: detalleRetro
            case .horizonte: detalleHorizonte
            case .plumon: detallePlumon
            case .clasico, .terminal, .diario, .arcade, .ticket, .plano: detalleClasico
            }
        }
        .toolbar(.hidden, for: .navigationBar)
    }

    // MARK: Clásico

    private var detalleClasico: some View {
        List {
            CabeceraNativaDesplazable(titulo: Text("Detalle"), alineacion: .leading) {
                BotonCabeceraClasica(titulo: "Volver", icono: "chevron.left") { cerrar() }
            }
            .filaCabeceraDesplazable()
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
    }

    // MARK: Plumón

    private var detallePlumon: some View {
        PlumonPantalla {
            PlumonEncabezado(titulo: "Detalle") {
                IconoBotonPlumon(titulo: "Volver", icono: "chevron.left", semilla: 1410) { cerrar() }
            }
            PlumonSeccion(titulo: "Competencia", semilla: 1411) {
                filaPlumonDato("Categoría", valor: competencia.configuracion.categoria)
                PlumonDivisorTrazo(semilla: 1413, grosor: 2.0, corto: false)
                filaPlumonDato("Formato", valor: competencia.configuracion.formato.rawValue)
                PlumonDivisorTrazo(semilla: 1415, grosor: 2.0, corto: false)
                filaPlumonDato("Fecha", valor: fechaTexto)
                PlumonDivisorTrazo(semilla: 1417, grosor: 2.0, corto: false)
                HStack {
                    Text("Estado")
                        .font(PlumonTipografia.etiqueta(.subheadline, peso: .semibold))
                        .foregroundStyle(plumon.secundario)
                    Spacer(minLength: 8)
                    MarcaEstadoCompetenciaPlumon(
                        estado: .desde(competencia.resultado),
                        semilla: 1419
                    )
                }
            }

            PlumonSeccion(titulo: "Resumen", semilla: 1421, paddingInterno: 6) {
                MarcasCompetenciaView(competencia: competencia, diseno: .plumon)
            }

            ForEach(competencia.rondas.indices, id: \.self) { indice in
                let ronda = competencia.rondas[indice]
                let promedio = ronda.promedio(formato: competencia.configuracion.formato)
                let clasifica = competencia.clasifica(ronda: ronda)
                let colorProm: Color = promedio == .dnf ? plumon.rojo : (clasifica ? plumon.verde : plumon.tinta)

                PlumonSeccion(
                    titulo: LocalizedStringKey(nombreRonda(competencia, indice: indice)),
                    semilla: 1431 &+ indice * 29
                ) {
                    if ronda.confirmada {
                        HStack(spacing: 5) {
                            PlumonCheckForma(semilla: 1433 &+ indice * 7, grosor: 2.1)
                                .fill(plumon.verde)
                                .frame(width: 13, height: 13)
                                .accessibilityHidden(true)
                            Text("Confirmada")
                                .font(PlumonTipografia.etiqueta(.caption, peso: .bold))
                                .foregroundStyle(plumon.verde)
                        }
                    }

                    if ronda.intentos.isEmpty {
                        Text("Sin intentos registrados")
                            .font(PlumonTipografia.etiqueta(.subheadline, peso: .regular))
                            .foregroundStyle(plumon.secundario)
                    } else {
                        VStack(spacing: 0) {
                            ForEach(ronda.intentos.indices, id: \.self) { intento in
                                if intento > 0 {
                                    PlumonDivisorTrazo(
                                        semilla: 1440 &+ indice * 31 &+ intento * 7,
                                        grosor: 1.6,
                                        corto: false
                                    )
                                }
                                let item = ronda.intentos[intento]
                                let colorIntento: Color = item.penalizacion == .dnf
                                    ? plumon.rojo
                                    : (item.penalizacion == .masDos ? plumon.amarilloTexto : plumon.tinta)
                                DisclosureGroup {
                                    Text(item.scramble)
                                        .font(.footnote.monospaced())
                                        .foregroundStyle(plumon.secundario)
                                        .textSelection(.enabled)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .padding(.top, 4)
                                } label: {
                                    HStack {
                                        Text("Intento \(intento + 1)")
                                            .font(PlumonTipografia.etiqueta(.subheadline, peso: .semibold))
                                            .foregroundStyle(plumon.secundario)
                                        Spacer(minLength: 8)
                                        Text(RondaCompetencia.textoIntento(item, locale: locale))
                                            .font(PlumonTipografia.cifra(.subheadline, peso: .bold))
                                            .monospacedDigit()
                                            .foregroundStyle(colorIntento)
                                    }
                                }
                                .tint(plumon.azul)
                                .padding(.vertical, 6)
                            }
                        }
                    }

                    PlumonDivisorTrazo(semilla: 1470 &+ indice * 13, grosor: 2.0, corto: false)

                    HStack {
                        Text(competencia.configuracion.formato.rawValue)
                            .font(PlumonTipografia.etiqueta(.subheadline, peso: .semibold))
                            .foregroundStyle(plumon.secundario)
                        Spacer(minLength: 8)
                        Text(promedio.texto(locale: locale))
                            .font(PlumonTipografia.cifra(.headline, peso: .bold))
                            .monospacedDigit()
                            .foregroundStyle(colorProm)
                    }

                    if let corte = corteEn(competencia.configuracion, indice: indice) {
                        filaPlumonDato("Meta", valor: "\(ConfiguracionCompetencia.texto(corte, locale: locale)) s")
                    }
                }
            }

            Button(action: repetirConfiguracion) {
                Label("Repetir configuración", systemImage: "arrow.counterclockwise")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(BotonPlumon(color: plumon.azul, semilla: 1491))

            if errorRepetir {
                Text("No se pudo cargar la configuración.")
                    .font(PlumonTipografia.etiqueta(.footnote, peso: .semibold))
                    .foregroundStyle(plumon.rojo)
            }
        }
        .foregroundStyle(plumon.tinta)
        .tint(plumon.azul)
        .toolbarBackground(plumon.fondo, for: .navigationBar)
        .toolbarColorScheme(plumon.oscura ? .dark : .light, for: .navigationBar)
    }

    private func filaPlumonDato(_ titulo: LocalizedStringKey, valor: String) -> some View {
        HStack {
            Text(titulo)
                .font(PlumonTipografia.etiqueta(.subheadline, peso: .semibold))
                .foregroundStyle(plumon.secundario)
            Spacer(minLength: 8)
            Text(valor)
                .font(PlumonTipografia.cifra(.subheadline, peso: .bold))
                .monospacedDigit()
                .foregroundStyle(plumon.tinta)
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: Retro

    private var detalleRetro: some View {
        PantallaRetro {
            EncabezadoRetro(titulo: "Detalle") {
                IconoBotonRetro(titulo: "Volver", icono: "chevron.left", relleno: paleta.naranja) { cerrar() }
            }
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
            HorizonteEncabezado(titulo: "Detalle") {
                IconoBotonHorizonte(titulo: "Volver", icono: "chevron.left") { cerrar() }
            }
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
        Task {
            if !(await repetir(competencia.configuracion)) {
                errorRepetir = true
            }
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


private struct DialogoHistorialTerminal: View {
    let competencia: CompetenciaSimulada
    let repetir: (ConfiguracionCompetencia) async -> Bool
    @Environment(\.temaApp) private var tema
    @Environment(\.cerrarHojaTerminal) private var cerrar
    @Environment(\.locale) private var locale

    var body: some View {
        let paleta = tema.paletaTerminal
        GeometryReader { espacio in
            ZStack {
                Color.black.opacity(0.60)
                    .ignoresSafeArea()
                    .onTapGesture(perform: cerrar)
                    .accessibilityHidden(true)
                    .aparicionHojaTerminal()
                VStack(alignment: .leading, spacing: 16) {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Detalle de competencia")
                                .font(.system(size: 24, weight: .semibold))
                                .accessibilityAddTraits(.isHeader)
                            Text(competencia.fecha, format: .dateTime.year(.twoDigits).month(.twoDigits).day(.twoDigits).hour().minute())
                                .font(TerminalFuente.media.font(14))
                            MarcasCompetenciaView(competencia: competencia, diseno: .terminal)
                            ForEach(competencia.rondas.indices, id: \.self) { indice in
                                let ronda = competencia.rondas[indice]
                                VStack(alignment: .leading, spacing: 6) {
                                    EncabezadoPanelTerminal(titulo: LocalizedStringKey(nombreRonda(competencia, indice: indice)),
                                                            acento: paleta.oro)
                                    Text(ronda.promedio(formato: competencia.configuracion.formato).texto(locale: locale))
                                        .font(TerminalFuente.negrita.font(18))
                                        .padding(.horizontal, 12)
                                        .padding(.bottom, 8)
                                }
                                .panelTerminal(paleta)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .scrollBounceBehavior(.basedOnSize)
                    .frame(maxHeight: espacio.size.height * 0.56)
                    HStack(spacing: 24) {
                        Spacer(minLength: 0)
                        Button("Cerrar", action: cerrar)
                        Button("Repetir") {
                            cerrar()
                            Task { _ = await repetir(competencia.configuracion) }
                        }
                    }
                    .font(.system(size: 14, weight: .semibold))
                    .buttonStyle(.plain)
                    .frame(minHeight: 44)
                }
                .padding(24)
                .frame(maxWidth: 344)
                .background(paleta.superficie)
                .padding(.horizontal, 24)
                .aparicionHojaTerminal(escala: 0.94)
                .accessibilityAction(.escape, cerrar)
            }
        }
        .foregroundStyle(tema.texto)
    }
}
