import SwiftUI

@MainActor
protocol FuenteHistorialTematico: FuenteDetalleTiempoTematico, FuenteOrdenListas {
    var tiemposRecorrer: [Tiempo] { get }
    var revisionTiempos: Int { get }
    func eliminarTodosTiempos()
}

extension RubikViewModel: FuenteHistorialTematico {}

struct ListaTiemposView<Fuente: FuenteHistorialTematico>: View {
    private struct DetalleSeleccionado: Identifiable {
        let tiempo: Tiempo
        let categoria: String

        var id: UUID { tiempo.id }
    }

    @ObservedObject var vm: Fuente
    var soloLectura = false
    var mostrarAccionesSinEdicion = false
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

    init(vm: Fuente, soloLectura: Bool = false, mostrarAccionesSinEdicion: Bool = false) {
        self.vm = vm
        self.soloLectura = soloLectura
        self.mostrarAccionesSinEdicion = mostrarAccionesSinEdicion
        if soloLectura { _mostrarCuadricula = AppStorage(wrappedValue: false, "splits.mostrarTiemposEnCuadricula") }
    }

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
                            .padding(.top, temaApp.esTerminal ? 15 : 5)
                            .padding(.bottom, 12)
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
            .confirmacionBorradoTodos(
                presentada: $seguridad,
                sesion: vm.sesionActual.nombre,
                estilo: EstiloBorradoTiempo(tema: temaApp),
                eliminar: vm.eliminarTodosTiempos
            )
            .fondoNavegacion(temaApp)
            .hojaTerminal(item: $detalleSeleccionado, tema: temaApp, alCerrar: { borrado.aplicar(en: vm) }) { detalle in
                TiempoDetalleView(
                    tiempo: detalle.tiempo,
                    categoria: detalle.categoria,
                    edicion: soloLectura ? nil : .init(
                        aplicarPenalizacion: { vm.establecerPenalizacion($0, tiempoID: detalle.id) },
                        eliminar: {
                            borrado.preparar(detalle.tiempo) { detalleSeleccionado = nil }
                        }
                    ),
                    mostrarAccionesClasicasSinEdicion: mostrarAccionesSinEdicion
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
    }

    @ViewBuilder private var cabecera: some View {
        if temaApp.esTerminal {
            cabeceraTerminal
        } else if temaApp.esDiario {
            cabeceraDiario
        } else if temaApp.esPlano {
            CabeceraPlano(titulo: "Tiempos", subtitulo: Text("\(vm.tiemposRecorrer.count) Solves"),
                          mostrarDivisor: false, margenSuperior: 13, margenInferior: 4) {
                HerramientaPlano(titulo: VistaHistorialTiempo.accion(muestraCuadricula: mostrarCuadricula),
                                 icono: VistaHistorialTiempo.icono(muestraCuadricula: mostrarCuadricula), accion: cambiarVistaHistorial)
                HerramientaPlano(titulo: "Ordenar", icono: "arrow.up.arrow.down", color: temaApp.paletaPlano.amarillo) { mostrarOrden = true }
                HerramientaPlano(titulo: "Eliminar tiempos", icono: "trash", color: temaApp.paletaPlano.coral) { seguridad = true }
                    .disabled(vm.tiemposRecorrer.isEmpty)
            }
        } else if temaApp.esTicket {
            CabeceraTicket(titulo: "Tiempos", subtitulo: Text("\(vm.tiemposRecorrer.count) Solves"),
                           separacionPerforacion: 1,
                           margenSuperior: 13,
                           margenInferior: 6) {
                BotonIconoTicket(titulo: VistaHistorialTiempo.accion(muestraCuadricula: mostrarCuadricula),
                                 icono: VistaHistorialTiempo.icono(muestraCuadricula: mostrarCuadricula), tinta: .indigo) { cambiarVistaHistorial() }
                BotonIconoTicket(titulo: "Ordenar", icono: "arrow.up.arrow.down", tinta: .oro) { mostrarOrden = true }
                BotonIconoTicket(titulo: "Eliminar tiempos", icono: "trash") { seguridad = true }
                    .disabled(vm.tiemposRecorrer.isEmpty)
            }
        } else if temaApp.esArcade {
            CabeceraArcade(titulo: "Tiempos", subtitulo: Text("\(vm.tiemposRecorrer.count) Solves"), margenSuperior: 13) {
                ArcadePulsador(titulo: VistaHistorialTiempo.accion(muestraCuadricula: mostrarCuadricula),
                               icono: VistaHistorialTiempo.icono(muestraCuadricula: mostrarCuadricula), tinta: .cian) { cambiarVistaHistorial() }
                ArcadePulsador(titulo: "Ordenar", icono: "arrow.up.arrow.down", tinta: .amarillo) { mostrarOrden = true }
                ArcadePulsador(titulo: "Eliminar tiempos", icono: "trash", tinta: .rojo) { seguridad = true }
                    .disabled(vm.tiemposRecorrer.isEmpty)
            }
        } else {
            cabeceraClasica()
        }
    }

    private func cabeceraClasica(margenHorizontal: CGFloat = 16) -> some View {
        CabeceraTiemposClasica(
            mostrarCuadricula: mostrarCuadricula,
            alternarVista: cambiarVistaHistorial,
            ordenar: { mostrarOrden = true },
            eliminar: { seguridad = true },
            margenHorizontal: margenHorizontal
        )
    }

    private var cabeceraDiario: some View {
        CabeceraDiario(titulo: "Tiempos", subtitulo: Text("\(vm.tiemposRecorrer.count) Solves"),
                       mostrarLineaRegistro: false, margenSuperior: 13) {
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
                    .padding(.top, margenSuperiorHistorialTematico)
                    .padding(.bottom, 12)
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
                .padding(.top, margenSuperiorHistorialTematico)
                .padding(.bottom, 12)
            }
        }
        .animation(movimiento.animacion(.estructura, alternativa: temaApp.esDiario ? nil : animacionOrden),
                   value: vm.revisionTiempos)
        .onChange(of: vm.ordenTiempos.criterio) { _, _ in animarCuadriculaDiario() }
        .onChange(of: vm.ordenTiempos.direccion) { _, _ in animarCuadriculaDiario() }
        .contentMargins(.bottom, 76, for: .scrollContent)
        .scrollIndicators(.hidden)
    }

