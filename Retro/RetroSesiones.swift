import SwiftUI

struct RetroSesiones: View {
    @ObservedObject var vm: RubikViewModel
    @Environment(\.retro) private var paleta
    @State private var mostrarFormulario = false
    @State private var mostrarOrden = false
    @State private var porEliminar: Sesion?
    @Namespace private var selloActivo
    private var movimiento = Movimiento()

    var body: some View {
        PantallaRetro(margenSuperior: 13) {
            EncabezadoRetro(titulo: "Sesiones", contador: vm.tiemposPrincipal.count) {
                HStack(spacing: 6) {
                    IconoBotonRetro(titulo: "Ordenar sesiones", icono: "arrow.up.arrow.down", relleno: paleta.lavanda) {
                        mostrarOrden = true
                    }
                    .popover(isPresented: $mostrarOrden, arrowEdge: .top) {
                        PanelOrden(vm: vm, lista: .sesiones, diseno: .retro)
                    }
                    IconoBotonRetro(titulo: "Nueva sesión", icono: "plus", relleno: paleta.lima) {
                        mostrarFormulario = true
                    }
                }
            }
            .padding(.top, -1)
            ForEach(Array(vm.sesionesOrdenadas.enumerated()), id: \.element.id) { indice, sesion in
                RetroFilaSesion(sesion: sesion, activa: sesion.id == vm.sesionActual.id, selloActivo: selloActivo,
                                seleccionar: { vm.seleccionarSesion(sesion) }, eliminar: { porEliminar = sesion })
                    .padding(.top, indice == 0 ? -1 : 0)
                    .transition(movimiento.transicion(RespuestaMovimiento.elemento))
            }
        }
        .animarMovimiento(.estructura, valor: vm.sesionActual.id)
        .animarMovimiento(.estructura, valor: vm.sesionesOrdenadas.map(\.id))
        .sheet(isPresented: $mostrarFormulario) {
            RetroNuevaSesion(crear: vm.crearSesion)
        }
        .sheet(item: $porEliminar) { sesion in
            if vm.tiemposPrincipal.count > 1 {
                ConfirmacionRetro(
                    titulo: "Eliminar sesión",
                    mensaje: "Se eliminará «\(sesion.nombre)» junto con todos sus tiempos.",
                    accionTitulo: "Eliminar"
                ) { vm.borrarCategoria(sesionAEliminar: sesion) }
            } else {
                PanelRetro(titulo: "Eliminar sesión") {
                    Text("Debe quedar al menos una sesión.")
                }
                .presentationDetents([.medium])
            }
        }
    }

}

struct RetroFilaSesion: View {
    let sesion: Sesion
    let activa: Bool
    let selloActivo: Namespace.ID
    let seleccionar: () -> Void
    let eliminar: () -> Void
    @Environment(\.retro) private var paleta
    private var movimiento = Movimiento()

    var body: some View {
        Button(action: seleccionar) {
            HStack(spacing: 10) {
                IconoPuzzle(categoria: sesion.categoria, size: 30, multiplicadorTrazo: 1.55)
                    .foregroundStyle(paleta.tinta)
                    .frame(width: 50, height: 50)
                    .cajaRetro(activa ? paleta.coral : paleta.lavanda, relieve: false, radio: 11)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text(sesion.nombre).font(.title3.weight(.black))
                    Text("\(sesion.categoria) · \(sesion.tiempos.count) resoluciones")
                        .font(.system(.subheadline, design: .monospaced, weight: .semibold))
                        .foregroundStyle(paleta.texto)
                        .accessibilityLabel("\(sesion.categoria), \(sesion.tiempos.count) tiempos")
                }
                Spacer(minLength: 3)
                EspacioIndicadorSesion {
                    if activa {
                        Image(systemName: "checkmark")
                            .font(.system(size: 14, weight: .heavy))
                            .foregroundStyle(paleta.tinta)
                            .frame(width: 28, height: 28)
                            .cajaRetro(paleta.coral, relieve: false, radio: 7)
                            .geometriaMovimiento("activa", en: selloActivo, propiedades: .position)
                            .transition(movimiento.transicion(.identity))
                    }
                }
            }
            .padding(11)
            .contentShape(Rectangle())
            .cajaRetro()
        }
        .buttonStyle(PulsacionPlana())
        .accessibilityAddTraits(activa ? .isSelected : [])
        .contextMenu {
            Button("Eliminar sesión", systemImage: "trash", role: .destructive, action: eliminar)
        }
    }
}

struct RetroNuevaSesion: View {
    @ScaledMetric(relativeTo: .caption2) private var tamanoEtiquetaPuzzle: CGFloat = 13.2
    let crear: (String, String) -> Bool
    var fases: AnyView? = nil
    var permiteCrear = true
    @Environment(\.retro) private var paleta
    @Environment(\.dismiss) private var cerrar
    @State private var nombre = ""
    @State private var puzzle = "3x3"
    @State private var evento = "3x3"
    @State private var alturaFormulario = AlturaFormularioSesion()
    @FocusState private var editandoNombre: Bool
    private var puzzleActual: PuzzleOption? { puzzleList.first { $0.id == puzzle } }

