import Foundation
import SwiftUI

// MARK: - Tarjeta de ronda

struct TarjetaRondaCompetencia: View {
    let competencia: CompetenciaSimulada
    let ronda: RondaCompetencia
    let diseno: DisenoApp
    let cambiarPenalizacion: ((UUID, PenalizacionTiempo) -> Void)?
    let tituloAccion: LocalizedStringKey
    let accion: () -> Void

    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    @Environment(\.locale) private var locale
    @ScaledMetric(relativeTo: .caption) private var anchoNumero = 18.0
    @ScaledMetric(relativeTo: .caption) private var anchoPenalizacion = 92.0

    private var estiloRetro: Bool { diseno == .retro }
    private var estiloHorizonte: Bool { diseno == .horizonte }

    private var formato: FormatoCompetencia {
        competencia.configuracion.formato
    }

    private var totalIntentos: Int {
        formato.rawValue == "Ao5" ? 5 : 3
    }

    private var editable: Bool {
        cambiarPenalizacion != nil
    }

    private var descartados: Set<UUID> {
        guard formato == .ao5 else { return [] }
        return ronda.descartes(formato: formato)
    }

    private var clasifica: Bool {
        competencia.clasifica(ronda: ronda)
    }

    private var esUltimaRonda: Bool {
        ronda.indice == competencia.configuracion.cortes.count - 1
    }

    private var textoEstado: LocalizedStringKey {
        if clasifica {
            return esUltimaRonda ? "Victoria" : "Clasifica"
        }
        return esUltimaRonda ? "Finalista" : "No clasifica"
    }

    private var nombreRonda: String {
        nombreRondaCompetencia(ronda.indice, nombres: competencia.configuracion.nombresRondas)
    }

    private var corte: Int? {
        let cortes = competencia.configuracion.cortes
        guard cortes.indices.contains(ronda.indice) else { return nil }
        return cortes[ronda.indice]
    }

    private var promedio: PromedioCompetencia {
        ronda.promedio(formato: formato)
    }

    private var textoPromedio: String {
        textoPromedioCompetencia(promedio, locale: locale)
    }

    private var textoMeta: String {
        guard let corte else { return "—" }
        return ConfiguracionCompetencia.texto(corte, locale: locale)
    }

    private var tonoPromedio: TonoCompetencia? {
        switch promedio {
        case .dnf: return .negativo
        default: return nil
        }
    }

    private var colorTexto: Color {
        estiloRetro ? paleta.texto : (estiloHorizonte ? horizonte.texto : tema.texto)
    }

