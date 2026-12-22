import SwiftUI

struct HorizonteTiempos: View {
    @ObservedObject var vm: RubikViewModel
    @Environment(\.horizonte) private var paleta
    @AppStorage(VistaHistorialTiempo.claveCuadricula) private var mostrarCuadricula = false
    @State private var seleccionado: Tiempo?
    @State private var mostrarOrden = false
    @State private var confirmarBorrado = false
    @Namespace private var cifras
    private var disposicion = MovimientoDisposicion()
    private var movimiento = Movimiento()
    private var historial = MovimientoHistorial()
    private var borrado = BorradoMovimientoHistorial()

    var body: some View {
        HorizontePantalla(alturaPaisaje: 148) {
            HorizonteEncabezado(titulo: "Tiempos", contador: vm.tiemposRecorrer.count) {
                HStack(spacing: 8) {
                    IconoBotonHorizonte(
                        titulo: VistaHistorialTiempo.accion(muestraCuadricula: mostrarCuadricula),
                        icono: VistaHistorialTiempo.icono(muestraCuadricula: mostrarCuadricula),
                        colorAcento: paleta.lavanda
                    ) {
                        disposicion.cambiar { mostrarCuadricula.toggle() }
                    }

                    IconoBotonHorizonte(titulo: "Ordenar tiempos", icono: "arrow.up.arrow.down", colorAcento: paleta.dorado) {
                        mostrarOrden = true
                    }

                    IconoBotonHorizonte(
                        titulo: "Eliminar tiempos",
                        icono: "trash",
                        destructivo: true
                    ) {
                        confirmarBorrado = true
                    }
                    .disabled(vm.tiemposRecorrer.isEmpty)
                    .opacity(vm.tiemposRecorrer.isEmpty ? 0.45 : 1)
                }
            }

            if mostrarCuadricula, !vm.tiemposRecorrer.isEmpty {
                CuadriculaTiempos(tiempos: vm.tiemposRecorrer, diseno: .horizonte,
                                 geometriaTiempos: cifras, propiedadesGeometria: disposicion.propiedades,
                                 ordenMovimiento: historial.ordenCuadricula, marcosMovimiento: historial.marcosActivos) { seleccionado = $0 }
            } else {
                LazyVStack(spacing: 10) {
                    ForEach(vm.tiemposRecorrer) { tiempo in
                        HorizonteFilaTiempo(tiempo: tiempo, cifras: cifras, propiedades: disposicion.propiedades) { seleccionado = tiempo }
                            .tarjetaMovimientoHistorial(tiempo.id, en: cifras, propiedades: disposicion.propiedades)
                            .marcoMovimientoHistorial(tiempo.id, marcos: historial.marcosDeLista(vm.tiemposRecorrer.count))
                            .transition(movimiento.transicion(RespuestaMovimiento.elemento))
                    }
                }
                .entradaVentanaHistorial(historial.ordenLista, habilitada: historial.marcosDeLista(vm.tiemposRecorrer.count) != nil)
            }
        }
        .ventanaMovimientoHistorial(historial)
        .animarMovimiento(.estructura, valor: vm.revisionTiempos)
        .overlay {
            if vm.tiemposRecorrer.isEmpty {
                TarjetaEstadoVacio(diseno: .horizonte)
                    .padding(.top, 72)
                    .padding(.bottom, 52)
                    .transition(movimiento.transicion(RespuestaMovimiento.elemento))
            }
        }
        .animarMovimiento(.estructura, valor: vm.tiemposRecorrer.isEmpty)
        .menuOrdenHistorial(visible: mostrarOrden, vm: vm, diseno: .horizonte,
                            cambiarTiempos: { historial.ordenar($0, en: vm, cuadricula: mostrarCuadricula) },
                            cerrar: { mostrarOrden = false })
        .onDisappear { mostrarOrden = false }
        .sheet(item: $seleccionado, onDismiss: { borrado.aplicar(en: vm) }) { tiempo in
            HorizonteDetalleTiempo(vm: vm, original: tiempo, alEliminar: {
                borrado.preparar(tiempo) { seleccionado = nil }
            })
        }
        .sheet(isPresented: $confirmarBorrado) {
            ConfirmacionHorizonte(
                titulo: "Eliminar tiempos",
                mensaje: "Se eliminarán todos los tiempos de \(vm.sesionActual.nombre).",
                accionTitulo: "Eliminar",
                accion: vm.eliminarTodosTiempos
            )
        }
    }
}

