import SwiftUI

struct RetroTiempos: View {
    @ObservedObject var vm: RubikViewModel
    @AppStorage(VistaHistorialTiempo.claveCuadricula) private var mostrarCuadricula = false
    @State private var seleccionado: Tiempo?
    @State private var mostrarOrden = false
    @State private var confirmarBorrado = false
    private var historial = MovimientoHistorial()
    private var borrado = BorradoMovimientoHistorial()

    var body: some View {
        RetroContenidoTiempos(tiempos: vm.tiemposRecorrer, mostrarCuadricula: $mostrarCuadricula,
                              historial: historial, abrir: { seleccionado = $0 },
                              ordenar: { mostrarOrden = true }, borrar: { confirmarBorrado = true })
        .animarMovimiento(.estructura, valor: vm.revisionTiempos)
        .menuOrdenHistorial(visible: mostrarOrden, vm: vm, diseno: .retro,
                            cambiarTiempos: { historial.ordenar($0, en: vm, cuadricula: mostrarCuadricula) },
                            cerrar: { mostrarOrden = false })
        .onDisappear { mostrarOrden = false }
        .sheet(item: $seleccionado, onDismiss: { borrado.aplicar(en: vm) }) { tiempo in
            RetroDetalleTiempo(vm: vm, original: tiempo, alEliminar: {
                borrado.preparar(tiempo) { seleccionado = nil }
            })
        }
        .confirmacionBorradoTodos(
            presentada: $confirmarBorrado,
            sesion: vm.sesionActual.nombre,
            estilo: .retro,
            eliminar: vm.eliminarTodosTiempos
        )
    }
}

struct RetroContenidoTiempos: View {
    let tiempos: [Tiempo]
    @Binding var mostrarCuadricula: Bool
    var historial = MovimientoHistorial()
    let abrir: (Tiempo) -> Void
    let ordenar: () -> Void
    let borrar: () -> Void
    @Environment(\.retro) private var paleta
    @Namespace private var geometriaTiempos
    private var movimiento = Movimiento()
    private var disposicion = MovimientoDisposicion()

    var body: some View {
        PantallaRetro(margenSuperior: 13) {
            EncabezadoRetro(titulo: "Tiempos", contador: tiempos.count) {
                HStack(spacing: 6) {
                    IconoBotonRetro(
                        titulo: VistaHistorialTiempo.accion(muestraCuadricula: mostrarCuadricula),
                        icono: VistaHistorialTiempo.icono(muestraCuadricula: mostrarCuadricula),
                        relleno: paleta.amarillo
                    ) { disposicion.cambiar { mostrarCuadricula.toggle() } }
                    IconoBotonRetro(titulo: "Ordenar tiempos", icono: "arrow.up.arrow.down", relleno: paleta.lavanda, accion: ordenar)
                    IconoBotonRetro(titulo: "Eliminar tiempos", icono: "trash", relleno: paleta.coral, accion: borrar)
                        .disabled(tiempos.isEmpty)
                }
            }
            .padding(.top, -1)

            if mostrarCuadricula, !tiempos.isEmpty {
                CuadriculaTiempos(tiempos: tiempos, diseno: .retro,
                                 geometriaTiempos: geometriaTiempos, propiedadesGeometria: disposicion.propiedades,
                                 ordenMovimiento: historial.ordenCuadricula, marcosMovimiento: historial.marcosActivos) {
                    abrir($0)
                }
                .padding(.top, 2)
            } else {
                LazyVStack(alignment: .leading, spacing: 17) {
                    ForEach(tiempos) { tiempo in
                        RetroFilaTiempo(tiempo: tiempo, geometriaTiempos: geometriaTiempos,
                                        propiedadesGeometria: disposicion.propiedades) { abrir(tiempo) }
                            .tarjetaMovimientoHistorial(tiempo.id, en: geometriaTiempos, propiedades: disposicion.propiedades)
                            .marcoMovimientoHistorial(tiempo.id, marcos: historial.marcosDeLista(tiempos.count))
                            .transition(movimiento.transicion(RespuestaMovimiento.elemento))
                    }
                }
                .padding(.top, 2)
                .entradaVentanaHistorial(historial.ordenLista, habilitada: historial.marcosDeLista(tiempos.count) != nil)
            }
        }
        .ventanaMovimientoHistorial(historial)
        .overlay {
            if tiempos.isEmpty {
                TarjetaEstadoVacio(diseno: .retro)
                    .padding(.top, 72)
                    .padding(.bottom, 52)
                    .transition(movimiento.transicion(RespuestaMovimiento.elemento))
            }
        }
    }
}

