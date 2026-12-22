import SwiftUI

private struct EntradaPanelMovimiento: ViewModifier {
    private var movimiento = Movimiento()
    @State private var visible = false

    func body(content: Content) -> some View {
        let entrando = movimiento.activo && !visible
        content
            .offset(y: entrando ? RespuestaMovimiento.recorridoPanel : 0)
            .opacity(entrando ? 0.55 : 1)
            .animarMovimiento(.panel, valor: visible)
            .onAppear { visible = true }
    }
}

private struct GeometriaMovimiento<ID: Hashable>: ViewModifier {
    private var movimiento = Movimiento()
    let id: ID
    let espacio: Namespace.ID?
    let propiedades: MatchedGeometryProperties
    var registrarEnReposo = true

    @ViewBuilder
    func body(content: Content) -> some View {
        if let espacio, movimiento.activo {
            if propiedades.isEmpty {
                if registrarEnReposo {
                    content.background {
                        Color.clear
                            .matchedGeometryEffect(id: id, in: espacio, properties: .position)
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    }
                } else {
                    content
                }
            } else {
                content.matchedGeometryEffect(id: id, in: espacio, properties: propiedades)
            }
        } else {
            content
        }
    }
}

private struct IndicadorSesionMovimiento: ViewModifier {
    let espacio: Namespace.ID?
    let transicion: AnyTransition
    private var movimiento = Movimiento()

    func body(content: Content) -> some View {
        content
            .geometriaMovimiento("sesion-activa", en: espacio, propiedades: .position)
            .transition(movimiento.transicion(transicion))
    }
}

struct MovimientoDisposicion: DynamicProperty {
    private var movimiento = Movimiento()
    @State private var cambio: UUID?

    // Conserva las referencias compartidas, pero no aplica transformaciones al quedar en reposo.
    var propiedades: MatchedGeometryProperties { cambio == nil ? [] : .position }

    func cambiar(_ actualizar: () -> Void) {
        guard movimiento.activo else {
            actualizar()
            return
        }
        let nuevo = UUID()
        withAnimation(RitmoMovimiento.estructura.animacion, completionCriteria: .logicallyComplete) {
            cambio = nuevo
            actualizar()
        } completion: {
            guard cambio == nuevo else { return }
            var transaccion = Transaction()
            transaccion.disablesAnimations = true
            withTransaction(transaccion) { cambio = nil }
        }
    }
}

extension View {
    @ViewBuilder
    func entradaPanelMovimiento(habilitada: Bool = true) -> some View {
        if habilitada {
            modifier(EntradaPanelMovimiento())
        } else {
            self
        }
    }

    func geometriaMovimiento<ID: Hashable>(
        _ id: ID, en espacio: Namespace.ID?, propiedades: MatchedGeometryProperties = .frame,
        registrarEnReposo: Bool = true
    ) -> some View {
        modifier(GeometriaMovimiento(id: id, espacio: espacio, propiedades: propiedades, registrarEnReposo: registrarEnReposo))
    }

    func indicadorSesionMovimiento(en espacio: Namespace.ID?, transicion: AnyTransition = .identity) -> some View {
        modifier(IndicadorSesionMovimiento(espacio: espacio, transicion: transicion))
    }
}
