import SwiftUI
import Charts

struct HorizonteEstadisticas: View {
    @ScaledMetric(relativeTo: .subheadline) private var sinDatoTamano: CGFloat = 21.75
    @ScaledMetric(relativeTo: .title3) private var valorTamano: CGFloat = 29
    @ScaledMetric(relativeTo: .headline) private var metricaTamano: CGFloat = 24.65
    @ScaledMetric(relativeTo: .caption) private var etiquetaTamano: CGFloat = 13.2
    @ScaledMetric(relativeTo: .caption2) private var etiquetaPequena: CGFloat = 12.1
    @ObservedObject var vm: RubikViewModel
    @Environment(\.horizonte) private var paleta
    @Environment(\.dynamicTypeSize) private var tipoDinamico
    @State private var seleccionado: VentanaHorizonte?

    private let cantidades = [3, 5, 12, 25, 50, 100, 200, 500, 1000]
    private var tiempos: [Tiempo] { vm.sesionActual.tiempos }

    private struct ItemEditorial: Identifiable {
        let id: String
        let titulo: String
        let valor: String
        let ventana: VentanaHorizonte?
    }

    var body: some View {
        HorizontePantalla(alturaPaisaje: 126, sutil: true) {
            HorizonteEncabezado(titulo: "Estadísticas") {
                Text(vm.sesionActual.categoria)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(paleta.lavanda)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(paleta.superficie, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(paleta.lavanda.opacity(0.50), lineWidth: 1)
                    }
            }

            if tiempos.isEmpty {
                VacioHorizonte(
                    icono: "chart.xyaxis.line",
                    titulo: "Aún no hay estadísticas",
                    mensaje: "Registra tu primera resolución para ver tu progreso."
                )
            } else {
                resumen
                promedios
                records
                progreso
            }
        }
        .sheet(item: $seleccionado) { ventana in
            HorizonteListaPromedio(
                vm: vm,
                promedio: ventana.promedio,
                tiempos: ventana.tiempos,
                esRecord: ventana.esRecord
            )
        }
    }

