import SwiftUI

struct CronometroCompetenciaView: View {
    @ObservedObject var simulador: SimuladorCompetencia
    let competencia: CompetenciaSimulada
    let ronda: RondaCompetencia
    let estiloRetro: Bool
    let cerrar: () -> Void
    let mostrarHistorial: () -> Void

    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var tipoDinamico
    @AppStorage(AjustesInicioCronometro.claveMantenerParaIniciar) private var mantener = AjustesInicioCronometro.mantenerPredeterminado
    @AppStorage(AjustesInicioCronometro.claveTiempoEspera) private var espera = AjustesInicioCronometro.esperaPredeterminada
    @AppStorage(AjustesInicioCronometro.claveColorListo) private var colorListo = AjustesInicioCronometro.colorPredeterminado
    @AppStorage(AjustesInicioCronometro.claveTamanoScramble) private var tamanoScramble = AjustesInicioCronometro.tamanoScramblePredeterminado
    @AppStorage(AjustesInicioCronometro.claveMostrarScramble) private var mostrarScramble = AjustesInicioCronometro.mostrarScramblePredeterminado
    @AppStorage(AjustesInicioCronometro.claveTamanoTimer) private var tamanoTimer = AjustesInicioCronometro.tamanoTimerPredeterminado
    @AppStorage(AjustesInicioCronometro.claveFuenteTimer) private var fuenteTimer = AjustesInicioCronometro.fuenteTimerPredeterminada
    @AppStorage(AjustesInicioCronometro.claveFuenteScramble) private var fuenteScramble = AjustesInicioCronometro.fuenteScramblePredeterminada

    @State private var mostrarDiagrama = false
    @State private var reintentos = 0

    private var intentoActivo: Bool { simulador.timerState.intentoActivo }
    private var configuracion: ConfiguracionCompetencia { competencia.configuracion }
    private var tipo: FormatoCompetencia { configuracion.formato }
    private var esFinal: Bool { ronda.indice == configuracion.cortes.count - 1 }
    private var fondo: Color { estiloRetro ? paleta.fondo : tema.fondo }
    private var texto: Color { estiloRetro ? paleta.texto : tema.texto }

    var body: some View {
        GeometryReader { espacio in
            if !intentoActivo && (tipoDinamico.isAccessibilitySize || espacio.size.height < 480) {
                ScrollView {
                    pantalla.frame(minHeight: espacio.size.height)
                }
            } else {
                pantalla
            }
        }
        .task(id: Carga(competencia: competencia.id, ronda: ronda.indice, intentos: ronda.intentos.count, reintento: reintentos)) {
            simulador.prepararScramble()
        }
    }

