import SwiftUI
import Charts

struct PlumonEstadisticas<Fuente: FuenteEstadisticasTematicas>: View {
    @ScaledMetric(relativeTo: .caption2) private var etiquetaPequena: CGFloat = 12.65
    @ScaledMetric(relativeTo: .caption) private var etiquetaMediana: CGFloat = 13.8
    @ScaledMetric(relativeTo: .subheadline) private var etiquetaGrande: CGFloat = 16.5
    @ScaledMetric(relativeTo: .caption2) private var etiquetaGrafico: CGFloat = 12.1
    @ScaledMetric(relativeTo: .subheadline) private var tamanoSinDato = 22.5
    @ScaledMetric(relativeTo: .title3) private var tamanoValor = 30.0
    @ScaledMetric(relativeTo: .headline) private var tamanoMetrica = 25.5
    @ObservedObject var vm: Fuente
    var antesDeProgreso: AnyView? = nil
    @Environment(\.plumon) private var paleta
    @Environment(\.dynamicTypeSize) private var tipoDinamico
    @State private var seleccionado: SeleccionPromedio?

    private let cantidades = [3] + ventanasAoEstadisticas
    private var tiempos: [Tiempo] { vm.sesionActual.tiempos }

    private struct ItemPlumon: Identifiable {
        let id: String
        let titulo: String
        let valor: String
        let ventana: SeleccionPromedio?
        let cargaVentana: (() -> SeleccionPromedio?)?
        let esRecordDestacado: Bool

        var tieneDetalle: Bool { ventana != nil || cargaVentana != nil }

        init(
            id: String,
            titulo: String,
            valor: String,
            ventana: SeleccionPromedio? = nil,
            cargaVentana: (() -> SeleccionPromedio?)? = nil,
            esRecordDestacado: Bool
        ) {
            self.id = id
            self.titulo = titulo
            self.valor = valor
            self.ventana = ventana
            self.cargaVentana = cargaVentana
            self.esRecordDestacado = esRecordDestacado
        }
    }

