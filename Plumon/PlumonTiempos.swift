import SwiftUI

struct PlumonTiempos: View {
    @ObservedObject var vm: RubikViewModel
    @Environment(\.plumon) private var paleta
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
        PlumonPantalla {
            PlumonEncabezado(titulo: "Tiempos", contador: vm.tiemposRecorrer.count) {
                HStack(spacing: 8) {
                    IconoBotonPlumon(
                        titulo: VistaHistorialTiempo.accion(muestraCuadricula: mostrarCuadricula),
                        icono: VistaHistorialTiempo.icono(muestraCuadricula: mostrarCuadricula),
                        colorAcento: paleta.tinta,
                        semilla: 201
                    ) {
                        disposicion.cambiar { mostrarCuadricula.toggle() }
                    }

                    IconoBotonPlumon(
                        titulo: "Ordenar tiempos",
                        icono: "arrow.up.arrow.down",
                        colorAcento: paleta.azul,
                        semilla: 203
                    ) {
                        mostrarOrden = true
                    }

                    IconoBotonPlumon(
                        titulo: "Eliminar tiempos",
                        icono: "trash",
                        colorAcento: paleta.rojo,
                        semilla: 207
                    ) {
                        confirmarBorrado = true
                    }
                    .disabled(vm.tiemposRecorrer.isEmpty)
                }
            }

            if mostrarCuadricula, !vm.tiemposRecorrer.isEmpty {
                CuadriculaTiempos(
                    tiempos: vm.tiemposRecorrer,
                    diseno: .plumon, geometriaTiempos: cifras, propiedadesGeometria: disposicion.propiedades,
                    ordenMovimiento: historial.ordenCuadricula, marcosMovimiento: historial.marcosActivos
                ) {
                    seleccionado = $0
                }
            } else {
                LazyVStack(spacing: 0) {
                    ForEach(vm.tiemposRecorrer) { tiempo in
                        if tiempo.id != vm.tiemposRecorrer.first?.id {
                            PlumonDivisorCorto(semilla: semillaPlumonEstable(tiempo.id, salto: 13))
                        }
                        PlumonFilaTiempo(tiempo: tiempo, cifras: cifras, propiedades: disposicion.propiedades) {
                            seleccionado = tiempo
                        }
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
                TarjetaEstadoVacio(diseno: .plumon)
                    .padding(.top, 72)
                    .padding(.bottom, 52)
                    .transition(movimiento.transicion(RespuestaMovimiento.elemento))
            }
        }
        .animarMovimiento(.estructura, valor: vm.tiemposRecorrer.isEmpty)
        .menuOrdenHistorial(visible: mostrarOrden, vm: vm, diseno: .plumon,
                            cambiarTiempos: { historial.ordenar($0, en: vm, cuadricula: mostrarCuadricula) },
                            cerrar: { mostrarOrden = false })
        .onDisappear { mostrarOrden = false }
        .sheet(item: $seleccionado, onDismiss: { borrado.aplicar(en: vm) }) { tiempo in
            PlumonDetalleTiempo(vm: vm, original: tiempo, alEliminar: {
                borrado.preparar(tiempo) { seleccionado = nil }
            })
        }
        .alert("Eliminar tiempos", isPresented: $confirmarBorrado) {
            Button("Eliminar", role: .destructive) { vm.eliminarTodosTiempos() }
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("Se eliminarán todos los tiempos de \(vm.sesionActual.nombre).")
        }
    }
}

struct PlumonFilaTiempo: View {
    @ScaledMetric(relativeTo: .title2) private var tamanoTiempo = 28.6
    let tiempo: Tiempo
    var esMejor: Bool = false
    var esUltimo: Bool = false
    var cifras: Namespace.ID? = nil
    var propiedades: MatchedGeometryProperties = .position
    let abrirDetalle: () -> Void
    @Environment(\.plumon) private var paleta

    private var colorTiempo: Color {
        switch tiempo.penalizacion {
        case .ninguna: esMejor ? paleta.verde : paleta.tinta
        case .masDos: paleta.amarilloTexto
        case .dnf: paleta.rojo
        }
    }

