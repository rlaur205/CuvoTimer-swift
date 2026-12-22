import SwiftUI

struct RetroTiempos: View {
    @ObservedObject var vm: RubikViewModel
    @Environment(\.retro) private var paleta
    @AppStorage(VistaHistorialTiempo.claveCuadricula) private var mostrarCuadricula = false
    @State private var seleccionado: Tiempo?
    @State private var mostrarOrden = false
    @State private var confirmarBorrado = false
    @Namespace private var geometriaTiempos
    private var movimiento = Movimiento()
    private var disposicion = MovimientoDisposicion()
    private var historial = MovimientoHistorial()
    private var borrado = BorradoMovimientoHistorial()

    var body: some View {
        PantallaRetro {
            EncabezadoRetro(titulo: "Tiempos", contador: vm.tiemposRecorrer.count) {
                HStack(spacing: 6) {
                    IconoBotonRetro(
                        titulo: VistaHistorialTiempo.accion(muestraCuadricula: mostrarCuadricula),
                        icono: VistaHistorialTiempo.icono(muestraCuadricula: mostrarCuadricula),
                        relleno: paleta.amarillo
                    ) { disposicion.cambiar { mostrarCuadricula.toggle() } }
                    IconoBotonRetro(titulo: "Ordenar tiempos", icono: "arrow.up.arrow.down", relleno: paleta.lavanda) { mostrarOrden = true }
                    IconoBotonRetro(titulo: "Eliminar tiempos", icono: "trash", relleno: paleta.coral) { confirmarBorrado = true }
                        .disabled(vm.tiemposRecorrer.isEmpty)
                }
            }

            if mostrarCuadricula, !vm.tiemposRecorrer.isEmpty {
                CuadriculaTiempos(tiempos: vm.tiemposRecorrer, diseno: .retro,
                                 geometriaTiempos: geometriaTiempos, propiedadesGeometria: disposicion.propiedades,
                                 ordenMovimiento: historial.ordenCuadricula, marcosMovimiento: historial.marcosActivos) {
                    seleccionado = $0
                }
            } else {
                LazyVStack(alignment: .leading, spacing: 17) {
                    ForEach(vm.tiemposRecorrer) { tiempo in
                        RetroFilaTiempo(tiempo: tiempo, geometriaTiempos: geometriaTiempos,
                                        propiedadesGeometria: disposicion.propiedades) { seleccionado = tiempo }
                            .tarjetaMovimientoHistorial(tiempo.id, en: geometriaTiempos, propiedades: disposicion.propiedades)
                            .marcoMovimientoHistorial(tiempo.id, marcos: historial.marcosDeLista(vm.tiemposRecorrer.count))
                            .transition(movimiento.transicion(RespuestaMovimiento.elemento))
                    }
                }
                .entradaVentanaHistorial(historial.ordenLista, habilitada: historial.marcosDeLista(vm.tiemposRecorrer.count) != nil)
            }
        }
        .ventanaMovimientoHistorial(historial)
        .overlay {
            if vm.tiemposRecorrer.isEmpty {
                TarjetaEstadoVacio(diseno: .retro)
                    .padding(.top, 72)
                    .padding(.bottom, 52)
                    .transition(movimiento.transicion(RespuestaMovimiento.elemento))
            }
        }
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
        .sheet(isPresented: $confirmarBorrado) {
            ConfirmacionRetro(
                titulo: "Eliminar tiempos",
                mensaje: "Se eliminarán todos los tiempos de \(vm.sesionActual.nombre).",
                accionTitulo: "Eliminar", accion: vm.eliminarTodosTiempos
            )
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
        Button(action: abrirDetalle) {
            tarjeta
        }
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
                Text(tiempo.fecha, format: .dateTime.year(.twoDigits).month(.twoDigits).day(.twoDigits).hour().minute())
                    .font(.system(.caption, design: .monospaced, weight: .medium))
                    .foregroundStyle(paleta.secundario)
                    .multilineTextAlignment(.trailing)
                Image(systemName: "arrow.up.right").font(.caption.weight(.bold)).accessibilityHidden(true)
            }
            ScrambleFilaTiempo(scramble: tiempo.scramble, color: paleta.secundario)
        }
        .padding(11)
        .cajaRetro()
        .contentShape(Rectangle())
        .animarMovimiento(.estructura, valor: tiempo.penalizacion)
    }
}

