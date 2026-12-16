import SwiftUI

struct CategoriasView: View {
    
    @ObservedObject var vm: RubikViewModel
    @Environment(\.temaApp) private var temaApp
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    
    @State private var mostrarFormulario = false
    @State private var mostrarOrden = false
    @State private var mostrarAlertaNombreInvalido = false
    
    @State private var mostrarAlertaEliminar = false // Estado para manejar la alerta de eliminación
    @State private var sesionAEliminar: Sesion? // Sesión seleccionada para eliminar
    
    var body: some View {
        NavigationStack {
            Group {
                if temaApp.esTerminal || temaApp.esDiario || temaApp.esArcade || temaApp.esTicket || temaApp.esPlano {
                    ScrollView {
                        LazyVStack(spacing: temaApp.esPlano ? 0 : 10) {
                            ForEach(Array(vm.sesionesOrdenadas.enumerated()), id: \.element.id) { indice, sesion in
                                fila(sesion, indice: indice)
                                    .transition(reducirMovimiento ? .identity : .terminalElementoLista)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, temaApp.esPlano ? 8 : 12)
                        .animation(
                            reducirMovimiento ? nil : .terminalResorte,
                            value: vm.sesionesOrdenadas.map(\.id)
                        )
                    }
                    .contentMargins(.bottom, 72, for: .scrollContent)
                    .scrollIndicators(.hidden)
                } else {
                    List {
                        ForEach(vm.sesionesOrdenadas) { sesion in
                            fila(sesion)
                                .listRowBackground(temaApp.superficie)
                                .listRowSeparatorTint(temaApp.linea)
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .id(temaApp.esPlano ? TemaApp.planoClaro : temaApp)
            .scrollContentBackground(.hidden)
            .background {
                if temaApp.esPlano { FondoPlano(paleta: temaApp.paletaPlano).ignoresSafeArea() }
                else if temaApp.esTicket { FondoTicket(paleta: temaApp.paletaTicket).ignoresSafeArea() }
                else if temaApp.esArcade { FondoArcade(paleta: temaApp.paletaArcade).ignoresSafeArea() }
                else if temaApp.esDiario { FondoPapelDiario(paleta: temaApp.paletaDiario).ignoresSafeArea() }
                else { temaApp.fondo.ignoresSafeArea() }
            }
            .foregroundStyle(temaApp.texto)
            .panelAncladoTerminal(visible: (temaApp.esTerminal || temaApp.esDiario || temaApp.esArcade || temaApp.esTicket || temaApp.esPlano) && mostrarOrden, margen: 46, cerrar: { mostrarOrden = false }) {
                PanelOrden(vm: vm, lista: .sesiones, diseno: temaApp.esPlano ? .plano : temaApp.esTicket ? .ticket : temaApp.esArcade ? .arcade : temaApp.esDiario ? .diario : .terminal)
            }
            .navigationTitle("Sesiones")
            .toolbar(temaApp.esTerminal || temaApp.esDiario || temaApp.esArcade || temaApp.esTicket || temaApp.esPlano ? .hidden : .automatic, for: .navigationBar)
            .safeAreaInset(edge: .top, spacing: 0) {
                if temaApp.esTerminal { cabeceraTerminal }
                if temaApp.esPlano {
                    CabeceraPlano(titulo: "Sesiones", subtitulo: Text("\(vm.sesionesOrdenadas.count) sesiones")) {
                        HerramientaPlano(titulo: "Ordenar sesiones", icono: "arrow.up.arrow.down", color: temaApp.paletaPlano.amarillo) { mostrarOrden = true }
                        HerramientaPlano(titulo: "Nueva sesión", icono: "plus") { mostrarFormulario = true }
                    }
                }
                if temaApp.esTicket {
                    CabeceraTicket(titulo: "Sesiones", subtitulo: Text("\(vm.sesionesOrdenadas.count) sesiones")) {
                        BotonIconoTicket(titulo: "Ordenar sesiones", icono: "arrow.up.arrow.down", tinta: .oro) { mostrarOrden = true }
                        BotonIconoTicket(titulo: "Nueva sesión", icono: "plus", tinta: .teal) { mostrarFormulario = true }
                    }
                }
                if temaApp.esArcade {
                    CabeceraArcade(titulo: "Sesiones", subtitulo: Text("\(vm.sesionesOrdenadas.count) sesiones")) {
                        ArcadePulsador(titulo: "Ordenar sesiones", icono: "arrow.up.arrow.down", tinta: .amarillo) { mostrarOrden = true }
                        ArcadePulsador(titulo: "Nueva sesión", icono: "plus", tinta: .verde) { mostrarFormulario = true }
                    }
                }
                if temaApp.esDiario {
                    CabeceraDiario(titulo: "Sesiones", subtitulo: Text("\(vm.sesionesOrdenadas.count) sesiones")) {
                        SelloDiario(titulo: "Ordenar sesiones", icono: "arrow.up.arrow.down", tinta: .ocre) { mostrarOrden = true }
                        SelloDiario(titulo: "Nueva sesión", icono: "plus", tinta: .esmeralda) { mostrarFormulario = true }
                    }
                    .background { FondoPapelDiario(paleta: temaApp.paletaDiario).ignoresSafeArea(edges: .top) }
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Ordenar sesiones", systemImage: "arrow.up.arrow.down") { mostrarOrden = true }
                        .labelStyle(.iconOnly)
                        .popover(isPresented: Binding(
                            get: { !temaApp.esTerminal && !temaApp.esDiario && !temaApp.esArcade && !temaApp.esTicket && !temaApp.esPlano && mostrarOrden },
                            set: { if !temaApp.esTerminal { mostrarOrden = $0 } }
                        ), arrowEdge: .top) {
                            PanelOrden(vm: vm, lista: .sesiones)
                        }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        mostrarFormulario = true
                    } label: { Label("Nueva sesión", systemImage: "plus") }
                }
            }
            .hojaTerminal(presentada: $mostrarFormulario, tema: temaApp) {
                CrearCategoriaView(
                    vm: vm,
                    mostrarFormulario:$mostrarFormulario,
                    mostrarAlertaNombreInvalido: $mostrarAlertaNombreInvalido)
            }
            .alert(isPresented: Binding(
                get: { !temaApp.esTerminal && mostrarAlertaEliminar },
                set: { if !temaApp.esTerminal { mostrarAlertaEliminar = $0 } }
            )) {
                if vm.tiemposPrincipal.count == 1 {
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
            .toolbarBackground(temaApp.fondo, for: .navigationBar)
            .toolbarColorScheme(temaApp.colorScheme, for: .navigationBar)
            
        }
        .hojaTerminal(presentada: Binding(
            get: { temaApp.esTerminal && mostrarAlertaEliminar },
            set: { if temaApp.esTerminal { mostrarAlertaEliminar = $0 } }
        ), tema: temaApp) {
            if let sesion = sesionAEliminar {
                let protegida = vm.tiemposPrincipal.count <= 1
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
        SesionTimeView(vm: vm, sesion: sesion, indice: indice) {
            sesionAEliminar = sesion
            mostrarAlertaEliminar = true
        }
    }

    private var cabeceraTerminal: some View {
        let paleta = temaApp.paletaTerminal
        let cantidad = Text(" \(vm.sesionesOrdenadas.count)").foregroundColor(paleta.oro)
        return PestanaTerminal(titulo: Text("\(Text("Sesiones"))\(cantidad)")) {
            BotonTerminal("Ordenar sesiones", icono: "arrow.up.arrow.down", color: paleta.oro) { mostrarOrden = true }
            BotonTerminal("Nueva sesión", icono: "plus") { mostrarFormulario = true }
        }
    }

}


#Preview {
    ContentView()
}
