import SwiftUI

struct EntradaPestanaMovimiento: Equatable {
    let id = UUID()
    let direccion: CGFloat

    func intercambio(direccionLectura: LayoutDirection) -> AnyTransition {
        let desplazamiento = direccion * (direccionLectura == .leftToRight ? 42 : -42)
        return .asymmetric(
            insertion: .offset(x: desplazamiento).combined(with: .opacity),
            removal: .offset(y: -8).combined(with: .opacity)
                .animation(RitmoMovimiento.contenido.animacion)
        ).combined(with: RespuestaMovimiento.salidaSinInteraccion)
    }
}

struct MovimientoPestanas<Pestana: Hashable & CaseIterable & Sendable>: Sendable {
    private var destino: Pestana?
    private var entrada: EntradaPestanaMovimiento?

    mutating func seleccionar(_ nueva: Pestana, desde anterior: Pestana) {
        guard nueva != anterior else { return }
        let orden = Array(Pestana.allCases)
        guard let inicio = orden.firstIndex(of: anterior), let fin = orden.firstIndex(of: nueva) else { return }
        destino = nueva
        entrada = EntradaPestanaMovimiento(direccion: fin > inicio ? 1 : -1)
    }

    func entrada(para pestana: Pestana) -> EntradaPestanaMovimiento? {
        destino == pestana ? entrada : nil
    }

    static func seleccion(_ pestana: Binding<Pestana>, movimiento: Binding<Self>, habilitado: Bool = true) -> Binding<Pestana> {
        guard habilitado else { return pestana }
        return Binding(get: { pestana.wrappedValue }, set: { nueva in
            let anterior = pestana.wrappedValue
            guard nueva != anterior else { return }
            pestana.wrappedValue = nueva
            if pestana.wrappedValue == nueva {
                movimiento.wrappedValue.seleccionar(nueva, desde: anterior)
            }
        })
    }
}

private struct EntradaPestana: ViewModifier {
    var movimiento = Movimiento()
    @Environment(\.layoutDirection) private var direccionLectura
    @State private var ultimaEntrada: EntradaPestanaMovimiento?
    @State private var disparador: UUID?
    let entrada: EntradaPestanaMovimiento?

    func body(content: Content) -> some View {
        let direccion = (ultimaEntrada?.direccion ?? 0) * (direccionLectura == .leftToRight ? 1 : -1)
        let animar = movimiento.activo && entrada == ultimaEntrada
        return content
            .keyframeAnimator(initialValue: 0.0, trigger: disparador) { vista, progreso in
                vista
                    .offset(x: animar ? direccion * 12 * progreso : 0)
                    .opacity(animar ? 1 - 0.14 * progreso : 1)
            } keyframes: { _ in
                MoveKeyframe(1)
                LinearKeyframe(0, duration: 0.24, timingCurve: .easeOut)
            }
            .onChange(of: entrada, initial: true) { _, nueva in
                guard let nueva, nueva != ultimaEntrada else { return }
                ultimaEntrada = nueva
                if movimiento.activo { disparador = nueva.id }
            }
    }
}

extension View {
    func intercambiarPestana<Pestana: Hashable & CaseIterable & Sendable>(
        _ pestana: Pestana, movimiento: MovimientoPestanas<Pestana>
    ) -> some View {
        modifier(IntercambioPestana(pestana: pestana, entrada: movimiento.entrada(para: pestana)))
    }

    func entradaPestana<Pestana: Hashable & CaseIterable & Sendable>(
        _ pestana: Pestana, movimiento: MovimientoPestanas<Pestana>
    ) -> some View {
        modifier(EntradaPestana(entrada: movimiento.entrada(para: pestana)))
    }
}

private struct IntercambioPestana<Pestana: Hashable>: ViewModifier {
    @Environment(\.layoutDirection) private var direccion
    private var movimiento = Movimiento()
    let pestana: Pestana
    let entrada: EntradaPestanaMovimiento?

    func body(content: Content) -> some View {
        content
            .id(pestana)
            .transition(movimiento.transicion(entrada?.intercambio(direccionLectura: direccion) ?? AnyTransition.opacity.combined(with: RespuestaMovimiento.salidaSinInteraccion)))
    }
}
