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
    @AppStorage(VistaHistorialTiempo.claveCuadricula) private var mostrarCuadricula = false
    @State private var mostrarOrden = false
    @State var seguridad = false
    @State private var detalleSeleccionado: DetalleSeleccionado?

    var body: some View {
        NavigationStack {
            Group {
                if mostrarCuadricula && !vm.tiemposRecorrer.isEmpty {
                    ScrollView {
                        CuadriculaTiempos(tiempos: vm.tiemposRecorrer,
                                         diseno: temaApp.esTerminal ? .terminal : .clasico,
                                         abrirDetalle: abrirDetalle)
                            .padding(.horizontal, temaApp.esTerminal ? 16 : 20)
                            .padding(.vertical, 12)
                            .animation(animacionOrden, value: vm.tiemposRecorrer.map(\.id))
                    }
                    .contentMargins(.bottom, temaApp.esTerminal ? 72 : 0, for: .scrollContent)
                } else if temaApp.esTerminal {
                    if vm.tiemposRecorrer.isEmpty { vacioTerminal } else { listaTerminal }
                } else {
                    lista
                }
            }
            .background(temaApp.fondo)
            .foregroundStyle(temaApp.texto)
            .panelAncladoTerminal(visible: temaApp.esTerminal && mostrarOrden, margen: 45, cerrar: { mostrarOrden = false }) {
                PanelOrden(vm: vm, lista: .tiempos, diseno: .terminal)
            }
            .navigationTitle("Tiempos")
            .toolbar(temaApp.esTerminal ? .hidden : .automatic, for: .navigationBar)
            .safeAreaInset(edge: .top, spacing: 0) {
                if temaApp.esTerminal { cabeceraTerminal }
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(
                        VistaHistorialTiempo.accion(muestraCuadricula: mostrarCuadricula),
                        systemImage: VistaHistorialTiempo.icono(muestraCuadricula: mostrarCuadricula)
                    ) { mostrarCuadricula.toggle() }
                    .labelStyle(.iconOnly)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Ordenar", systemImage: "arrow.up.arrow.down") { mostrarOrden = true }
                        .popover(isPresented: Binding(
                            get: { !temaApp.esTerminal && mostrarOrden },
                            set: { if !temaApp.esTerminal { mostrarOrden = $0 } }
                        ), arrowEdge: .top) {
                            PanelOrden(vm: vm, lista: .tiempos)
                        }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Eliminar tiempos", systemImage: "trash", role: .destructive) { seguridad = true }
                }
            }
            .alert("Eliminar tiempos", isPresented: Binding(
                get: { !temaApp.esTerminal && seguridad },
                set: { if !temaApp.esTerminal { seguridad = $0 } }
            )) {
                Button("Eliminar", role: .destructive) { vm.eliminarTodosTiempos() }
                Button("Cancelar", role: .cancel) {}
            } message: {
                Text("¿Seguro que quieres eliminar TODOS tus tiempos?")
            }
            .toolbarBackground(temaApp.fondo, for: .navigationBar)
            .toolbarColorScheme(temaApp.colorScheme, for: .navigationBar)
            .hojaTerminal(item: $detalleSeleccionado, tema: temaApp) { detalle in
                TiempoDetalleView(
                    tiempo: detalle.tiempo,
                    categoria: detalle.categoria,
                    edicion: .init(
                        aplicarPenalizacion: { vm.establecerPenalizacion($0, tiempoID: detalle.id) },
                        eliminar: {
                            vm.eliminarTiempoSeleccionado(tiempo: detalle.tiempo)
                            detalleSeleccionado = nil
                        }
                    )
                )
            }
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

    private var cabeceraTerminal: some View {
        let paleta = temaApp.paletaTerminal
        let cantidad = Text(" \(vm.tiemposRecorrer.count)").foregroundColor(paleta.oro)
        return PestanaTerminal(titulo: Text("\(Text("Tiempos"))\(cantidad)")) {
            BotonTerminal(VistaHistorialTiempo.accion(muestraCuadricula: mostrarCuadricula),
                          icono: VistaHistorialTiempo.icono(muestraCuadricula: mostrarCuadricula)) {
                mostrarCuadricula.toggle()
            }
            BotonTerminal("Ordenar", icono: "arrow.up.arrow.down", color: paleta.oro) { mostrarOrden = true }
            BotonTerminal("Eliminar tiempos", icono: "trash", color: paleta.rojo) { seguridad = true }
                .disabled(vm.tiemposRecorrer.isEmpty)
        }
    }

    private var vacioTerminal: some View {
        VacioTerminal(icono: "stopwatch", titulo: "Aún no hay tiempos",
                      descripcion: "Tus tiempos aparecerán aquí después de tu primera resolución.",
                      ocupaAlto: true)
            .padding(.horizontal, 16)
            .padding(.vertical, 28)
            .padding(.bottom, 72)
    }

    private var listaTerminal: some View {
        let paleta = temaApp.paletaTerminal
        return ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(vm.tiemposRecorrer) { tiempo in
                    VStack(spacing: 0) {
                        TiempoRowView(tiempo: tiempo) { abrirDetalle(tiempo) }
                        if tiempo.id != vm.tiemposRecorrer.last?.id {
                            paleta.divisor.frame(height: 1)
                        }
                    }
                }
            }
            .padding(.horizontal, 12)
            .panelTerminal(paleta)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .animation(animacionOrden, value: vm.tiemposRecorrer.map(\.id))
        }
        .contentMargins(.bottom, 72, for: .scrollContent)
        .scrollIndicators(.hidden)
    }

    private var animacionOrden: Animation? {
        guard temaApp.esTerminal, !reducirMovimiento else { return nil }
        return .interpolatingSpring(stiffness: 380, damping: 2 * 0.82 * sqrt(380))
    }

    private var lista: some View {
        List {
            if vm.tiemposRecorrer.isEmpty {
                ContentUnavailableView("Aún no hay tiempos", systemImage: "stopwatch", description: Text("Tus tiempos aparecerán aquí después de tu primera resolución."))
                    .foregroundStyle(temaApp.texto)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            } else {
                Section {
                    ForEach(vm.tiemposRecorrer, id: \.id) { tiempo in
                        TiempoRowView(tiempo: tiempo) { abrirDetalle(tiempo) }
                            .listRowBackground(temaApp.superficie)
                            .listRowSeparatorTint(temaApp.linea)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .id(temaApp)
        .scrollContentBackground(.hidden)
    }

    private func abrirDetalle(_ tiempo: Tiempo) {
        detalleSeleccionado = DetalleSeleccionado(tiempo: tiempo, categoria: tiempo.categoria ?? vm.sesionActual.categoria)
    }

}

#Preview { ContentView() }
