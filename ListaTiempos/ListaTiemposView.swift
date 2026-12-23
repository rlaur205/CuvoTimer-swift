import SwiftUI

struct ListaTiemposView: View {
    private struct DetalleSeleccionado: Identifiable {
        let tiempo: Tiempo
        let categoria: String

        var id: UUID { tiempo.id }
    }

    @ObservedObject var vm: RubikViewModel
    @Environment(\.temaApp) private var temaApp
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    private var movimiento = Movimiento()
    @AppStorage(VistaHistorialTiempo.claveCuadricula) private var mostrarCuadricula = false
    @State private var mostrarOrden = false
    @State var seguridad = false
    @State private var detalleSeleccionado: DetalleSeleccionado?
    @State private var opacidadCuadriculaDiario = 1.0
    @Namespace private var cifrasHistorial
    private var disposicion = MovimientoDisposicion()
    private var historial = MovimientoHistorial()
    private var borrado = BorradoMovimientoHistorial()

    private var marcosLista: MarcosHistorial? { historial.marcosDeLista(vm.tiemposRecorrer.count) }
    private func ordenar(_ criterio: OrdenTiempos) {
        historial.ordenar(criterio, en: vm, cuadricula: mostrarCuadricula)
    }

    private func cambiarVistaHistorial() {
        disposicion.cambiar { mostrarCuadricula.toggle() }
    }

    var body: some View {
        ContenedorNavegacionOpcional(omitirPila: temaApp.esTerminal || temaApp.esDiario) {
            Group {
                if vm.tiemposRecorrer.isEmpty {
                    PantallaConCabeceraDesplazable(centrarContenido: true) {
                        cabecera
                    } contenido: {
                        TarjetaEstadoVacio(diseno: disenoHistorial)
                            .padding(.bottom, 72)
                            .transition(movimiento.transicion(RespuestaMovimiento.elemento))
                    }
                } else if temaApp.esDiario || temaApp.esArcade || temaApp.esTicket || temaApp.esPlano {
                    listaDiario
                } else if mostrarCuadricula {
                    PantallaConCabeceraDesplazable {
                        cabecera
                    } contenido: {
                        CuadriculaTiempos(tiempos: vm.tiemposRecorrer,
                            diseno: temaApp.esTerminal ? .terminal : .clasico,
                            geometriaTiempos: cifrasHistorial,
                            propiedadesGeometria: disposicion.propiedades,
                            ordenMovimiento: historial.ordenCuadricula, marcosMovimiento: historial.marcosActivos,
                            abrirDetalle: abrirDetalle)
                            .padding(.horizontal, temaApp.esTerminal ? 16 : 20)
                            .padding(.vertical, 12)
                            .animation(movimiento.animacion(.estructura, alternativa: animacionOrden),
                                       value: vm.revisionTiempos)
                    }
                    .contentMargins(.bottom, temaApp.esTerminal ? 72 : 0, for: .scrollContent)
                } else if temaApp.esTerminal {
                    listaTerminal
                } else {
                    lista
                }
            }
            .ventanaMovimientoHistorial(historial)
            .animarMovimiento(.contenido, valor: vm.tiemposRecorrer.isEmpty)
            .background {
                if temaApp.esPlano { FondoPlano(paleta: temaApp.paletaPlano).ignoresSafeArea() }
                else if temaApp.esTicket { FondoTicket(paleta: temaApp.paletaTicket).ignoresSafeArea() }
                else if temaApp.esArcade { FondoArcade(paleta: temaApp.paletaArcade).ignoresSafeArea() }
                else if temaApp.esDiario { Color.clear }
                else { temaApp.fondo.ignoresSafeArea() }
            }
            .foregroundStyle(temaApp.texto)
            .panelAncladoTerminal(visible: (temaApp.esTerminal || temaApp.esDiario || temaApp.esArcade || temaApp.esTicket || temaApp.esPlano) && mostrarOrden, margen: 45, cerrar: { mostrarOrden = false }) {
                PanelOrden(vm: vm, lista: .tiempos, diseno: disenoHistorial, cambiarTiempos: ordenar)
            }
            .toolbar(.hidden, for: .navigationBar)
            .alert("Eliminar tiempos", isPresented: Binding(
                get: { !temaApp.esTerminal && !temaApp.esDiario && !temaApp.esArcade && !temaApp.esPlano && seguridad },
                set: { if !temaApp.esTerminal { seguridad = $0 } }
            )) {
                Button("Eliminar", role: .destructive) { vm.eliminarTodosTiempos() }
                Button("Cancelar", role: .cancel) {}
            } message: {
                Text("¿Seguro que quieres eliminar TODOS tus tiempos?")
            }
            .fondoNavegacion(temaApp)
            .hojaTerminal(item: $detalleSeleccionado, tema: temaApp, alCerrar: { borrado.aplicar(en: vm) }) { detalle in
                TiempoDetalleView(
                    tiempo: detalle.tiempo,
                    categoria: detalle.categoria,
                    edicion: .init(
                        aplicarPenalizacion: { vm.establecerPenalizacion($0, tiempoID: detalle.id) },
                        eliminar: {
                            borrado.preparar(detalle.tiempo) { detalleSeleccionado = nil }
                        }
                    )
                )
            }
        }
        .menuOrdenHistorial(
            visible: mostrarOrden && !(temaApp.esTerminal || temaApp.esDiario || temaApp.esArcade || temaApp.esTicket || temaApp.esPlano),
            vm: vm,
            cambiarTiempos: ordenar,
            cerrar: { mostrarOrden = false }
        )
        .onDisappear { mostrarOrden = false }
        .fullScreenCover(isPresented: Binding(
            get: { (temaApp.esDiario || temaApp.esArcade || temaApp.esPlano) && seguridad },
            set: { if temaApp.esDiario || temaApp.esArcade || temaApp.esTicket || temaApp.esPlano { seguridad = $0 } }
        )) {
            Group {
                if temaApp.esPlano {
                    DialogoPlano(titulo: "Eliminar tiempos", detalle: Text("¿Seguro que quieres eliminar TODOS tus tiempos?"), aceptar: "Eliminar") {
                        seguridad = false
                    } confirmar: {
                        vm.eliminarTodosTiempos()
                        seguridad = false
                    }
                } else if temaApp.esArcade {
                    DialogoArcade(titulo: "Eliminar tiempos",
                                  detalle: Text("¿Seguro que quieres eliminar TODOS tus tiempos?"), confirmarTitulo: "Eliminar") {
                        seguridad = false
                    } confirmar: {
                        vm.eliminarTodosTiempos()
                        seguridad = false
                    }
                } else {
                    DialogoDiario(titulo: "Eliminar tiempos", mensaje: "¿Seguro que quieres eliminar TODOS tus tiempos?",
                                  accion: "Eliminar", tinta: .bermellon) {
                        seguridad = false
                    } confirmar: {
                        vm.eliminarTodosTiempos()
                        seguridad = false
                    }
                }
            }
            .presentationBackground(.clear)
        }
        .hojaTerminal(presentada: Binding(
            get: { temaApp.esTerminal && seguridad },
            set: { if temaApp.esTerminal { seguridad = $0 } }
        ), tema: temaApp) {
            DialogoTerminal(
                    titulo: "Eliminar tiempos",
                    mensaje: "¿Seguro que quieres eliminar TODOS los tiempos de esta sesión?",
                    accion: "Eliminar",
                    destructiva: true,
                    superficie: true,
                    cerrar: { seguridad = false },
                    confirmar: {
                        vm.eliminarTodosTiempos()
                        seguridad = false
                    }
            )
        }
    }