    private var colorSecundario: Color {
        estiloRetro ? paleta.secundario : (estiloHorizonte ? horizonte.secundario : tema.texto.opacity(0.65))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            if estiloHorizonte {
                HorizontePaisajeView(modo: .miniatura)
                    .frame(height: 58)
                    .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                    .overlay(alignment: .bottom) {
                        LinearGradient(
                            colors: [.clear, horizonte.superficie.opacity(0.65)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                    }
            }
            encabezado
            metricas
            tablaIntentos

            BotonTarjetaCompetencia(
                titulo: tituloAccion,
                diseno: diseno,
                rellenoRetro: clasifica ? paleta.lima : paleta.amarillo,
                primario: true,
                accion: accion
            )
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .modifier(FondoTarjetaCompetencia(diseno: diseno))
        .foregroundStyle(colorTexto)
    }

    @ViewBuilder
    private var encabezado: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .center, spacing: 8) {
                tituloRonda
                Spacer(minLength: 8)
                distintivo
            }

            VStack(alignment: .leading, spacing: 5) {
                tituloRonda
                distintivo
            }
        }
    }

    private var distintivo: some View {
        DistintivoCompetencia(
            texto: textoEstado,
            tono: clasifica ? .positivo : .negativo,
            diseno: diseno,
            destacado: true
        )
    }

    private var tituloRonda: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(LocalizedStringKey(nombreRonda))
                .font(.system(.headline, design: estiloRetro ? .monospaced : (estiloHorizonte ? .serif : .rounded), weight: estiloRetro ? .black : .bold))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .accessibilityAddTraits(.isHeader)

            Text("\(formato.rawValue) · \(totalIntentos) intentos")
                .font(.system(.caption2, design: estiloRetro ? .monospaced : .default, weight: .medium))
                .foregroundStyle(colorSecundario)
        }
    }

    private var metricas: some View {
        HStack(spacing: 7) {
            MetricaCompetencia(
                titulo: "Promedio",
                valor: textoPromedio,
                diseno: diseno,
                tono: tonoPromedio
            )

            MetricaCompetencia(
                titulo: "Meta",
                valor: textoMeta,
                diseno: diseno
            )
        }
    }

    private var tablaIntentos: some View {
        VStack(spacing: 2) {
            HStack(spacing: 8) {
                Text("#")
                    .frame(width: anchoNumero, alignment: .trailing)

                Text("Tiempo")
                    .frame(maxWidth: .infinity, alignment: .leading)

                if editable {
                    Text("Penalización")
                        .frame(width: anchoPenalizacion, alignment: .trailing)
                }
            }
            .font(.system(.caption2, design: estiloRetro ? .monospaced : .default, weight: .bold))
            .foregroundStyle(colorSecundario)
            .accessibilityHidden(true)

            ForEach(0..<totalIntentos, id: \.self) { indice in
                filaIntento(indice)
                    .padding(.vertical, 2)
                    .background {
                        if indice.isMultiple(of: 2) {
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(colorSecundario.opacity(0.06))
                        }
                    }
            }
        }
    }

    private func filaIntento(_ indice: Int) -> some View {
        let numero = indice + 1
        let intento: Tiempo? = indice < ronda.intentos.count ? ronda.intentos[indice] : nil

        return HStack(spacing: 8) {
            Text("\(numero)")
                .font(.system(.caption, design: estiloRetro ? .monospaced : .rounded, weight: .bold))
                .monospacedDigit()
                .foregroundStyle(colorSecundario)
                .frame(width: anchoNumero, alignment: .trailing)
                .accessibilityHidden(true)

            if let intento {
                vistaTiempo(intento, numero: numero)

                if let cambiarPenalizacion {
                    selectorPenalizacion(intento, numero: numero, cambiar: cambiarPenalizacion)
                        .frame(width: anchoPenalizacion)
                }
            } else {
                Text("—")
                    .font(.system(.subheadline, design: estiloRetro ? .monospaced : .rounded, weight: .semibold))
                    .foregroundStyle(colorSecundario)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityLabel(Text("Intento \(numero): pendiente"))

                if editable {
                    Color.clear
                        .frame(width: anchoPenalizacion, height: 1)
                        .accessibilityHidden(true)
                }
            }
        }
    }

    private func vistaTiempo(_ intento: Tiempo, numero: Int) -> some View {
        let descartado = descartados.contains(intento.id)
        let texto = RondaCompetencia.textoIntento(intento, locale: locale)
        let etiqueta: LocalizedStringKey = descartado
            ? "Intento \(numero): \(texto), descartado"
            : "Intento \(numero): \(texto)"

        return Text(texto)
            .font(.system(.subheadline, design: estiloRetro ? .monospaced : .rounded, weight: .semibold))
            .monospacedDigit()
            .strikethrough(descartado, color: colorSecundario)
            .foregroundStyle(descartado ? colorSecundario : colorTiempo(intento))
            .lineLimit(1)
            .minimumScaleFactor(0.65)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityLabel(etiqueta)
    }

    private func colorTiempo(_ intento: Tiempo) -> Color {
        switch intento.penalizacion {
        case .ninguna:
            return colorTexto
        case .masDos:
            return estiloRetro ? paleta.naranja : (estiloHorizonte ? horizonte.advertencia : .orange)
        case .dnf:
            return estiloRetro ? paleta.coral : (estiloHorizonte ? horizonte.peligro : .red)
        }
    }

    private func selectorPenalizacion(
        _ intento: Tiempo,
        numero: Int,
        cambiar: @escaping (UUID, PenalizacionTiempo) -> Void
    ) -> some View {
        let bloqueado = intento.esDNFDeInspeccion
        let pista: LocalizedStringKey = bloqueado
            ? "DNF de inspección, no editable"
            : "Selecciona la penalización del intento"

        return Picker(selection: Binding(
            get: { intento.penalizacion },
            set: { nueva in cambiar(intento.id, nueva) }
        )) {
            ForEach(PenalizacionTiempo.allCases) { opcion in
                if opcion == .ninguna {
                    Image(systemName: "checkmark")
                        .accessibilityLabel(LocalizedStringKey(opcion.titulo))
                        .tag(opcion)
                } else {
                    Text(LocalizedStringKey(opcion.titulo))
                        .tag(opcion)
                }
            }
        } label: {
            Text("Penalización")
        }
        .pickerStyle(.menu)
        .labelsHidden()
        .disabled(bloqueado)
        .accessibilityLabel(Text("Penalización del intento \(numero)"))
        .accessibilityHint(Text(pista))
    }
}