struct RetroFilaTiempo: View {
    let tiempo: Tiempo
    var geometriaTiempos: Namespace.ID? = nil
    var propiedadesGeometria: MatchedGeometryProperties = .position
    let abrirDetalle: () -> Void
    @Environment(\.retro) private var paleta

    var body: some View {
        tarjeta
            .modifier(AccionFilaTiempo(tiempo: tiempo, abrir: abrirDetalle))
            .buttonStyle(PulsacionPlana())
            .accessibilityHint("Abre los detalles del tiempo")
    }

    private var tarjeta: some View {
        let colorTiempo = switch tiempo.penalizacion {
        case .ninguna: paleta.naranja
        case .masDos: paleta.amarillo
        case .dnf: paleta.coral
        }

        return VStack(alignment: .leading, spacing: 7) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(tiempo.texto(largo: true))
                    .font(.system(.title2, design: .monospaced, weight: .black))
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                    .foregroundStyle(paleta.tinta)
                    .geometriaMovimiento(tiempo.id, en: geometriaTiempos, propiedades: propiedadesGeometria)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .cajaRetro(colorTiempo, relieve: false, radio: 8)
                    .sustituirContenido(alCambiar: tiempo.penalizacion)
                    .layoutPriority(1)
                Spacer(minLength: 0)
                FechaFilaTiempo(fecha: tiempo.fecha)
                    .font(.system(.caption, design: .monospaced, weight: .medium))
                    .foregroundStyle(paleta.secundario)
                    .multilineTextAlignment(.trailing)
                Image(systemName: "arrow.up.right").font(.caption.weight(.bold)).accessibilityHidden(true)
            }
            ParcialesTiempoSplits(tiempo: tiempo, formato: .lista)
            ScrambleFilaTiempo(scramble: tiempo.scramble, color: paleta.secundario)
        }
        .padding(11)
        .cajaRetro()
        .contentShape(Rectangle())
        .animarMovimiento(.estructura, valor: tiempo.penalizacion)
    }
}

@MainActor
protocol FuenteDetalleTiempoTematico: ObservableObject {
    var sesionActual: Sesion { get }
    func eliminarTiempoSeleccionado(tiempo: Tiempo)
    func establecerPenalizacion(_ penalizacion: PenalizacionTiempo, tiempoID: UUID)
}

extension RubikViewModel: FuenteDetalleTiempoTematico {}

struct RetroDetalleTiempo<Fuente: FuenteDetalleTiempoTematico>: View {
    @Environment(\.parcialesSplits) private var parciales
    @ObservedObject var vm: Fuente
    @Environment(\.retro) private var paleta
    @Environment(\.dismiss) private var cerrar
    @Environment(\.locale) private var locale
    @StateObject private var capturador = CapturadorDiagrama()
    @State private var generandoCompartir = false
    @State private var confirmarEliminar = false
    @State private var alturaContenido: CGFloat = 0
    @ScaledMetric(relativeTo: .footnote) private var tamanoScramble = 15.6
    let original: Tiempo
    var soloLectura = false
    var mostrarAccionesSinEdicion = false
    var alEliminar: (() -> Void)? = nil

    private var tiempo: Tiempo {
        vm.sesionActual.tiempos.first { $0.id == original.id } ?? original
    }

    private var categoriaActual: String {
        tiempo.categoria ?? vm.sesionActual.categoria
    }

