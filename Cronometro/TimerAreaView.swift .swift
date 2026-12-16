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
    @AppStorage(AjustesInicioCronometro.claveOcultarTiempo)
    private var ocultarTiempo = AjustesInicioCronometro.ocultarTiempoPredeterminado

    let mantenerParaIniciar: Bool
    let tiempoEspera: TimeInterval
    let colorListo: Color
    var inspeccionForzada: Bool? = nil
    var fondoTactil: Color? = nil
    var alCambiarContacto: ((Bool) -> Void)? = nil
    @ViewBuilder var contenido: (String, Color?) -> Contenido

    private var inspeccionActivada: Bool { inspeccionForzada ?? preferenciaInspeccion }
    private var senalesSimplificadas: Bool { inspeccionActivada || alCambiarContacto != nil }
    private var estiloEditorial: Bool {
        temaApp.esTerminal || temaApp.esDiario || temaApp.esArcade || temaApp.esTicket || temaApp.esPlano
    }

    private var rellenoTactil: Color {
        fondoTactil ?? (senalesSimplificadas && estiloEditorial ? temaApp.fondo.opacity(0.04) : .clear)
    }

    var body: some View {
        Group {
            if vm.timerState.estaCorriendo {
                area.onTapGesture(perform: vm.detenerResolucion)
            } else if vm.timerState.enInspeccion || inspeccionActivada || alCambiarContacto != nil {
                area.gesture(gestoInicio)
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
            alCambiarContacto?(activo && vm.scrambleListo)
        }
        .onDisappear { limpiarContacto() }
    }

    private var area: some View {
        ZStack {
            Rectangle().fill(rellenoTactil).frame(maxHeight: .infinity)
            TimelineView(.animation) { _ in
                let lectura = lecturaCronometro
                let listo = (estaPreparado || contactoPreparado) && !vm.timerState.estaCorriendo
                if senalesSimplificadas {
                    vistaInspeccion(texto: lectura.texto, masDos: lectura.masDos)
                } else if estiloEditorial {
                    vistaTerminal(texto: lectura.texto, listo: listo)
                } else {
                    contenido(lectura.texto, listo ? colorListo : nil)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
    }

    private func vistaInspeccion(texto: String, masDos: Bool) -> some View {
        let oscuro = colorScheme == .dark
        let presionado = contactoActivo && vm.scrambleListo && !vm.timerState.estaCorriendo
        let verde = oscuro ? Color(red: 0.51, green: 0.93, blue: 0.60) : Color(red: 0.03, green: 0.45, blue: 0.22)
        let amarillo = oscuro ? Color(red: 1, green: 0.83, blue: 0.36) : Color(red: 0.57, green: 0.38, blue: 0)
        let color = presionado ? (contactoPreparado ? amarillo : verde) : nil
        return contenido(texto, color)
            .overlay(alignment: .top) {
                if masDos {
                    let rojo = oscuro ? Color(red: 1, green: 0.52, blue: 0.54) : Color(red: 0.70, green: 0.14, blue: 0.21)
                    Text(verbatim: "+2")
                        .font(.system(.caption2, design: .monospaced).weight(.bold))
                        .foregroundStyle(oscuro ? Color.black : Color.white)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(rojo, in: RoundedRectangle(cornerRadius: 3))
                        .alignmentGuide(.top) { $0[.bottom] + 26 }
                        .accessibilityIdentifier("penalizacion-inspeccion")
                }
            }
            .transaction {
                if vm.timerState.intentoActivo {
                    $0.animation = nil
                    $0.disablesAnimations = true
                }
            }
    }

    private func vistaTerminal(texto: String, listo: Bool) -> some View {
        let terminal = temaApp.paletaTerminal
        let diario = temaApp.paletaDiario
        let arcade = temaApp.paletaArcade
        let plano = temaApp.paletaPlano
        let ticket = temaApp.paletaTicket
        let tinta = temaApp.esPlano ? plano.texto : temaApp.esTicket ? ticket.texto : temaApp.esArcade ? arcade.texto : temaApp.esDiario ? diario.texto : terminal.texto
        let secundario = temaApp.esPlano ? plano.secundario : temaApp.esTicket ? ticket.secundario : temaApp.esArcade ? arcade.secundario : temaApp.esDiario ? diario.secundario : terminal.secundario
        let presionado = contactoActivo && mantenerParaIniciar
            && (!inspeccionActivada || vm.timerState.enInspeccion) && !vm.timerState.estaCorriendo
        let escala = listo ? 1.04 : vm.timerState.estaCorriendo ? 1.03 : 1
        let color = listo ? colorListo : presionado ? tinta.opacity(0.48) : tinta
        return VStack(spacing: 6) {
            contenido(texto, color)
                .environment(\.cronometroDiarioPresionado, presionado)
                .scaleEffect(escala)
                .animation(reducirMovimiento ? nil : .terminalResorte, value: escala)
                .animation(reducirMovimiento ? nil : .terminalFundido(0.09), value: color)
            if presionado {
                (listo ? colorListo : secundario)
                    .frame(width: listo ? 72 : 36, height: 2)
                    .accessibilityHidden(true)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var lecturaCronometro: (texto: String, masDos: Bool) {
        switch vm.timerState.fase {
        case .reposo:
            return (vm.resultadoCronometro?.texto(largo: false) ?? textoTiempo(vm.timerState.tiempoTranscurrido), false)
        case .inspeccion(let inicio):
            let transcurrido = inicio.duration(to: ContinuousClock().now)
            if transcurrido >= TimerState.inspeccionSinPenalizacion { return ("15", true) }
            return (String(transcurrido.components.seconds), false)
        case .resolucion(let inicio, _):
            return (ocultarTiempo ? "..." : textoTiempo(TimerState.segundos(desde: inicio)), false)
        }
    }

    private func textoTiempo(_ duracion: TimeInterval) -> String {
        String(formatoTiempo(duracion).dropLast())
    }

    private var gestoInicio: some Gesture {
        DragGesture(minimumDistance: 0)
            .updating($contactoActivo) { _, activo, _ in activo = true }
            .onChanged { _ in
                guard inicioContacto == nil, vm.scrambleListo else { return }
                inicioContacto = ContinuousClock().now
                if !mantenerParaIniciar && (vm.timerState.enInspeccion || !inspeccionActivada) {
                    vm.iniciarResolucion(desdeInspeccion: vm.timerState.enInspeccion)
                    return
                }
                if inspeccionActivada && !vm.timerState.enInspeccion { vm.iniciarInspeccion() }
                if case .inspeccion(let inicio) = vm.timerState.fase { inspeccionContacto = inicio }
                guard mantenerParaIniciar, contactoVigente(inspeccionContacto) else { return }
                let inspeccion = inspeccionContacto
                tareaPreparacion = Task { @MainActor in
                    do {
                        try await Task.sleep(for: .seconds(tiempoEspera))
                    } catch {
                        return
                    }
                    guard contactoVigente(inspeccion) else { return }
                    contactoPreparado = true
                }
            }
            .onEnded { _ in
                let inicio = inicioContacto
                let inspeccion = inspeccionContacto
                limpiarContacto()
                guard mantenerParaIniciar, let inicio, contactoVigente(inspeccion),
                      inicio.duration(to: ContinuousClock().now) >= .seconds(tiempoEspera) else { return }
                vm.iniciarResolucion(desdeInspeccion: inspeccion != nil)
            }
    }

    private func contactoVigente(_ inspeccion: ContinuousClock.Instant?) -> Bool {
        switch vm.timerState.fase {
        case .inspeccion(let inicio):
            return inicio == inspeccion
        case .reposo:
            return inspeccion == nil && !inspeccionActivada
        case .resolucion:
            return false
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
