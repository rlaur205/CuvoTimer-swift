import SwiftUI

struct HorizonteTiempos: View {
    @ObservedObject var vm: RubikViewModel
    @AppStorage(VistaHistorialTiempo.claveCuadricula) private var mostrarCuadricula = false
    @State private var seleccionado: Tiempo?
    @State private var mostrarOrden = false
    @State private var confirmarBorrado = false
    private var historial = MovimientoHistorial()
    private var borrado = BorradoMovimientoHistorial()

    var body: some View {
        HorizonteContenidoTiempos(tiempos: vm.tiemposRecorrer, mostrarCuadricula: $mostrarCuadricula,
                                  historial: historial, abrir: { seleccionado = $0 },
                                  ordenar: { mostrarOrden = true }, borrar: { confirmarBorrado = true })
        .animarMovimiento(.estructura, valor: vm.revisionTiempos)
        .menuOrdenHistorial(visible: mostrarOrden, vm: vm, diseno: .horizonte,
                            cambiarTiempos: { historial.ordenar($0, en: vm, cuadricula: mostrarCuadricula) },
                            cerrar: { mostrarOrden = false })
        .onDisappear { mostrarOrden = false }
        .sheet(item: $seleccionado, onDismiss: { borrado.aplicar(en: vm) }) { tiempo in
            HorizonteDetalleTiempo(vm: vm, original: tiempo, alEliminar: {
                borrado.preparar(tiempo) { seleccionado = nil }
            })
        }
        .confirmacionBorradoTodos(
            presentada: $confirmarBorrado,
            sesion: vm.sesionActual.nombre,
            estilo: .horizonte,
            eliminar: vm.eliminarTodosTiempos
        )
    }
}

struct HorizonteContenidoTiempos: View {
    let tiempos: [Tiempo]
    @Binding var mostrarCuadricula: Bool
    var historial = MovimientoHistorial()
    let abrir: (Tiempo) -> Void
    let ordenar: () -> Void
    let borrar: () -> Void
    @Environment(\.horizonte) private var paleta
    @Namespace private var cifras
    private var disposicion = MovimientoDisposicion()
    private var movimiento = Movimiento()

    var body: some View {
        HorizontePantalla(alturaPaisaje: 148, margenSuperior: 13) {
            HorizonteEncabezado(titulo: "Tiempos", contador: tiempos.count) {
                HStack(spacing: 8) {
                    IconoBotonHorizonte(
                        titulo: VistaHistorialTiempo.accion(muestraCuadricula: mostrarCuadricula),
                        icono: VistaHistorialTiempo.icono(muestraCuadricula: mostrarCuadricula),
                        colorAcento: paleta.lavanda
                    ) {
                        disposicion.cambiar { mostrarCuadricula.toggle() }
                    }

                    IconoBotonHorizonte(titulo: "Ordenar tiempos", icono: "arrow.up.arrow.down", colorAcento: paleta.dorado) {
                        ordenar()
                    }

                    IconoBotonHorizonte(
                        titulo: "Eliminar tiempos",
                        icono: "trash",
                        destructivo: true
                    ) {
                        borrar()
                    }
                    .disabled(tiempos.isEmpty)
                    .opacity(tiempos.isEmpty ? 0.45 : 1)
                }
            }
            .padding(.top, -3)

            if mostrarCuadricula, !tiempos.isEmpty {
                CuadriculaTiempos(tiempos: tiempos, diseno: .horizonte,
                                 geometriaTiempos: cifras, propiedadesGeometria: disposicion.propiedades,
                                 ordenMovimiento: historial.ordenCuadricula, marcosMovimiento: historial.marcosActivos, abrirDetalle: abrir)
                .padding(.top, -6)
            } else {
                LazyVStack(spacing: 10) {
                    ForEach(tiempos) { tiempo in
                        HorizonteFilaTiempo(tiempo: tiempo, cifras: cifras, propiedades: disposicion.propiedades) { abrir(tiempo) }
                            .tarjetaMovimientoHistorial(tiempo.id, en: cifras, propiedades: disposicion.propiedades)
                            .marcoMovimientoHistorial(tiempo.id, marcos: historial.marcosDeLista(tiempos.count))
                            .transition(movimiento.transicion(RespuestaMovimiento.elemento))
                    }
                }
                .padding(.top, -6)
                .entradaVentanaHistorial(historial.ordenLista, habilitada: historial.marcosDeLista(tiempos.count) != nil)
            }
        }
        .ventanaMovimientoHistorial(historial)
        .overlay {
            if tiempos.isEmpty {
                TarjetaEstadoVacio(diseno: .horizonte)
                    .padding(.top, 72)
                    .padding(.bottom, 52)
                    .transition(movimiento.transicion(RespuestaMovimiento.elemento))
            }
        }
        .animarMovimiento(.estructura, valor: tiempos.isEmpty)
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
        Group {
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

                ParcialesTiempoSplits(tiempo: tiempo, formato: .lista)
                ScrambleFilaTiempo(scramble: tiempo.scramble, color: paleta.secundario)
            }
            .padding(14)
            .superficieHorizonte(radio: 15)
            .contentShape(Rectangle())
        }
        .modifier(AccionFilaTiempo(tiempo: tiempo, abrir: abrirDetalle))
        .buttonStyle(.plain)
        .accessibilityHint("Abre los detalles del tiempo")
        .accessibilityIdentifier("horizonte-fila-tiempo")
    }
}

