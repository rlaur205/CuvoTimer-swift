import SwiftUI

/// Las vistas lazy conservan los ID. Solo se miden los elementos materializados
/// y solo se calculan recorridos para los que cruzan la ventana visible.
@MainActor
final class MarcosHistorial {
    var ventana: CGRect = .zero
    private var tarjetas: [UUID: CGRect] = [:]

    func guardar(_ marco: CGRect, de id: UUID) { tarjetas[id] = marco }
    func retirar(_ id: UUID) { tarjetas[id] = nil }

    func reordenar(antes: [Tiempo], despues: [Tiempo], enCuadricula: Bool) -> OrdenMovimientoHistorial? {
        if tarjetas.count > 160 {
            tarjetas = tarjetas.filter { $0.value.intersects(ventana) }
        }
        let visibles = tarjetas.filter { $0.value.intersects(ventana) }
        guard !visibles.isEmpty else { return nil }
        let tieneColumnas = enCuadricula && Set(visibles.values.map { $0.midX.rounded() }).count > 1
        var conservaTarjetas = false
        var arcos: [UUID: ArcoHistorial] = [:]
        for (indice, tiempo) in antes.enumerated() where despues.indices.contains(indice) {
            guard let destino = visibles[tiempo.id] else { continue }
            let nuevoID = despues[indice].id
            guard let origen = visibles[nuevoID] else { continue }
            conservaTarjetas = true
            if enCuadricula, origen.origin != destino.origin {
                arcos[nuevoID] = ArcoHistorial(desde: origen, hasta: destino, curvo: tieneColumnas)
            }
        }
        guard !conservaTarjetas || !arcos.isEmpty else { return nil }
        return OrdenMovimientoHistorial(arcos: arcos, renovarVentana: !conservaTarjetas)
    }
}

struct OrdenMovimientoHistorial {
    let id = UUID()
    let arcos: [UUID: ArcoHistorial]
    let renovarVentana: Bool
}

struct ArcoHistorial: Sendable {
    let origen: CGSize
    let curva: CGSize

    init(desde marco: CGRect, hasta destino: CGRect, curvo: Bool) {
        let dx = destino.midX - marco.midX
        let dy = destino.midY - marco.midY
        let distancia = abs(dx) + abs(dy)
        let giro = curvo && distancia > 0 ? min(56 / distancia, 0.5) : 0
        origen = CGSize(width: -dx, height: -dy)
        curva = CGSize(width: -giro * dy, height: max(giro * dx, -abs(dy) * 0.25))
    }

    func desplazamiento(_ avance: Double) -> CGSize {
        let arco = 4 * avance * (1 - avance)
        return CGSize(width: origen.width * (1 - avance) + curva.width * arco,
                      height: origen.height * (1 - avance) + curva.height * arco)
    }
}

@MainActor
struct MovimientoHistorial: DynamicProperty {
    private var movimiento = Movimiento()
    @State private var marcosCuadricula = MarcosHistorial()
    @State private var marcosLista = MarcosHistorial()
    @State private(set) var ordenCuadricula: OrdenMovimientoHistorial?
    @State private(set) var ordenLista: OrdenMovimientoHistorial?

    var marcosActivos: MarcosHistorial? { movimiento.activo ? marcosCuadricula : nil }

    func marcosDeLista(_ cantidad: Int) -> MarcosHistorial? {
        movimiento.activo && cantidad > 100 ? marcosLista : nil
    }

    func actualizarVentana(_ marco: CGRect) {
        marcosCuadricula.ventana = marco
        marcosLista.ventana = marco
    }

    func ordenar(_ criterio: OrdenTiempos, en vm: some FuenteHistorialTematico, cuadricula: Bool) {
        let antes = vm.tiemposRecorrer
        vm.cambiarOrdenTiempos(criterio)
        if cuadricula {
            ordenCuadricula = marcosActivos?.reordenar(antes: antes, despues: vm.tiemposRecorrer, enCuadricula: true)
        } else {
            ordenLista = marcosDeLista(antes.count)?.reordenar(antes: antes, despues: vm.tiemposRecorrer, enCuadricula: false)
        }
    }
}

