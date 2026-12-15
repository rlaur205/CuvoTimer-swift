import SwiftUI

struct TimerAreaView: View {
    @ObservedObject var vm: RubikViewModel
    @Environment(\.temaApp) private var temaApp

    let mantenerParaIniciar: Bool
    let tiempoEspera: TimeInterval
    let colorListo: Color
    let tamanoTimer: Double
    var fuenteTimer: FuenteTimerAjuste = .predeterminado

    var body: some View {
        SuperficieCronometro(
            vm: vm,
            mantenerParaIniciar: mantenerParaIniciar,
            tiempoEspera: tiempoEspera,
            colorListo: colorListo
        ) { texto, color in
            if temaApp.esTerminal {
                digitosTerminal(texto, color: color)
            } else {
                Text(texto)
                    .font(fuenteTimer.font(tamano: CGFloat(tamanoTimer), pesoPredeterminado: .bold))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.45)
                    .padding(.horizontal, 24)
                    .foregroundStyle(color ?? temaApp.texto)
                    .accessibilityIdentifier("timer-digitos")
            }
        }
    }

    private func digitosTerminal(_ texto: String, color: Color?) -> some View {
        let paleta = temaApp.paletaTerminal
        let resultado = vm.timerState.intentoActivo ? nil : vm.resultadoCronometro
        let penalizacion = resultado?.penalizacion
        let tiempo = penalizacion == .masDos && texto.hasSuffix("+") ? String(texto.dropLast()) : texto
        let factor = texto.count >= 8 ? 0.68 : texto.count >= 6 ? 0.84 : 1.0
        let tamano = CGFloat(min(max(tamanoTimer * factor, 28), 100))
        let record = resultado.map { mejorTiempo(tiempos: vm.sesionActual.tiempos)?.id == $0.id } ?? false
        return VStack(spacing: 6) {
            Text(tiempo)
                .font(fuenteTimer == .predeterminado ? TerminalFuente.negrita.cifras(tamano)
                      : fuenteTimer.fuenteTerminal(tamano: tamano, pesoPredeterminado: .bold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.45)
                .foregroundStyle(penalizacion == .dnf ? paleta.rojo : color ?? paleta.texto)
                .accessibilityIdentifier("timer-digitos")
            if penalizacion == .dnf || penalizacion == .masDos || record {
                HStack(spacing: 6) {
                    if penalizacion == .dnf { etiquetaTerminal("DNF", color: paleta.rojo) }
                    if penalizacion == .masDos { etiquetaTerminal("+2", color: paleta.oro) }
                    if record { etiquetaTerminal("PB", color: paleta.verde) }
                }
            }
        }
        .padding(.horizontal, 16)
    }

    private func etiquetaTerminal(_ texto: String, color: Color) -> some View {
        Text(texto)
            .font(TerminalFuente.negrita.font(11))
            .foregroundStyle(color)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(color.opacity(0.14))
            .overlay { Rectangle().strokeBorder(color.opacity(0.5), lineWidth: 1) }
    }
}

@MainActor
protocol FuenteSuperficieCronometro: ObservableObject {
    var timerState: TimerState { get }
    var resultadoCronometro: Tiempo? { get }
    var scrambleListo: Bool { get }
    func iniciarInspeccion()
    func iniciarResolucion(desdeInspeccion: Bool)
    func detenerResolucion()
}

extension RubikViewModel: FuenteSuperficieCronometro {}