struct HorizonteDetalleTiempo<Fuente: FuenteDetalleTiempoTematico>: View {
    @Environment(\.parcialesSplits) private var parciales
    @ObservedObject var vm: Fuente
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
    var mostrarAccionesSinEdicion = false
    var alEliminar: (() -> Void)? = nil

    private var tiempo: Tiempo {
        vm.sesionActual.tiempos.first { $0.id == original.id } ?? original
    }

    private var categoriaActual: String {
        tiempo.categoria ?? vm.sesionActual.categoria
    }

    var body: some View {
        HorizontePanel(titulo: nil, conPaisaje: true, alturaContenido: $alturaContenido, margenSuperior: TiempoDetalleView.margenCabecera - 1, margenInferior: 18) {
            encabezado

            if !tiempo.scramble.isEmpty {
                HorizonteSeccion(titulo: nil, tono: .lavanda, paddingInterno: 0) {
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

            ParcialesTiempoSplits(tiempo: tiempo, formato: .ficha)
            if !soloLectura || mostrarAccionesSinEdicion {
                VStack(alignment: .leading, spacing: 7) {
                    if tiempo.esDNFDeInspeccion {
                        Text("DNF automático por exceder el tiempo de inspección.")
                            .font(.caption)
                            .foregroundStyle(paleta.secundario)
                    }

                    HStack(spacing: 10) {
                        HStack(spacing: 0) {
                            ForEach(Array(PenalizacionTiempo.allCases.enumerated()), id: \.element.id) { idx, opcion in
                                if idx > 0 {
                                    HorizonteSeparador(vertical: true)
                                }
                                botonPenalizacion(opcion)
                            }
                        }
                        .frame(height: 48)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .superficieHorizonte(radio: 10)
                        .disabled(tiempo.esDNFDeInspeccion)

                        Button(role: .destructive) {
                            if !soloLectura { confirmarEliminar = true }
                        } label: {
                            Label("Eliminar tiempo", systemImage: "trash")
                                .labelStyle(.iconOnly)
                                .font(.system(size: 19, weight: .semibold))
                                .foregroundStyle(paleta.oscura ? paleta.textoSobreAcento : .white)
                                .frame(width: 48, height: 48)
                                .background(paleta.peligro, in: RoundedRectangle(cornerRadius: 10))
                        }
                        .buttonStyle(PulsacionPlana())
                        .accessibilityIdentifier("eliminar-tiempo")
                    }
                }

            }
        }
        .presentationDetents([detenteFichaTiempo(alturaContenido: alturaContenido, tope: alturaMaximaFichaTiempo())])
        .presentationDragIndicator(.visible)
        .confirmacionBorradoTiempo(presentada: $confirmarEliminar, valor: tiempo.texto(largo: true), estilo: .horizonte) {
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

    private var encabezado: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 5) {
                HStack(alignment: .center, spacing: 8) {
                    Text(tiempo.texto(largo: true))
                        .sustituirContenido(alCambiar: tiempo.penalizacion)
                        .font(HorizonteTipografia.digito(tamano: 40 * escalaCifraDetalle, fuente: fuenteTimer))
                        .monospacedDigit()
                        .foregroundStyle(tiempo.penalizacion == .dnf ? paleta.peligro : paleta.texto)
                        .lineLimit(1)
                        .minimumScaleFactor(0.55)

                    InsigniaPenalizacionHorizonte(penalizacion: tiempo.penalizacion)
                }

                Text(fechaCortaDetalle(tiempo.fecha, locale: locale))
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

                IconoBotonHorizonte(titulo: "Cerrar", icono: "checkmark", accion: { cerrar() })
                    .accessibilityIdentifier("cerrar-detalle-tiempo")
            }
        }
    }

    private func botonPenalizacion(_ opcion: PenalizacionTiempo) -> some View {
        let activa = tiempo.penalizacion == opcion
        let colorActivo: Color = switch opcion {
        case .ninguna: paleta.positivo
        case .masDos: paleta.advertencia
        case .dnf: paleta.peligro
        }
        let textoActivo: Color = paleta.oscura ? paleta.textoSobreAcento : .white

        return Button {
            if !soloLectura { vm.establecerPenalizacion(opcion, tiempoID: original.id) }
        } label: {
            Group {
                if opcion == .ninguna {
                    Image(systemName: "checkmark")
                        .font(.system(size: 18, weight: .semibold))
                } else {
                    Text(LocalizedStringKey(opcion.titulo))
                        .font(.system(size: 13, weight: .semibold))
                }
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
                locale: locale,
                parciales: parciales[tiempo.id] ?? []
            ) else { return }
            let titulo = "\(tiempo.texto(largo: false)) · \(categoriaActual) · CuvoTimer"
            PresentadorCompartir.compartir(imagen: imagen, titulo: titulo, comoPNG: parciales[tiempo.id]?.isEmpty == false)
        }
    }
}
