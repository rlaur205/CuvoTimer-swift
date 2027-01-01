import SwiftUI

struct HorizonteSesiones: View {
    @ObservedObject var vm: RubikViewModel
    @Environment(\.horizonte) private var paleta
    @State private var mostrarFormulario = false
    @State private var mostrarOrden = false
    @State private var porEliminar: Sesion?
    private var movimiento = Movimiento()
    @Namespace private var indicador
    private var disposicion = MovimientoDisposicion()

    var body: some View {
        HorizontePantalla(alturaPaisaje: 118, sutil: true, margenSuperior: 13) {
            HorizonteEncabezado(titulo: "Sesiones", contador: vm.tiemposPrincipal.count) {
                HStack(spacing: 8) {
                    IconoBotonHorizonte(titulo: "Ordenar sesiones", icono: "arrow.up.arrow.down", colorAcento: paleta.lavanda) {
                        mostrarOrden = true
                    }
                    .popover(isPresented: $mostrarOrden, arrowEdge: .top) {
                        PanelOrden(vm: vm, lista: .sesiones, diseno: .horizonte)
                    }

                    IconoBotonHorizonte(titulo: "Nueva sesión", icono: "plus", destacado: true) {
                        mostrarFormulario = true
                    }
                }
            }
            .padding(.top, -3)

            LazyVStack(spacing: 10) {
                ForEach(vm.sesionesOrdenadas) { sesion in
                    HorizonteFilaSesion(sesion: sesion, activa: sesion.id == vm.sesionActual.id, indicador: indicador,
                                         disposicion: disposicion, seleccionar: { vm.seleccionarSesion(sesion) },
                                         eliminar: { porEliminar = sesion })
                        .transition(movimiento.transicion(RespuestaMovimiento.elemento))
                }
            }
            .padding(.top, -4)
        }
        .animarMovimiento(.estructura, valor: vm.sesionesOrdenadas.map(\.id))
        .animarMovimiento(.estructura, valor: vm.sesionActual.id)
        .sheet(isPresented: $mostrarFormulario) {
            HorizonteNuevaSesion(crear: vm.crearSesion)
        }
        .sheet(item: $porEliminar) { sesion in
            if vm.tiemposPrincipal.count > 1 {
                ConfirmacionHorizonte(
                    titulo: "Eliminar sesión",
                    mensaje: "Se eliminará «\(sesion.nombre)» junto con todos sus tiempos.",
                    accionTitulo: "Eliminar"
                ) {
                    vm.borrarCategoria(sesionAEliminar: sesion)
                }
            } else {
                HorizontePanel(titulo: "Eliminar sesión") {
                    Text("Debe quedar al menos una sesión.")
                        .foregroundStyle(paleta.secundario)
                }
                .presentationDetents([.height(200), .medium])
            }
        }
    }

}

struct HorizonteFilaSesion: View {
    let sesion: Sesion
    let activa: Bool
    let indicador: Namespace.ID
    let disposicion: MovimientoDisposicion
    let seleccionar: () -> Void
    let eliminar: () -> Void
    @ScaledMetric(relativeTo: .title3) private var nombreTamano: CGFloat = 23
    @ScaledMetric(relativeTo: .caption) private var detalleTamano: CGFloat = 13.8
    @Environment(\.horizonte) private var paleta
    private var movimiento = Movimiento()

    var body: some View {
        Button {
            disposicion.cambiar { seleccionar() }
        } label: {
            HStack(spacing: 12) {
                IconoPuzzle(categoria: sesion.categoria, size: 28, multiplicadorTrazo: 1.45)
                    .foregroundStyle(activa ? paleta.textoSobreAcento : paleta.acento)
                    .frame(width: 48, height: 48)
                    .background(
                        activa ? paleta.acento : paleta.acento.opacity(paleta.oscura ? 0.16 : 0.10),
                        in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                    )
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 3) {
                    Text(sesion.nombre)
                        .font(.system(size: nombreTamano, weight: .bold, design: .serif))
                        .foregroundStyle(paleta.texto)
                    Text("\(sesion.categoria) · \(sesion.tiempos.count) resoluciones")
                        .font(.system(size: detalleTamano).monospacedDigit())
                        .foregroundStyle(paleta.secundario)
                        .accessibilityLabel("\(sesion.categoria), \(sesion.tiempos.count) tiempos")
                }

                Spacer(minLength: 4)

                EspacioIndicadorSesion {
                    if activa {
                        Image(systemName: "checkmark")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(paleta.acento)
                            .frame(width: 28, height: 28)
                            .background(paleta.acento.opacity(paleta.oscura ? 0.18 : 0.12), in: Circle())
                            .geometriaMovimiento("activa", en: indicador, propiedades: disposicion.propiedades)
                            .transition(movimiento.transicion(.opacity))
                    }
                }
            }
            .padding(13)
            .superficieHorizonte(
                radio: 16,
                bordeAcento: activa,
                relleno: activa ? paleta.superficie : nil
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(activa ? .isSelected : [])
        .contextMenu {
            Button("Eliminar sesión", systemImage: "trash", role: .destructive, action: eliminar)
        }
    }
}

struct HorizonteNuevaSesion: View {
    @ScaledMetric(relativeTo: .caption) private var tamanoEtiquetaPuzzle: CGFloat = 14.4
    let crear: (String, String) -> Bool
    var fases: AnyView? = nil
    var permiteCrear = true
    @Environment(\.horizonte) private var paleta
    @Environment(\.dismiss) private var cerrar
    @State private var nombre = ""
    @State private var puzzle = "3x3"
    @State private var evento = "3x3"
    @State private var alturaFormulario = AlturaFormularioSesion()
    @FocusState private var editandoNombre: Bool
    private var puzzleActual: PuzzleOption? { puzzleList.first { $0.id == puzzle } }