struct HorizonteFilaTiempo: View {
    @ScaledMetric(relativeTo: .title2) private var tiempoTamano: CGFloat = 27.5
    let tiempo: Tiempo
    var cifras: Namespace.ID? = nil
    var propiedades: MatchedGeometryProperties = .position
    let abrirDetalle: () -> Void
    @Environment(\.horizonte) private var paleta

    private var colorTiempo: Color {
        switch tiempo.penalizacion {
        case .ninguna: paleta.texto
        case .masDos: paleta.advertencia
        case .dnf: paleta.peligro
        }
    }

    var body: some View {
        Button(action: abrirDetalle) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(tiempo.texto(largo: true))
                        .geometriaMovimiento(tiempo.id, en: cifras, propiedades: propiedades)
                        .font(.system(size: tiempoTamano, weight: .bold, design: .serif))
                        .monospacedDigit()
                        .foregroundStyle(colorTiempo)
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                        .layoutPriority(1)

                    InsigniaPenalizacionHorizonte(penalizacion: tiempo.penalizacion)

                    Spacer(minLength: 4)

                    Text(tiempo.fecha, format: .dateTime.year(.twoDigits).month(.twoDigits).day(.twoDigits).hour().minute())
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(paleta.secundario)
                        .multilineTextAlignment(.trailing)

                    Image(systemName: "chevron.right")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(paleta.terciario)
                        .accessibilityHidden(true)
                }

                ScrambleFilaTiempo(scramble: tiempo.scramble, color: paleta.secundario)
            }
            .padding(14)
            .superficieHorizonte(radio: 15)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint("Abre los detalles del tiempo")
        .accessibilityIdentifier("horizonte-fila-tiempo")
    }
}