    var body: some View {
        Button(action: abrirDetalle) {
            VStack(alignment: .leading, spacing: 5) {
                HStack(alignment: .center, spacing: 8) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(tiempo.texto(largo: true))
                            .font(.system(size: tamanoTiempo, weight: .heavy, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(colorTiempo)
                            .lineLimit(1)
                            .minimumScaleFactor(0.65)
                            .geometriaMovimiento(tiempo.id, en: cifras, propiedades: propiedades)
                            .padding(.horizontal, esMejor ? 10 : 0)
                            .padding(.vertical, esMejor ? 4 : 0)
                            .overlay {
                                if esMejor {
                                    PlumonCirculoForma(
                                        semilla: semillaPlumonEstable(tiempo.id, salto: 3),
                                        grosor: 2.5,
                                        vueltasExtra: 0.09
                                    )
                                    .fill(paleta.verde)
                                    .allowsHitTesting(false)
                                    .accessibilityHidden(true)
                                }
                            }

                        if esUltimo {
                            PlumonSubrayadoForma(
                                semilla: semillaPlumonEstable(tiempo.id, salto: 7),
                                grosor: 2.8
                            )
                            .fill(paleta.azul)
                            .frame(width: 44, height: 4)
                            .padding(.leading, esMejor ? 8 : 0)
                            .accessibilityHidden(true)
                        }
                    }
                    .layoutPriority(1)

                    InsigniaPenalizacionPlumon(penalizacion: tiempo.penalizacion)

                    Spacer(minLength: 4)

                    Text(tiempo.fecha, format: .dateTime.year(.twoDigits).month(.twoDigits).day(.twoDigits).hour().minute())
                        .font(PlumonTipografia.etiqueta(.caption, peso: .medium))
                        .monospacedDigit()
                        .foregroundStyle(paleta.secundario)
                        .multilineTextAlignment(.trailing)

                    Image(systemName: "chevron.right")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(paleta.terciario)
                        .accessibilityHidden(true)
                }

                ScrambleFilaTiempo(scramble: tiempo.scramble, color: paleta.secundario)
            }
            .padding(.horizontal, 4)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint("Abre los detalles del tiempo")
        .accessibilityValue(esMejor ? "Mejor" : (esUltimo ? "Último" : ""))
        .accessibilityIdentifier("plumon-fila-tiempo")
    }
}

struct PlumonDetalleTiempo: View {
    @ObservedObject var vm: RubikViewModel
    @Environment(\.plumon) private var paleta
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

    private var esMejor: Bool {
        mejorTiempo(tiempos: vm.sesionActual.tiempos)?.id == tiempo.id
    }

    private var colorHero: Color {
        switch tiempo.penalizacion {
        case .ninguna: esMejor ? paleta.verde : paleta.tinta
        case .masDos: paleta.amarilloTexto
        case .dnf: paleta.rojo
        }
    }

    private var colorSubrayadoFirma: Color {
        switch tiempo.penalizacion {
        case .dnf: paleta.rojo
        case .masDos: paleta.amarillo
        case .ninguna: esMejor ? paleta.verde : paleta.azul
        }
    }

    var body: some View {
        PlumonPanel(titulo: nil, alturaContenido: $alturaContenido) {
            encabezado

            if !tiempo.scramble.isEmpty {
                PlumonSeccion(titulo: "Scramble", semilla: 311, paddingInterno: 0) {
                    Text(tiempo.scramble)
                        .font(.system(size: tamanoScramble, design: .monospaced))
                        .foregroundStyle(paleta.tinta)
                        .fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)
                        .padding(14)

                    PlumonDivisorTrazo(semilla: 317, grosor: 2.0, corto: false)
                        .padding(.horizontal, 8)

                    ImagenScrambleView(scramble: tiempo.scramble, categoria: categoriaActual, capturador: capturador)
                        .frame(height: 192)
                        .frame(maxWidth: .infinity)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 16)
                }
            }

