import SwiftUI
import Charts

struct PlumonEstadisticas: View {
    @ScaledMetric(relativeTo: .caption2) private var etiquetaPequena: CGFloat = 12.65
    @ScaledMetric(relativeTo: .caption) private var etiquetaMediana: CGFloat = 13.8
    @ScaledMetric(relativeTo: .subheadline) private var etiquetaGrande: CGFloat = 16.5
    @ScaledMetric(relativeTo: .caption2) private var etiquetaGrafico: CGFloat = 12.1
    @ScaledMetric(relativeTo: .subheadline) private var tamanoSinDato = 22.5
    @ScaledMetric(relativeTo: .title3) private var tamanoValor = 30.0
    @ScaledMetric(relativeTo: .headline) private var tamanoMetrica = 25.5
    @ObservedObject var vm: RubikViewModel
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
        let esRecordDestacado: Bool
    }

    var body: some View {
        PlumonPantalla {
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

            if !tiempos.isEmpty {
                resumen
                promedios
                records
                progreso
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
        .sheet(item: $seleccionado) { ventana in
            PlumonListaPromedio(vm: vm, seleccion: ventana)
        }
        .task(id: vm.revisionEstadisticas) {
            await vm.cargarRecordsEstadisticos()
        }
    }

    private var resumen: some View {
        let media = EstiloVisual.promedio(vm.resumenEstadistico.media, formato: .compacto)
        let mejor = vm.resumenEstadistico.mejor?.texto(largo: false, formato: .compacto) ?? "—"
        let peor = vm.resumenEstadistico.peor?.texto(largo: false, formato: .compacto) ?? "—"

        return PlumonSeccion(titulo: "Resumen", semilla: 401, paddingInterno: 0, tamanoTitulo: etiquetaGrande) {
            HStack(spacing: 0) {
                metricaMedia(media)
                metricaMejor(mejor)
            }
            .fixedSize(horizontal: false, vertical: true)

            PlumonDivisorTrazo(semilla: 405, grosor: 2.0, corto: false)
                .padding(.horizontal, 8)

            HStack(spacing: 0) {
                metricaSecundaria("Solves", valor: "\(tiempos.count)", colorValor: paleta.tinta, subrayado: false)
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
            let ventana = resultado != .insuficiente ? Array(tiempos.suffix(cantidad)) : []
            items.append(ItemPlumon(
                id: "act-\(cantidad)",
                titulo: tipo.titulo,
                valor: EstiloVisual.promedio(resultado, formato: .compacto),
                ventana: ventana.isEmpty ? nil : SeleccionPromedio(promedio: tipo, tiempos: ventana, resultado: resultado, esRecord: false),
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
                if item.ventana != nil {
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

        if let ventana = item.ventana {
            Button {
                seleccionado = ventana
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
            let puntos = grafica(tiempos: tiempos)
            if puntos.isEmpty {
                Text("Aún no hay tiempos válidos para graficar.")
                    .font(.system(size: etiquetaGrande, weight: .regular))
                    .foregroundStyle(paleta.secundario)
            } else {
                let minimo = puntos.min { $0.value < $1.value }?.indice

                Chart(puntos) { punto in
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
                        if let plotAnchor = proxy.plotFrame {
                            let plotFrame = geo[plotAnchor]
                            let coords: [(indice: Int, punto: CGPoint)] = puntos.compactMap { item in
                                guard let p = proxy.position(for: (x: item.indice, y: item.value)) else { return nil }
                                return (item.indice, CGPoint(x: plotFrame.origin.x + p.x, y: plotFrame.origin.y + p.y))
                            }
                            let tamanoPunto: CGFloat = puntos.count > 40 ? 5.5 : 8.0

                            ZStack(alignment: .topLeading) {
                                TrazadoGrafico(datos: coords.map(\.punto), preparar: { puntos, tamano in
                                    PlumonCurvaGraficaForma(puntos: puntos, semilla: 471, grosor: 3.1)
                                        .path(in: CGRect(origin: .zero, size: tamano))
                                }) { trazo in
                                    trazo.fill(paleta.tinta)
                                }
                                .clipShape(Path(plotFrame.insetBy(dx: -4, dy: -4)))

                                ForEach(coords, id: \.indice) { par in
                                    let esMin = par.indice == minimo
                                    PlumonPuntoTinta(semilla: 480 + par.indice)
                                        .fill(esMin ? paleta.verde : paleta.azul)
                                        .frame(width: tamanoPunto, height: tamanoPunto)
                                        .overlay {
                                            if esMin {
                                                PlumonCirculoForma(semilla: 495, grosor: 1.7, vueltasExtra: 0.08)
                                                    .fill(paleta.verde)
                                                    .frame(width: tamanoPunto + 8, height: tamanoPunto + 8)
                                            }
                                        }
                                        .position(par.punto)
                                }
                            }
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                        }
                    }
                }
                .frame(height: 196)
                .accessibilityLabel("Gráfica de progreso")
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

private struct PlumonListaPromedio: View {
    @ScaledMetric(relativeTo: .caption2) private var etiquetaPequena: CGFloat = 12.65
    @ScaledMetric(relativeTo: .caption) private var etiquetaMediana: CGFloat = 13.8
    @ScaledMetric(relativeTo: .subheadline) private var etiquetaGrande: CGFloat = 16.5
    let vm: RubikViewModel
    let seleccion: SeleccionPromedio

    private var promedio: TipoPromedioEstadistico { seleccion.promedio }
    private var tiempos: [Tiempo] { seleccion.tiempos }
    private var esRecord: Bool { seleccion.esRecord }

    @Environment(\.plumon) private var paleta
    @Environment(\.locale) private var locale
    @Environment(\.dismiss) private var cerrar
    @AppStorage(AjustesInicioCronometro.claveFuenteTimer) private var fuenteTimer = AjustesInicioCronometro.fuenteTimerPredeterminada
    @State private var seleccionado: Tiempo?

    private var esAo: Bool {
        if case .ao = promedio { return true }
        return false
    }

    private var valorPromedio: String {
        EstiloVisual.promedio(seleccion.resultado)
    }

    var body: some View {
        let mejorVentanaID = mejorTiempo(tiempos: tiempos)?.id
        let ultimoVentanaID = tiempos.last?.id

        PlumonPanel(titulo: nil) {
            encabezado

            if esAo {
                let (mejor, peor) = extremosAo(tiempos: tiempos)
                HStack(spacing: 0) {
                    extremoCelda("Mejor", tiempo: mejor, color: paleta.verde, esMejor: true)
                    PlumonLineaForma(semilla: 523, grosor: 1.9, vertical: true, curvatura: 2.2)
                        .fill(paleta.trazoMedio)
                        .frame(width: 9)
                        .padding(.vertical, 8)
                        .accessibilityHidden(true)
                    extremoCelda("Peor", tiempo: peor, color: paleta.rojo, esMejor: false)
                }
                .fixedSize(horizontal: false, vertical: true)
                .background(paleta.fondo, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .marcoPlumon(color: paleta.tinta, semilla: 521, grosor: 3.2, radio: 16)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Resoluciones")
                    .font(.system(size: etiquetaGrande, weight: .bold))
                    .foregroundStyle(paleta.tinta)
                    .padding(.horizontal, 2)
                    .accessibilityAddTraits(.isHeader)

                LazyVStack(spacing: 0) {
                    let invertidos = Array(tiempos.reversed())
                    ForEach(Array(invertidos.enumerated()), id: \.element.id) { idx, tiempo in
                        if idx > 0 {
                            PlumonDivisorCorto(semilla: semillaPlumonEstable(tiempo.id, salto: 29))
                        }
                        PlumonFilaTiempo(
                            tiempo: tiempo,
                            esMejor: tiempo.id == mejorVentanaID,
                            esUltimo: tiempo.id == ultimoVentanaID
                        ) {
                            seleccionado = tiempo
                        }
                    }
                }
            }
        }
        .sheet(item: $seleccionado) { tiempo in
            PlumonDetalleTiempo(vm: vm, original: tiempo, soloLectura: true)
        }
    }

    private var encabezado: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 5) {
                    if esRecord {
                        PlumonEstrellaForma(semilla: 505, grosor: 1.8)
                            .fill(paleta.amarillo)
                            .frame(width: 15, height: 15)
                            .accessibilityHidden(true)
                    }
                    Text(LocalizedStringKey(esRecord ? "Récord · \(promedio.titulo)" : promedio.titulo))
                        .font(.system(size: etiquetaMediana, weight: .bold))
                        .foregroundStyle(paleta.secundario)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(valorPromedio)
                        .font(PlumonTipografia.digito(tamano: 40, fuente: fuenteTimer))
                        .monospacedDigit()
                        .foregroundStyle(valorPromedio == "DNF" ? paleta.rojo : paleta.tinta)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)

                    PlumonSubrayadoForma(semilla: 511, grosor: 3.0)
                        .fill(esRecord ? paleta.verde : paleta.azul)
                        .frame(width: 72, height: 4)
                        .accessibilityHidden(true)
                }

                Text("\(vm.sesionActual.categoria) · \(tiempos.count) solves")
                    .font(.system(size: etiquetaMediana, weight: .medium))
                    .foregroundStyle(paleta.secundario)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)

            Spacer(minLength: 4)

            HStack(spacing: 8) {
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
                IconoBotonPlumon(titulo: "Cerrar", icono: "xmark", semilla: 515) {
                    cerrar()
                }
                .accessibilityIdentifier("cerrar-promedio")
            }
        }
    }

    private func extremoCelda(_ titulo: LocalizedStringKey, tiempo: Tiempo?, color: Color, esMejor: Bool) -> some View {
        let sinDato = tiempo == nil

        return VStack(alignment: .leading, spacing: 3) {
            Text(titulo)
                .font(.system(size: etiquetaPequena, weight: .bold))
                .foregroundStyle(paleta.secundario)
            Text(tiempo?.texto(largo: false, formato: .compacto) ?? "—")
                .font(PlumonTipografia.cifra(.headline, peso: .bold))
                .monospacedDigit()
                .foregroundStyle(sinDato ? paleta.terciario.opacity(0.65) : color)
                .padding(.horizontal, !sinDato && esMejor ? 9 : 0)
                .padding(.vertical, !sinDato && esMejor ? 3 : 0)
                .overlay {
                    if !sinDato && esMejor {
                        PlumonCirculoForma(semilla: 527, grosor: 2.2, vueltasExtra: 0.08)
                            .fill(paleta.verde)
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    }
                }
            if !sinDato && !esMejor {
                PlumonSubrayadoForma(semilla: 529, grosor: 2.4)
                    .fill(paleta.rojo)
                    .frame(width: 44, height: 3)
                    .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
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