// MARK: - Tarjeta de resumen

struct TarjetaResumenCompetencia: View {
    let competencia: CompetenciaSimulada
    let diseno: DisenoApp
    let cerrar: () -> Void
    let repetir: () -> Void

    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var tipoDinamico

    private var estiloRetro: Bool { diseno == .retro }
    private var estiloHorizonte: Bool { diseno == .horizonte }

    private var formato: FormatoCompetencia {
        competencia.configuracion.formato
    }

    private var columnas: [GridItem] {
        if tipoDinamico.isAccessibilitySize {
            return [GridItem(.flexible(minimum: 0), spacing: 7)]
        }
        return [
            GridItem(.flexible(minimum: 0), spacing: 7),
            GridItem(.flexible(minimum: 0), spacing: 7)
        ]
    }

    private var colorTexto: Color {
        estiloRetro ? paleta.texto : (estiloHorizonte ? horizonte.texto : tema.texto)
    }

    private var colorSecundario: Color {
        estiloRetro ? paleta.secundario : (estiloHorizonte ? horizonte.secundario : tema.texto.opacity(0.65))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if estiloHorizonte {
                HorizontePaisajeView(modo: .miniatura)
                    .frame(height: 62)
                    .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                    .overlay(alignment: .bottom) {
                        LinearGradient(
                            colors: [.clear, horizonte.superficie.opacity(0.65)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                    }
            }
            encabezado
            promedios
            MarcasCompetenciaView(competencia: competencia, diseno: diseno)
            botones
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .modifier(FondoTarjetaCompetencia(diseno: diseno))
        .foregroundStyle(colorTexto)
    }

    @ViewBuilder
    private var encabezado: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .center, spacing: 8) {
                titulo
                Spacer(minLength: 8)
                estadoFinal
            }

            VStack(alignment: .leading, spacing: 5) {
                titulo
                estadoFinal
            }
        }
    }

    private var titulo: some View {
        Text("Resultado")
            .font(.system(.headline, design: estiloRetro ? .monospaced : (estiloHorizonte ? .serif : .rounded), weight: estiloRetro ? .black : .bold))
            .accessibilityAddTraits(.isHeader)
    }

    @ViewBuilder
    private var estadoFinal: some View {
        if let resultado = competencia.resultado {
            switch resultado {
            case .campeon:
                DistintivoCompetencia(
                    texto: "Campeón",
                    tono: .positivo,
                    diseno: diseno,
                    destacado: true
                )
            case .finalista:
                DistintivoCompetencia(
                    texto: "Finalista",
                    tono: .neutral,
                    diseno: diseno
                )
            case .eliminado(let ronda):
                DistintivoCompetencia(
                    texto: "Eliminado en ronda \(ronda + 1)",
                    tono: .negativo,
                    diseno: diseno
                )
            }
        } else {
            DistintivoCompetencia(
                texto: "Sin resultado",
                tono: .neutral,
                diseno: diseno
            )
        }
    }

    private var promedios: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Promedios por ronda")
                .font(.system(.caption, design: estiloRetro ? .monospaced : .default, weight: .bold))
                .foregroundStyle(colorSecundario)
                .accessibilityAddTraits(.isHeader)

            if competencia.rondas.isEmpty {
                Text("Sin rondas")
                    .font(.system(.footnote, design: estiloRetro ? .monospaced : .default, weight: .medium))
                    .foregroundStyle(colorSecundario)
            } else {
                LazyVGrid(columns: columnas, alignment: .leading, spacing: 7) {
                    ForEach(competencia.rondas.indices, id: \.self) { indice in
                        metricaRonda(indice)
                    }
                }
            }
        }
    }

    private func metricaRonda(_ indice: Int) -> some View {
        let ronda = competencia.rondas[indice]
        let nombre = nombreRondaCompetencia(ronda.indice, nombres: competencia.configuracion.nombresRondas)
        let promedio = ronda.promedio(formato: formato)

        return MetricaCompetencia(
            titulo: LocalizedStringKey(nombre),
            valor: textoPromedioCompetencia(promedio, locale: locale),
            diseno: diseno,
            tono: tonoPromedio(promedio)
        )
    }

    private var botones: some View {
        HStack(spacing: 8) {
            BotonTarjetaCompetencia(
                titulo: "Cerrar",
                diseno: diseno,
                rellenoRetro: nil,
                primario: false,
                accion: cerrar
            )

            BotonTarjetaCompetencia(
                titulo: "Repetir",
                diseno: diseno,
                rellenoRetro: paleta.lima,
                primario: true,
                accion: repetir
            )
        }
    }

    private func tonoPromedio(_ promedio: PromedioCompetencia) -> TonoCompetencia? {
        switch promedio {
        case .dnf: return .negativo
        default: return nil
        }
    }
}