struct RetroDetalleTiempo: View {
    @ObservedObject var vm: RubikViewModel
    @Environment(\.retro) private var paleta
    @Environment(\.dismiss) private var cerrar
    @Environment(\.locale) private var locale
    @StateObject private var capturador = CapturadorDiagrama()
    @State private var generandoCompartir = false
    @State private var alturaContenido: CGFloat = 0
    @ScaledMetric(relativeTo: .footnote) private var tamanoScramble = 15.6
    let original: Tiempo
    var soloLectura = false
    var alEliminar: (() -> Void)? = nil

    private var tiempo: Tiempo {
        vm.sesionActual.tiempos.first { $0.id == original.id } ?? original
    }

    private var categoriaActual: String {
        tiempo.categoria ?? vm.sesionActual.categoria
    }

    var body: some View {
        PanelRetro(titulo: nil, alturaContenido: $alturaContenido) {
            encabezado

            if !tiempo.scramble.isEmpty {
                SeccionRetro(titulo: "SCRAMBLE", color: paleta.lavanda) {
                    Text(tiempo.scramble)
                        .font(.system(size: tamanoScramble, design: .monospaced))
                        .fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)
                    ImagenScrambleView(scramble: tiempo.scramble, categoria: categoriaActual, capturador: capturador)
                        .frame(height: 185)
                }
            }

            if !soloLectura {
                accionesTiempo
            }
        }
        .presentationDetents([alturaContenido > 0 ? .height(alturaContenido + 12) : .medium])
        .presentationDragIndicator(.visible)
        .accessibilityAction(.escape) { cerrar() }
    }

    private var accionesTiempo: some View {
        let anchoPapelera: CGFloat = 56
        let separacion: CGFloat = 10

        return VStack(alignment: .leading, spacing: 11) {
            SelloRetro(texto: Text("PENALIZACIÓN"), color: paleta.menta)
                .accessibilityAddTraits(.isHeader)
            PenalizacionesRetro(seleccion: tiempo.penalizacion) {
                vm.establecerPenalizacion($0, tiempoID: original.id)
            }
            .disabled(tiempo.esDNFDeInspeccion)
            .padding(13)
            .cajaRetro()
            .padding(.trailing, anchoPapelera + separacion)
            .overlay(alignment: .trailing) {
                 Button(role: .destructive) {
                    if let alEliminar {
                        alEliminar()
                    } else {
                        vm.eliminarTiempoSeleccionado(tiempo: original)
                        cerrar()
                    }
                } label: {
                    Image(systemName: "trash")
                        .scaleEffect(1.5)
                        .frame(width: anchoPapelera - 24)
                        .frame(maxHeight: .infinity)
                }
                .buttonStyle(BotonRetro(relleno: paleta.coral))
                .accessibilityLabel("Eliminar tiempo")
            }
        }
    }

    private var encabezado: some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 5) {
                Text(tiempo.texto(largo: true))
                    .font(.system(.largeTitle, design: .monospaced, weight: .black))
                    .lineLimit(1).minimumScaleFactor(0.55)
                    .sustituirContenido(alCambiar: tiempo.penalizacion)
                Text(tiempo.fecha, format: .dateTime.year(.twoDigits).month(.twoDigits).day(.twoDigits).hour().minute())
                    .font(.system(.caption, design: .monospaced))
            }
            .foregroundStyle(paleta.tinta)

            Spacer(minLength: 0)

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
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .cajaRetro(paleta.amarillo)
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
                locale: locale
            ) else { return }
            let titulo = "\(tiempo.texto(largo: false)) · \(categoriaActual) · CuvoTimer"
            PresentadorCompartir.compartir(imagen: imagen, titulo: titulo)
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