    private var margenSuperiorHistorialTematico: CGFloat {
        if temaApp.esTicket || temaApp.esPlano { return 0 }
        if temaApp.esArcade { return 1 }
        return 7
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
        return PestanaTerminal(titulo: Text("\(Text("Tiempos"))\(cantidad)"), rellenoVerticalTab: 13) {
            BotonTerminal(VistaHistorialTiempo.accion(muestraCuadricula: mostrarCuadricula),
                          icono: VistaHistorialTiempo.icono(muestraCuadricula: mostrarCuadricula), altura: 44) {
                cambiarVistaHistorial()
            }
            BotonTerminal("Ordenar", icono: "arrow.up.arrow.down", color: paleta.oro, altura: 44) { mostrarOrden = true }
            BotonTerminal("Eliminar tiempos", icono: "trash", color: paleta.rojo, altura: 44) { seguridad = true }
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
            .padding(.top, 15)
            .padding(.bottom, 12)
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
            cabeceraClasica(margenHorizontal: 0).filaCabeceraDesplazable()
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
        .listSectionSpacing(7)
        .id(temaApp)
        .scrollContentBackground(.hidden)
        .contentMargins(.top, 0, for: .scrollContent)
    }

    private func abrirDetalle(_ tiempo: Tiempo) {
        detalleSeleccionado = DetalleSeleccionado(tiempo: tiempo, categoria: tiempo.categoria ?? vm.sesionActual.categoria)
    }

}

struct CabeceraTiemposClasica: View {
    let mostrarCuadricula: Bool
    let alternarVista: () -> Void
    let ordenar: () -> Void
    let eliminar: () -> Void
    var margenHorizontal: CGFloat = 16
    @Environment(\.temaApp) private var temaApp

    var body: some View {
        CabeceraPrincipalClasica(titulo: "Tiempos", margenHorizontal: margenHorizontal, margenSuperior: 13) {
            BotonCabeceraClasica(
                titulo: VistaHistorialTiempo.accion(muestraCuadricula: mostrarCuadricula),
                icono: VistaHistorialTiempo.icono(muestraCuadricula: mostrarCuadricula),
                accion: alternarVista
            )
            BotonCabeceraClasica(titulo: "Ordenar", icono: "arrow.up.arrow.down", accion: ordenar)
            BotonCabeceraClasica(titulo: "Eliminar tiempos", icono: "trash", rol: .destructive, accion: eliminar)
        }
        .background(temaApp.fondo)
    }
}

#Preview { ContentView() }