struct MarcasCompetenciaView: View {
    let competencia: CompetenciaSimulada
    let diseno: DisenoApp

    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var tipoDinamico
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    private var estiloRetro: Bool { diseno == .retro }
    private var estiloHorizonte: Bool { diseno == .horizonte }

    var body: some View {
        let columnas = Array(repeating: GridItem(.flexible(minimum: 0), spacing: 7), count: tipoDinamico.isAccessibilitySize ? 1 : 2)
        LazyVGrid(columns: columnas, alignment: .leading, spacing: 7) {
            MetricaCompetencia(
                titulo: "Mejor tiempo",
                valor: competencia.mejorTiempo.map { RondaCompetencia.textoIntento($0, locale: locale) } ?? "—",
                diseno: diseno,
                acento: estiloHorizonte ? horizonte.lavanda : .blue
            )
            MetricaCompetencia(
                titulo: "Peor tiempo",
                valor: competencia.peorTiempo.map { RondaCompetencia.textoIntento($0, locale: locale) } ?? "—",
                diseno: diseno,
                acento: estiloRetro ? paleta.coral : (estiloHorizonte ? horizonte.peligro : .red)
            )
            MetricaCompetencia(
                titulo: competencia.configuracion.formato == .ao5 ? "Mejor Ao5" : "Mejor Mo3",
                valor: competencia.mejorPromedio.map { ConfiguracionCompetencia.texto($0, locale: locale) } ?? "—",
                diseno: diseno,
                acento: estiloRetro ? paleta.menta : (estiloHorizonte ? horizonte.positivo : .green)
            )
            MetricaCompetencia(
                titulo: "DNF",
                valor: "\(competencia.cantidadDNF)",
                diseno: diseno
            )
        }
    }
}

// MARK: - Piezas compartidas

private enum TonoCompetencia {
    case positivo
    case neutral
    case negativo
}

private extension TonoCompetencia {
    func color(diseno: DisenoApp, tema: TemaApp, paleta: PaletaRetro, horizonte: PaletaHorizonte) -> Color {
        switch diseno {
        case .retro:
            switch self {
            case .positivo: return paleta.lima
            case .neutral: return paleta.lavanda
            case .negativo: return paleta.coral
            }
        case .horizonte:
            switch self {
            case .positivo: return horizonte.positivo
            case .neutral: return horizonte.acento
            case .negativo: return horizonte.peligro
            }
        case .clasico:
            switch self {
            case .positivo: return .green
            case .neutral: return tema.acento
            case .negativo: return .red
            }
        }
    }
}

private struct FondoTarjetaCompetencia: ViewModifier {
    let diseno: DisenoApp

    @Environment(\.temaApp) private var tema

    func body(content: Content) -> some View {
        switch diseno {
        case .retro:
            content.cajaRetro(radio: 14, desplazamiento: 2)
        case .horizonte:
            content.superficieHorizonte(radio: 18)
        case .clasico:
            let forma = RoundedRectangle(cornerRadius: 16, style: .continuous)
            content
                .background(tema.superficie, in: forma)
                .overlay {
                    forma.strokeBorder(tema.linea, lineWidth: 1)
                        .allowsHitTesting(false)
                }
        }
    }
}

private struct DistintivoCompetencia: View {
    let texto: LocalizedStringKey
    let tono: TonoCompetencia
    let diseno: DisenoApp
    var destacado = false

    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    private var estiloRetro: Bool { diseno == .retro }
    private var estiloHorizonte: Bool { diseno == .horizonte }

    private var color: Color {
        tono.color(diseno: diseno, tema: tema, paleta: paleta, horizonte: horizonte)
    }