@MainActor
struct BorradoMovimientoHistorial: DynamicProperty {
    @State private var pendiente: Tiempo?

    func preparar(_ tiempo: Tiempo, cerrar: () -> Void) {
        pendiente = tiempo
        cerrar()
    }

    func aplicar(en vm: some FuenteDetalleTiempoTematico) {
        guard let tiempo = pendiente else { return }
        pendiente = nil
        vm.eliminarTiempoSeleccionado(tiempo: tiempo)
    }
}

struct TarjetaGeometriaHistorial: Hashable {
    let id: UUID
}

extension View {
    func ventanaMovimientoHistorial(_ historial: MovimientoHistorial) -> some View {
        onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { marco in
            historial.actualizarVentana(marco)
        }
    }

    @ViewBuilder
    func marcoMovimientoHistorial(_ id: UUID, marcos: MarcosHistorial?) -> some View {
        if let marcos {
            onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { marco in
                marcos.guardar(marco, de: id)
            }
            .onDisappear { marcos.retirar(id) }
        } else {
            self
        }
    }

    func tarjetaMovimientoHistorial(_ id: UUID, en espacio: Namespace.ID?,
                                    propiedades: MatchedGeometryProperties,
                                    registrarEnReposo: Bool = true) -> some View {
        geometriaMovimiento(TarjetaGeometriaHistorial(id: id), en: espacio,
                            propiedades: propiedades.isEmpty ? [] : .frame,
                            registrarEnReposo: registrarEnReposo)
    }

    @ViewBuilder
    func arcoMovimientoHistorial(_ id: UUID, orden: OrdenMovimientoHistorial?, marcos: MarcosHistorial?) -> some View {
        if let marcos {
            modifier(ArcoTarjetaHistorial(id: id, orden: orden, marcos: marcos))
        } else {
            self
        }
    }

    func entradaVentanaHistorial(_ orden: OrdenMovimientoHistorial?, habilitada: Bool) -> some View {
        modifier(EntradaVentanaHistorial(orden: habilitada ? orden : nil))
    }
}

private struct ArcoTarjetaHistorial: ViewModifier {
    let id: UUID
    let orden: OrdenMovimientoHistorial?
    let marcos: MarcosHistorial

    func body(content: Content) -> some View {
        let arco = orden?.arcos[id]
        return content.keyframeAnimator(initialValue: 1.0, trigger: arco == nil ? nil : orden?.id) { vista, avance in
            vista.offset(arco?.desplazamiento(avance) ?? .zero)
        } keyframes: { _ in
            if arco != nil {
                MoveKeyframe(0)
                LinearKeyframe(1, duration: 0.41, timingCurve: .bezier(
                    startControlPoint: UnitPoint(x: 0.28, y: 0),
                    endControlPoint: UnitPoint(x: 0.22, y: 1)
                ))
            } else {
                MoveKeyframe(1)
            }
        }
        .marcoMovimientoHistorial(id, marcos: marcos)
    }
}

private struct EntradaVentanaHistorial: ViewModifier {
    let orden: OrdenMovimientoHistorial?

    func body(content: Content) -> some View {
        let cambio = orden?.renovarVentana == true ? orden?.id : nil
        return content.transaction(value: orden?.id) { transaccion in
            transaccion.animation = nil
            if cambio != nil { transaccion.disablesAnimations = true }
        }
        .keyframeAnimator(initialValue: 0.0, trigger: cambio) { vista, distancia in
            vista.offset(y: cambio == nil ? 0 : distancia)
        } keyframes: { _ in
            if cambio != nil {
                MoveKeyframe(32)
                SpringKeyframe(0, duration: 0.36, spring: .smooth)
            } else {
                MoveKeyframe(0)
            }
        }
    }
}