    var body: some View {
        PlumonPantalla(margenSuperior: 13) {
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
                TarjetaEstadoVacio(diseno: .plumon, contenido: .estadisticas)
                    .padding(.top, 72)
                    .padding(.bottom, 52)
            }
        }
        .animarMovimiento(.estructura, valor: tiempos.isEmpty)
        .hojaPromedio(item: $seleccionado) { ventana in
            PlumonListaPromedio(vm: vm, seleccion: ventana)
        }
        .task(id: vm.revisionEstadisticas) {
            await vm.cargarRecordsEstadisticos()
        }
    }

    private var encabezado: some View {
        PlumonEncabezado(titulo: "Estadísticas") {
            VStack(spacing: 2) {
                Text(vm.sesionActual.categoria)
                    .font(PlumonTipografia.cifra(.subheadline, peso: .bold))
                    .foregroundStyle(paleta.tinta)
                PlumonSubrayadoForma(semilla: 400, grosor: 2.4)
                    .fill(paleta.azul)
                    .frame(width: 34, height: 3)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 6)
        }
    }

    private var resumen: some View {
        let media = EstiloVisual.promedio(vm.resumenEstadistico.media, formato: .compacto)
        let mejor = vm.resumenEstadistico.mejor?.texto(largo: false, formato: .compacto) ?? "—"
        let peor = vm.resumenEstadistico.peor?.texto(largo: false, formato: .compacto) ?? "—"

        return PlumonSeccion(titulo: nil, semilla: 401, paddingInterno: 0, tamanoTitulo: etiquetaGrande) {
            HStack(spacing: 0) {
                metricaSecundaria("Solves", valor: "\(tiempos.count)", colorValor: paleta.tinta, subrayado: false)
                metricaMedia(media)
            }
            .fixedSize(horizontal: false, vertical: true)

            PlumonDivisorTrazo(semilla: 405, grosor: 2.0, corto: false)
                .padding(.horizontal, 8)

            HStack(spacing: 0) {
                metricaMejor(mejor)
                metricaSecundaria("Peor tiempo", valor: peor, colorValor: paleta.rojo, subrayado: peor != "—")
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func metricaMedia(_ valor: String) -> some View {
        let sinDatos = valor == "—"
        let esDNF = valor == "DNF"

        return VStack(alignment: .leading, spacing: 4) {
            Text("Media")
                .font(.system(size: etiquetaPequena, weight: .bold))
                .foregroundStyle(paleta.secundario)
            Text(valor)
                .sustituirContenido(alCambiar: valor)
                .font(PlumonTipografia.digito(tamano: 32))
                .monospacedDigit()
                .foregroundStyle(sinDatos ? paleta.terciario.opacity(0.65) : (esDNF ? paleta.rojo : paleta.tinta))
                .lineLimit(1)
                .minimumScaleFactor(0.58)
            if !sinDatos {
                PlumonSubrayadoForma(semilla: 403, grosor: 3.0)
                    .fill(esDNF ? paleta.rojo : paleta.azul)
                    .frame(width: 68, height: 4)
                    .accessibilityHidden(true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 14)
        .padding(.vertical, 14)
        .accessibilityElement(children: .combine)
    }

    private func metricaMejor(_ valor: String) -> some View {
        let sinDatos = valor == "—"

        return VStack(alignment: .leading, spacing: 4) {
            Text("Mejor tiempo")
                .font(.system(size: etiquetaPequena, weight: .bold))
                .foregroundStyle(paleta.secundario)
            Text(valor)
                .sustituirContenido(alCambiar: valor)
                .font(PlumonTipografia.digito(tamano: 32))
                .monospacedDigit()
                .foregroundStyle(sinDatos ? paleta.terciario.opacity(0.65) : paleta.verde)
                .lineLimit(1)
                .minimumScaleFactor(0.58)
                .padding(.horizontal, sinDatos ? 0 : 12)
                .padding(.vertical, sinDatos ? 0 : 5)
                .overlay {
                    if !sinDatos {
                        PlumonCirculoForma(semilla: 407, grosor: 2.7, vueltasExtra: 0.09)
                            .fill(paleta.verde)
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    }
                }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 14)
        .padding(.vertical, 14)
        .accessibilityElement(children: .combine)
    }

    private var promedios: some View {
        var items: [ItemPlumon] = [
            ItemPlumon(
                id: "ultimo",
                titulo: "Último",
                valor: tiempos.last?.texto(largo: false, formato: .compacto) ?? "—",
                ventana: nil,
                esRecordDestacado: false
            )
        ]
        for cantidad in cantidades {
            let tipo: TipoPromedioEstadistico = cantidad == 3 ? .mo3 : .ao(cantidad)
            let resultado = vm.resumenEstadistico.actuales[cantidad] ?? .insuficiente
            let disponible = resultado != .insuficiente && tiempos.count >= cantidad
            items.append(ItemPlumon(
                id: "act-\(cantidad)",
                titulo: tipo.titulo,
                valor: EstiloVisual.promedio(resultado, formato: .compacto),
                cargaVentana: disponible ? { [tiempos] in
                    let ventana = Array(tiempos.suffix(cantidad))
                    return ventana.isEmpty ? nil : SeleccionPromedio(promedio: tipo, tiempos: ventana, resultado: resultado, esRecord: false)
                } : nil,
                esRecordDestacado: false
            ))
        }

        return PlumonSeccion(titulo: "Promedios actuales", semilla: 421, paddingInterno: 0, tamanoTitulo: etiquetaGrande) {
            cuadriculaAgrupada(items: items, semillaBase: 423)
        }
    }

    private var records: some View {
        var items: [ItemPlumon] = cantidades.map { cantidad in
            let tipo: TipoPromedioEstadistico = cantidad == 3 ? .mo3 : .ao(cantidad)
            let pb = vm.recordsEstadisticos[cantidad] ?? .insuficiente
            let valor = EstiloVisual.promedio(pb.resultado, formato: .compacto)
            let destacado = valor != "—" && valor != "DNF"
            return ItemPlumon(
                id: "pb-\(cantidad)",
                titulo: tipo.titulo,
                valor: valor,
                ventana: pb.tiempos.isEmpty ? nil : SeleccionPromedio(promedio: tipo, tiempos: pb.tiempos, resultado: pb.resultado, esRecord: true),
                esRecordDestacado: destacado
            )
        }
        items.append(ItemPlumon(
            id: "desviacion",
            titulo: "Desviación",
            valor: vm.resumenEstadistico.desviacion,
            ventana: nil,
            esRecordDestacado: false
        ))

        return PlumonSeccion(titulo: "Récords personales", semilla: 441, paddingInterno: 0, conEstrella: true, tamanoTitulo: etiquetaGrande) {
            cuadriculaAgrupada(items: items, semillaBase: 450)
        }
    }

    @ViewBuilder
    private func cuadriculaAgrupada(items: [ItemPlumon], semillaBase: Int) -> some View {
        if tipoDinamico.isAccessibilitySize {
            VStack(spacing: 0) {
                ForEach(Array(items.enumerated()), id: \.element.id) { idx, item in
                    if idx > 0 {
                        PlumonDivisorTrazo(semilla: semillaBase &+ idx * 31, grosor: 2.0, corto: false)
                            .padding(.horizontal, 8)
                    }
                    celdaAgrupada(item, semilla: semillaBase + idx * 7)
                }
            }
        } else {
            let filas = stride(from: 0, to: items.count, by: 2).map { indice in
                Array(items[indice..<min(indice + 2, items.count)])
            }
            VStack(spacing: 0) {
                ForEach(Array(filas.enumerated()), id: \.offset) { filaIdx, fila in
                    if filaIdx > 0 {
                        PlumonDivisorTrazo(semilla: semillaBase &+ filaIdx * 37, grosor: 2.0, corto: false)
                            .padding(.horizontal, 8)
                    }
                    HStack(spacing: 0) {
                        celdaAgrupada(fila[0], semilla: semillaBase + filaIdx * 13)
                        PlumonLineaForma(semilla: semillaBase + filaIdx * 17, grosor: 1.9, vertical: true, curvatura: 2.2)
                            .fill(paleta.trazoMedio)
                            .frame(width: 9)
                            .padding(.vertical, 8)
                            .accessibilityHidden(true)
                        if fila.count > 1 {
                            celdaAgrupada(fila[1], semilla: semillaBase + filaIdx * 19)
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
    private func celdaAgrupada(_ item: ItemPlumon, semilla: Int) -> some View {
        let sinDato = item.valor == "—"
        let contenido = VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 4) {
                Text(LocalizedStringKey(item.titulo))
                    .font(.system(size: etiquetaPequena, weight: .semibold))
                    .foregroundStyle(sinDato ? paleta.terciario.opacity(0.65) : paleta.secundario)
                Spacer(minLength: 0)
                if item.tieneDetalle {
                    Image(systemName: "chevron.right")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(paleta.azul)
                        .accessibilityHidden(true)
                }
            }

            HStack(spacing: 6) {
                Text(item.valor)
                    .font(.system(size: sinDato ? tamanoSinDato : tamanoValor, weight: sinDato ? .regular : .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(
                        sinDato ? paleta.terciario.opacity(0.65)
                        : (item.valor == "DNF" ? paleta.rojo : paleta.tinta)
                    )
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)

                if item.esRecordDestacado {
                    PlumonEstrellaForma(semilla: semilla, grosor: 2.0)
                        .fill(paleta.amarillo)
                        .frame(width: 15, height: 15)
                        .accessibilityHidden(true)
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)

        if item.tieneDetalle {
            Button {
                seleccionado = item.ventana ?? item.cargaVentana?()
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
        PlumonSeccion(titulo: "Progreso", semilla: 461, tamanoTitulo: etiquetaGrande) {
            GraficoPlumon(
                tiempos: tiempos,
                revision: vm.revisionEstadisticas,
                etiquetaGrande: etiquetaGrande,
                etiquetaGrafico: etiquetaGrafico,
                paleta: paleta
            )
            .equatable()
        }
    }

    private struct GraficoPlumon: View, Equatable {
        let tiempos: [Tiempo]
        let revision: Int
        let etiquetaGrande: CGFloat
        let etiquetaGrafico: CGFloat
        let paleta: PaletaPlumon

        nonisolated static func == (lhs: Self, rhs: Self) -> Bool {
            lhs.revision == rhs.revision
                && lhs.tiempos.count == rhs.tiempos.count
                && lhs.etiquetaGrande == rhs.etiquetaGrande
                && lhs.etiquetaGrafico == rhs.etiquetaGrafico
                && lhs.paleta == rhs.paleta
        }

        private struct SeriePlumon {
            let puntos: [Item]
            let anclas: [Item]
            let indiceMinimo: Int
            let xMin: Int
            let xMax: Int
            let yMin: Double
            let yMax: Double
        }

        private func construirSerie() -> SeriePlumon? {
            let puntos = grafica(tiempos: tiempos)
            guard let primero = puntos.first, let ultimo = puntos.last else { return nil }
            var minItem = primero
            var maxItem = primero
            for item in puntos.dropFirst() {
                if item.value < minItem.value { minItem = item }
                if item.value > maxItem.value { maxItem = item }
            }
            var anclas: [Item] = []
            anclas.reserveCapacity(4)
            for candidato in [primero, ultimo, minItem, maxItem] {
                if !anclas.contains(where: { $0.indice == candidato.indice }) {
                    anclas.append(candidato)
                }
            }
            return SeriePlumon(
                puntos: puntos,
                anclas: anclas,
                indiceMinimo: minItem.indice,
                xMin: primero.indice,
                xMax: ultimo.indice,
                yMin: minItem.value,
                yMax: maxItem.value
            )
        }

        var body: some View {
            if let serie = construirSerie() {
                Chart(serie.anclas) { punto in
                    PointMark(
                        x: .value("Resolución", punto.indice),
                        y: .value("Segundos", punto.value)
                    )
                    .opacity(0)
                }
                .chartYScale(domain: .automatic(includesZero: false))
                .chartXAxis {
                    AxisMarks { _ in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.9, dash: [4, 4]))
                            .foregroundStyle(paleta.trazoSuave)
                        AxisValueLabel()
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(paleta.secundario)
                    }
                }
                .chartYAxis {
                    AxisMarks { _ in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.9, dash: [4, 4]))
                            .foregroundStyle(paleta.trazoSuave)
                        AxisValueLabel()
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(paleta.secundario)
                    }
                }
                .chartXAxisLabel {
                    Text("Resolución")
                        .font(.system(size: etiquetaGrafico, weight: .semibold))
                        .foregroundStyle(paleta.secundario)
                }
                .chartYAxisLabel {
                    Text("Segundos")
                        .font(.system(size: etiquetaGrafico, weight: .semibold))
                        .foregroundStyle(paleta.secundario)
                }
                .chartOverlay { proxy in
                    GeometryReader { geo in
                        if let plotAnchor = proxy.plotFrame,
                           let posMin = proxy.position(for: (x: serie.xMin, y: serie.yMin)),
                           let posMax = proxy.position(for: (x: serie.xMax, y: serie.yMax)) {
                            CapaGraficoPlumon(
                                serie: serie,
                                revision: revision,
                                plotFrame: geo[plotAnchor],
                                posMin: posMin,
                                posMax: posMax,
                                paleta: paleta
                            )
                            .equatable()
                        }
                    }
                }
                .frame(height: 196)
                .accessibilityLabel("Gráfica de progreso")
            } else {
                Text("Aún no hay tiempos válidos para graficar.")
                    .font(.system(size: etiquetaGrande, weight: .regular))
                    .foregroundStyle(paleta.secundario)
            }
        }

        private struct ClaveCapa: Equatable {
            let revision: Int
            let cantidad: Int
            let plotFrame: CGRect
            let posMin: CGPoint
            let posMax: CGPoint
        }

        private struct GeometriaCapa {
            let tamano: CGSize
            let curva: Path
            let puntosAntes: Path
            let puntosDespues: Path
            let puntoMinimo: CGPoint?
            let tamanoPunto: CGFloat
        }

        private struct CapaGraficoPlumon: View, Equatable {
            let serie: SeriePlumon
            let revision: Int
            let plotFrame: CGRect
            let posMin: CGPoint
            let posMax: CGPoint
            let paleta: PaletaPlumon

            nonisolated static func == (lhs: Self, rhs: Self) -> Bool {
                lhs.revision == rhs.revision
                    && lhs.serie.puntos.count == rhs.serie.puntos.count
                    && lhs.plotFrame == rhs.plotFrame
                    && lhs.posMin == rhs.posMin
                    && lhs.posMax == rhs.posMax
                    && lhs.paleta == rhs.paleta
            }

            private func preparar(_ clave: ClaveCapa, _ tamano: CGSize) -> GeometriaCapa {
                let puntos = serie.puntos
                let dxDominio = Double(serie.xMax - serie.xMin)
                let dyDominio = serie.yMax - serie.yMin
                let escalaX = dxDominio != 0 ? Double(posMax.x - posMin.x) / dxDominio : 0
                let escalaY = dyDominio != 0 ? Double(posMax.y - posMin.y) / dyDominio : 0
                let baseX = Double(plotFrame.origin.x + posMin.x)
                let baseY = Double(plotFrame.origin.y + posMin.y)

                let tamanoPunto: CGFloat = puntos.count > 40 ? 5.5 : 8.0
                let mitad = tamanoPunto * 0.5

                var coordsCurva: [CGPoint] = []
                coordsCurva.reserveCapacity(puntos.count)
                var puntosAntes = Path()
                var puntosDespues = Path()
                var puntoMinimo: CGPoint?

                for item in puntos {
                    let p = CGPoint(
                        x: baseX + Double(item.indice - serie.xMin) * escalaX,
                        y: baseY + (item.value - serie.yMin) * escalaY
                    )
                    coordsCurva.append(p)
                    if item.indice == serie.indiceMinimo {
                        puntoMinimo = p
                    } else {
                        let caja = CGRect(x: p.x - mitad, y: p.y - mitad, width: tamanoPunto, height: tamanoPunto)
                        if puntoMinimo == nil {
                            PlumonPuntoTinta.agregar(en: &puntosAntes, en: caja, semilla: 480 + item.indice)
                        } else {
                            PlumonPuntoTinta.agregar(en: &puntosDespues, en: caja, semilla: 480 + item.indice)
                        }
                    }
                }

                let curva = PlumonCurvaGraficaForma(puntos: coordsCurva, semilla: 471, grosor: 3.1)
                    .path(in: CGRect(origin: .zero, size: tamano))

                return GeometriaCapa(
                    tamano: tamano,
                    curva: curva,
                    puntosAntes: puntosAntes,
                    puntosDespues: puntosDespues,
                    puntoMinimo: puntoMinimo,
                    tamanoPunto: tamanoPunto
                )
            }

            var body: some View {
                let margen: CGFloat = 24
                let clave = ClaveCapa(
                    revision: revision,
                    cantidad: serie.puntos.count,
                    plotFrame: plotFrame,
                    posMin: posMin,
                    posMax: posMax
                )
                TrazadoGrafico(datos: clave, preparar: preparar) { geom in
                    ZStack(alignment: .topLeading) {
                        ZStack(alignment: .topLeading) {
                            geom.curva
                                .fill(paleta.tinta)
                                .clipShape(Path(plotFrame.insetBy(dx: -4, dy: -4)))

                            if !geom.puntosAntes.isEmpty {
                                geom.puntosAntes
                                    .fill(paleta.azul)
                            }
                        }
                        .frame(width: geom.tamano.width, height: geom.tamano.height, alignment: .topLeading)
                        .padding(margen)
                        .drawingGroup()
                        .offset(x: -margen, y: -margen)

                        if let puntoMinimo = geom.puntoMinimo {
                            PlumonPuntoTinta(semilla: 480 + serie.indiceMinimo)
                                .fill(paleta.verde)
                                .frame(width: geom.tamanoPunto, height: geom.tamanoPunto)
                                .overlay {
                                    PlumonCirculoForma(semilla: 495, grosor: 1.7, vueltasExtra: 0.08)
                                        .fill(paleta.verde)
                                        .frame(width: geom.tamanoPunto + 8, height: geom.tamanoPunto + 8)
                                }
                                .position(puntoMinimo)
                        }

                        if !geom.puntosDespues.isEmpty {
                            geom.puntosDespues
                                .fill(paleta.azul)
                                .frame(width: geom.tamano.width, height: geom.tamano.height, alignment: .topLeading)
                                .padding(margen)
                                .drawingGroup()
                                .offset(x: -margen, y: -margen)
                        }
                    }
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                }
            }
        }
    }

    private func metricaSecundaria(_ titulo: LocalizedStringKey, valor: String, colorValor: Color, subrayado: Bool) -> some View {
        let sinDatos = valor == "—"

        return VStack(alignment: .leading, spacing: 2) {
            Text(titulo)
                .font(.system(size: etiquetaMediana, weight: .medium))
                .foregroundStyle(paleta.secundario)
            Text(valor)
                .font(.system(size: tamanoMetrica, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(sinDatos ? paleta.terciario.opacity(0.65) : colorValor)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            if subrayado && !sinDatos {
                PlumonSubrayadoForma(semilla: 409, grosor: 2.2)
                    .fill(colorValor)
                    .frame(width: 44, height: 3)
                    .accessibilityHidden(true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .accessibilityElement(children: .combine)
    }
}

private struct PlumonListaPromedio<Fuente: FuenteDetalleTiempoTematico>: View {
    @ScaledMetric(relativeTo: .title2) private var tamanoTitulo: CGFloat = 24
    let vm: Fuente
    let seleccion: SeleccionPromedio

    private var promedio: TipoPromedioEstadistico { seleccion.promedio }
    private var tiempos: [Tiempo] { seleccion.tiempos }
    private var esRecord: Bool { seleccion.esRecord }

    @Environment(\.plumon) private var paleta
    @Environment(\.locale) private var locale
    @Environment(\.cerrarHojaTerminal) private var cerrar
    @AppStorage(AjustesInicioCronometro.claveFuenteTimer) private var fuenteTimer = AjustesInicioCronometro.fuenteTimerPredeterminada
    @State private var seleccionado: Tiempo?


    var body: some View {
        HojaPromedioAjustada(margenHorizontal: 18) {
            CabeceraHojaPromedio(extremos: seleccion.extremos, diseno: .plumon) {
                if promedio.modoCompartir != nil {
                    IconoBotonPlumon(
                        titulo: "Compartir promedio",
                        icono: "square.and.arrow.up",
                        colorAcento: paleta.azul,
                        semilla: 513,
                        accion: compartir
                    )
                    .accessibilityIdentifier("compartir-promedio")
                }
            } titulo: {
                HStack(spacing: 5) {
                    if esRecord {
                        PlumonEstrellaForma(semilla: 505, grosor: 1.8)
                            .fill(paleta.amarillo)
                            .frame(width: 15, height: 15)
                            .accessibilityHidden(true)
                    }
                    Text(LocalizedStringKey(esRecord ? "Récord · \(promedio.titulo)" : promedio.titulo))
                        .font(.system(size: tamanoTitulo, weight: .bold, design: .rounded))
                }
            } cerrar: {
                IconoBotonPlumon(titulo: "Listo", icono: "checkmark", colorAcento: paleta.verde, semilla: 515) { cerrar() }
                    .accessibilityIdentifier("cerrar-promedio")
            }
        } contenido: {
            if tiempos.count <= 12 {
                VStack(spacing: 0) { filasPromedio }
            } else {
                LazyVStack(spacing: 0) { filasPromedio }
            }
        } fondo: {
            paleta.fondo
        }
        .foregroundStyle(paleta.tinta)
        .tint(paleta.azul)
        .entradaPanelMovimiento()
        .accessibilityAction(.escape) { cerrar() }
        .sheet(item: $seleccionado) { tiempo in
            PlumonDetalleTiempo(vm: vm, original: tiempo, soloLectura: true)
        }
    }

    private var filasPromedio: some View {
        let invertidos = Array(tiempos.reversed())
        return ForEach(Array(invertidos.enumerated()), id: \.element.id) { idx, tiempo in
            if idx > 0 {
                PlumonDivisorCorto(semilla: semillaPlumonEstable(tiempo.id, salto: 29))
            }
            PlumonFilaTiempo(tiempo: tiempo) {
                seleccionado = tiempo
            }
        }
    }

    private func compartir() {
        guard let modo = promedio.modoCompartir else { return }
        switch modo {
        case .imagen:
            guard let imagen = GeneradorImagenPromedio.renderizar(
                seleccion: seleccion,
                categoria: vm.sesionActual.categoria,
                estilo: .plumon(paleta),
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
