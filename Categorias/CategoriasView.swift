import SwiftUI

@MainActor
protocol FuenteSesionesTematicas: FuenteOrdenListas {
    var sesionActual: Sesion { get }
    var sesionesOrdenadas: [Sesion] { get }
    func seleccionarSesion(_ sesion: Sesion)
    func borrarCategoria(sesionAEliminar: Sesion)
}

extension RubikViewModel: FuenteSesionesTematicas {}

struct CategoriasView<Fuente: FuenteSesionesTematicas>: View {
    
    @ObservedObject var vm: Fuente
    var nuevaSesion: (() -> Void)? = nil
    @Environment(\.temaApp) private var temaApp
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    private var movimiento = Movimiento()
    @Namespace private var indicadorSesion
    
    @State private var mostrarFormulario = false
    @State private var mostrarOrden = false
    @State private var mostrarAlertaNombreInvalido = false
    
    @State private var mostrarAlertaEliminar = false // Estado para manejar la alerta de eliminación
    @State private var sesionAEliminar: Sesion? // Sesión seleccionada para eliminar
    
    var body: some View {
        let sesiones = vm.sesionesOrdenadas
        return ContenedorNavegacionOpcional(omitirPila: temaApp.esTerminal || temaApp.esDiario) {
            Group {
                if temaApp.esTerminal || temaApp.esDiario || temaApp.esArcade || temaApp.esTicket || temaApp.esPlano {
                    PantallaConCabeceraDesplazable {
                        cabeceraTematica(cantidad: sesiones.count)
                    } contenido: {
                        LazyVStack(spacing: temaApp.esPlano ? 0 : 10) {
                            ForEach(Array(sesiones.enumerated()), id: \.element.id) { indice, sesion in
                                fila(sesion, indice: indice)
                                    .transition(movimiento.transicion(RespuestaMovimiento.elemento,
                                        alternativa: reducirMovimiento ? .identity : .terminalElementoLista))
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, margenSuperiorLista)
                        .padding(.bottom, temaApp.esPlano ? 8 : 12)
                        .animation(
                            movimiento.animacion(.estructura, alternativa: reducirMovimiento ? nil : .terminalResorte),
                            value: sesiones.map(\.id)
                        )
                    }
                    .contentMargins(.bottom, 72, for: .scrollContent)
                    .scrollIndicators(.hidden)
                } else {
                    List {
                        CabeceraPrincipalClasica(titulo: "Sesiones", margenHorizontal: 0, margenSuperior: 13) {
                            BotonCabeceraClasica(titulo: "Ordenar sesiones", icono: "arrow.up.arrow.down") { mostrarOrden = true }
                                .popover(isPresented: $mostrarOrden, arrowEdge: .top) {
                                    PanelOrden(vm: vm, lista: .sesiones)
                                }
                            BotonCabeceraClasica(titulo: "Nueva sesión", icono: "plus", accion: abrirFormulario)
                        }
                        .filaCabeceraDesplazable()
                        Section {
                            ForEach(sesiones) { sesion in
                                fila(sesion)
                                    .listRowBackground(temaApp.superficie)
                                    .listRowSeparatorTint(temaApp.linea)
                            }
                        }
                    }
                    .listSectionSpacing(6)
                    .contentMargins(.top, 0, for: .scrollContent)
                    .animarMovimiento(.estructura, valor: sesiones.map(\.id))
                }
            }
            .animarMovimiento(.seleccion, valor: vm.sesionActual.id)
            .listStyle(.insetGrouped)
            .id(temaApp.esPlano ? TemaApp.planoClaro : temaApp)
            .scrollContentBackground(.hidden)
            .background {
                if temaApp.esPlano { FondoPlano(paleta: temaApp.paletaPlano).ignoresSafeArea() }
                else if temaApp.esTicket { FondoTicket(paleta: temaApp.paletaTicket).ignoresSafeArea() }
                else if temaApp.esArcade { FondoArcade(paleta: temaApp.paletaArcade).ignoresSafeArea() }
                else if temaApp.esDiario { Color.clear }
                else { temaApp.fondo.ignoresSafeArea() }
            }
            .foregroundStyle(temaApp.texto)
            .panelAncladoTerminal(visible: (temaApp.esTerminal || temaApp.esDiario || temaApp.esArcade || temaApp.esTicket || temaApp.esPlano) && mostrarOrden, margen: 46, cerrar: { mostrarOrden = false }) {
                PanelOrden(vm: vm, lista: .sesiones, diseno: temaApp.esPlano ? .plano : temaApp.esTicket ? .ticket : temaApp.esArcade ? .arcade : temaApp.esDiario ? .diario : .terminal)
            }
            .toolbar(.hidden, for: .navigationBar)
            .hojaTerminal(presentada: $mostrarFormulario, tema: temaApp) {
                if let principal = vm as? RubikViewModel {
                    CrearCategoriaView(vm: principal, mostrarFormulario: $mostrarFormulario,
                                       mostrarAlertaNombreInvalido: $mostrarAlertaNombreInvalido)
                }
            }
            .alert(isPresented: Binding(
                get: { !temaApp.esTerminal && mostrarAlertaEliminar },
                set: { if !temaApp.esTerminal { mostrarAlertaEliminar = $0 } }
            )) {
                if sesiones.count == 1 {
                    // Alerta para cuando solo queda una sesión
                    return Alert(
                        title: Text("No se puede eliminar"),
                        message: Text("Debe quedar al menos una sesión en la lista."),
                        dismissButton: .default(Text("Aceptar"))
                    )
                } else {
                    // Alerta de confirmación de eliminación si hay más de una sesión
                    return Alert(
                        title: Text("Confirmación"),
                        message: Text("¿Seguro que deseas eliminar esta categoría?"),
                        primaryButton: .destructive(Text("Eliminar")) {
                            // Eliminar la sesión
                            if let sesion = sesionAEliminar {
                                vm.borrarCategoria(sesionAEliminar: sesion)
                            }
                        },
                        secondaryButton: .cancel()
                    )
                }
            }
            .fondoNavegacion(temaApp)
            
        }
        .hojaTerminal(presentada: Binding(
            get: { temaApp.esTerminal && mostrarAlertaEliminar },
            set: { if temaApp.esTerminal { mostrarAlertaEliminar = $0 } }
        ), tema: temaApp) {
            if let sesion = sesionAEliminar {
                let protegida = sesiones.count <= 1
                DialogoTerminal(
                    titulo: protegida ? "No se puede eliminar" : "Eliminar sesión",
                    mensaje: protegida ? "Debe quedar al menos una sesión en la lista."
                        : "¿Seguro que deseas eliminar «\(sesion.nombre)» (\(sesion.categoria))?",
                    accion: protegida ? "Aceptar" : "Eliminar",
                    destructiva: !protegida,
                    superficie: true,
                    permiteCancelar: !protegida,
                    cerrar: { mostrarAlertaEliminar = false },
                    confirmar: {
                        mostrarAlertaEliminar = false
                        if !protegida { vm.borrarCategoria(sesionAEliminar: sesion) }
                    }
                )
            }
        }
    }

    private func fila(_ sesion: Sesion, indice: Int = 0) -> some View {
        SesionTimeView(vm: vm, sesion: sesion, indice: indice, indicadorSesion: indicadorSesion) {
            sesionAEliminar = sesion
            mostrarAlertaEliminar = true
        }
    }

    private var margenSuperiorLista: CGFloat {
        if temaApp.esTerminal { return 15 }
        if temaApp.esArcade { return 0 }
        if temaApp.esTicket || temaApp.esDiario { return 4 }
        if temaApp.esPlano { return 6 }
        return 8
    }

    @ViewBuilder private func cabeceraTematica(cantidad: Int) -> some View {
        if temaApp.esTerminal {
            cabeceraTerminal(cantidad: cantidad)
        }
        if temaApp.esPlano {
            CabeceraPlano(titulo: "Sesiones", subtitulo: Text("\(cantidad) sesiones"), mostrarDivisor: false, margenSuperior: 13) {
                HerramientaPlano(titulo: "Ordenar sesiones", icono: "arrow.up.arrow.down", color: temaApp.paletaPlano.amarillo) { mostrarOrden = true }
                HerramientaPlano(titulo: "Nueva sesión", icono: "plus") { abrirFormulario() }
            }
        }
        if temaApp.esTicket {
            CabeceraTicket(titulo: "Sesiones", subtitulo: Text("\(cantidad) sesiones"),
                           separacionPerforacion: 2, margenSuperior: 13, margenInferior: 6, mostrarDivisor: false) {
                BotonIconoTicket(titulo: "Ordenar sesiones", icono: "arrow.up.arrow.down", tinta: .oro) { mostrarOrden = true }
                BotonIconoTicket(titulo: "Nueva sesión", icono: "plus", tinta: .teal) { abrirFormulario() }
            }
        }
        if temaApp.esArcade {
            CabeceraArcade(titulo: "Sesiones", subtitulo: Text("\(cantidad) sesiones"), margenSuperior: 13) {
                ArcadePulsador(titulo: "Ordenar sesiones", icono: "arrow.up.arrow.down", tinta: .amarillo) { mostrarOrden = true }
                ArcadePulsador(titulo: "Nueva sesión", icono: "plus", tinta: .verde) { abrirFormulario() }
            }
        }
        if temaApp.esDiario {
            CabeceraDiario(titulo: "Sesiones", subtitulo: Text("\(cantidad) sesiones"),
                           mostrarLineaRegistro: false, margenSuperior: 13) {
                SelloDiario(titulo: "Ordenar sesiones", icono: "arrow.up.arrow.down", tinta: .ocre) { mostrarOrden = true }
                SelloDiario(titulo: "Nueva sesión", icono: "plus", tinta: .esmeralda) { abrirFormulario() }
            }
        }
    }

    private func cabeceraTerminal(cantidad: Int) -> some View {
        let paleta = temaApp.paletaTerminal
        let textoCantidad = Text(" \(cantidad)").foregroundColor(paleta.oro)
        return PestanaTerminal(titulo: Text("\(Text("Sesiones"))\(textoCantidad)"), rellenoVerticalTab: 13) {
            BotonTerminal("Ordenar sesiones", icono: "arrow.up.arrow.down", color: paleta.oro, altura: 44) { mostrarOrden = true }
            BotonTerminal("Nueva sesión", icono: "plus", altura: 44) { abrirFormulario() }
        }
    }

    private func abrirFormulario() {
        if let nuevaSesion { nuevaSesion() }
        else { mostrarFormulario = true }
    }
}


#Preview {
    ContentView()
}