    var body: some View {
        PanelRetro(titulo: nil, alturaContenido: $alturaContenido, margenInferior: 16) {
            encabezado

            if !tiempo.scramble.isEmpty {
                VStack(alignment: .leading, spacing: 13) {
                    Text(tiempo.scramble)
                        .font(.system(size: tamanoScramble, design: .monospaced))
                        .fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)
                    ImagenScrambleView(scramble: tiempo.scramble, categoria: categoriaActual, capturador: capturador)
                        .frame(height: 185)
                }
                .padding(13)
                .frame(maxWidth: .infinity, alignment: .leading)
                .cajaRetro()
            }

            ParcialesTiempoSplits(tiempo: tiempo, formato: .ficha)
            if !soloLectura || mostrarAccionesSinEdicion {
                accionesTiempo
            }
        }
        .presentationDetents([detenteFichaTiempo(alturaContenido: alturaContenido > 0 ? alturaContenido + 8 : 0, tope: alturaMaximaFichaTiempo())])
        .presentationDragIndicator(.visible)
        .confirmacionBorradoTiempo(presentada: $confirmarEliminar, valor: tiempo.texto(largo: true), estilo: .retro) {
            if let alEliminar {
                alEliminar()
            } else {
                vm.eliminarTiempoSeleccionado(tiempo: original)
                cerrar()
            }
        }
        .accessibilityAction(.escape) {
            if confirmarEliminar { confirmarEliminar = false } else { cerrar() }
        }
    }

    private var accionesTiempo: some View {
        let anchoAccion: CGFloat = 52
        let separacion: CGFloat = 10

        return PenalizacionesRetro(seleccion: tiempo.penalizacion) {
            if !soloLectura { vm.establecerPenalizacion($0, tiempoID: original.id) }
        }
        .disabled(tiempo.esDNFDeInspeccion)
        .padding(10)
        .cajaRetro()
        .padding(.trailing, anchoAccion + separacion)
        .overlay(alignment: .trailing) {
            Button(role: .destructive) {
                if !soloLectura { confirmarEliminar = true }
            } label: {
                Image(systemName: "trash")
                    .scaleEffect(1.35)
                    .frame(width: anchoAccion - 24)
                    .frame(maxHeight: .infinity)
            }
            .buttonStyle(BotonRetro(relleno: paleta.coral))
            .accessibilityLabel("Eliminar tiempo")
        }
    }

    private var encabezado: some View {
        CabeceraDetalleTiempo {
            VStack(alignment: .leading, spacing: 4) {
                Text(tiempo.texto(largo: true))
                    .font(.system(size: 40 * escalaCifraDetalle, weight: .black, design: .monospaced))
                    .lineLimit(1).minimumScaleFactor(0.5)
                    .sustituirContenido(alCambiar: tiempo.penalizacion)
                Text(fechaCortaDetalle(tiempo.fecha, locale: locale))
                    .font(.system(.caption, design: .monospaced, weight: .semibold))
                    .foregroundStyle(paleta.tinta)
                    .lineLimit(1)
                    .padding(.horizontal, 9).padding(.vertical, 4)
                    .background {
                        let tecla = RoundedRectangle(cornerRadius: 5)
                        tecla.fill(paleta.sombra).offset(x: 2, y: 2)
                        tecla.fill(paleta.amarillo)
                        tecla.strokeBorder(paleta.tinta, lineWidth: 1)
                    }
            }
            .foregroundStyle(paleta.texto)
        } acciones: {
            Button(action: compartir) {
                Group {
                    if generandoCompartir {
                        ProgressView()
                            .tint(paleta.tinta)
                    } else {
                        Image(systemName: "square.and.arrow.up")
                            .frame(minWidth: 19)
                    }
                }
                .animarMovimiento(.contenido, valor: generandoCompartir)
            }
            .buttonStyle(BotonRetro(relleno: paleta.menta))
            .disabled(generandoCompartir)
            .accessibilityLabel("Compartir tiempo")
            .accessibilityIdentifier("compartir-tiempo")

            IconoBotonRetro(titulo: "Cerrar", icono: "checkmark", relleno: paleta.lavanda) { cerrar() }
                .accessibilityIdentifier("cerrar-detalle-tiempo")
        }
        .padding(.top, 4)
    }

    private func compartir() {
        guard !generandoCompartir else { return }
        generandoCompartir = true
        Task {
            defer { generandoCompartir = false }
            let diagrama = tiempo.scramble.isEmpty ? nil : await capturador.capturarImagen()
            guard let imagen = GeneradorImagenTiempo.renderizar(
                tiempo: tiempo,
                categoria: categoriaActual,
                diagrama: diagrama,
                estilo: .retro(paleta),
                locale: locale,
                parciales: parciales[tiempo.id] ?? []
            ) else { return }
            let titulo = "\(tiempo.texto(largo: false)) · \(categoriaActual) · CuvoTimer"
            PresentadorCompartir.compartir(imagen: imagen, titulo: titulo, comoPNG: parciales[tiempo.id]?.isEmpty == false)
        }
    }
}

struct PenalizacionesRetro: View {
    @Environment(\.retro) private var paleta
    let seleccion: PenalizacionTiempo
    let aplicar: (PenalizacionTiempo) -> Void

    var body: some View {
        HStack(spacing: 7) {
            ForEach(PenalizacionTiempo.allCases) { opcion in
                Button {
                    aplicar(opcion)
                } label: {
                    Group {
                        if opcion == .ninguna {
                            Image(systemName: "checkmark")
                        } else {
                            Text(LocalizedStringKey(opcion.titulo))
                                .lineLimit(1)
                                .minimumScaleFactor(0.65)
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(BotonRetro(relleno: seleccion == opcion ? paleta.lima : nil))
                .accessibilityLabel(LocalizedStringKey(opcion.titulo))
                .accessibilityAddTraits(seleccion == opcion ? .isSelected : [])
            }
        }
        .animarMovimiento(.seleccion, valor: seleccion)
    }
}