    var body: some View {
        Text(texto)
            .font(.system(.caption2, design: estiloRetro ? .monospaced : .default, weight: .heavy))
            .foregroundStyle(estiloRetro ? paleta.tinta : (estiloHorizonte ? (destacado ? horizonte.textoSobreAcento : color) : (destacado ? .black : color)))
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background {
                if estiloRetro {
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(color)
                } else {
                    Capsule()
                        .fill(color.opacity(destacado ? 1 : 0.16))
                }
            }
            .overlay {
                if !estiloRetro {
                    Capsule()
                        .strokeBorder(color.opacity(0.4), lineWidth: 1)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
    }
}

private struct MetricaCompetencia: View {
    let titulo: LocalizedStringKey
    let valor: String
    let diseno: DisenoApp
    var tono: TonoCompetencia? = nil
    var acento: Color? = nil

    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    @Environment(\.colorScheme) private var esquema
    private var estiloRetro: Bool { diseno == .retro }
    private var estiloHorizonte: Bool { diseno == .horizonte }

    private var colorValor: Color {
        if let tono {
            return tono.color(diseno: diseno, tema: tema, paleta: paleta, horizonte: horizonte)
        }
        return estiloRetro ? paleta.texto : (estiloHorizonte ? horizonte.texto : tema.texto)
    }

    var body: some View {
        let forma = RoundedRectangle(cornerRadius: estiloRetro ? 8 : 10, style: .continuous)
        VStack(alignment: .leading, spacing: 2) {
            Text(titulo)
                .font(.system(.caption2, design: estiloRetro ? .monospaced : .default, weight: .medium))
                .foregroundStyle(estiloRetro ? paleta.secundario : (estiloHorizonte ? horizonte.secundario : tema.texto.opacity(0.65)))
                .lineLimit(1)

            Text(valor)
                .font(.system(.footnote, design: estiloRetro ? .monospaced : (estiloHorizonte ? .serif : .rounded), weight: .bold))
                .monospacedDigit()
                .foregroundStyle(colorValor)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background {
            forma.fill(estiloRetro ? paleta.fondo : (estiloHorizonte ? horizonte.superficieSecundaria.opacity(0.6) : tema.fondo.opacity(0.65)))
                .overlay {
                    if let acento {
                        forma.fill(acento.opacity(esquema == .dark ? 0.22 : 0.14))
                    }
                }
        }
        .overlay {
            let borde = acento?.opacity(0.58) ?? (estiloRetro ? paleta.linea : (estiloHorizonte ? horizonte.borde : tema.linea))
            forma.strokeBorder(borde, lineWidth: estiloRetro ? 1.2 : 0.8)
                .allowsHitTesting(false)
        }
        .accessibilityElement(children: .combine)
    }
}

private struct BotonTarjetaCompetencia: View {
    let titulo: LocalizedStringKey
    let diseno: DisenoApp
    let rellenoRetro: Color?
    let primario: Bool
    let accion: () -> Void

    @Environment(\.temaApp) private var tema

    var body: some View {
        switch diseno {
        case .retro:
            Button(action: accion) { etiqueta }
                .buttonStyle(BotonRetro(relleno: rellenoRetro))
        case .horizonte:
            Button(action: accion) { etiqueta }
                .buttonStyle(BotonHorizonte(estilo: primario ? .primario : .secundario))
        case .clasico:
            if primario {
                Button(action: accion) { etiqueta }
                    .buttonStyle(.borderedProminent)
                    .tint(tema.acento)
                    .foregroundStyle(tema.textoSobreAcento)
            } else {
                Button(action: accion) { etiqueta }
                    .buttonStyle(.bordered)
                    .tint(tema.acento)
            }
        }
    }

    private var etiqueta: some View {
        Text(titulo)
            .font(.system(.subheadline, design: diseno == .retro ? .monospaced : .default, weight: .semibold))
            .frame(maxWidth: .infinity, minHeight: 36)
    }
}

private func nombreRondaCompetencia(_ indice: Int, nombres: [String]) -> String {
    guard nombres.indices.contains(indice) else {
        return "Ronda \(indice + 1)"
    }
    return nombres[indice]
}

private func textoPromedioCompetencia(_ promedio: PromedioCompetencia, locale: Locale) -> String {
    switch promedio {
    case .pendiente:
        return "—"
    case .dnf:
        return "DNF"
    case .tiempo(let centesimas):
        return ConfiguracionCompetencia.texto(centesimas, locale: locale)
    }
}
