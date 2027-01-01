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
    @Environment(\.plumon) private var plumon
    private let locale = Locale(identifier: "en_US_POSIX")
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
        VStack(alignment: .leading, spacing: 9) {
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
            .accessibilityIdentifier("competencia-continuar-ronda")
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .modifier(FondoTarjetaCompetencia(diseno: diseno, resultadoRonda: true))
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
            let finalistaClasico = diseno == .clasico && !clasifica && esUltimaRonda
            DistintivoCompetencia(
                texto: textoEstado,
                tono: finalistaClasico ? .neutral : (clasifica ? .positivo : .negativo),
                diseno: diseno,
                destacado: true,
                acento: finalistaClasico ? tema.acento : acentoEstado
            )
        }
    }

    private var tituloRonda: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(LocalizedStringKey(nombreRonda))
                .font(fuenteTitulo)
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

    private var fuenteTitulo: Font {
        switch diseno {
        case .arcade: FuenteArcade.pixel(16)
        case .diario: FuenteDiario.negrita.font(19)
        case .horizonte: .system(.headline, design: .serif, weight: .bold)
        case .plano: FuentePlano.titulo(18)
        case .plumon: PlumonTipografia.titulo(.headline, peso: .bold)
        case .terminal: TerminalFuente.negrita.font(16)
        case .ticket: FuenteTicket.titulo(19)
        case .retro, .clasico: .headline.bold()
        }
    }

    private var acentoEstado: Color {
        if estiloRetro { return clasifica ? paleta.lima : paleta.coral }
        if estiloHorizonte { return clasifica ? horizonte.positivo : horizonte.peligro }
        if estiloPlumon { return clasifica ? plumon.verde : plumon.rojo }
        switch diseno {
        case .arcade: return tema.paletaArcade.tinta(clasifica ? .verde : .rojo)
        case .diario: return tema.paletaDiario.acento(clasifica ? .esmeralda : .bermellon)
        case .plano: return clasifica ? tema.paletaPlano.esmeralda : tema.paletaPlano.coral
        case .terminal: return clasifica ? tema.paletaTerminal.verde : tema.paletaTerminal.rojo
        case .ticket: return tema.paletaTicket.tinta(clasifica ? .teal : .coral)
        default:
            if tema.colorScheme == .dark { return (clasifica ? Color(red: 0.42, green: 0.85, blue: 0.58) : Color(red: 1, green: 0.50, blue: 0.52)) }
            return clasifica ? Color(red: 0.08, green: 0.49, blue: 0.28) : Color(red: 0.71, green: 0.14, blue: 0.18)
        }
    }

    private var acentoMeta: Color {
        switch diseno {
        case .retro: paleta.lavanda
        case .horizonte: horizonte.lavanda
        case .plumon: plumon.azul
        case .terminal: tema.paletaTerminal.cian
        case .diario: tema.paletaDiario.acento(.ocre)
        case .arcade: tema.paletaArcade.tinta(.cian)
        case .ticket: tema.paletaTicket.tinta(.indigo)
        case .plano: tema.paletaPlano.cian
        case .clasico: tema.acento
        }
    }

    private var metricas: some View {
        HStack(spacing: 8) {
            MetricaCompetencia(
                titulo: "Promedio", valor: FormatoVisualTiempo.compacto.aplicar(textoPromedio),
                diseno: diseno,
                tono: tonoPromedio,
                acento: acentoEstado,
                destacadaRonda: true
            )
            MetricaCompetencia(
                titulo: "Meta", valor: textoMeta, diseno: diseno,
                acento: acentoMeta, destacadaRonda: true, indiceTinta: 1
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
                        .frame(width: anchoPenalizacion)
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
                    .frame(minHeight: 32)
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
                        .frame(width: anchoPenalizacion, alignment: .center)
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
            .strikethrough(descartado, color: colorTexto.opacity(0.75))
            .foregroundStyle(descartado ? colorTexto.opacity(0.78) : colorTiempo(intento))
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
            if diseno == .clasico {
                return tema.colorScheme == .dark ? Color(red: 1, green: 0.70, blue: 0.25) : Color(red: 0.76, green: 0.39, blue: 0)
            }
            return estiloRetro ? paleta.naranja : (estiloHorizonte ? horizonte.advertencia : (estiloPlumon ? plumon.amarilloTexto : .orange))
        case .dnf:
            if diseno == .clasico {
                return tema.colorScheme == .dark ? Color(red: 1, green: 0.50, blue: 0.52) : Color(red: 0.71, green: 0.14, blue: 0.18)
            }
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
            .accessibilityIdentifier("competencia-penalizacion-\(numero)")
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
    private let locale = Locale(identifier: "en_US_POSIX")
    @Environment(\.dynamicTypeSize) private var tipoDinamico

    private var estiloRetro: Bool { diseno == .retro }
    private var estiloHorizonte: Bool { diseno == .horizonte }
    private var estiloPlumon: Bool { diseno == .plumon }

    private var formato: FormatoCompetencia {
        competencia.configuracion.formato
    }

    private var cantidadColumnas: Int { tipoDinamico.isAccessibilitySize ? 1 : 2 }

    private var filas: [Range<Int>] {
        stride(from: 0, to: competencia.rondas.count, by: cantidadColumnas).map {
            $0..<min($0 + cantidadColumnas, competencia.rondas.count)
        }
    }

    private var colorTexto: Color {
        estiloRetro ? paleta.texto : (estiloHorizonte ? horizonte.texto : (estiloPlumon ? plumon.tinta : tema.texto))
    }

    private var colorSecundario: Color {
        estiloRetro ? paleta.secundario : (estiloHorizonte ? horizonte.secundario : (estiloPlumon ? plumon.secundario : tema.texto.opacity(0.65)))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            encabezado
            promedios
            if estiloPlumon {
                PlumonDivisorTrazo(semilla: 1359, grosor: 1.9, corto: false)
            }
            MarcasCompetenciaView(competencia: competencia, diseno: diseno, enResumenFinal: true)
            botones
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .modifier(FondoTarjetaCompetencia(diseno: diseno, texturaHorizonte: estiloHorizonte))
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
                .font(diseno == .terminal ? TerminalFuente.negrita.font(18) :
                          estiloPlumon ? PlumonTipografia.titulo(.title3, peso: .bold) :
                          .system(.headline, design: estiloRetro ? .monospaced : (estiloHorizonte || diseno == .diario ? .serif : .default), weight: .bold))
                .accessibilityAddTraits(.isHeader)
            if estiloPlumon {
                PlumonSubrayadoForma(semilla: 1341, grosor: 2.4)
                    .fill(plumon.azul)
                    .frame(width: 56, height: 4)
                    .accessibilityHidden(true)
            }
        }
    }

    private var tintaPositiva: Color? {
        switch diseno {
        case .retro: nil
        case .horizonte: horizonte.positivo
        case .terminal:
            tema.paletaTerminal.oscura ? tema.paletaTerminal.verde : Color(red: 0.18, green: 0.42, blue: 0.19)
        case .diario: tema.paletaDiario.acento(.esmeralda)
        case .arcade: tema.paletaArcade.tinta(.verde)
        case .ticket: tema.paletaTicket.tinta(.teal)
        case .plano: tema.paletaPlano.esmeralda
        case .clasico: tema.colorScheme == .dark ? Color(red: 0.42, green: 0.85, blue: 0.58) : Color(red: 0.08, green: 0.49, blue: 0.28)
        case .plumon: Color(red: 0.12, green: 0.56, blue: 0.32)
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
                    destacado: true,
                    acento: tintaPositiva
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
                .font(diseno == .terminal ? TerminalFuente.negrita.font(12) :
                          .system(.caption, design: estiloRetro ? .monospaced : .default, weight: .bold))
                .foregroundStyle(colorSecundario)
                .accessibilityAddTraits(.isHeader)

            if competencia.rondas.isEmpty {
                Text("Sin rondas")
                    .font(.system(.footnote, design: estiloRetro ? .monospaced : .default, weight: .medium))
                    .foregroundStyle(colorSecundario)
            } else if estiloPlumon {
                promediosPlumon
            } else {
                ForEach(filas, id: \.lowerBound) { fila in
                    HStack(spacing: 8) {
                        ForEach(fila, id: \.self, content: metricaRonda)
                    }
                }
            }
        }
    }

    private var promediosPlumon: some View {
        VStack(spacing: 0) {
            ForEach(filas, id: \.lowerBound) { fila in
                if fila.lowerBound > 0 {
                    PlumonDivisorTrazo(semilla: 1345 &+ fila.lowerBound, grosor: 1.7, corto: false)
                }
                HStack(spacing: 0) {
                    celdaRondaPlumon(fila.lowerBound)
                    if fila.count == 2 {
                        PlumonLineaForma(semilla: 1351 &+ fila.lowerBound, grosor: 1.7, vertical: true, curvatura: 2.0)
                            .fill(plumon.trazoMedio)
                            .frame(width: 9)
                            .padding(.vertical, 6)
                            .accessibilityHidden(true)
                        celdaRondaPlumon(fila.lowerBound + 1)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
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
        .placaDatoTorneo(.plumon, tema: tema,
            fondo: fondoDatoTorneo(.plumon, tema: tema, oscuro: tema.colorScheme == .dark, indice: indice),
            borde: valorColor)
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
            tono: promedio == .dnf ? .negativo : nil,
            enResumenFinal: true,
            superaMeta: competencia.clasifica(ronda: ronda), indiceTinta: indice
        )
    }

    private var botones: some View {
        let layout = tipoDinamico.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 8)) : AnyLayout(HStackLayout(spacing: 8))
        return layout {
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

}

struct MarcasCompetenciaView: View {
    let competencia: CompetenciaSimulada
    let diseno: DisenoApp
    var enResumenFinal = false

    @Environment(\.locale) private var localeApp
    @Environment(\.temaApp) private var tema

    private var locale: Locale { enResumenFinal ? Locale(identifier: "en_US_POSIX") : localeApp }

    private var acentosResumen: (mejor: Color, peor: Color, promedio: Color) {
        switch diseno {
        case .arcade: (tema.paletaArcade.tinta(.cian), tema.paletaArcade.tinta(.rojo), tema.paletaArcade.tinta(.verde))
        case .ticket: (tema.paletaTicket.tinta(.indigo), tema.paletaTicket.tinta(.coral), tema.paletaTicket.tinta(.teal))
        case .plano: (tema.paletaPlano.cian, tema.paletaPlano.coral, tema.paletaPlano.esmeralda)
        case .diario: (tema.paletaDiario.acento(.cobalto), tema.paletaDiario.acento(.bermellon), tema.paletaDiario.acento(.esmeralda))
        case .terminal: (tema.paletaTerminal.azul, tema.paletaTerminal.rojo, tema.paletaTerminal.verde)
        case .horizonte: (horizonte.lavanda, horizonte.peligro, horizonte.positivo)
        case .retro: (.blue, paleta.coral, paleta.menta)
        case .clasico: (
            tema.estilo(.resumen).acento,
            tema.colorScheme == .dark ? Color(red: 1, green: 0.50, blue: 0.52) : Color(red: 0.71, green: 0.14, blue: 0.18),
            tema.colorScheme == .dark ? Color(red: 0.42, green: 0.85, blue: 0.58) : Color(red: 0.08, green: 0.49, blue: 0.28)
        )
        case .plumon: (.blue, .red, .green)
        }
    }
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
                    acento: enResumenFinal ? acentosResumen.mejor : (diseno == .clasico ? acentosResumen.mejor : (estiloHorizonte ? horizonte.lavanda : .blue)),
                    enResumenFinal: enResumenFinal, indiceTinta: 0
                )
                MetricaCompetencia(
                    titulo: "Peor tiempo",
                    valor: competencia.peorTiempo.map { FormatoVisualTiempo.compacto.aplicar(RondaCompetencia.textoIntento($0, locale: locale)) } ?? "—",
                    diseno: diseno,
                    acento: enResumenFinal ? acentosResumen.peor : (diseno == .clasico ? acentosResumen.peor : (estiloRetro ? paleta.coral : (estiloHorizonte ? horizonte.peligro : .red))),
                    enResumenFinal: enResumenFinal, indiceTinta: 1
                )
                MetricaCompetencia(
                    titulo: competencia.configuracion.formato == .ao5 ? "Mejor Ao5" : "Mejor Mo3",
                    valor: competencia.mejorPromedio.map { FormatoVisualTiempo.compacto.aplicar(ConfiguracionCompetencia.texto($0, locale: locale)) } ?? "—",
                    diseno: diseno,
                    acento: enResumenFinal ? acentosResumen.promedio : (diseno == .clasico ? acentosResumen.promedio : (estiloRetro ? paleta.menta : (estiloHorizonte ? horizonte.positivo : .green))),
                    enResumenFinal: enResumenFinal, indiceTinta: 2
                )
                MetricaCompetencia(
                    titulo: "DNF",
                    valor: "\(competencia.cantidadDNF)",
                    diseno: diseno,
                    enResumenFinal: enResumenFinal, indiceTinta: 3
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
        .background {
            if enResumenFinal {
                let indice = (semilla - 1373) / 4
                Color.clear.placaDatoTorneo(.plumon, tema: tema,
                    fondo: fondoDatoTorneo(.plumon, tema: tema, oscuro: tema.colorScheme == .dark, indice: indice),
                    borde: color)
            }
        }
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
    var resultadoRonda = false
    var texturaHorizonte = false

    @Environment(\.temaApp) private var tema
    @Environment(\.plumon) private var plumon
    @Environment(\.horizonte) private var horizonte

    func body(content: Content) -> some View {
        switch diseno {
        case .retro:
            content.cajaRetro(radio: 14, desplazamiento: 2)
        case .horizonte:
            if resultadoRonda || texturaHorizonte {
                let forma = RoundedRectangle(cornerRadius: 14)
                content.background {
                    forma.fill(horizonte.superficieSolida)
                        .overlay {
                            HorizontePaisajeView(modo: .miniatura)
                                .opacity(0.16)
                                .clipShape(forma)
                        }
                        .overlay { forma.strokeBorder(horizonte.borde) }
                }
            } else {
                content.superficieHorizonte(radio: 18)
            }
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
    var acento: Color? = nil

    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    private var estiloRetro: Bool { diseno == .retro }
    private var estiloHorizonte: Bool { diseno == .horizonte }

    private var color: Color {
        acento ?? tono.color(diseno: diseno, tema: tema, paleta: paleta, horizonte: horizonte)
    }

    private var colorEtiqueta: Color {
        if diseno == .terminal { return color }
        if acento != nil && destacado { return color.textoContraste }
        if estiloRetro { return paleta.tinta }
        if estiloHorizonte { return destacado ? horizonte.textoSobreAcento : color }
        if diseno == .clasico && destacado { return color.textoContraste }
        return destacado ? .black : color
    }

    var body: some View {
        Text(texto)
            .font(.system(.caption2, design: estiloRetro ? .monospaced : .default, weight: .heavy))
            .foregroundStyle(colorEtiqueta)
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

// Papeles y superficies opacas para datos del torneo, según la paleta de cada tema.
func fondoDatoTorneo(_ diseno: DisenoApp, tema: TemaApp, oscuro: Bool, indice: Int) -> Color {
    if diseno == .clasico {
        return tema.estilo(BloqueTema.allCases[indice % BloqueTema.allCases.count]).superficie
    }
    let tonos: [UInt32] = switch (diseno, oscuro) {
    case (.clasico, false): [0xDDEBFF, 0xF1E7FE, 0xDDF6E8, 0xFCE3E5]
    case (.clasico, true): [0x202F48, 0x342746, 0x193A30, 0x45292E]
    case (.retro, false): [0xDCCBFF, 0xFFE273, 0xC7F587, 0xFFAD8E]
    case (.retro, true): [0xBFAAFB, 0xF6CE66, 0xD0EB79, 0xF49B86]
    case (.horizonte, false): [0xFFE8D6, 0xEEE4FF, 0xDDF3EC, 0xFCE0E5]
    case (.horizonte, true): [0x34304F, 0x463660, 0x223C4B, 0x4C304D]
    case (.plumon, false): [0xDAECFF, 0xFFDCDC, 0xDDF9DD, 0xFFF1B0]
    case (.plumon, true): [0x101A2B, 0x27151A, 0x12231A, 0x282012]
    case (.terminal, false): [0xDFF5F7, 0xFCE9B5, 0xE0F2CD, 0xF2DBF7]
    case (.terminal, true): [0x203945, 0x493820, 0x293D27, 0x432A4D]
    case (.diario, false): [0xDCE8FF, 0xFFE7A8, 0xD4F3E4, 0xFFDAD0]
    case (.diario, true): [0x203F66, 0x4A371A, 0x173E30, 0x502920]
    case (.arcade, false): [0xD5F7CC, 0xDCE6FF, 0xBAF2A7, 0xFFD5DA]
    case (.arcade, true): [0x193820, 0x222E64, 0x1B402C, 0x41202F]
    case (.ticket, false): [0xFFE0C2, 0xE4E9FF, 0xD2F6E8, 0xFFD8E1]
    case (.ticket, true): [0x482D24, 0x292B56, 0x153C31, 0x4B253A]
    case (.plano, false): [0xDDEAFF, 0xFFE9BB, 0xD9F2EB, 0xFFE0E6]
    case (.plano, true): [0x183E75, 0x383955, 0x154755, 0x3F375B]
    }
    return colorPlano(tonos[indice % tonos.count])
}

extension View {
    @ViewBuilder
    func placaDatoTorneo(_ diseno: DisenoApp, tema: TemaApp, fondo: Color, borde: Color) -> some View {
        switch diseno {
        case .retro:
            cajaRetro(fondo, radio: 7, desplazamiento: 3, grosor: 1.6)
        case .arcade:
            marcoArcade(tema.paletaArcade, fondo: fondo, borde: borde, paso: 3, doble: false,
                        sombra: CGSize(width: 2, height: 2))
        case .ticket:
            marcoTicket(tema.paletaTicket, corte: .lateral(0.5), fondo: fondo, borde: borde,
                        radio: 6, mordida: 3, sombra: false)
        case .plano:
            placaPlano(tema.paletaPlano, fondo: fondo, borde: borde, corte: 5, grosor: 1)
        case .plumon:
            background(fondo, in: RoundedRectangle(cornerRadius: 8))
                .marcoPlumon(color: borde, semilla: 1313, grosor: 1.6, radio: 8)
        case .diario:
            recorteDiario(tema.paletaDiario, radio: 4, sombra: 0, fondo: fondo)
                .overlay(alignment: .leading) { Rectangle().fill(borde).frame(width: 3).allowsHitTesting(false) }
        case .terminal:
            background(fondo).overlay { Rectangle().strokeBorder(borde).allowsHitTesting(false) }
        default:
            background(fondo, in: RoundedRectangle(cornerRadius: 9))
                .overlay { RoundedRectangle(cornerRadius: 9).strokeBorder(borde).allowsHitTesting(false) }
        }
    }
}

private struct MetricaCompetencia: View {
    let titulo: LocalizedStringKey
    let valor: String
    let diseno: DisenoApp
    var tono: TonoCompetencia? = nil
    var acento: Color? = nil
    var destacadaRonda = false
    var enResumenFinal = false
    var superaMeta = false
    var indiceTinta = 0

    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon
    @Environment(\.colorScheme) private var esquema
    private var estiloRetro: Bool { diseno == .retro }
    private var estiloHorizonte: Bool { diseno == .horizonte }

    private var colorValor: Color {
        if estiloRetro && (destacadaRonda || enResumenFinal) { return colorPlano(0x1D2520) }
        if let tono {
            return tono.color(diseno: diseno, tema: tema, paleta: paleta, horizonte: horizonte)
        }
        return estiloRetro ? paleta.texto : (estiloHorizonte ? horizonte.texto : tema.texto)
    }

    private var fuenteValor: Font {
        if enResumenFinal {
            switch diseno {
            case .arcade: return FuenteArcade.pixel(14)
            case .diario: return FuenteDiario.negrita.font(17)
            case .horizonte: return .system(.headline, design: .serif, weight: .bold)
            case .plano: return FuentePlano.titulo(17)
            case .terminal: return TerminalFuente.negrita.font(16)
            case .ticket: return FuenteTicket.titulo(17)
            case .retro: return .system(.headline, design: .monospaced, weight: .bold)
            case .clasico, .plumon: return .headline.bold()
            }
        }
        if !destacadaRonda {
            return .system(.footnote, design: estiloRetro ? .monospaced : (estiloHorizonte ? .serif : .rounded), weight: .bold)
        }
        switch diseno {
        case .arcade: return FuenteArcade.pixel(17)
        case .diario: return FuenteDiario.negrita.font(21)
        case .horizonte: return .system(.title3, design: .serif, weight: .bold)
        case .plano: return FuentePlano.titulo(21)
        case .plumon: return PlumonTipografia.cifra(.title3, peso: .bold)
        case .terminal: return TerminalFuente.negrita.font(19)
        case .ticket: return FuenteTicket.titulo(21)
        case .retro, .clasico: return .title3.bold()
        }
    }

    private var tintaMeta: Color {
        if estiloHorizonte { return horizonte.positivo }
        if diseno == .terminal { return tema.paletaTerminal.verde }
        return esquema == .dark ? Color(red: 0.42, green: 0.85, blue: 0.58) : Color(red: 0.08, green: 0.49, blue: 0.28)
    }

    var body: some View {
        let revisarMarco = (destacadaRonda && !(diseno == .plumon && esquema == .dark)) || enResumenFinal
        let radio: CGFloat = diseno == .terminal || (enResumenFinal && diseno == .arcade) ? 0 :
            diseno == .diario || (enResumenFinal && diseno == .plano) ? 6 : estiloRetro ? 8 : 10
        let forma = RoundedRectangle(cornerRadius: radio, style: .continuous)
        let chaflan = enResumenFinal && diseno == .plano
        let fondo = estiloRetro ? paleta.fondo : (estiloHorizonte ? horizonte.superficieSecundaria.opacity(0.6) :
            (destacadaRonda ? tema.superficie : tema.fondo.opacity(0.65)))
        VStack(alignment: .leading, spacing: 2) {
            Text(titulo)
                .font(enResumenFinal && diseno == .terminal ? TerminalFuente.negrita.font(11) :
                      .system(.caption2, design: estiloRetro ? .monospaced : .default, weight: .medium))
                .foregroundStyle(estiloRetro && revisarMarco ? colorPlano(0x313432) : estiloRetro ? paleta.secundario : (estiloHorizonte ? horizonte.secundario : tema.texto.opacity(0.65)))
                .lineLimit(1)

            HStack(spacing: 5) {
                Text(valor)
                    .font(fuenteValor)
                    .monospacedDigit()
                    .foregroundStyle(colorValor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                if superaMeta {
                    Image(systemName: "checkmark")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(tintaMeta)
                        .accessibilityHidden(true)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, destacadaRonda ? 10 : 8)
        .padding(.vertical, destacadaRonda ? 9 : 6)
        .frame(minHeight: destacadaRonda ? 58 : enResumenFinal ? 48 : nil)
        .background {
            if revisarMarco {
                Color.clear.placaDatoTorneo(diseno, tema: tema,
                    fondo: fondoDatoTorneo(diseno, tema: tema, oscuro: esquema == .dark, indice: indiceTinta),
                    borde: acento ?? tema.linea)
            } else {
            ZStack {
                if chaflan {
                    ChaflanPlano(corte: 4).fill(fondo)
                    if let acento {
                        ChaflanPlano(corte: 4).fill(acento.opacity(esquema == .dark ? 0.22 : 0.18))
                    }
                } else {
                    forma.fill(fondo)
                    if let acento {
                        forma.fill(acento.opacity(esquema == .dark ? 0.22 : 0.18))
                    }
                }
            }
            }
        }
        .overlay {
            let borde = acento?.opacity(0.58) ?? (estiloRetro ? paleta.linea : (estiloHorizonte ? horizonte.borde : tema.linea))
            if revisarMarco {
                Color.clear.allowsHitTesting(false)
            } else if destacadaRonda && diseno == .plumon {
                Color.clear.marcoPlumon(color: acento ?? plumon.tinta, semilla: 1313, grosor: 1.7, radio: 9)
                    .allowsHitTesting(false)
            } else if chaflan {
                ChaflanPlano(corte: 4).strokeBorder(borde, lineWidth: 0.8)
                    .allowsHitTesting(false)
            } else {
                forma.strokeBorder(borde, lineWidth: estiloRetro ? 1.2 : 0.8)
                    .allowsHitTesting(false)
            }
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
