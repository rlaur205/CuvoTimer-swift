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
    var pausar: (() -> Void)? = nil

    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon
    @Environment(\.locale) private var locale
    @ScaledMetric(relativeTo: .caption) private var anchoNumero = 18.0
    @ScaledMetric(relativeTo: .caption) private var anchoPenalizacion = 92.0

    private var estiloRetro: Bool { diseno == .retro }
    private var estiloHorizonte: Bool { diseno == .horizonte }
    private var estiloPlumon: Bool { diseno == .plumon }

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
        estiloRetro ? paleta.texto : (estiloHorizonte ? horizonte.texto : (estiloPlumon ? plumon.tinta : tema.texto))
    }

    private var colorSecundario: Color {
        estiloRetro ? paleta.secundario : (estiloHorizonte ? horizonte.secundario : (estiloPlumon ? plumon.secundario : tema.texto.opacity(0.65)))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: diseno == .terminal ? 7 : 9) {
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

            HStack(spacing: 8) {
                if diseno == .terminal, let pausar {
                    BotonTarjetaCompetencia(titulo: "Pausar", diseno: diseno, rellenoRetro: nil,
                                            primario: false, accion: pausar)
                        .accessibilityIdentifier("pausar-competencia-ronda")
                }
                BotonTarjetaCompetencia(
                    titulo: tituloAccion,
                    diseno: diseno,
                    rellenoRetro: clasifica ? paleta.lima : paleta.amarillo,
                    primario: true,
                    accion: accion
                )
            }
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

    @ViewBuilder
    private var distintivo: some View {
        if estiloPlumon {
            let estado: EstadoMarcaPlumon = clasifica
                ? (esUltimaRonda ? .victoria : .clasifica)
                : (esUltimaRonda ? .finalista : .noClasifica)
            MarcaEstadoCompetenciaPlumon(estado: estado, semilla: 1307)
        } else {
            DistintivoCompetencia(
                texto: textoEstado,
                tono: clasifica ? .positivo : .negativo,
                diseno: diseno,
                destacado: true
            )
        }
    }

    private var tituloRonda: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(LocalizedStringKey(nombreRonda))
                .font(estiloPlumon ? PlumonTipografia.titulo(.title3, peso: .bold) : .system(.headline, design: estiloRetro ? .monospaced : (estiloHorizonte ? .serif : .rounded), weight: estiloRetro ? .black : .bold))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .accessibilityAddTraits(.isHeader)

            if estiloPlumon {
                PlumonSubrayadoForma(semilla: 1305, grosor: 2.5)
                    .fill(plumon.azul)
                    .frame(width: 64, height: 4)
                    .accessibilityHidden(true)
            }

            Text("\(formato.rawValue) · \(totalIntentos) intentos")
                .font(estiloPlumon ? PlumonTipografia.etiqueta(.caption2, peso: .semibold) : .system(.caption2, design: estiloRetro ? .monospaced : .default, weight: .medium))
                .foregroundStyle(colorSecundario)
        }
    }

    @ViewBuilder
    private var metricas: some View {
        if estiloPlumon {
            let colorPromedio: Color = clasifica ? plumon.verde : (promedio == .dnf || !clasifica ? plumon.rojo : plumon.tinta)
            VStack(spacing: 6) {
                PlumonDivisorTrazo(semilla: 1309, grosor: 1.9, corto: false)
                HStack(spacing: 0) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Promedio")
                            .font(PlumonTipografia.etiqueta(.caption2, peso: .bold))
                            .foregroundStyle(plumon.secundario)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(FormatoVisualTiempo.compacto.aplicar(textoPromedio))
                                .font(PlumonTipografia.digito(tamano: 26))
                                .monospacedDigit()
                                .foregroundStyle(colorPromedio)
                                .lineLimit(1)
                                .minimumScaleFactor(0.65)
                                .padding(.horizontal, clasifica ? 10 : 0)
                                .padding(.vertical, clasifica ? 3 : 0)
                                .overlay {
                                    if clasifica {
                                        PlumonCirculoForma(semilla: 1311, grosor: 2.4, vueltasExtra: 0.08)
                                            .fill(plumon.verde)
                                            .allowsHitTesting(false)
                                            .accessibilityHidden(true)
                                    }
                                }
                            if !clasifica || promedio == .dnf {
                                PlumonSubrayadoForma(semilla: 1312, grosor: 2.4)
                                    .fill(plumon.rojo)
                                    .frame(width: 52, height: 3)
                                    .accessibilityHidden(true)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 6)
                    .accessibilityElement(children: .combine)

                    PlumonLineaForma(semilla: 1313, grosor: 1.8, vertical: true, curvatura: 2.0)
                        .fill(plumon.trazoMedio)
                        .frame(width: 9)
                        .padding(.vertical, 4)
                        .accessibilityHidden(true)

                    VStack(alignment: .leading, spacing: 3) {
                        Text("Meta")
                            .font(PlumonTipografia.etiqueta(.caption2, peso: .bold))
                            .foregroundStyle(plumon.secundario)
                        Text(textoMeta)
                            .font(PlumonTipografia.cifra(.title3, peso: .bold))
                            .monospacedDigit()
                            .foregroundStyle(plumon.tinta)
                            .lineLimit(1)
                            .minimumScaleFactor(0.65)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 10)
                    .accessibilityElement(children: .combine)
                }
                .fixedSize(horizontal: false, vertical: true)
                PlumonDivisorTrazo(semilla: 1315, grosor: 1.9, corto: false)
            }
        } else {
            HStack(spacing: 7) {
                MetricaCompetencia(
                    titulo: "Promedio",
                    valor: FormatoVisualTiempo.compacto.aplicar(textoPromedio),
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
                if estiloPlumon && indice > 0 {
                    PlumonDivisorTrazo(semilla: 1320 &+ indice * 11, grosor: 1.5, corto: false)
                }
                filaIntento(indice)
                    .padding(.vertical, 2)
                    .background {
                        if !estiloPlumon && indice.isMultiple(of: 2) {
                            RoundedRectangle(cornerRadius: diseno == .terminal ? 0 : 6, style: .continuous)
                                .fill(colorSecundario.opacity(diseno == .terminal ? 0.04 : 0.06))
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
                        .frame(width: anchoPenalizacion, alignment: diseno == .terminal ? .trailing : .center)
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
            .font(diseno == .terminal ? TerminalFuente.seminegrita.font(14)
                  : .system(.subheadline, design: estiloRetro ? .monospaced : .rounded, weight: .semibold))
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
            return estiloRetro ? paleta.naranja : (estiloHorizonte ? horizonte.advertencia : (estiloPlumon ? plumon.amarilloTexto : .orange))
        case .dnf:
            return estiloRetro ? paleta.coral : (estiloHorizonte ? horizonte.peligro : (estiloPlumon ? plumon.rojo : .red))
        }
    }

    @ViewBuilder
    private func selectorPenalizacion(
        _ intento: Tiempo,
        numero: Int,
        cambiar: @escaping (UUID, PenalizacionTiempo) -> Void
    ) -> some View {
        let bloqueado = intento.esDNFDeInspeccion
        let pista: LocalizedStringKey = bloqueado
            ? "DNF de inspección, no editable"
            : "Selecciona la penalización del intento"

        if diseno == .terminal {
            Menu {
                ForEach(PenalizacionTiempo.allCases) { opcion in
                    Button(LocalizedStringKey(opcion.titulo)) { cambiar(intento.id, opcion) }
                }
            } label: {
                Text(intento.penalizacion == .ninguna ? "✓" : LocalizedStringKey(intento.penalizacion.titulo))
                    .font(TerminalFuente.media.font(12))
                    .foregroundStyle(tema.texto)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(tema.fondo)
                    .overlay { Rectangle().strokeBorder(tema.linea, lineWidth: 1) }
            }
            .buttonStyle(.plain)
            .disabled(bloqueado)
            .accessibilityLabel("Penalización del intento \(numero)")
            .accessibilityHint(pista)
            .accessibilityIdentifier("competencia-penalizacion-\(numero)")
        } else {
            Picker(selection: Binding(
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
            .tint(estiloPlumon ? (intento.penalizacion == .dnf ? plumon.rojo : (intento.penalizacion == .masDos ? plumon.amarilloTexto : plumon.azul)) : nil)
            .disabled(bloqueado)
            .accessibilityLabel(Text("Penalización del intento \(numero)"))
            .accessibilityHint(Text(pista))
        }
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
    @Environment(\.plumon) private var plumon
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var tipoDinamico

    private var estiloRetro: Bool { diseno == .retro }
    private var estiloHorizonte: Bool { diseno == .horizonte }
    private var estiloPlumon: Bool { diseno == .plumon }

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
        estiloRetro ? paleta.texto : (estiloHorizonte ? horizonte.texto : (estiloPlumon ? plumon.tinta : tema.texto))
    }

    private var colorSecundario: Color {
        estiloRetro ? paleta.secundario : (estiloHorizonte ? horizonte.secundario : (estiloPlumon ? plumon.secundario : tema.texto.opacity(0.65)))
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
            if estiloPlumon {
                PlumonDivisorTrazo(semilla: 1359, grosor: 1.9, corto: false)
            }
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
        VStack(alignment: .leading, spacing: 2) {
            Text("Resultado")
                .font(estiloPlumon ? PlumonTipografia.titulo(.title3, peso: .bold) : .system(.headline, design: estiloRetro ? .monospaced : (estiloHorizonte ? .serif : .rounded), weight: estiloRetro ? .black : .bold))
                .accessibilityAddTraits(.isHeader)
            if estiloPlumon {
                PlumonSubrayadoForma(semilla: 1341, grosor: 2.4)
                    .fill(plumon.azul)
                    .frame(width: 56, height: 4)
                    .accessibilityHidden(true)
            }
        }
    }

    @ViewBuilder
    private var estadoFinal: some View {
        if estiloPlumon {
            MarcaEstadoCompetenciaPlumon(
                estado: .desde(competencia.resultado, textoVacio: .sinResultado),
                semilla: 1343
            )
        } else if let resultado = competencia.resultado {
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
            } else if estiloPlumon {
                promediosPlumon
            } else {
                LazyVGrid(columns: columnas, alignment: .leading, spacing: 7) {
                    ForEach(competencia.rondas.indices, id: \.self) { indice in
                        metricaRonda(indice)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var promediosPlumon: some View {
        if tipoDinamico.isAccessibilitySize {
            VStack(spacing: 0) {
                ForEach(competencia.rondas.indices, id: \.self) { indice in
                    if indice > 0 {
                        PlumonDivisorTrazo(semilla: 1345 &+ indice * 13, grosor: 1.7, corto: false)
                    }
                    celdaRondaPlumon(indice)
                }
            }
        } else {
            let filas = stride(from: 0, to: competencia.rondas.count, by: 2).map { i in
                Array(i..<min(i + 2, competencia.rondas.count))
            }
            VStack(spacing: 0) {
                ForEach(Array(filas.enumerated()), id: \.offset) { filaIdx, fila in
                    if filaIdx > 0 {
                        PlumonDivisorTrazo(semilla: 1345 &+ filaIdx * 17, grosor: 1.7, corto: false)
                    }
                    HStack(spacing: 0) {
                        celdaRondaPlumon(fila[0])
                        PlumonLineaForma(semilla: 1351 &+ filaIdx * 19, grosor: 1.7, vertical: true, curvatura: 2.0)
                            .fill(plumon.trazoMedio)
                            .frame(width: 9)
                            .padding(.vertical, 6)
                            .accessibilityHidden(true)
                        if fila.count > 1 {
                            celdaRondaPlumon(fila[1])
                        } else {
                            Color.clear.frame(maxWidth: .infinity)
                        }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private func celdaRondaPlumon(_ indice: Int) -> some View {
        let ronda = competencia.rondas[indice]
        let nombre = nombreRondaCompetencia(ronda.indice, nombres: competencia.configuracion.nombresRondas)
        let promedio = ronda.promedio(formato: formato)
        let clasifica = competencia.clasifica(ronda: ronda)
        let valorColor: Color = promedio == .dnf ? plumon.rojo : (clasifica ? plumon.verde : plumon.tinta)

        return VStack(alignment: .leading, spacing: 2) {
            Text(LocalizedStringKey(nombre))
                .font(PlumonTipografia.etiqueta(.caption2, peso: .semibold))
                .foregroundStyle(plumon.secundario)
                .lineLimit(1)
            HStack(spacing: 5) {
                Text(FormatoVisualTiempo.compacto.aplicar(textoPromedioCompetencia(promedio, locale: locale)))
                    .font(PlumonTipografia.cifra(.headline, peso: .bold))
                    .monospacedDigit()
                    .foregroundStyle(valorColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                if clasifica {
                    PlumonCheckForma(semilla: 1361 &+ indice * 7, grosor: 2.0)
                        .fill(plumon.verde)
                        .frame(width: 11, height: 11)
                        .accessibilityHidden(true)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 6)
        .padding(.vertical, 6)
        .accessibilityElement(children: .combine)
    }

    private func metricaRonda(_ indice: Int) -> some View {
        let ronda = competencia.rondas[indice]
        let nombre = nombreRondaCompetencia(ronda.indice, nombres: competencia.configuracion.nombresRondas)
        let promedio = ronda.promedio(formato: formato)

        return MetricaCompetencia(
            titulo: LocalizedStringKey(nombre),
            valor: FormatoVisualTiempo.compacto.aplicar(textoPromedioCompetencia(promedio, locale: locale)),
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
    @Environment(\.plumon) private var plumon
    private var estiloRetro: Bool { diseno == .retro }
    private var estiloHorizonte: Bool { diseno == .horizonte }

    var body: some View {
        if diseno == .plumon {
            marcasPlumon
        } else {
            let columnas = Array(repeating: GridItem(.flexible(minimum: 0), spacing: 7), count: tipoDinamico.isAccessibilitySize ? 1 : 2)
            LazyVGrid(columns: columnas, alignment: .leading, spacing: 7) {
                MetricaCompetencia(
                    titulo: "Mejor tiempo",
                    valor: competencia.mejorTiempo.map { FormatoVisualTiempo.compacto.aplicar(RondaCompetencia.textoIntento($0, locale: locale)) } ?? "—",
                    diseno: diseno,
                    acento: estiloHorizonte ? horizonte.lavanda : .blue
                )
                MetricaCompetencia(
                    titulo: "Peor tiempo",
                    valor: competencia.peorTiempo.map { FormatoVisualTiempo.compacto.aplicar(RondaCompetencia.textoIntento($0, locale: locale)) } ?? "—",
                    diseno: diseno,
                    acento: estiloRetro ? paleta.coral : (estiloHorizonte ? horizonte.peligro : .red)
                )
                MetricaCompetencia(
                    titulo: competencia.configuracion.formato == .ao5 ? "Mejor Ao5" : "Mejor Mo3",
                    valor: competencia.mejorPromedio.map { FormatoVisualTiempo.compacto.aplicar(ConfiguracionCompetencia.texto($0, locale: locale)) } ?? "—",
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

    @ViewBuilder
    private var marcasPlumon: some View {
        let mejor = competencia.mejorTiempo.map { FormatoVisualTiempo.compacto.aplicar(RondaCompetencia.textoIntento($0, locale: locale)) } ?? "—"
        let peor = competencia.peorTiempo.map { FormatoVisualTiempo.compacto.aplicar(RondaCompetencia.textoIntento($0, locale: locale)) } ?? "—"
        let mejorProm = competencia.mejorPromedio.map { FormatoVisualTiempo.compacto.aplicar(ConfiguracionCompetencia.texto($0, locale: locale)) } ?? "—"
        let tituloProm: LocalizedStringKey = competencia.configuracion.formato == .ao5 ? "Mejor Ao5" : "Mejor Mo3"

        if tipoDinamico.isAccessibilitySize {
            VStack(spacing: 0) {
                marcaPlumon("Mejor tiempo", valor: mejor, color: mejor == "—" ? plumon.terciario : plumon.verde, subrayar: mejor != "—", semilla: 1373)
                PlumonDivisorTrazo(semilla: 1375, grosor: 1.7, corto: false)
                marcaPlumon("Peor tiempo", valor: peor, color: peor == "—" ? plumon.terciario : plumon.rojo, subrayar: peor != "—", semilla: 1377)
                PlumonDivisorTrazo(semilla: 1379, grosor: 1.7, corto: false)
                marcaPlumon(tituloProm, valor: mejorProm, color: mejorProm == "—" ? plumon.terciario : plumon.verde, estrella: mejorProm != "—", semilla: 1381)
                PlumonDivisorTrazo(semilla: 1383, grosor: 1.7, corto: false)
                marcaPlumon("DNF", valor: "\(competencia.cantidadDNF)", color: competencia.cantidadDNF > 0 ? plumon.rojo : plumon.tinta, semilla: 1385)
            }
        } else {
            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    marcaPlumon("Mejor tiempo", valor: mejor, color: mejor == "—" ? plumon.terciario : plumon.verde, subrayar: mejor != "—", semilla: 1373)
                    PlumonLineaForma(semilla: 1374, grosor: 1.7, vertical: true, curvatura: 2.0)
                        .fill(plumon.trazoMedio)
                        .frame(width: 9)
                        .padding(.vertical, 6)
                        .accessibilityHidden(true)
                    marcaPlumon("Peor tiempo", valor: peor, color: peor == "—" ? plumon.terciario : plumon.rojo, subrayar: peor != "—", semilla: 1377)
                }
                .fixedSize(horizontal: false, vertical: true)

                PlumonDivisorTrazo(semilla: 1375, grosor: 1.8, corto: false)

                HStack(spacing: 0) {
                    marcaPlumon(tituloProm, valor: mejorProm, color: mejorProm == "—" ? plumon.terciario : plumon.verde, estrella: mejorProm != "—", semilla: 1381)
                    PlumonLineaForma(semilla: 1382, grosor: 1.7, vertical: true, curvatura: 2.0)
                        .fill(plumon.trazoMedio)
                        .frame(width: 9)
                        .padding(.vertical, 6)
                        .accessibilityHidden(true)
                    marcaPlumon("DNF", valor: "\(competencia.cantidadDNF)", color: competencia.cantidadDNF > 0 ? plumon.rojo : plumon.tinta, semilla: 1385)
                }
                .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func marcaPlumon(
        _ titulo: LocalizedStringKey,
        valor: String,
        color: Color,
        subrayar: Bool = false,
        estrella: Bool = false,
        semilla: Int
    ) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(titulo)
                .font(PlumonTipografia.etiqueta(.caption2, peso: .semibold))
                .foregroundStyle(plumon.secundario)
                .lineLimit(1)
            HStack(spacing: 5) {
                Text(valor)
                    .font(PlumonTipografia.cifra(.headline, peso: .bold))
                    .monospacedDigit()
                    .foregroundStyle(color)
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                if estrella {
                    PlumonEstrellaForma(semilla: semilla &+ 1, grosor: 1.7)
                        .fill(plumon.amarillo)
                        .frame(width: 13, height: 13)
                        .accessibilityHidden(true)
                }
            }
            if subrayar {
                PlumonSubrayadoForma(semilla: semilla, grosor: 2.0)
                    .fill(color)
                    .frame(width: 42, height: 3)
                    .accessibilityHidden(true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 6)
        .padding(.vertical, 6)
        .accessibilityElement(children: .combine)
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
        case .clasico, .plumon, .terminal, .diario, .arcade, .ticket, .plano:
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
    @Environment(\.plumon) private var plumon

    func body(content: Content) -> some View {
        switch diseno {
        case .retro:
            content.cajaRetro(radio: 14, desplazamiento: 2)
        case .horizonte:
            content.superficieHorizonte(radio: 18)
        case .plumon:
            content
                .background(plumon.fondo, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .marcoPlumon(color: plumon.tinta, semilla: 1301, grosor: 3.5, radio: 20)
        case .terminal:
            content.panelTerminal(tema.paletaTerminal)
        case .diario, .arcade, .ticket, .plano:
            content.panelDiarioOArcade(tema)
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
            .foregroundStyle(diseno == .terminal ? color : estiloRetro ? paleta.tinta : (estiloHorizonte ? (destacado ? horizonte.textoSobreAcento : color) : (destacado ? .black : color)))
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background {
                if diseno == .terminal {
                    Rectangle().fill(color.opacity(0.14))
                } else if estiloRetro {
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(color)
                } else {
                    Capsule()
                        .fill(color.opacity(destacado ? 1 : 0.16))
                }
            }
            .overlay {
                if diseno == .terminal {
                    Rectangle().strokeBorder(color.opacity(0.6), lineWidth: 1)
                } else if !estiloRetro {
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
        let forma = RoundedRectangle(cornerRadius: diseno == .terminal ? 0 : diseno == .diario ? 6 : estiloRetro ? 8 : 10, style: .continuous)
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
    @Environment(\.plumon) private var plumon

    var body: some View {
        switch diseno {
        case .retro:
            Button(action: accion) { etiqueta }
                .buttonStyle(BotonRetro(relleno: rellenoRetro))
        case .horizonte:
            Button(action: accion) { etiqueta }
                .buttonStyle(BotonHorizonte(estilo: primario ? .primario : .secundario))
        case .plumon:
            Button(action: accion) { etiqueta }
                .buttonStyle(BotonPlumon(color: primario ? plumon.azul : plumon.tinta, semilla: primario ? 1331 : 1333))
        case .terminal:
            Button(action: accion) {
                Text(titulo)
                    .font(TerminalFuente.negrita.font(14))
                    .frame(maxWidth: .infinity, minHeight: 42)
                    .background(primario ? tema.acento : tema.fondo)
                    .foregroundStyle(primario ? tema.textoSobreAcento : tema.texto)
                    .overlay { Rectangle().strokeBorder(tema.linea, lineWidth: 1) }
            }
            .buttonStyle(.plain)
        case .plano:
            Button(action: accion) { Text(titulo).frame(maxWidth: .infinity) }
                .buttonStyle(BotonPlano(relleno: primario))
        case .ticket:
            Button(action: accion) { Text(titulo).frame(maxWidth: .infinity) }
                .buttonStyle(BotonTicket(tinta: primario ? .coral : .indigo, relleno: primario))
        case .arcade:
            Button(titulo, action: accion)
                .buttonStyle(BotonArcade(tinta: primario ? .amarillo : .cian, relleno: primario, anchoCompleto: true))
        case .diario:
            Button(titulo, action: accion)
                .buttonStyle(BotonDiario(tinta: primario ? .bermellon : nil, relleno: primario, anchoCompleto: true))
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