struct SuperficieCronometro<Fuente: FuenteSuperficieCronometro, Contenido: View>: View {
    @ObservedObject var vm: Fuente
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.temaApp) private var temaApp
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    @GestureState private var estaPreparado = false
    @GestureState private var contactoActivo = false
    @State private var inicioContacto: ContinuousClock.Instant?
    @State private var inspeccionContacto: ContinuousClock.Instant?
    @State private var contactoPreparado = false
    @State private var tareaPreparacion: Task<Void, Never>?
    @AppStorage(AjustesInicioCronometro.claveInspeccion)
    private var preferenciaInspeccion = AjustesInicioCronometro.inspeccionPredeterminada
    @AppStorage(AjustesInicioCronometro.claveAvisosInspeccion)
    private var preferenciaAvisos = AjustesInicioCronometro.avisosInspeccionPredeterminados
    @AppStorage(AjustesInicioCronometro.claveOcultarTiempo)
    private var ocultarTiempo = AjustesInicioCronometro.ocultarTiempoPredeterminado

    let mantenerParaIniciar: Bool
    let tiempoEspera: TimeInterval
    let colorListo: Color
    var inspeccionForzada: Bool? = nil
    var avisosForzados: Bool? = nil
    var digitosDiario = false
    @ViewBuilder var contenido: (String, Color?) -> Contenido

    private var inspeccionActivada: Bool { inspeccionForzada ?? preferenciaInspeccion }
    private var avisosInspeccion: Bool { avisosForzados ?? preferenciaAvisos }

    var body: some View {
        Group {
            if vm.timerState.estaCorriendo {
                area.onTapGesture(perform: vm.detenerResolucion)
            } else if vm.timerState.enInspeccion || inspeccionActivada {
                area.gesture(gestoInspeccion)
            } else if !vm.scrambleListo {
                area
            } else if mantenerParaIniciar {
                area.gesture(gestoMantener)
            } else {
                area.onTapGesture { vm.iniciarResolucion(desdeInspeccion: false) }
            }
        }
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
        .onChange(of: contactoActivo) { _, activo in
            if !activo { limpiarContacto() }
        }
        .onDisappear { limpiarContacto() }
    }

    private var area: some View {
        ZStack {
            Rectangle().fill(Color.clear).frame(maxHeight: .infinity)
            TimelineView(.animation) { _ in
                let lectura = lecturaCronometro
                let listo = (estaPreparado || contactoPreparado) && !vm.timerState.estaCorriendo
                if temaApp.esTerminal || temaApp.esDiario || temaApp.esArcade || temaApp.esTicket || temaApp.esPlano {
                    vistaTerminal(texto: lectura.texto, aviso: lectura.aviso, listo: listo)
                } else {
                    contenido(lectura.texto, lectura.aviso ?? (listo ? colorListo : nil))
                }
            }
        }
        .contentShape(Rectangle())
    }

    private func vistaTerminal(texto: String, aviso: Color?, listo: Bool) -> some View {
        let terminal = temaApp.paletaTerminal
        let diario = temaApp.paletaDiario
        let arcade = temaApp.paletaArcade
        let plano = temaApp.paletaPlano
        let ticket = temaApp.paletaTicket
        let tinta = temaApp.esPlano ? plano.texto : temaApp.esTicket ? ticket.texto : temaApp.esArcade ? arcade.texto : temaApp.esDiario ? diario.texto : terminal.texto
        let secundario = temaApp.esPlano ? plano.secundario : temaApp.esTicket ? ticket.secundario : temaApp.esArcade ? arcade.secundario : temaApp.esDiario ? diario.secundario : terminal.secundario
        let borde = temaApp.esPlano ? plano.borde : temaApp.esTicket ? ticket.borde : temaApp.esArcade ? arcade.borde : temaApp.esDiario ? diario.borde : terminal.borde
        let peligro = temaApp.esPlano ? plano.coral : temaApp.esTicket ? ticket.tinta(.coral) : temaApp.esArcade ? arcade.tinta(.rojo) : temaApp.esDiario ? diario.acento(.bermellon) : terminal.rojo
        let naranja = temaApp.esPlano ? plano.amarillo : temaApp.esTicket ? ticket.tinta(.oro) : temaApp.esArcade ? arcade.tinta(.amarillo) : temaApp.esDiario ? diario.acento(.ocre) : terminal.oro
        let acento = temaApp.esPlano ? plano.acento : temaApp.esTicket ? ticket.acento : temaApp.esArcade ? arcade.acento : temaApp.esDiario ? temaApp.acento : terminal.azul
        let presionado = contactoActivo && mantenerParaIniciar
            && (!inspeccionActivada || vm.timerState.enInspeccion) && !vm.timerState.estaCorriendo
        let escala = listo ? 1.04 : vm.timerState.estaCorriendo ? 1.03 : 1
        let color = aviso ?? (listo ? colorListo : presionado ? tinta.opacity(0.48) : tinta)
        return VStack(spacing: 6) {
            contenido(texto, texto == "15 +2" && !listo && !presionado ? peligro : color)
                .environment(\.cronometroDiarioPresionado, presionado)
                .scaleEffect(digitosDiario ? 1 : escala)
                .animation(reducirMovimiento ? nil : .terminalResorte, value: escala)
                .animation(reducirMovimiento ? nil : .terminalFundido(0.09), value: color)
            if presionado {
                (listo ? colorListo : secundario)
                    .frame(width: listo ? 72 : 36, height: 2)
                    .accessibilityHidden(true)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay(alignment: .bottomLeading) {
            if case .inspeccion(let inicio) = vm.timerState.fase {
                let segundos = TimerState.segundos(desde: inicio)
                GeometryReader { espacio in
                    let fraccion = min(1, max(0, segundos / 15))
                    let colorBarra = segundos >= 12 ? peligro : segundos >= 8 ? naranja : acento
                    ZStack(alignment: .leading) {
                        borde
                        colorBarra.frame(width: espacio.size.width * fraccion)
                    }
                }
                .frame(height: 2)
                .accessibilityHidden(true)
            }
        }
    }

    private var lecturaCronometro: (texto: String, aviso: Color?) {
        switch vm.timerState.fase {
        case .reposo:
            return (vm.resultadoCronometro?.texto(largo: false) ?? textoTiempo(vm.timerState.tiempoTranscurrido), nil)
        case .inspeccion(let inicio):
            let transcurrido = inicio.duration(to: ContinuousClock().now)
            if transcurrido >= TimerState.inspeccionSinPenalizacion { return ("15 +2", nil) }
            let segundos = transcurrido.components.seconds
            return (String(segundos), colorAvisoInspeccion(en: segundos))
        case .resolucion(let inicio, _):
            return (ocultarTiempo ? "..." : textoTiempo(TimerState.segundos(desde: inicio)), nil)
        }
    }

    private func colorAvisoInspeccion(en segundo: Int64) -> Color? {
        guard inspeccionActivada, avisosInspeccion else { return nil }
        switch segundo {
        case 8:
            return colorScheme == .dark ? Color(red: 1, green: 0.65, blue: 0.32)
                : Color(red: 0.65, green: 0.30, blue: 0.03)
        case 12:
            return Color("DestructiveColor")
        default:
            return nil
        }
    }

    private func textoTiempo(_ duracion: TimeInterval) -> String {
        String(formatoTiempo(duracion).dropLast())
    }

    private var gestoInspeccion: some Gesture {
        DragGesture(minimumDistance: 0)
            .updating($contactoActivo) { _, activo, _ in activo = true }
            .onChanged { _ in
                guard inicioContacto == nil else { return }
                inicioContacto = ContinuousClock().now
                if vm.timerState.enInspeccion && !mantenerParaIniciar {
                    vm.iniciarResolucion(desdeInspeccion: true)
                    return
                }
                if !vm.timerState.enInspeccion { vm.iniciarInspeccion() }
                guard case .inspeccion(let inicio) = vm.timerState.fase else { return }
                inspeccionContacto = inicio
                guard mantenerParaIniciar else { return }
                tareaPreparacion = Task { @MainActor in
                    do {
                        try await Task.sleep(for: .seconds(tiempoEspera))
                    } catch {
                        return
                    }
                    guard case .inspeccion(let actual) = vm.timerState.fase, actual == inicio else { return }
                    contactoPreparado = true
                }
            }
            .onEnded { _ in
                let inicio = inicioContacto
                let inspeccion = inspeccionContacto
                limpiarContacto()
                guard mantenerParaIniciar, let inicio, let inspeccion,
                      case .inspeccion(let actual) = vm.timerState.fase, actual == inspeccion,
                      inicio.duration(to: ContinuousClock().now) >= .seconds(tiempoEspera) else { return }
                vm.iniciarResolucion(desdeInspeccion: true)
            }
    }

    private func limpiarContacto() {
        tareaPreparacion?.cancel()
        tareaPreparacion = nil
        inicioContacto = nil
        inspeccionContacto = nil
        contactoPreparado = false
    }

    private var gestoMantener: some Gesture {
        LongPressGesture(minimumDuration: tiempoEspera)
            .sequenced(before: DragGesture(minimumDistance: 0))
            .updating($estaPreparado) { fase, preparado, _ in
                if case .second(true, _) = fase { preparado = true }
            }
            .onEnded { fase in
                guard case .second(true, _) = fase else { return }
                vm.iniciarResolucion(desdeInspeccion: false)
            }
    }
}

#Preview {
    ContentView()
}

extension EnvironmentValues {
    @Entry var cronometroDiarioPresionado = false
}
