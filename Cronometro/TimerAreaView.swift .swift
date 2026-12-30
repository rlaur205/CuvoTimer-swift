import SwiftUI

struct TimerAreaView<Fuente: FuenteCronometroTematico>: View {
    @ObservedObject var vm: Fuente
    @Environment(\.temaApp) private var temaApp
    private var vibracion = PreferenciasVibracionCronometro()
    private var movimiento = Movimiento()

    let mantenerParaIniciar: Bool
    let tiempoEspera: TimeInterval
    let tamanoTimer: Double
    var fuenteTimer: FuenteTimerAjuste = .predeterminado
    var desplazamientoDigitos: CGFloat = 0
    var inspeccion: Bool? = nil
    var ocultarTiempo: Bool? = nil
    var fases: AnyView? = nil

    var body: some View {
        if let inspeccion {
            superficie
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isButton)
                .accessibilityAction {
                    if vm.timerState.estaCorriendo {
                        vibracion.detenerCronometro(vm.detenerResolucion)
                    } else if inspeccion && !vm.timerState.enInspeccion {
                        vm.iniciarInspeccion()
                    } else {
                        vm.iniciarResolucion(desdeInspeccion: vm.timerState.enInspeccion)
                    }
                }
        } else {
            superficie
        }
    }

    private var superficie: some View {
        SuperficieCronometro(
            vm: vm,
            mantenerParaIniciar: mantenerParaIniciar,
            tiempoEspera: tiempoEspera,
            inspeccionForzada: inspeccion,
            ocultarTiempoForzado: ocultarTiempo
        ) { texto, color in
            Group {
                if temaApp.esTerminal {
                    digitosTerminal(texto, color: color)
                } else {
                    let esRecord = vm.esRecordDelUltimoResultado
                    VStack(spacing: 6) {
                        Text(texto)
                            .font(fuenteTimer.font(tamano: CGFloat(tamanoTimer), pesoPredeterminado: .bold))
                            .monospacedDigit()
                            .lineLimit(1)
                            .minimumScaleFactor(0.45)
                            .padding(.horizontal, 24)
                            .foregroundStyle(color ?? temaApp.texto)
                            .accessibilityIdentifier(inspeccion == nil ? "timer-digitos" : "splits-digitos")
                        if esRecord {
                            EtiquetaRecordCronometro(color: EstiloVisual.mejor)
                                .transition(movimiento.transicion(RespuestaMovimiento.aparicion))
                        }
                    }
                    .animarMovimiento(.seleccion, valor: esRecord)
                }
            }
            .fasesSobreDigitos(fases)
            .offset(y: desplazamientoDigitos)
        }
    }

    private func digitosTerminal(_ texto: String, color: Color?) -> some View {
        let paleta = temaApp.paletaTerminal
        let resultado = vm.timerState.intentoActivo ? nil : vm.resultadoCronometro
        let penalizacion = resultado?.penalizacion
        let tiempo = penalizacion == .masDos && texto.hasSuffix("+") ? String(texto.dropLast()) : texto
        let factor = texto.count >= 8 ? 0.68 : texto.count >= 6 ? 0.84 : 1.0
        let tamano = CGFloat(min(max(tamanoTimer * factor, 28), 100))
        let record = vm.esRecordDelUltimoResultado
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

extension View {
    @ViewBuilder
    func fasesSobreDigitos(_ fases: AnyView?) -> some View {
        if let fases {
            frame(maxWidth: .infinity)
                .overlay(alignment: .top) { fases.allowsHitTesting(false) }
        } else {
            self
        }
    }
}

extension RubikViewModel {
    var esRecordDelUltimoResultado: Bool {
        guard !timerState.intentoActivo, let resultadoCronometro else { return false }
        return mejorTiempo(tiempos: sesionActual.tiempos)?.id == resultadoCronometro.id
    }
}

struct EtiquetaRecordCronometro: View {
    let color: Color
    var fondo: Color? = nil

    var body: some View {
        Text("PB")
            .font(.system(size: 11, weight: .bold, design: .monospaced))
            .foregroundStyle(color)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(fondo ?? color.opacity(0.14), in: RoundedRectangle(cornerRadius: 2))
            .overlay { RoundedRectangle(cornerRadius: 2).strokeBorder(color.opacity(0.6), lineWidth: 1) }
            .accessibilityLabel("Récord personal")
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

@MainActor
protocol FuenteCronometroTematico: FuenteSuperficieCronometro {
    var sesionActual: Sesion { get }
    var estadoScramble: EstadoScramble { get }
    var scrambleActual: String { get }
    var resumenEstadistico: ResumenEstadisticasPractica { get }
    var esRecordDelUltimoResultado: Bool { get }
    func reintentarScramble()
    func borrarUltimoTiempo(id: UUID)
}

extension RubikViewModel: FuenteCronometroTematico {}

struct AjustesCronometroTematico {
    let inspeccion: Bool
    let ocultarTiempo: Bool
    let mantener: Bool
    let espera: Double
    let mostrarScramble: Bool
    let tamanoScramble: TamanoScramble
    let tamanoTimer: Double
}

struct SuperficieCronometro<Fuente: FuenteSuperficieCronometro, Contenido: View>: View {
    @ObservedObject var vm: Fuente
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.temaApp) private var temaApp
    @Environment(\.visitaCronometroPrincipal) private var visitaPrincipal
    @Environment(\.scenePhase) private var escena
    private var vibracion = PreferenciasVibracionCronometro()
    private var movimiento = Movimiento()
    @GestureState private var contactoActivo = false
    @State private var inicioContacto: ContinuousClock.Instant?
    @State private var inspeccionContacto: ContinuousClock.Instant?
    @State private var visitaContacto: UUID?
    @State private var contactoPreparado = false
    @State private var tareaPreparacion: Task<Void, Never>?
    @AppStorage(AjustesInicioCronometro.claveInspeccion)
    private var preferenciaInspeccion = AjustesInicioCronometro.inspeccionPredeterminada
    @AppStorage(AjustesInicioCronometro.claveOcultarTiempo)
    private var ocultarTiempo = AjustesInicioCronometro.ocultarTiempoPredeterminado

    let mantenerParaIniciar: Bool
    let tiempoEspera: TimeInterval
    var inspeccionForzada: Bool? = nil
    var ocultarTiempoForzado: Bool? = nil
    var fondoTactil: Color? = nil
    var inicioHabilitado = true
    var alCambiarContacto: ((Bool) -> Void)? = nil
    @ViewBuilder var contenido: (String, Color?) -> Contenido

    private var superficieVigente: Bool { visitaPrincipal == nil || visitaPrincipal?.wrappedValue != nil }
    private var puedeIniciar: Bool { inicioHabilitado && vm.scrambleListo && superficieVigente }
    private var inspeccionActivada: Bool { inspeccionForzada ?? preferenciaInspeccion }
    private var inicioInspeccion: ContinuousClock.Instant? {
        if case .inspeccion(let inicio) = vm.timerState.fase { return inicio }
        return nil
    }
    private var avisosActivos: Bool {
        vibracion.activada && vibracion.avisosInspeccion && superficieVigente && escena == .active
    }
    private var estiloEditorial: Bool {
        temaApp.esTerminal || temaApp.esDiario || temaApp.esArcade || temaApp.esTicket || temaApp.esPlano
    }

    private var rellenoTactil: Color {
        fondoTactil ?? (estiloEditorial ? temaApp.fondo.opacity(0.04) : .clear)
    }

    var body: some View {
        Group {
            if vm.timerState.estaCorriendo {
                area.onTapGesture { vibracion.detenerCronometro(vm.detenerResolucion) }
            } else if puedeIniciar {
                area.gesture(gestoInicio)
            } else {
                area
            }
        }
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
        .onChange(of: contactoActivo) { _, activo in
            if !activo { limpiarContacto() }
            alCambiarContacto?(activo && puedeIniciar)
        }
        .onChange(of: puedeIniciar) { _, habilitado in
            if !habilitado {
                limpiarContacto()
                alCambiarContacto?(false)
            }
        }
        .onDisappear { limpiarContacto() }
        .task(id: escena == .active ? inicioInspeccion : nil) {
            if escena == .active { await avisarMasDos() }
        }
        .onChange(of: inicioInspeccion) { anterior, actual in
            guard actual == nil, let anterior, avisosActivos,
                  anterior.duration(to: ContinuousClock().now) >= TimerState.finInspeccion,
                  vm.resultadoCronometro?.esDNFDeInspeccion == true else { return }
            let pulso = UIImpactFeedbackGenerator(style: .medium)
            pulso.impactOccurred()
            Task { @MainActor in
                do {
                    try await Task.sleep(for: .milliseconds(180))
                } catch {
                    return
                }
                if avisosActivos && !vm.timerState.intentoActivo { pulso.impactOccurred() }
            }
        }
    }

    private func avisarMasDos() async {
        guard let inicio = inicioInspeccion else { return }
        let reloj = ContinuousClock()
        let limite = inicio.advanced(by: TimerState.inspeccionSinPenalizacion)
        guard reloj.now < limite else { return }
        do {
            try await reloj.sleep(until: limite)
        } catch {
            return
        }
        guard !Task.isCancelled, inicioInspeccion == inicio, avisosActivos,
              inicio.duration(to: reloj.now) < TimerState.finInspeccion else { return }
        UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
    }

    private var area: some View {
        ZStack {
            Rectangle().fill(rellenoTactil).frame(maxHeight: .infinity)
            TimelineView(.animation(paused: !vm.timerState.intentoActivo)) { _ in
                let lectura = lecturaCronometro
                vistaLectura(texto: lectura.texto, masDos: lectura.masDos)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
    }

    private func vistaLectura(texto: String, masDos: Bool) -> some View {
        let oscuro = colorScheme == .dark
        let presionado = (inspeccionActivada || mantenerParaIniciar) && contactoActivo
            && puedeIniciar && !vm.timerState.estaCorriendo
        let verde = oscuro ? Color(red: 0.51, green: 0.93, blue: 0.60) : Color(red: 0.03, green: 0.45, blue: 0.22)
        let amarillo = oscuro ? Color(red: 1, green: 0.83, blue: 0.36) : Color(red: 0.57, green: 0.38, blue: 0)
        let color = presionado ? (contactoPreparado ? amarillo : verde) : nil
        let presionEnReposo = movimiento.activo && presionado && !vm.timerState.intentoActivo
        return contenido(texto, color)
            .scaleEffect(presionEnReposo ? RespuestaMovimiento.escalaPresion : 1)
            .animarMovimiento(presionEnReposo ? .pulsacion : .liberacion, valor: presionEnReposo)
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

    private var lecturaCronometro: (texto: String, masDos: Bool) {
        switch vm.timerState.fase {
        case .reposo:
            return (vm.resultadoCronometro?.texto(largo: false) ?? textoTiempo(vm.timerState.tiempoTranscurrido), false)
        case .inspeccion(let inicio):
            let transcurrido = inicio.duration(to: ContinuousClock().now)
            if transcurrido >= TimerState.inspeccionSinPenalizacion { return ("15", true) }
            return (String(transcurrido.components.seconds), false)
        case .resolucion(let inicio, _):
            return ((ocultarTiempoForzado ?? ocultarTiempo) ? "..." : textoTiempo(TimerState.segundos(desde: inicio)), false)
        }
    }

    private func textoTiempo(_ duracion: TimeInterval) -> String {
        String(formatoTiempo(duracion).dropLast())
    }

    private var gestoInicio: some Gesture {
        DragGesture(minimumDistance: 0)
            .updating($contactoActivo) { _, activo, _ in activo = true }
            .onChanged { _ in
                guard inicioContacto == nil, puedeIniciar else { return }
                inicioContacto = ContinuousClock().now
                visitaContacto = visitaPrincipal?.wrappedValue
                if !mantenerParaIniciar && (vm.timerState.enInspeccion || !inspeccionActivada) {
                    vm.iniciarResolucion(desdeInspeccion: vm.timerState.enInspeccion)
                    return
                }
                if inspeccionActivada && !vm.timerState.enInspeccion { vm.iniciarInspeccion() }
                if case .inspeccion(let inicio) = vm.timerState.fase { inspeccionContacto = inicio }
                guard mantenerParaIniciar, contactoVigente(inspeccionContacto, visita: visitaContacto) else { return }
                let inspeccion = inspeccionContacto
                let visita = visitaContacto
                tareaPreparacion = Task { @MainActor in
                    do {
                        try await Task.sleep(for: .seconds(tiempoEspera))
                    } catch {
                        return
                    }
                    guard !Task.isCancelled, contactoVigente(inspeccion, visita: visita) else { return }
                    contactoPreparado = true
                    if vibracion.activada { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
                }
            }
            .onEnded { _ in
                let inicio = inicioContacto
                let inspeccion = inspeccionContacto
                let visita = visitaContacto
                limpiarContacto()
                guard puedeIniciar, mantenerParaIniciar, let inicio, contactoVigente(inspeccion, visita: visita),
                      inicio.duration(to: ContinuousClock().now) >= .seconds(tiempoEspera) else { return }
                vm.iniciarResolucion(desdeInspeccion: inspeccion != nil)
            }
    }

    private func contactoVigente(_ inspeccion: ContinuousClock.Instant?, visita: UUID?) -> Bool {
        // La vista saliente puede seguir dibujándose tras dejar la pestaña.
        if let visitaPrincipal, visita == nil || visitaPrincipal.wrappedValue != visita { return false }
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
        visitaContacto = nil
        contactoPreparado = false
    }

}

#Preview {
    ContentView()
}