    var body: some View {
        let rellenoVertical: CGFloat = fases == nil ? 14 : 10
        VStack(spacing: 0) {
            HorizontePanel(
                titulo: "Nueva sesión", conPaisaje: true, alturaContenido: $alturaFormulario.contenido,
                margenSuperior: margenSuperiorCrearSesion, margenInferior: 0, muestraCerrar: false, muestraFondo: false,
                separacion: fases == nil ? 16 : 8
            ) {
                BotonCerrarNuevaSesion(diseno: .horizonte) { cerrar() }
            } contenido: {
                HorizonteSeccion(titulo: "Nombre", tono: .lavanda, rellenoVertical: rellenoVertical) {
                    TextField(
                        "",
                        text: $nombre,
                        prompt: Text("Nombre de la sesión").foregroundStyle(paleta.terciario)
                    )
                    .foregroundStyle(paleta.texto)
                    .tint(paleta.acento)
                    .focused($editandoNombre)
                    .submitLabel(.done)
                    .onSubmit { editandoNombre = false }
                    .padding(.horizontal, 12)
                    .frame(minHeight: 46)
                    .background(paleta.superficieSecundaria, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(nombre.count >= limiteNombreSesion ? paleta.peligro : paleta.borde, lineWidth: 1)
                        }
                        .accessibilityIdentifier("horizonte-nombre-sesion")
                        .onChange(of: nombre) { anterior, nuevo in
                            nombre = limitarEdicionNombreSesion(anterior: anterior, nuevo: nuevo)
                        }
                }

                HorizonteSeccion(titulo: "Puzzle", tono: .dorado, rellenoVertical: rellenoVertical) {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: columnasPuzzleSesion), spacing: 8) {
                        ForEach(puzzleList) { opcion in
                            botonPuzzle(opcion)
                        }
                    }
                    .animarMovimiento(.estructura, valor: puzzle)

                    if let opcion = puzzleActual, opcion.eventos.count > 1 {
                        VStack(alignment: .leading, spacing: 12) {
                            HorizonteSeparador()
                            HStack(spacing: 8) {
                                ForEach(opcion.eventos) { opcionEvento in
                                    let elegido = evento == opcionEvento.id
                                    Button {
                                        evento = opcionEvento.id
                                    } label: {
                                        Text(LocalizedStringKey(opcionEvento.nombre))
                                            .font(.system(size: 13, weight: .semibold))
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.75)
                                            .frame(maxWidth: .infinity)
                                    }
                                    .buttonStyle(BotonHorizonte(estilo: elegido ? .primario : .secundario, margenHorizontal: 6))
                                    .accessibilityAddTraits(elegido ? .isSelected : [])
                                }
                            }
                        }
                        .transition(.selectorEventosSesion)
                    }
                }
                fases

                Button {
                    if crear(nombre, evento) { cerrar() }
                } label: {
                    Text("Crear sesión")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(BotonCrearSesionRedondeado(
                    acento: paleta.acento, tinta: paleta.textoSobreAcento,
                    superficie: paleta.superficieSolida, tintaDesactivada: paleta.texto, radio: 10
                ))
                .disabled(!permiteCrear || nombre.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .modifier(MargenAccionHorizonteSesion(esFormularioSplits: fases != nil))
            }
            .animarMovimiento(.seleccion, valor: evento)

        }
        .background {
            HorizonteFondoPintura(paleta: paleta, opacidadTextura: paleta.opacidadTexturaHoja)
        }
        .presentationBackground(paleta.fondo)
        .animarCambioFormularioSesion(alCambiar: (puzzleActual?.eventos.count ?? 0) > 1)
        .ajustarAlturaHojaSesion(alturaFormulario, inicial: 580)
        .presentationDragIndicator(.visible)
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
                    .font(.system(size: tamanoEtiquetaPuzzle, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .foregroundStyle(seleccionada ? paleta.textoSobreAcento : paleta.texto)
            .background(
                seleccionada ? paleta.acento : paleta.superficieSecundaria.opacity(0.55),
                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(seleccionada ? paleta.acento : paleta.borde, lineWidth: 1)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(seleccionada ? .isSelected : [])
    }
}

private struct MargenAccionHorizonteSesion: ViewModifier {
    let esFormularioSplits: Bool

    @ViewBuilder func body(content: Content) -> some View {
        if esFormularioSplits { content.padding(.bottom, 16) } else {
            content.margenBotonCrearSesion(espaciado: 16, salidaSuperior: 0.5)
        }
    }
}