    @ViewBuilder private var cabecera: some View {
        if temaApp.esTerminal {
            cabeceraTerminal
        } else if temaApp.esDiario {
            cabeceraDiario
        } else if temaApp.esPlano {
            CabeceraPlano(titulo: "Tiempos", subtitulo: Text("\(vm.tiemposRecorrer.count) Solves")) {
                HerramientaPlano(titulo: VistaHistorialTiempo.accion(muestraCuadricula: mostrarCuadricula),
                                 icono: VistaHistorialTiempo.icono(muestraCuadricula: mostrarCuadricula), accion: cambiarVistaHistorial)
                HerramientaPlano(titulo: "Ordenar", icono: "arrow.up.arrow.down", color: temaApp.paletaPlano.amarillo) { mostrarOrden = true }
                HerramientaPlano(titulo: "Eliminar tiempos", icono: "trash", color: temaApp.paletaPlano.coral) { seguridad = true }
                    .disabled(vm.tiemposRecorrer.isEmpty)
            }
        } else if temaApp.esTicket {
            CabeceraTicket(titulo: "Tiempos", subtitulo: Text("\(vm.tiemposRecorrer.count) Solves")) {
                BotonIconoTicket(titulo: VistaHistorialTiempo.accion(muestraCuadricula: mostrarCuadricula),
                                 icono: VistaHistorialTiempo.icono(muestraCuadricula: mostrarCuadricula), tinta: .indigo) { cambiarVistaHistorial() }
                BotonIconoTicket(titulo: "Ordenar", icono: "arrow.up.arrow.down", tinta: .oro) { mostrarOrden = true }
                BotonIconoTicket(titulo: "Eliminar tiempos", icono: "trash") { seguridad = true }
                    .disabled(vm.tiemposRecorrer.isEmpty)
            }
        } else if temaApp.esArcade {
            CabeceraArcade(titulo: "Tiempos", subtitulo: Text("\(vm.tiemposRecorrer.count) Solves")) {
                ArcadePulsador(titulo: VistaHistorialTiempo.accion(muestraCuadricula: mostrarCuadricula),
                               icono: VistaHistorialTiempo.icono(muestraCuadricula: mostrarCuadricula), tinta: .cian) { cambiarVistaHistorial() }
                ArcadePulsador(titulo: "Ordenar", icono: "arrow.up.arrow.down", tinta: .amarillo) { mostrarOrden = true }
                ArcadePulsador(titulo: "Eliminar tiempos", icono: "trash", tinta: .rojo) { seguridad = true }
                    .disabled(vm.tiemposRecorrer.isEmpty)
            }
        } else {
            CabeceraClasicaDesplazable(titulo: "Tiempos") {
                BotonCabeceraClasica(
                    titulo: VistaHistorialTiempo.accion(muestraCuadricula: mostrarCuadricula),
                    icono: VistaHistorialTiempo.icono(muestraCuadricula: mostrarCuadricula)
                ) { cambiarVistaHistorial() }

                BotonCabeceraClasica(titulo: "Ordenar", icono: "arrow.up.arrow.down") { mostrarOrden = true }
                BotonCabeceraClasica(titulo: "Eliminar tiempos", icono: "trash", rol: .destructive) { seguridad = true }
            }
        }
    }

