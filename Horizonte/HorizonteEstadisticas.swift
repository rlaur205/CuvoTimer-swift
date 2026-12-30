import SwiftUI
import Charts

struct HorizonteEstadisticas: View {
    @ObservedObject var vm: RubikViewModel
    @State private var seleccionado: SeleccionPromedio?

    var body: some View {
        HorizonteContenidoEstadisticas(tiempos: vm.sesionActual.tiempos, categoria: vm.sesionActual.categoria,
                                        resumenTiempos: vm.resumenEstadistico, mejores: vm.recordsEstadisticos,
                                        revision: vm.revisionEstadisticas, abrirPromedio: { seleccionado = $0 })
            .hojaPromedio(item: $seleccionado) { HorizonteListaPromedio(vm: vm, seleccion: $0) }
            .task(id: vm.revisionEstadisticas) { await vm.cargarRecordsEstadisticos() }
    }
}

struct HorizonteContenidoEstadisticas: View {
    @ScaledMetric(relativeTo: .subheadline) private var sinDatoTamano: CGFloat = 21.75
    @ScaledMetric(relativeTo: .title3) private var valorTamano: CGFloat = 29
    @ScaledMetric(relativeTo: .headline) private var metricaTamano: CGFloat = 24.65
    @ScaledMetric(relativeTo: .caption) private var etiquetaTamano: CGFloat = 13.2
    @ScaledMetric(relativeTo: .caption2) private var etiquetaPequena: CGFloat = 12.1
    let tiempos: [Tiempo]
    let categoria: String
    let resumenTiempos: ResumenEstadisticasPractica
    let mejores: [Int: ResultadoPB]
    var revision = 0
    var antesDeProgreso: AnyView? = nil
    var abrirPromedio: ((SeleccionPromedio) -> Void)? = nil
    @Environment(\.horizonte) private var paleta
    @Environment(\.dynamicTypeSize) private var tipoDinamico

    private let cantidades = [3] + ventanasAoEstadisticas

    private struct ItemEditorial: Identifiable {
        let id: String
        let titulo: String
        let valor: String
        let ventana: SeleccionPromedio?
        let cargaVentana: (() -> SeleccionPromedio?)?

        var tieneDetalle: Bool { ventana != nil || cargaVentana != nil }

        init(id: String, titulo: String, valor: String, ventana: SeleccionPromedio?, cargaVentana: (() -> SeleccionPromedio?)? = nil) {
            self.id = id
            self.titulo = titulo
            self.valor = valor
            self.ventana = ventana
            self.cargaVentana = cargaVentana
        }
    }

    var body: some View {
        HorizontePantalla(alturaPaisaje: 126, sutil: true, margenSuperior: 13) {
            if !tiempos.isEmpty {
                VStack(alignment: .leading, spacing: 17) {
                    encabezado
                    resumen
                }
                promedios
                records
                antesDeProgreso
                progreso
            } else {
                encabezado
            }
        }
        .overlay {
            if tiempos.isEmpty {
                TarjetaEstadoVacio(diseno: .horizonte, contenido: .estadisticas)
                    .padding(.top, 72)
                    .padding(.bottom, 52)
            }
        }
        .animarMovimiento(.estructura, valor: tiempos.isEmpty)
    }

    private var encabezado: some View {
        HorizonteEncabezado(titulo: "Estadísticas") {
            if !categoria.isEmpty { Text(categoria)
                .font(.caption.weight(.bold))
                .foregroundStyle(paleta.lavanda)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(paleta.superficie, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(paleta.lavanda.opacity(0.50), lineWidth: 1)
                } }
        }
    }