            if !soloLectura {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Penalización")
                        .font(PlumonTipografia.etiqueta(.subheadline, peso: .bold))
                        .foregroundStyle(paleta.tinta)
                        .padding(.horizontal, 2)
                        .accessibilityAddTraits(.isHeader)

                    HStack(spacing: 0) {
                        ForEach(Array(PenalizacionTiempo.allCases.enumerated()), id: \.element.id) { idx, opcion in
                            if idx > 0 {
                                PlumonLineaForma(semilla: 325 + idx, grosor: 1.9, vertical: true, curvatura: 2.1)
                                    .fill(paleta.trazoMedio)
                                    .frame(width: 9)
                                    .padding(.vertical, 8)
                                    .accessibilityHidden(true)
                            }
                            botonPenalizacion(opcion)
                        }
                    }
                    .frame(height: 54)
                    .background(paleta.fondo, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .marcoPlumon(color: paleta.tinta, semilla: 323, grosor: 3.1, radio: 14)
                    .disabled(tiempo.esDNFDeInspeccion)

                    if tiempo.esDNFDeInspeccion {
                        Text("DNF automático por exceder el tiempo de inspección.")
                            .font(PlumonTipografia.etiqueta(.caption, peso: .regular))
                            .foregroundStyle(paleta.secundario)
                    }
                }

                Button(role: .destructive) {
                    confirmarEliminar = true
                } label: {
                    Label("Eliminar tiempo", systemImage: "trash")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(BotonPlumon(color: paleta.rojo, semilla: 331))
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
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .center, spacing: 8) {
                    Text(tiempo.texto(largo: true))
                        .sustituirContenido(alCambiar: tiempo.penalizacion)
                        .font(PlumonTipografia.digito(tamano: 44, fuente: fuenteTimer))
                        .monospacedDigit()
                        .foregroundStyle(colorHero)
                        .lineLimit(1)
                        .minimumScaleFactor(0.55)

                    InsigniaPenalizacionPlumon(penalizacion: tiempo.penalizacion)
                }

                PlumonSubrayadoForma(semilla: 303, grosor: 3.4)
                    .fill(colorSubrayadoFirma)
                    .frame(width: 96, height: 5)
                    .accessibilityHidden(true)

                Text("\(categoriaActual) · \(tiempo.fecha.formatted(date: .abbreviated, time: .shortened))")
                    .font(PlumonTipografia.etiqueta(.caption, peso: .medium))
                    .foregroundStyle(paleta.secundario)
                    .padding(.top, 2)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)

            Spacer(minLength: 4)

            HStack(spacing: 8) {
                Button(action: compartir) {
                    Group {
                        if generandoCompartir {
                            ProgressView()
                                .tint(paleta.azul)
                        } else {
                            Image(systemName: "square.and.arrow.up")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(paleta.azul)
                        }
                    }
                    .frame(width: 42, height: 42)
                    .background(paleta.fondo, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                    .overlay {
                        PlumonCajaForma(semilla: 307, grosor: 3.1, radio: 11, irregularidad: 1.7)
                            .fill(paleta.azul)
                            .allowsHitTesting(false)
                    }
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(generandoCompartir)
                .accessibilityLabel("Compartir tiempo")
                .accessibilityIdentifier("compartir-tiempo")

                IconoBotonPlumon(titulo: "Cerrar", icono: "xmark", semilla: 309) {
                    cerrar()
                }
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
        case .ninguna: paleta.verde
        case .masDos: paleta.amarilloTexto
        case .dnf: paleta.rojo
        }
        let colorSubrayado: Color = switch opcion {
        case .ninguna: paleta.verde
        case .masDos: paleta.amarillo
        case .dnf: paleta.rojo
        }

        return Button {
            vm.establecerPenalizacion(opcion, tiempoID: original.id)
        } label: {
            VStack(spacing: 3) {
                HStack(spacing: 5) {
                    Image(systemName: icono)
                        .font(.caption.weight(.bold))
                    Text(LocalizedStringKey(etiqueta))
                        .font(PlumonTipografia.etiqueta(.caption, peso: activa ? .heavy : .semibold))
                }
                .foregroundStyle(activa ? colorActivo : paleta.secundario)

                if activa {
                    PlumonSubrayadoForma(semilla: 340 + opcion.hashValue, grosor: 2.3)
                        .fill(colorSubrayado)
                        .frame(width: 34, height: 3)
                        .accessibilityHidden(true)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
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
                estilo: .plumon(paleta),
                fuenteTimer: fuenteTimer,
                locale: locale
            ) else { return }
            let titulo = "\(tiempo.texto(largo: false)) · \(categoriaActual) · CuvoTimer"
            PresentadorCompartir.compartir(imagen: imagen, titulo: titulo)
        }
    }
}