    private var resumen: some View {
        let media = EstiloVisual.promedio(mediaTotal(tiempos: tiempos), formato: .compacto)
        let mejor = mejorTiempo(tiempos: tiempos)?.texto(largo: false, formato: .compacto) ?? "—"
        let peor = peorTiempo(tiempos: tiempos)?.texto(largo: false, formato: .compacto) ?? "—"

        return HorizonteSeccion(titulo: "Resumen", tono: .coral, paddingInterno: 0, escalaTitulo: 1.05) {
            HStack(spacing: 0) {
                metricaDestacada("Media", valor: media, color: paleta.acento)
                HorizonteSeparador(vertical: true)
                metricaDestacada("Mejor tiempo", valor: mejor, color: paleta.positivo)
            }
            .fixedSize(horizontal: false, vertical: true)

            HorizonteSeparador()

            HStack(spacing: 0) {
                metricaSecundaria("Solves", valor: "\(tiempos.count)", colorValor: paleta.lavanda)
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
            let resultado = cantidad == 3 ? mo3(tiempos: tiempos) : avg(tiempos: tiempos, cantidad: cantidad)
            let ventana = tiempos.count >= cantidad ? Array(tiempos.suffix(cantidad)) : []
            items.append(ItemEditorial(
                id: "act-\(cantidad)",
                titulo: tipo.titulo,
                valor: EstiloVisual.promedio(resultado, formato: .compacto),
                ventana: ventana.isEmpty ? nil : VentanaHorizonte(promedio: tipo, tiempos: ventana, esRecord: false)
            ))
        }

        return HorizonteSeccion(titulo: "Promedios actuales", tono: .lavanda, paddingInterno: 0, escalaTitulo: 1.05) {
            cuadriculaEditorial(items: items, colorChevron: paleta.lavanda)
        }
    }

    private var records: some View {
        var items: [ItemEditorial] = cantidades.map { cantidad in
            let tipo: TipoPromedioEstadistico = cantidad == 3 ? .mo3 : .ao(cantidad)
            let pb = cantidad == 3 ? PBmo3(tiempos: tiempos) : PBavg(tiempos: tiempos, cantidad: cantidad)
            return ItemEditorial(
                id: "pb-\(cantidad)",
                titulo: tipo.titulo,
                valor: EstiloVisual.promedio(pb.resultado, formato: .compacto),
                ventana: pb.tiempos.isEmpty ? nil : VentanaHorizonte(promedio: tipo, tiempos: pb.tiempos, esRecord: true)
            )
        }
        items.append(ItemEditorial(
            id: "desviacion",
            titulo: "Desviación",
            valor: desviacion(tiempos: tiempos),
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
                if item.ventana != nil {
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
        HorizonteSeccion(titulo: "Progreso", tono: .teal, escalaTitulo: 1.05) {
            let puntos = grafica(tiempos: tiempos)
            if puntos.isEmpty {
                Text("Aún no hay tiempos válidos para graficar.")
                    .font(.subheadline)
                    .foregroundStyle(paleta.secundario)
            } else {
                Chart(puntos) { punto in
                    AreaMark(
                        x: .value("Resolución", punto.indice),
                        y: .value("Segundos", punto.value)
                    )
                    .foregroundStyle(
                        LinearGradient(
                            colors: [
                                paleta.acento.opacity(paleta.oscura ? 0.28 : 0.22),
                                paleta.lavanda.opacity(paleta.oscura ? 0.12 : 0.08),
                                .clear
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                    LineMark(
                        x: .value("Resolución", punto.indice),
                        y: .value("Segundos", punto.value)
                    )
                    .lineStyle(StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round))
                    .foregroundStyle(paleta.acento)

                    PointMark(
                        x: .value("Resolución", punto.indice),
                        y: .value("Segundos", punto.value)
                    )
                    .symbolSize(puntos.count > 45 ? 10 : 22)
                    .foregroundStyle(paleta.dorado)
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
                .frame(height: 190)
                .accessibilityLabel("Gráfica de progreso")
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

    private struct VentanaHorizonte: Identifiable {
        var id: String { "\(esRecord ? "pb" : "act")-\(promedio.id)" }
        let promedio: TipoPromedioEstadistico
        let tiempos: [Tiempo]
        let esRecord: Bool
    }
}

private struct HorizonteListaPromedio: View {
    let vm: RubikViewModel
    let promedio: TipoPromedioEstadistico
    let tiempos: [Tiempo]
    let esRecord: Bool

    @Environment(\.horizonte) private var paleta
    @Environment(\.locale) private var locale
    @Environment(\.dismiss) private var cerrar
    @AppStorage(AjustesInicioCronometro.claveFuenteTimer) private var fuenteTimer = AjustesInicioCronometro.fuenteTimerPredeterminada
    @State private var seleccionado: Tiempo?

    private var esAo: Bool {
        if case .ao = promedio { return true }
        return false
    }

    private var valorPromedio: String {
        EstiloVisual.promedio(promedio.calcularResultado(tiempos: tiempos))
    }

    var body: some View {
        HorizontePanel(titulo: nil, conPaisaje: true) {
            encabezado

            HorizonteFranjaHorizonte(grosor: 2)
                .clipShape(Capsule())

            if esAo {
                let (mejor, peor) = extremosAo(tiempos: tiempos)
                HStack(spacing: 0) {
                    extremoCelda("Mejor", tiempo: mejor, color: paleta.positivo)
                        .background(paleta.positivo.opacity(paleta.oscura ? 0.10 : 0.06))
                    HorizonteSeparador(vertical: true)
                    extremoCelda("Peor", tiempo: peor, color: paleta.peligro)
                        .background(paleta.peligro.opacity(paleta.oscura ? 0.10 : 0.06))
                }
                .fixedSize(horizontal: false, vertical: true)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .superficieHorizonte(radio: 10)
            }

            VStack(alignment: .leading, spacing: 7) {
                HorizonteEtiquetaSeccion(titulo: "Resoluciones", tono: .lavanda)

                LazyVStack(spacing: 0) {
                    let invertidos = Array(tiempos.reversed())
                    ForEach(Array(invertidos.enumerated()), id: \.element.id) { idx, tiempo in
                        if idx > 0 {
                            HorizonteSeparador()
                        }
                        filaSolve(tiempo)
                    }
                }
                .superficieHorizonte(radio: 10)
            }
        }
        .sheet(item: $seleccionado) { tiempo in
            HorizonteDetalleTiempo(vm: vm, original: tiempo, soloLectura: true)
        }
    }

    private var encabezado: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                HorizonteEtiquetaSeccion(titulo: LocalizedStringKey(esRecord ? "Récord · \(promedio.titulo)" : promedio.titulo), tono: .coral)

                Text(valorPromedio)
                    .font(.system(size: 34, weight: .bold, design: .serif))
                    .monospacedDigit()
                    .foregroundStyle(valorPromedio == "DNF" ? paleta.peligro : paleta.texto)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)

                Text("\(vm.sesionActual.categoria) · \(tiempos.count) solves")
                    .font(.caption)
                    .foregroundStyle(paleta.secundario)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)

            Spacer(minLength: 4)

            HStack(spacing: 8) {
                if promedio.modoCompartir != nil {
                    IconoBotonHorizonte(titulo: "Compartir promedio", icono: "square.and.arrow.up", destacado: true, accion: compartir)
                        .accessibilityIdentifier("compartir-promedio")
                }
                IconoBotonHorizonte(titulo: "Cerrar", icono: "xmark", accion: { cerrar() })
                    .accessibilityIdentifier("cerrar-promedio")
            }
        }
    }

    private func extremoCelda(_ titulo: LocalizedStringKey, tiempo: Tiempo?, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(titulo)
                .font(.system(size: 10, weight: .semibold))
                .tracking(0.6)
                .textCase(.uppercase)
                .foregroundStyle(paleta.secundario)
            Text(tiempo?.texto(largo: false, formato: .compacto) ?? "—")
                .font(HorizonteTipografia.cifra(.headline, peso: .bold))
                .monospacedDigit()
                .foregroundStyle(tiempo == nil ? paleta.terciario : color)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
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

                    Text(tiempo.fecha, format: .dateTime.year(.twoDigits).month(.twoDigits).day(.twoDigits).hour().minute())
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
                promedio: promedio,
                tiempos: tiempos,
                categoria: vm.sesionActual.categoria,
                esRecord: esRecord,
                estilo: .horizonte(paleta),
                fuenteTimer: fuenteTimer,
                locale: locale
            ) else { return }
            let valor = EstiloVisual.promedio(promedio.calcularResultado(tiempos: tiempos))
            let titulo = "\(promedio.titulo) \(valor) · \(vm.sesionActual.categoria) · CuvoTimer"
            PresentadorCompartir.compartir(imagen: imagen, titulo: titulo)

        case .texto:
            guard case .ao(let cantidad) = promedio else { return }
            let texto = ExportadorTextoPromedio.generar(
                cantidad: cantidad,
                tiempos: tiempos,
                resultado: promedio.calcularResultado(tiempos: tiempos)
            )
            PresentadorCompartir.compartir(texto: texto)
        }
    }
}