    private var resumen: some View {
        let media = EstiloVisual.promedio(resumenTiempos.media, formato: .compacto)
        let mejor = resumenTiempos.mejor?.texto(largo: false, formato: .compacto) ?? "—"
        let peor = resumenTiempos.peor?.texto(largo: false, formato: .compacto) ?? "—"

        return HorizonteSeccion(titulo: nil, tono: .coral, paddingInterno: 0, escalaTitulo: 1.05) {
            HStack(spacing: 0) {
                metricaDestacada("Solves", valor: "\(tiempos.count)", color: paleta.lavanda)
                HorizonteSeparador(vertical: true)
                metricaDestacada("Media", valor: media, color: paleta.acento)
            }
            .fixedSize(horizontal: false, vertical: true)

            HorizonteSeparador()

            HStack(spacing: 0) {
                metricaSecundaria("Mejor tiempo", valor: mejor, colorValor: paleta.positivo)
                HorizonteSeparador(vertical: true)
                metricaSecundaria("Peor tiempo", valor: peor, colorValor: paleta.peligro)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var promedios: some View {
        var items: [ItemEditorial] = [
            ItemEditorial(
                id: "ultimo",
                titulo: "Último",
                valor: tiempos.last?.texto(largo: false, formato: .compacto) ?? "—",
                ventana: nil
            )
        ]
        for cantidad in cantidades {
            let tipo: TipoPromedioEstadistico = cantidad == 3 ? .mo3 : .ao(cantidad)
            let resultado = resumenTiempos.actuales[cantidad] ?? .insuficiente
            let disponible = resultado != .insuficiente && tiempos.count >= cantidad
            items.append(ItemEditorial(
                id: "act-\(cantidad)",
                titulo: tipo.titulo,
                valor: EstiloVisual.promedio(resultado, formato: .compacto),
                ventana: nil,
                cargaVentana: disponible ? { [tiempos] in
                    let ventana = Array(tiempos.suffix(cantidad))
                    return ventana.isEmpty ? nil : SeleccionPromedio(promedio: tipo, tiempos: ventana, resultado: resultado, esRecord: false)
                } : nil
            ))
        }

        return HorizonteSeccion(titulo: "Promedios actuales", tono: .lavanda, paddingInterno: 0, escalaTitulo: 1.05) {
            cuadriculaEditorial(items: items, colorChevron: paleta.lavanda)
        }
    }

    private var records: some View {
        var items: [ItemEditorial] = cantidades.map { cantidad in
            let tipo: TipoPromedioEstadistico = cantidad == 3 ? .mo3 : .ao(cantidad)
            let pb = mejores[cantidad] ?? .insuficiente
            return ItemEditorial(
                id: "pb-\(cantidad)",
                titulo: tipo.titulo,
                valor: EstiloVisual.promedio(pb.resultado, formato: .compacto),
                ventana: pb.tiempos.isEmpty ? nil : SeleccionPromedio(promedio: tipo, tiempos: pb.tiempos, resultado: pb.resultado, esRecord: true)
            )
        }
        items.append(ItemEditorial(
            id: "desviacion",
            titulo: "Desviación",
            valor: resumenTiempos.desviacion,
            ventana: nil
        ))

        return HorizonteSeccion(titulo: "Récords personales", tono: .dorado, paddingInterno: 0, escalaTitulo: 1.05) {
            cuadriculaEditorial(items: items, colorChevron: paleta.dorado)
        }
    }

    @ViewBuilder
    private func cuadriculaEditorial(items: [ItemEditorial], colorChevron: Color) -> some View {
        if tipoDinamico.isAccessibilitySize {
            VStack(spacing: 0) {
                ForEach(Array(items.enumerated()), id: \.element.id) { idx, item in
                    if idx > 0 {
                        HorizonteSeparador()
                    }
                    celdaEditorial(item, colorChevron: colorChevron)
                }
            }
        } else {
            let filas = stride(from: 0, to: items.count, by: 2).map { indice in
                Array(items[indice..<min(indice + 2, items.count)])
            }
            VStack(spacing: 0) {
                ForEach(Array(filas.enumerated()), id: \.offset) { filaIdx, fila in
                    if filaIdx > 0 {
                        HorizonteSeparador()
                    }
                    HStack(spacing: 0) {
                        celdaEditorial(fila[0], colorChevron: colorChevron)
                        HorizonteSeparador(vertical: true)
                        if fila.count > 1 {
                            celdaEditorial(fila[1], colorChevron: colorChevron)
                        } else {
                            Color.clear.frame(maxWidth: .infinity)
                        }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    @ViewBuilder
    private func celdaEditorial(_ item: ItemEditorial, colorChevron: Color) -> some View {
        let sinDato = item.valor == "—"
        let contenido = VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 4) {
                Text(LocalizedStringKey(item.titulo))
                    .font(.system(size: etiquetaPequena, weight: .semibold))
                    .tracking(0.3)
                    .foregroundStyle(sinDato ? paleta.terciario : paleta.secundario)
                Spacer(minLength: 0)
                if item.tieneDetalle {
                    Image(systemName: "chevron.right")
                        .font(.system(size: etiquetaPequena, weight: .semibold))
                        .foregroundStyle(colorChevron)
                        .accessibilityHidden(true)
                }
            }
            Text(item.valor)
                .font(.system(size: sinDato ? sinDatoTamano : valorTamano, weight: sinDato ? .regular : .bold, design: .serif))
                .monospacedDigit()
                .foregroundStyle(sinDato ? paleta.terciario : (item.valor == "DNF" ? paleta.peligro : paleta.texto))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)

        if item.tieneDetalle {
            Button {
                if let ventana = item.ventana ?? item.cargaVentana?() { abrirPromedio?(ventana) }
            } label: {
                contenido
            }
            .buttonStyle(.plain)
            .accessibilityHint("Muestra los tiempos del promedio")
        } else {
            contenido
        }
    }

    private var progreso: some View {
        HorizonteSeccion(titulo: "Progreso", tono: .teal, escalaTitulo: 1.05) {
            GraficoProgresoHorizonte(
                tiempos: tiempos,
                revision: revision,
                paleta: paleta
            )
            .equatable()
        }
    }

    private struct GraficoProgresoHorizonte: View, Equatable {
        let tiempos: [Tiempo]
        let revision: Int
        let paleta: PaletaHorizonte

        @Environment(\.colorScheme) private var esquema

        nonisolated static func == (lhs: Self, rhs: Self) -> Bool {
            lhs.revision == rhs.revision
                && lhs.tiempos.count == rhs.tiempos.count
                && lhs.paleta == rhs.paleta
        }

        var body: some View {
            if let serie = SerieProgresoGrafico(tiempos: tiempos) {
                let coloresArea: [Color] = [
                    paleta.acento.opacity(paleta.oscura ? 0.28 : 0.22),
                    paleta.lavanda.opacity(paleta.oscura ? 0.12 : 0.08),
                    .clear
                ]
                let gradiente = LinearGradient(
                    colors: coloresArea,
                    startPoint: .top,
                    endPoint: .bottom
                )
                let trazo = StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round)
                let tamanoPunto: CGFloat = serie.puntos.count > 45 ? 10 : 22

                Chart(serie.anclas) { punto in
                    AreaMark(
                        x: .value("Resolución", punto.indice),
                        y: .value("Segundos", punto.value)
                    )
                    .foregroundStyle(gradiente)
                    .opacity(0)
                    .accessibilityHidden(true)

                    LineMark(
                        x: .value("Resolución", punto.indice),
                        y: .value("Segundos", punto.value)
                    )
                    .lineStyle(trazo)
                    .foregroundStyle(paleta.acento)
                    .opacity(0)
                    .accessibilityHidden(true)

                    PointMark(
                        x: .value("Resolución", punto.indice),
                        y: .value("Segundos", punto.value)
                    )
                    .symbolSize(tamanoPunto)
                    .foregroundStyle(paleta.dorado)
                    .opacity(0)
                    .accessibilityHidden(true)
                }
                .chartYScale(domain: .automatic(includesZero: false))
                .chartXAxis {
                    AxisMarks { _ in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.7))
                            .foregroundStyle(paleta.separador)
                        AxisValueLabel()
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(paleta.secundario)
                    }
                }
                .chartYAxis {
                    AxisMarks { _ in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.7))
                            .foregroundStyle(paleta.separador)
                        AxisValueLabel()
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(paleta.secundario)
                    }
                }
                .chartXAxisLabel {
                    Text("Resolución")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(paleta.secundario)
                }
                .chartYAxisLabel {
                    Text("Segundos")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(paleta.secundario)
                }
                .chartOverlay { proxy in
                    GeometryReader { geo in
                        if let plotAnchor = proxy.plotFrame,
                           let posMin = proxy.position(for: (x: serie.xMin, y: serie.yMin)),
                           let posMax = proxy.position(for: (x: serie.xMax, y: serie.yMax)) {
                            CapaGraficoProgreso(
                                serie: serie,
                                clave: .init(
                                    revision: revision,
                                    cantidad: serie.puntos.count,
                                    plotFrame: geo[plotAnchor],
                                    posMin: posMin,
                                    posMax: posMax,
                                    desdeBasePlot: true,
                                    mostrarArea: true,
                                    tamanoPunto: tamanoPunto
                                ),
                                coloresArea: coloresArea,
                                colorLinea: paleta.acento,
                                estiloLinea: trazo,
                                colorPunto: paleta.dorado,
                                esquema: esquema
                            )
                            .equatable()
                        }
                    }
                }
                .accessibilityChartDescriptor(
                    DescriptorGraficoProgreso(
                        titulo: String(localized: "Gráfica de progreso"),
                        puntos: serie.puntos,
                        xMin: serie.xMin,
                        xMax: serie.xMax,
                        yMin: serie.yMin,
                        yMax: serie.yMax,
                        incluirCeroEnY: false
                    )
                )
                .accessibilityElement(children: .contain)
                .frame(height: 190)
                .accessibilityLabel("Gráfica de progreso")
            } else {
                Text("Aún no hay tiempos válidos para graficar.")
                    .font(.subheadline)
                    .foregroundStyle(paleta.secundario)
            }
        }
    }

    private func metricaDestacada(_ titulo: LocalizedStringKey, valor: String, color: Color) -> some View {
        let sinDatos = valor == "—"
        let esDNF = valor == "DNF"

        return VStack(alignment: .leading, spacing: 4) {
            Text(titulo)
                .font(.system(size: 10, weight: .semibold))
                .tracking(0.7)
                .textCase(.uppercase)
                .foregroundStyle(paleta.secundario)
            Text(valor)
                .sustituirContenido(alCambiar: valor)
                .font(.system(size: 32, weight: .bold, design: .serif))
                .monospacedDigit()
                .foregroundStyle(sinDatos ? paleta.terciario : (esDNF ? paleta.peligro : color))
                .lineLimit(1)
                .minimumScaleFactor(0.58)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 14)
        .padding(.vertical, 14)
        .accessibilityElement(children: .combine)
    }

    private func metricaSecundaria(_ titulo: LocalizedStringKey, valor: String, colorValor: Color? = nil) -> some View {
        let sinDatos = valor == "—"
        return VStack(alignment: .leading, spacing: 2) {
            Text(titulo)
                .font(.system(size: etiquetaTamano))
                .foregroundStyle(paleta.secundario)
            Text(valor)
                .sustituirContenido(alCambiar: valor)
                .font(.system(size: metricaTamano, weight: .semibold, design: .serif))
                .monospacedDigit()
                .foregroundStyle(sinDatos ? paleta.terciario : (colorValor ?? paleta.texto))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .accessibilityElement(children: .combine)
    }
}

private struct HorizonteListaPromedio: View {
    let vm: RubikViewModel
    let seleccion: SeleccionPromedio

    private var promedio: TipoPromedioEstadistico { seleccion.promedio }
    private var tiempos: [Tiempo] { seleccion.tiempos }
    private var esRecord: Bool { seleccion.esRecord }

    @Environment(\.horizonte) private var paleta
    @Environment(\.locale) private var locale
    @Environment(\.cerrarHojaTerminal) private var cerrar
    @AppStorage(AjustesInicioCronometro.claveFuenteTimer) private var fuenteTimer = AjustesInicioCronometro.fuenteTimerPredeterminada
    @State private var seleccionado: Tiempo?


    var body: some View {
        HojaPromedioAjustada(margenHorizontal: 18) {
            CabeceraHojaPromedio(extremos: seleccion.extremos, diseno: .horizonte) {
                if promedio.modoCompartir != nil {
                    IconoBotonHorizonte(titulo: "Compartir promedio", icono: "square.and.arrow.up", destacado: true, accion: compartir)
                        .accessibilityIdentifier("compartir-promedio")
                }
            } titulo: {
                Text(LocalizedStringKey(esRecord ? "Récord · \(promedio.titulo)" : promedio.titulo))
                    .font(HorizonteTipografia.titulo(.title2, peso: .bold))
                    .foregroundStyle(paleta.texto)
            } cerrar: {
                IconoBotonHorizonte(titulo: "Listo", icono: "checkmark", accion: { cerrar() })
                    .accessibilityIdentifier("cerrar-promedio")
            }
        } contenido: {
            Group {
                if tiempos.count <= 12 {
                    VStack(spacing: 0) { filasPromedio }
                } else {
                    LazyVStack(spacing: 0) { filasPromedio }
                }
            }
            .superficieHorizonte(radio: 10)
        } fondo: {
            HorizonteFondoPintura(paleta: paleta, opacidadTextura: paleta.opacidadTexturaHoja)
        }
        .foregroundStyle(paleta.texto)
        .tint(paleta.acento)
        .entradaPanelMovimiento()
        .accessibilityAction(.escape) { cerrar() }
        .sheet(item: $seleccionado) { tiempo in
            HorizonteDetalleTiempo(vm: vm, original: tiempo, soloLectura: true)
        }
    }

    private var filasPromedio: some View {
        let invertidos = Array(tiempos.reversed())
        return ForEach(Array(invertidos.enumerated()), id: \.element.id) { idx, tiempo in
            if idx > 0 {
                HorizonteSeparador()
            }
            filaSolve(tiempo)
        }
    }

    private func filaSolve(_ tiempo: Tiempo) -> some View {
        let colorTiempo: Color = switch tiempo.penalizacion {
        case .ninguna: paleta.texto
        case .masDos: paleta.advertencia
        case .dnf: paleta.peligro
        }

        return Button {
            seleccionado = tiempo
        } label: {
            VStack(alignment: .leading, spacing: 5) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(tiempo.texto(largo: true))
                        .font(HorizonteTipografia.cifra(.headline, peso: .bold))
                        .monospacedDigit()
                        .foregroundStyle(colorTiempo)
                        .lineLimit(1)
                        .layoutPriority(1)

                    InsigniaPenalizacionHorizonte(penalizacion: tiempo.penalizacion)

                    Spacer(minLength: 4)

                    FechaFilaTiempo(fecha: tiempo.fecha)
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(paleta.terciario)
                        .multilineTextAlignment(.trailing)

                    Image(systemName: "chevron.right")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(paleta.terciario)
                        .accessibilityHidden(true)
                }

                if !tiempo.scramble.isEmpty {
                    Text(tiempo.scramble)
                        .font(.caption2.monospaced())
                        .foregroundStyle(paleta.secundario)
                        .lineLimit(2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint("Abre los detalles del tiempo")
        .accessibilityIdentifier("horizonte-fila-promedio-tiempo")
    }

    private func compartir() {
        guard let modo = promedio.modoCompartir else { return }
        switch modo {
        case .imagen:
            guard let imagen = GeneradorImagenPromedio.renderizar(
                seleccion: seleccion,
                categoria: vm.sesionActual.categoria,
                estilo: .horizonte(paleta),
                fuenteTimer: fuenteTimer,
                locale: locale
            ) else { return }
            let valor = EstiloVisual.promedio(seleccion.resultado)
            let titulo = "\(promedio.titulo) \(valor) · \(vm.sesionActual.categoria) · CuvoTimer"
            PresentadorCompartir.compartir(imagen: imagen, titulo: titulo)

        case .texto:
            guard case .ao(let cantidad) = promedio else { return }
            let texto = ExportadorTextoPromedio.generar(
                cantidad: cantidad,
                tiempos: tiempos,
                resultado: seleccion.resultado
            )
            PresentadorCompartir.compartir(texto: texto)
        }
    }
}