    private var pantalla: some View {
        VStack(spacing: 14) {
            if !intentoActivo {
                encabezado
                scramble
            }
            superficie
            if !intentoActivo {
                if let meta = competencia.metaUltimoIntento { objetivo(meta) }
                if !ronda.intentos.isEmpty { intentos }
            }
        }
        .padding(.horizontal, intentoActivo ? 0 : 18)
        .padding(.vertical, intentoActivo ? 0 : 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var encabezado: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                accion("Pausar competencia", icono: "xmark", color: paleta.amarillo, hacer: cerrar)
                    .accessibilityIdentifier("pausar-competencia")
                Spacer()
                accion("Historial de competencias", icono: "clock.arrow.circlepath", color: paleta.lavanda, hacer: mostrarHistorial)
                accion("Ver scramble y diagrama", icono: "cube.transparent", color: paleta.amarillo) { mostrarDiagrama = true }
                    .disabled(competencia.scramblePendiente == nil)
                    .popover(isPresented: $mostrarDiagrama, arrowEdge: .top) {
                        if let mezcla = competencia.scramblePendiente {
                            VStack(spacing: 12) {
                                textoScramble(mezcla)
                                ImagenScrambleView(scramble: mezcla, categoria: configuracion.categoria)
                                    .frame(width: 240, height: 166)
                            }
                            .padding(16)
                            .frame(idealWidth: 295, maxWidth: 310)
                            .presentationBackground(estiloRetro ? paleta.papel : tema.superficie)
                            .presentationCompactAdaptation(.popover)
                        }
                    }
            }

            HStack(alignment: .firstTextBaseline, spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(LocalizedStringKey(configuracion.nombresRondas[ronda.indice]))
                        .font(.title2.bold())
                        .accessibilityAddTraits(.isHeader)
                    Text("\(configuracion.categoria) · \(tipo.rawValue)")
                        .font(.subheadline.monospaced())
                    Text("Intento \(min(ronda.intentos.count + 1, tipo.cantidadIntentos))/\(tipo.cantidadIntentos)")
                        .font(.subheadline.monospacedDigit().weight(.semibold))
                        .accessibilityIdentifier("competencia-numero-intento")
                }
                Spacer(minLength: 4)
                VStack(alignment: .trailing, spacing: 3) {
                    Text(esFinal ? LocalizedStringKey("Meta de victoria") : "Meta")
                        .font(.caption.weight(.medium))
                    Text(segundos(configuracion.cortes[ronda.indice]))
                        .font(.headline.monospacedDigit())
                }
            }
            .padding(11)
            .modifier(SuperficieCompetencia(estiloRetro: estiloRetro))
        }
    }

    @ViewBuilder
    private var scramble: some View {
        if let mezcla = competencia.scramblePendiente {
            if mostrarScramble {
                textoScramble(mezcla).textSelection(.enabled)
            }
            if simulador.intentoPendiente != nil {
                Button("Reintentar guardado", action: simulador.reintentarGuardado)
                    .buttonStyle(.borderedProminent)
            }
        } else if !competencia.rondaListaParaConfirmar {
            if simulador.errorScramble {
                Button("Reintentar scramble") { reintentos += 1 }
                    .buttonStyle(.bordered)
            } else {
                ProgressView("Preparando mezcla…").font(.subheadline)
            }
        }
    }

    private var superficie: some View {
        SuperficieCronometro(
            vm: simulador,
            mantenerParaIniciar: mantener,
            tiempoEspera: AjustesInicioCronometro.esperaValida(espera),
            colorListo: colorListo.color,
            inspeccionForzada: true,
            avisosForzados: true
        ) { valor, color in
            VStack(spacing: 9) {
                Text(valor)
                    .font(fuenteTimer == .predeterminado && estiloRetro
                        ? .system(size: AjustesInicioCronometro.tamanoTimerValido(tamanoTimer), weight: .black, design: .monospaced)
                        : fuenteTimer.font(tamano: AjustesInicioCronometro.tamanoTimerValido(tamanoTimer), pesoPredeterminado: .bold))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.45)
                    .foregroundStyle(color ?? texto)
                    .accessibilityIdentifier("competencia-digitos")
                if simulador.scrambleListo && !simulador.timerState.estaCorriendo {
                    Text(indicacion)
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(texto.opacity(0.72))
                }
            }
            .padding(.horizontal, 16)
        }
        .frame(minHeight: tipoDinamico.isAccessibilitySize ? 210 : 150, maxHeight: .infinity)
        .background {
            if estiloRetro && !intentoActivo { Color.clear.cajaRetro(radio: 19) }
        }
        .layoutPriority(1)
    }

    private var indicacion: LocalizedStringKey {
        guard simulador.timerState.enInspeccion else { return "Toca para iniciar la inspección" }
        return mantener ? "Mantén para iniciar" : "Toca para iniciar"
    }

    private var intentos: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: tipoDinamico.isAccessibilitySize ? 2 : tipo.cantidadIntentos), spacing: 8) {
            ForEach(Array(ronda.intentos.enumerated()), id: \.element.id) { indice, tiempo in
                VStack(spacing: 2) {
                    Text("\(indice + 1)").font(.caption)
                    Text(RondaCompetencia.textoIntento(tiempo, locale: locale))
                        .font(.subheadline.monospacedDigit().weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.64)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
                .modifier(SuperficieCompetencia(estiloRetro: estiloRetro))
                .accessibilityElement(children: .combine)
            }
        }
    }

    @ViewBuilder
    private func objetivo(_ meta: MetaUltimoIntento) -> some View {
        switch meta {
        case .asegurada:
            Text(esFinal ? LocalizedStringKey("Victoria asegurada") : "Pase asegurado")
                .font(.footnote.weight(.semibold))
        case .inalcanzable:
            Text("La meta está fuera de alcance")
                .font(.footnote.weight(.semibold))
        case .tiempo(let limite):
            Text(esFinal ? LocalizedStringKey("\(segundos(limite)) o menos para ganar") : "\(segundos(limite)) o menos para clasificar")
                .font(.footnote.weight(.semibold))
        }
    }

    private func segundos(_ valor: Int) -> String { ConfiguracionCompetencia.texto(valor, locale: locale) }

    private func textoScramble(_ mezcla: String) -> some View {
        Text(mezcla)
            .font(fuenteScramble.font(tamano: tamanoScramble.tamanoFuenteAjustado(para: configuracion.categoria), pesoPredeterminado: .semibold))
            .monospacedDigit()
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder
    private func accion(_ titulo: LocalizedStringKey, icono: String, color: Color, hacer: @escaping () -> Void) -> some View {
        if estiloRetro {
            IconoBotonRetro(titulo: titulo, icono: icono, relleno: color, accion: hacer)
        } else {
            Button(titulo, systemImage: icono, action: hacer)
                .labelStyle(.iconOnly)
                .buttonStyle(.bordered)
                .buttonBorderShape(.circle)
                .frame(minWidth: 44, minHeight: 44)
        }
    }

    private struct Carga: Equatable {
        let competencia: UUID
        let ronda: Int
        let intentos: Int
        let reintento: Int
    }
}

private struct SuperficieCompetencia: ViewModifier {
    let estiloRetro: Bool
    @Environment(\.temaApp) private var tema

    func body(content: Content) -> some View {
        if estiloRetro {
            content.cajaRetro(relieve: false, radio: 12)
        } else {
            content.background(tema.superficie, in: RoundedRectangle(cornerRadius: 12))
        }
    }
}