struct HorizonteDetalleTiempo: View {
    @ObservedObject var vm: RubikViewModel
    @Environment(\.horizonte) private var paleta
    @Environment(\.dismiss) private var cerrar
    @Environment(\.locale) private var locale
    @AppStorage(AjustesInicioCronometro.claveFuenteTimer) private var fuenteTimer = AjustesInicioCronometro.fuenteTimerPredeterminada
    @StateObject private var capturador = CapturadorDiagrama()
    @State private var generandoCompartir = false
    @State private var confirmarEliminar = false
    @State private var alturaContenido: CGFloat = 0
    @ScaledMetric(relativeTo: .footnote) private var tamanoScramble = 15.0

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
        HorizontePanel(titulo: nil, conPaisaje: true, alturaContenido: $alturaContenido) {
            encabezado

            if !tiempo.scramble.isEmpty {
                HorizonteSeccion(titulo: "Scramble", tono: .lavanda, paddingInterno: 0) {
                    Text(tiempo.scramble)
                        .font(.system(size: tamanoScramble, design: .monospaced))
                        .foregroundStyle(paleta.texto)
                        .fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)
                        .padding(14)

                    HorizonteSeparador()

                    ImagenScrambleView(scramble: tiempo.scramble, categoria: categoriaActual, capturador: capturador)
                        .frame(height: 192)
                        .frame(maxWidth: .infinity)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 16)
                }
            }

            if !soloLectura {
                VStack(alignment: .leading, spacing: 7) {
                    HorizonteEtiquetaSeccion(titulo: "Penalización", tono: .dorado)

                    HStack(spacing: 0) {
                        ForEach(Array(PenalizacionTiempo.allCases.enumerated()), id: \.element.id) { idx, opcion in
                            if idx > 0 {
                                HorizonteSeparador(vertical: true)
                            }
                            botonPenalizacion(opcion)
                        }
                    }
                    .frame(height: 52)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .superficieHorizonte(radio: 10)
                    .disabled(tiempo.esDNFDeInspeccion)

                    if tiempo.esDNFDeInspeccion {
                        Text("DNF automático por exceder el tiempo de inspección.")
                            .font(.caption)
                            .foregroundStyle(paleta.secundario)
                    }
                }

                Button(role: .destructive) {
                    confirmarEliminar = true
                } label: {
                    Label("Eliminar tiempo", systemImage: "trash")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(BotonHorizonte(estilo: .destructivo))
                .accessibilityIdentifier("eliminar-tiempo")
            }
        }
        .presentationDetents([alturaContenido > 0 ? .height(min(alturaContenido + 20, 740)) : .medium, .large])
        .presentationDragIndicator(.visible)
        .accessibilityAction(.escape) { cerrar() }
        .alert("¿Eliminar tiempo?", isPresented: $confirmarEliminar) {
            Button("Eliminar", role: .destructive) {
                if let alEliminar {
                    alEliminar()
                } else {
                    vm.eliminarTiempoSeleccionado(tiempo: original)
                    cerrar()
                }
            }
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("Se eliminará el tiempo \(tiempo.texto(largo: true)) de esta sesión.")
        }
    }

    private var encabezado: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 5) {
                HStack(alignment: .center, spacing: 8) {
                    Text(tiempo.texto(largo: true))
                        .sustituirContenido(alCambiar: tiempo.penalizacion)
                        .font(HorizonteTipografia.digito(tamano: 40, fuente: fuenteTimer))
                        .monospacedDigit()
                        .foregroundStyle(tiempo.penalizacion == .dnf ? paleta.peligro : paleta.texto)
                        .lineLimit(1)
                        .minimumScaleFactor(0.55)

                    InsigniaPenalizacionHorizonte(penalizacion: tiempo.penalizacion)
                }

                Text("\(categoriaActual) · \(tiempo.fecha.formatted(date: .abbreviated, time: .shortened))")
                    .font(.caption)
                    .foregroundStyle(paleta.secundario)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)

            Spacer(minLength: 4)

            HStack(spacing: 8) {
                Button(action: compartir) {
                    if generandoCompartir {
                        ProgressView()
                            .tint(paleta.textoSobreAcento)
                            .frame(width: 40, height: 40)
                            .background(paleta.acento, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                    } else {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(paleta.textoSobreAcento)
                            .frame(width: 40, height: 40)
                            .background(paleta.acento, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                    }
                }
                .buttonStyle(.plain)
                .frame(minWidth: 44, minHeight: 44)
                .disabled(generandoCompartir)
                .accessibilityLabel("Compartir tiempo")
                .accessibilityIdentifier("compartir-tiempo")

                IconoBotonHorizonte(titulo: "Cerrar", icono: "xmark", accion: { cerrar() })
                    .accessibilityIdentifier("cerrar-detalle-tiempo")
            }
        }
    }

    private func botonPenalizacion(_ opcion: PenalizacionTiempo) -> some View {
        let activa = tiempo.penalizacion == opcion
        let icono = switch opcion {
        case .ninguna: "checkmark.circle"
        case .masDos: "plus.circle"
        case .dnf: "xmark.octagon"
        }
        let etiqueta = switch opcion {
        case .ninguna: "Normal"
        case .masDos: "+2"
        case .dnf: "DNF"
        }
        let colorActivo: Color = switch opcion {
        case .ninguna: paleta.positivo
        case .masDos: paleta.advertencia
        case .dnf: paleta.peligro
        }
        let textoActivo: Color = paleta.oscura ? paleta.textoSobreAcento : .white

        return Button {
            vm.establecerPenalizacion(opcion, tiempoID: original.id)
        } label: {
            HStack(spacing: 5) {
                Image(systemName: icono)
                    .font(.caption.weight(.semibold))
                Text(LocalizedStringKey(etiqueta))
                    .font(.caption.weight(.semibold))
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .foregroundStyle(activa ? textoActivo : paleta.texto)
            .background(activa ? colorActivo : Color.clear)
            .animarMovimiento(.seleccion, valor: tiempo.penalizacion)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(LocalizedStringKey(opcion.titulo))
        .accessibilityAddTraits(activa ? .isSelected : [])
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
                estilo: .horizonte(paleta),
                fuenteTimer: fuenteTimer,
                locale: locale
            ) else { return }
            let titulo = "\(tiempo.texto(largo: false)) · \(categoriaActual) · CuvoTimer"
            PresentadorCompartir.compartir(imagen: imagen, titulo: titulo)
        }
    }
}