    var body: some View {
        let rellenoVertical: CGFloat = fases == nil ? 13 : 9
        PanelRetro(
            titulo: "Nueva sesión", alturaContenido: $alturaFormulario.contenido, margenInferior: 0, muestraCerrar: false,
            margenSuperior: margenSuperiorCrearSesion - margenExteriorPanelRetro,
            separacion: fases == nil ? 17 : 8
        ) {
            BotonCerrarNuevaSesion(diseno: .retro) { cerrar() }
        } contenido: {
            SeccionRetro(titulo: "NOMBRE", color: paleta.amarillo, rellenoVertical: rellenoVertical) {
                TextField("Nombre de la sesión", text: $nombre)
                    .font(.system(.body, design: .monospaced, weight: .semibold))
                    .focused($editandoNombre)
                    .submitLabel(.done)
                    .onSubmit { editandoNombre = false }
                    .padding(10)
                    .cajaRetro(relieve: false)
                    .overlay {
                        if nombre.count >= limiteNombreSesion {
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .strokeBorder(Color.red, lineWidth: 1.6)
                                .allowsHitTesting(false)
                        }
                    }
                    .accessibilityIdentifier("retro-nombre-sesion")
                    .onChange(of: nombre) { anterior, nuevo in
                        nombre = limitarEdicionNombreSesion(anterior: anterior, nuevo: nuevo)
                    }
            }
            SeccionRetro(titulo: "PUZZLE", color: paleta.lavanda, rellenoVertical: rellenoVertical) {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 7), count: columnasPuzzleSesion), spacing: 7) {
                    ForEach(puzzleList) { opcion in
                        botonPuzzle(opcion)
                    }
                }
                .animarMovimiento(.estructura, valor: puzzle)

                if let opcion = puzzleActual, opcion.eventos.count > 1 {
                    HStack(spacing: 8) {
                        ForEach(opcion.eventos) { opcionEvento in
                            Button {
                                evento = opcionEvento.id
                            } label: {
                                Text(LocalizedStringKey(opcionEvento.nombre))
                                    .font(.system(size: 13, weight: .heavy, design: .monospaced))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.75)
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(BotonRetro(relleno: evento == opcionEvento.id ? paleta.menta : nil, margenHorizontal: 6))
                            .accessibilityAddTraits(evento == opcionEvento.id ? .isSelected : [])
                        }
                    }
                    .transition(.selectorEventosSesion)
                }
            }
            // Reserva el espacio que ocupa el relieve de la tarjeta.
            .padding(.bottom, 4)
            .animarMovimiento(.seleccion, valor: evento)

            fases

            Button {
                if crear(nombre, evento) { cerrar() }
            } label: {
                Text("Crear sesión").frame(maxWidth: .infinity, minHeight: 48)
            }
            .buttonStyle(BotonRetro(relleno: paleta.lima, atenuaDeshabilitado: false))
            .disabled(!puedeCrear)
            .compositingGroup()
            .opacity(puedeCrear ? 1 : 0.45)
            .padding(.bottom, fases == nil ? 0 : 16)
            .modifier(MargenAccionRetroSesion(esFormularioSplits: fases != nil))
        }
        .animarCambioFormularioSesion(alCambiar: (puzzleActual?.eventos.count ?? 0) > 1)
        .ajustarAlturaHojaSesion(alturaFormulario, inicial: 580, extra: margenExteriorPanelRetro)
        .presentationDragIndicator(.visible)
    }

    private var puedeCrear: Bool {
        permiteCrear && !nombre.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func botonPuzzle(_ opcion: PuzzleOption) -> some View {
        let seleccionada = opcion.id == puzzle
        return Button {
            if !seleccionada {
                puzzle = opcion.id
                evento = opcion.eventos[0].id
            }
        } label: {
            ContenidoPuzzleSesion(nombre: opcion.display) {
                IconoPuzzle(categoria: opcion.id, size: tamanoIconoPuzzleSesion, multiplicadorTrazo: 1.3)
            } etiqueta: { nombreVisible in
                Text(verbatim: nombreVisible)
                    .font(.system(size: tamanoEtiquetaPuzzle, weight: .bold, design: .monospaced))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .foregroundStyle(seleccionada ? paleta.tinta : paleta.texto)
            .contentShape(Rectangle())
            .cajaRetro(seleccionada ? paleta.lima : nil, relieve: false, radio: 11)
        }
        .buttonStyle(PulsacionPlana())
        .accessibilityAddTraits(seleccionada ? .isSelected : [])
    }
}

private struct MargenAccionRetroSesion: ViewModifier {
    let esFormularioSplits: Bool

    @ViewBuilder func body(content: Content) -> some View {
        if esFormularioSplits { content } else {
            content.margenBotonCrearSesion(espaciado: 17, salidaSuperior: 1, salidaInferior: 4)
        }
    }
}
