import SwiftUI

private struct MovimientoHabilitado: EnvironmentKey {
    // Los componentes compartidos conservan su comportamiento hasta que el tema lo activa.
    static let defaultValue = false
}

private extension EnvironmentValues {
    var movimientoHabilitado: Bool {
        get { self[MovimientoHabilitado.self] }
        set { self[MovimientoHabilitado.self] = newValue }
    }
}

enum RitmoMovimiento {
    case contenido, seleccion, estructura, pulsacion, liberacion, navegacion, panel

    var animacion: Animation {
        switch self {
        case .contenido: .easeInOut(duration: 0.18)
        case .seleccion: .easeOut(duration: 0.18)
        case .estructura: .spring(duration: 0.32, bounce: 0.09)
        case .pulsacion: .easeOut(duration: 0.11)
        case .liberacion: .spring(duration: 0.26, bounce: 0.12)
        case .navegacion: .spring(duration: 0.36, bounce: 0.03)
        case .panel: .smooth(duration: 0.29)
        }
    }
}

enum RespuestaMovimiento {
    static let escalaPresion: CGFloat = 0.975
    static var aparicion: AnyTransition {
        .opacity.combined(with: .scale(scale: 0.96))
            .combined(with: salidaSinInteraccion)
    }
    static var elemento: AnyTransition {
        .asymmetric(insertion: .offset(y: 12).combined(with: .opacity),
                     removal: .offset(y: -7).combined(with: .opacity))
            .combined(with: salidaSinInteraccion)
    }
    static var salidaSinInteraccion: AnyTransition { AnyTransition(SalidaSinInteraccion()) }
    static let recorridoPanel: CGFloat = 18
    static var barraCronometro: AnyTransition {
        .offset(y: 20).combined(with: .opacity)
            .combined(with: salidaSinInteraccion)
    }
}

private struct SalidaSinInteraccion: Transition {
    func body(content: Content, phase: TransitionPhase) -> some View {
        content
            .allowsHitTesting(phase != .didDisappear)
            .accessibilityHidden(phase == .didDisappear)
    }
}

struct Movimiento: DynamicProperty {
    @Environment(\.movimientoHabilitado) var habilitado
    @Environment(\.accessibilityReduceMotion) private var reducir

    var activo: Bool { habilitado && !reducir }

    func animacion(_ ritmo: RitmoMovimiento, alternativa: Animation? = nil) -> Animation? {
        habilitado ? (activo ? ritmo.animacion : nil) : alternativa
    }

    func transicion(_ transicion: AnyTransition, alternativa: AnyTransition = .opacity) -> AnyTransition {
        habilitado ? (activo ? transicion : .identity) : alternativa
    }
}

private struct AnimarMovimiento<Valor: Equatable>: ViewModifier {
    var movimiento = Movimiento()
    let ritmo: RitmoMovimiento
    let valor: Valor
    var habilitado = true

    func body(content: Content) -> some View {
        content.transaction(value: valor) { transaccion in
            // El cronómetro puede excluir todo su subárbol de la animación durante un intento.
            guard movimiento.activo, habilitado, !transaccion.disablesAnimations else { return }
            transaccion.animation = ritmo.animacion
        }
    }
}

private struct SustituirContenido<Valor: Equatable>: ViewModifier {
    var movimiento = Movimiento()
    let valor: Valor
    let habilitado: Bool

    @ViewBuilder
    func body(content: Content) -> some View {
        if habilitado && movimiento.activo {
            content
                .contentTransition(.opacity)
                .animarMovimiento(.contenido, valor: valor)
        } else {
            content
        }
    }
}

struct PulsacionPlana: PrimitiveButtonStyle {
    var movimiento = Movimiento()
    @Environment(\.isEnabled) private var habilitado
    var animada = true

    @ViewBuilder
    func makeBody(configuration: Configuration) -> some View {
        if animada && movimiento.activo && habilitado {
            Button(configuration).buttonStyle(AtenuacionPulsacion())
        } else {
            PlainButtonStyle().makeBody(configuration: configuration)
        }
    }
}

private struct AtenuacionPulsacion: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.76 : 1)
            .animarMovimiento(
                configuration.isPressed ? .pulsacion : .liberacion,
                valor: configuration.isPressed
            )
    }
}

extension View {
    func habilitarMovimiento(_ habilitado: Bool) -> some View {
        environment(\.movimientoHabilitado, habilitado)
    }

    func animarMovimiento(_ ritmo: RitmoMovimiento, valor: some Equatable, habilitado: Bool = true) -> some View {
        modifier(AnimarMovimiento(ritmo: ritmo, valor: valor, habilitado: habilitado))
    }

    func sustituirContenido(alCambiar valor: some Equatable, habilitado: Bool = true) -> some View {
        modifier(SustituirContenido(valor: valor, habilitado: habilitado))
    }
}
