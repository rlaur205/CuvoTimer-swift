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
    @State private var opacidadCuadriculaDiario = 1.0

    var body: some View {
        NavigationStack {
            Group {
                if temaApp.esDiario || temaApp.esArcade || temaApp.esTicket || temaApp.esPlano {
                    listaDiario
                } else if mostrarCuadricula && !vm.tiemposRecorrer.isEmpty {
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
            .background {
                if temaApp.esPlano { FondoPlano(paleta: temaApp.paletaPlano).ignoresSafeArea() }
                else if temaApp.esTicket { FondoTicket(paleta: temaApp.paletaTicket).ignoresSafeArea() }
                else if temaApp.esArcade { FondoArcade(paleta: temaApp.paletaArcade).ignoresSafeArea() }
                else if temaApp.esDiario { FondoPapelDiario(paleta: temaApp.paletaDiario).ignoresSafeArea() }
                else { temaApp.fondo.ignoresSafeArea() }
            }
            .foregroundStyle(temaApp.texto)
            .panelAncladoTerminal(visible: (temaApp.esTerminal || temaApp.esDiario || temaApp.esArcade || temaApp.esTicket || temaApp.esPlano) && mostrarOrden, margen: 45, cerrar: { mostrarOrden = false }) {
                PanelOrden(vm: vm, lista: .tiempos, diseno: temaApp.esPlano ? .plano : temaApp.esTicket ? .ticket : temaApp.esArcade ? .arcade : temaApp.esDiario ? .diario : .terminal)
            }
            .navigationTitle("Tiempos")
            .toolbar(temaApp.esTerminal || temaApp.esDiario || temaApp.esArcade || temaApp.esTicket || temaApp.esPlano ? .hidden : .automatic, for: .navigationBar)
            .safeAreaInset(edge: .top, spacing: 0) {
                if temaApp.esTerminal { cabeceraTerminal }
                if temaApp.esDiario { cabeceraDiario }
                if temaApp.esPlano {
                    CabeceraPlano(titulo: "Tiempos", subtitulo: Text("\(vm.tiemposRecorrer.count) Solves")) {
                        HerramientaPlano(titulo: VistaHistorialTiempo.accion(muestraCuadricula: mostrarCuadricula),
                                         icono: VistaHistorialTiempo.icono(muestraCuadricula: mostrarCuadricula)) { mostrarCuadricula.toggle() }
                        HerramientaPlano(titulo: "Ordenar", icono: "arrow.up.arrow.down", color: temaApp.paletaPlano.amarillo) { mostrarOrden = true }
                        HerramientaPlano(titulo: "Eliminar tiempos", icono: "trash", color: temaApp.paletaPlano.coral) { seguridad = true }
                            .disabled(vm.tiemposRecorrer.isEmpty)
                    }
                }
                if temaApp.esTicket {
                    CabeceraTicket(titulo: "Tiempos", subtitulo: Text("\(vm.tiemposRecorrer.count) Solves")) {
                        BotonIconoTicket(titulo: VistaHistorialTiempo.accion(muestraCuadricula: mostrarCuadricula),
                                         icono: VistaHistorialTiempo.icono(muestraCuadricula: mostrarCuadricula), tinta: .indigo) { mostrarCuadricula.toggle() }
                        BotonIconoTicket(titulo: "Ordenar", icono: "arrow.up.arrow.down", tinta: .oro) { mostrarOrden = true }
                        BotonIconoTicket(titulo: "Eliminar tiempos", icono: "trash") { seguridad = true }
                            .disabled(vm.tiemposRecorrer.isEmpty)
                    }
                }
                if temaApp.esArcade {
                    CabeceraArcade(titulo: "Tiempos", subtitulo: Text("\(vm.tiemposRecorrer.count) Solves")) {
                        ArcadePulsador(titulo: VistaHistorialTiempo.accion(muestraCuadricula: mostrarCuadricula),
                                       icono: VistaHistorialTiempo.icono(muestraCuadricula: mostrarCuadricula), tinta: .cian) { mostrarCuadricula.toggle() }
                        ArcadePulsador(titulo: "Ordenar", icono: "arrow.up.arrow.down", tinta: .amarillo) { mostrarOrden = true }
                        ArcadePulsador(titulo: "Eliminar tiempos", icono: "trash", tinta: .rojo) { seguridad = true }
                            .disabled(vm.tiemposRecorrer.isEmpty)
                    }
                }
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
                            get: { !temaApp.esTerminal && !temaApp.esDiario && !temaApp.esArcade && !temaApp.esTicket && !temaApp.esPlano && mostrarOrden },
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
                get: { !temaApp.esTerminal && !temaApp.esDiario && !temaApp.esArcade && !temaApp.esPlano && seguridad },
                set: { if !temaApp.esTerminal { seguridad = $0 } }
            )) {
                Button("Eliminar", role: .destructive) { vm.eliminarTodosTiempos() }
                Button("Cancelar", role: .cancel) {}
            } message: {
                Text("¿Seguro que quieres eliminar TODOS tus tiempos?")
            }
            .fondoNavegacion(temaApp)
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

    private var cabeceraDiario: some View {
        CabeceraDiario(titulo: "Tiempos", subtitulo: Text("\(vm.tiemposRecorrer.count) Solves")) {
            SelloDiario(titulo: VistaHistorialTiempo.accion(muestraCuadricula: mostrarCuadricula),
                        icono: VistaHistorialTiempo.icono(muestraCuadricula: mostrarCuadricula), tinta: .cobalto) {
                mostrarCuadricula.toggle()
            }
            SelloDiario(titulo: "Ordenar", icono: "arrow.up.arrow.down", tinta: .ocre) { mostrarOrden = true }
            SelloDiario(titulo: "Eliminar tiempos", icono: "trash", tinta: .bermellon) { seguridad = true }
                .disabled(vm.tiemposRecorrer.isEmpty)
        }
        .background { FondoPapelDiario(paleta: temaApp.paletaDiario).ignoresSafeArea(edges: .top) }
    }

    @ViewBuilder
    private var listaDiario: some View {
        if vm.tiemposRecorrer.isEmpty {
            if temaApp.esPlano {
                VStack(spacing: 8) {
                    Text("Aún no hay tiempos").font(FuentePlano.titulo(22))
                    Text("Registra tu primer tiempo en el cronómetro.").font(FuentePlano.cuerpo(13.5))
                }
                .multilineTextAlignment(.center).padding(24).frame(maxWidth: .infinity)
                .marcoPlano(temaApp.paletaPlano).padding(24).frame(maxHeight: .infinity).padding(.bottom, 78)
            } else {
            VStack(spacing: 8) {
                Text("Aún no hay tiempos").font(FuenteDiario.negrita.font(21))
                Text("Registra tu primer tiempo en el cronómetro.")
                    .font(FuenteDiario.cursiva.font(14))
                    .foregroundStyle(temaApp.paletaDiario.secundario)
            }
            .multilineTextAlignment(.center)
            .padding(24)
            .frame(maxWidth: .infinity)
            .recorteDiario(temaApp.paletaDiario, doble: true)
            .padding(16)
            .frame(maxHeight: .infinity)
            .padding(.bottom, 76)
            }
        } else {
            ScrollView {
                if mostrarCuadricula {
                    CuadriculaTiempos(tiempos: vm.tiemposRecorrer, diseno: temaApp.esPlano ? .plano : temaApp.esTicket ? .ticket : temaApp.esArcade ? .arcade : .diario, abrirDetalle: abrirDetalle)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .opacity(temaApp.esDiario ? opacidadCuadriculaDiario : 1)
                } else {
                    LazyVStack(spacing: 8) {
                        ForEach(vm.tiemposRecorrer) { tiempo in
                            TiempoRowView(tiempo: tiempo) { abrirDetalle(tiempo) }
                                .transition(reducirMovimiento ? .identity : .terminalElementoLista)
                        }
                        .animation(temaApp.esDiario && !reducirMovimiento ? .terminalResorte : nil,
                                   value: vm.tiemposRecorrer.map(\.id))
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                }
            }
            .animation(temaApp.esDiario ? nil : animacionOrden, value: vm.tiemposRecorrer.map(\.id))
            .onChange(of: vm.ordenTiempos.criterio) { _, _ in animarCuadriculaDiario() }
            .onChange(of: vm.ordenTiempos.direccion) { _, _ in animarCuadriculaDiario() }
            .contentMargins(.bottom, 76, for: .scrollContent)
            .scrollIndicators(.hidden)
        }
    }

    private func animarCuadriculaDiario() {
        guard temaApp.esDiario, mostrarCuadricula, !reducirMovimiento else { return }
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
                    .transition(reducirMovimiento ? .identity : .terminalElementoLista)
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
        guard (temaApp.esTerminal || temaApp.esDiario || temaApp.esPlano), !reducirMovimiento else { return nil }
        return .terminalResorte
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
