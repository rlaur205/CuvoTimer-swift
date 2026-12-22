import SwiftUI

struct HorizonteSesiones: View {
    @ScaledMetric(relativeTo: .title3) private var nombreTamano: CGFloat = 23
    @ScaledMetric(relativeTo: .caption) private var detalleTamano: CGFloat = 13.8
    @ObservedObject var vm: RubikViewModel
    @Environment(\.horizonte) private var paleta
    @State private var mostrarFormulario = false
    @State private var mostrarOrden = false
    @State private var porEliminar: Sesion?
    private var movimiento = Movimiento()
    @Namespace private var indicador
    private var disposicion = MovimientoDisposicion()

    var body: some View {
        HorizontePantalla(alturaPaisaje: 118, sutil: true) {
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

            LazyVStack(spacing: 10) {
                ForEach(vm.sesionesOrdenadas) { sesion in
                    fila(sesion)
                        .transition(movimiento.transicion(RespuestaMovimiento.elemento))
                }
            }
        }
        .animarMovimiento(.estructura, valor: vm.sesionesOrdenadas.map(\.id))
        .animarMovimiento(.estructura, valor: vm.sesionActual.id)
        .sheet(isPresented: $mostrarFormulario) {
            HorizonteNuevaSesion(vm: vm)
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

    private func fila(_ sesion: Sesion) -> some View {
        let activa = vm.sesionActual.id == sesion.id
        return Button {
            disposicion.cambiar { vm.seleccionarSesion(sesion) }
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

                if activa {
                    HStack(spacing: 4) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: detalleTamano))
                        Text("Activa")
                            .font(.system(size: detalleTamano, weight: .semibold))
                    }
                    .foregroundStyle(paleta.acento)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(paleta.acento.opacity(paleta.oscura ? 0.18 : 0.12), in: Capsule())
                    .geometriaMovimiento("activa", en: indicador, propiedades: disposicion.propiedades)
                    .transition(movimiento.transicion(.opacity))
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
            Button("Eliminar sesión", systemImage: "trash", role: .destructive) { porEliminar = sesion }
        }
    }
}

private struct HorizonteNuevaSesion: View {
    @ObservedObject var vm: RubikViewModel
    @Environment(\.horizonte) private var paleta
    @Environment(\.dismiss) private var cerrar
    @State private var nombre = ""
    @State private var puzzle = "3x3"
    @State private var evento = "3x3"
    @FocusState private var editandoNombre: Bool

    var body: some View {
        HorizontePanel(titulo: "Nueva sesión", conPaisaje: true) {
            HorizonteSeccion(titulo: "Nombre", tono: .lavanda) {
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
                            .strokeBorder(paleta.borde, lineWidth: 1)
                    }
                    .accessibilityIdentifier("horizonte-nombre-sesion")
                    .onChange(of: nombre) { _, nuevo in
                        if nuevo.count > 10 { nombre = String(nuevo.prefix(10)) }
                    }

                Text("\(nombre.count)/10")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(paleta.secundario)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }

            HorizonteSeccion(titulo: "Puzzle", tono: .dorado) {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 66), spacing: 8)], spacing: 8) {
                    ForEach(puzzleList) { opcion in
                        botonPuzzle(opcion)
                    }
                }

                if let opcion = puzzleList.first(where: { $0.id == puzzle }), opcion.eventos.count > 1 {
                    HorizonteSeparador()
                    VStack(spacing: 8) {
                        ForEach(opcion.eventos) { opcionEvento in
                            let elegido = evento == opcionEvento.id
                            Button {
                                evento = opcionEvento.id
                            } label: {
                                HStack {
                                    Text(LocalizedStringKey(opcionEvento.nombre))
                                    Spacer()
                                    if !opcionEvento.badge.isEmpty {
                                        Text(opcionEvento.badge)
                                            .font(.caption)
                                            .foregroundStyle(elegido ? paleta.textoSobreAcento.opacity(0.85) : paleta.secundario)
                                    }
                                    if elegido {
                                        Image(systemName: "checkmark")
                                    }
                                }
                            }
                            .buttonStyle(BotonHorizonte(estilo: elegido ? .primario : .secundario))
                            .accessibilityAddTraits(elegido ? .isSelected : [])
                        }
                    }
                }
            }
        }
        .animarMovimiento(.estructura, valor: puzzle)
        .animarMovimiento(.seleccion, valor: evento)
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 0) {
                HorizonteSeparador()
                Button {
                    if vm.crearSesion(nombre: nombre, categoria: evento) { cerrar() }
                } label: {
                    Text("Crear sesión")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(BotonHorizonte(estilo: .primario))
                .disabled(nombre.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
            }
            .background(paleta.fondoInferior.opacity(0.92))
        }
    }

    private func botonPuzzle(_ opcion: PuzzleOption) -> some View {
        let seleccionada = opcion.id == puzzle
        return Button {
            if !seleccionada {
                puzzle = opcion.id
                evento = opcion.eventos[0].id
            }
        } label: {
            VStack(spacing: 5) {
                IconoPuzzle(categoria: opcion.id, size: 24, multiplicadorTrazo: 1.3)
                Text(opcion.display)
                    .font(.caption2.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .foregroundStyle(seleccionada ? paleta.textoSobreAcento : paleta.texto)
            .frame(maxWidth: .infinity, minHeight: 62)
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