    private var cabeceraDiario: some View {
        CabeceraDiario(titulo: "Tiempos", subtitulo: Text("\(vm.tiemposRecorrer.count) Solves")) {
            SelloDiario(titulo: VistaHistorialTiempo.accion(muestraCuadricula: mostrarCuadricula),
                        icono: VistaHistorialTiempo.icono(muestraCuadricula: mostrarCuadricula), tinta: .cobalto) {
                cambiarVistaHistorial()
            }
            SelloDiario(titulo: "Ordenar", icono: "arrow.up.arrow.down", tinta: .ocre) { mostrarOrden = true }
            SelloDiario(titulo: "Eliminar tiempos", icono: "trash", tinta: .bermellon) { seguridad = true }
                .disabled(vm.tiemposRecorrer.isEmpty)
        }
    }

    private var disenoHistorial: DisenoApp {
        if temaApp.esPlano { return .plano }
        if temaApp.esTicket { return .ticket }
        if temaApp.esArcade { return .arcade }
        if temaApp.esDiario { return .diario }
        if temaApp.esTerminal { return .terminal }
        return .clasico
    }

    private var listaDiario: some View {
        PantallaConCabeceraDesplazable {
            cabecera
        } contenido: {
            if mostrarCuadricula {
                CuadriculaTiempos(tiempos: vm.tiemposRecorrer, diseno: disenoHistorial,
                                  geometriaTiempos: cifrasHistorial, propiedadesGeometria: disposicion.propiedades,
                                  ordenMovimiento: historial.ordenCuadricula, marcosMovimiento: historial.marcosActivos,
                                  abrirDetalle: abrirDetalle)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .opacity(temaApp.esDiario ? opacidadCuadriculaDiario : 1)
            } else {
                let tiempos = vm.tiemposRecorrer
                let historialLargoDiario = temaApp.esDiario && tiempos.count > 100
                let cifrasActivas = historialLargoDiario && disposicion.propiedades.isEmpty ? nil : cifrasHistorial
                LazyVStack(spacing: 8) {
                    ForEach(tiempos) { tiempo in
                        TiempoRowView(tiempo: tiempo, mostrarScramble: true, cifras: cifrasActivas,
                                      propiedades: disposicion.propiedades) { abrirDetalle(tiempo) }
                            .tarjetaMovimientoHistorial(tiempo.id, en: cifrasHistorial,
                                                        propiedades: disposicion.propiedades,
                                                        registrarEnReposo: !historialLargoDiario)
                            .marcoMovimientoHistorial(tiempo.id, marcos: marcosLista)
                            .transition(movimiento.transicion(RespuestaMovimiento.elemento, alternativa: reducirMovimiento ? .identity : .terminalElementoLista))
                    }
                }
                .entradaVentanaHistorial(historial.ordenLista, habilitada: marcosLista != nil)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
        }
        .animation(movimiento.animacion(.estructura, alternativa: temaApp.esDiario ? nil : animacionOrden),
                   value: vm.revisionTiempos)
        .onChange(of: vm.ordenTiempos.criterio) { _, _ in animarCuadriculaDiario() }
        .onChange(of: vm.ordenTiempos.direccion) { _, _ in animarCuadriculaDiario() }
        .contentMargins(.bottom, 76, for: .scrollContent)
        .scrollIndicators(.hidden)
    }

    private func animarCuadriculaDiario() {
        guard !movimiento.habilitado, temaApp.esDiario, mostrarCuadricula, !reducirMovimiento else { return }
        opacidadCuadriculaDiario = 0.6
        withAnimation(.easeOut(duration: 0.18)) {
            opacidadCuadriculaDiario = 1
        }
    }

    private var cabeceraTerminal: some View {
        let paleta = temaApp.paletaTerminal
        let cantidad = Text(" \(vm.tiemposRecorrer.count)").foregroundColor(paleta.oro)
        return PestanaTerminal(titulo: Text("\(Text("Tiempos"))\(cantidad)")) {
            BotonTerminal(VistaHistorialTiempo.accion(muestraCuadricula: mostrarCuadricula),
                          icono: VistaHistorialTiempo.icono(muestraCuadricula: mostrarCuadricula)) {
                cambiarVistaHistorial()
            }
            BotonTerminal("Ordenar", icono: "arrow.up.arrow.down", color: paleta.oro) { mostrarOrden = true }
            BotonTerminal("Eliminar tiempos", icono: "trash", color: paleta.rojo) { seguridad = true }
                .disabled(vm.tiemposRecorrer.isEmpty)
        }
    }

    private var listaTerminal: some View {
        let paleta = temaApp.paletaTerminal
        let tiempos = vm.tiemposRecorrer
        let historialLargo = tiempos.count > 100
        let ultimoID = tiempos.last?.id
        let cifrasActivas = historialLargo && disposicion.propiedades.isEmpty ? nil : cifrasHistorial
        return PantallaConCabeceraDesplazable {
            cabecera
        } contenido: {
            LazyVStack(spacing: 0) {
                ForEach(tiempos) { tiempo in
                    VStack(spacing: 0) {
                        TiempoRowView(tiempo: tiempo, mostrarScramble: true, cifras: cifrasActivas,
                                      propiedades: disposicion.propiedades) { abrirDetalle(tiempo) }
                            .tarjetaMovimientoHistorial(tiempo.id, en: cifrasHistorial,
                                                        propiedades: disposicion.propiedades,
                                                        registrarEnReposo: !historialLargo)
                            .marcoMovimientoHistorial(tiempo.id, marcos: marcosLista)
                        if tiempo.id != ultimoID {
                            paleta.divisor.frame(height: 1)
                        }
                    }
                    .transition(movimiento.transicion(RespuestaMovimiento.elemento, alternativa: reducirMovimiento ? .identity : .terminalElementoLista))
                }
            }
            .padding(.horizontal, 12)
            .panelTerminal(paleta)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .entradaVentanaHistorial(historial.ordenLista, habilitada: marcosLista != nil)
            .animation(animacionOrden, value: vm.revisionTiempos)
        }
        .contentMargins(.bottom, 72, for: .scrollContent)
        .scrollIndicators(.hidden)
    }

    private var animacionOrden: Animation? {
        guard (temaApp.esTerminal || temaApp.esDiario || temaApp.esPlano), !reducirMovimiento else { return nil }
        return movimiento.animacion(.estructura, alternativa: .terminalResorte)
    }

    private var lista: some View {
        List {
            cabecera.filaCabeceraDesplazable()
            Section {
                ForEach(vm.tiemposRecorrer, id: \.id) { tiempo in
                    TiempoRowView(tiempo: tiempo, mostrarScramble: true, cifras: cifrasHistorial,
                                  propiedades: disposicion.propiedades) { abrirDetalle(tiempo) }
                        .tarjetaMovimientoHistorial(tiempo.id, en: cifrasHistorial, propiedades: disposicion.propiedades)
                        .marcoMovimientoHistorial(tiempo.id, marcos: marcosLista)
                        .listRowBackground(temaApp.superficie)
                        .listRowSeparatorTint(temaApp.linea)
                }
            }
        }
        .entradaVentanaHistorial(historial.ordenLista, habilitada: marcosLista != nil)
        .animarMovimiento(.estructura, valor: vm.revisionTiempos)
        .listStyle(.insetGrouped)
        .id(temaApp)
        .scrollContentBackground(.hidden)
    }

    private func abrirDetalle(_ tiempo: Tiempo) {
        detalleSeleccionado = DetalleSeleccionado(tiempo: tiempo, categoria: tiempo.categoria ?? vm.sesionActual.categoria)
    }

}

#Preview { ContentView() }
