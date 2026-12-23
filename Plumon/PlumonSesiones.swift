import SwiftUI

struct PlumonSesiones: View {
    @ScaledMetric(relativeTo: .title3) private var nombreTamano: CGFloat = 24
    @ScaledMetric(relativeTo: .caption) private var categoriaTamano: CGFloat = 14.4
    @ScaledMetric(relativeTo: .headline) private var conteoTamano: CGFloat = 20.4
    @ScaledMetric(relativeTo: .caption2) private var solvesTamano: CGFloat = 13.2
    @ObservedObject var vm: RubikViewModel
    @Environment(\.plumon) private var paleta
    @State private var mostrarFormulario = false
    @State private var mostrarOrden = false
    @State private var porEliminar: Sesion?
    private var movimiento = Movimiento()
    @Namespace private var indicador
    private var disposicion = MovimientoDisposicion()

    var body: some View {
        let sesiones = vm.sesionesOrdenadas
        PlumonPantalla {
            PlumonEncabezado(titulo: "Sesiones", contador: vm.tiemposPrincipal.count) {
                HStack(spacing: 8) {
                    IconoBotonPlumon(
                        titulo: "Ordenar sesiones",
                        icono: "arrow.up.arrow.down",
                        colorAcento: paleta.tinta,
                        semilla: 241
                    ) {
                        mostrarOrden = true
                    }
                    .popover(isPresented: $mostrarOrden, arrowEdge: .top) {
                        PanelOrden(vm: vm, lista: .sesiones, diseno: .plumon)
                    }

                    IconoBotonPlumon(
                        titulo: "Nueva sesión",
                        icono: "plus",
                        colorAcento: paleta.azul,
                        semilla: 243
                    ) {
                        mostrarFormulario = true
                    }
                }
            }

            LazyVStack(spacing: 0) {
                ForEach(Array(sesiones.enumerated()), id: \.element.id) { idx, sesion in
                    if idx > 0 {
                        PlumonDivisorTrazo(
                            semilla: semillaPlumonEstable(sesion.id, salto: 19),
                            grosor: 2.1,
                            corto: true
                        )
                    }
                    fila(sesion)
                        .transition(movimiento.transicion(RespuestaMovimiento.elemento))
                }
            }
        }
        .animarMovimiento(.estructura, valor: sesiones.map(\.id))
        .animarMovimiento(.estructura, valor: vm.sesionActual.id)
        .sheet(isPresented: $mostrarFormulario) {
            PlumonNuevaSesion(vm: vm)
        }
        .sheet(item: $porEliminar) { sesion in
            if vm.tiemposPrincipal.count > 1 {
                PlumonConfirmacion(
                    titulo: "Eliminar sesión",
                    mensaje: "Se eliminará «\(sesion.nombre)» junto con todos sus tiempos.",
                    accionTitulo: "Eliminar"
                ) {
                    vm.borrarCategoria(sesionAEliminar: sesion)
                }
            } else {
                PlumonPanel(titulo: "Eliminar sesión") {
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
                IconoPuzzle(categoria: sesion.categoria, size: 26, multiplicadorTrazo: 1.45)
                    .foregroundStyle(activa ? paleta.azul : paleta.tinta)
                    .frame(width: 46, height: 46)
                    .background(paleta.fondo, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay {
                        PlumonCajaForma(
                            semilla: semillaPlumonEstable(sesion.id, salto: 5),
                            grosor: activa ? 2.9 : 2.2,
                            radio: 12,
                            irregularidad: 2.0
                        )
                        .fill(activa ? paleta.azul : paleta.tinta)
                        .allowsHitTesting(false)
                    }
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(sesion.nombre)
                            .font(.system(size: nombreTamano, weight: .bold, design: .rounded))
                            .foregroundStyle(paleta.tinta)
                            .lineLimit(1)

                        if activa {
                            PlumonCheckForma(
                                semilla: semillaPlumonEstable(sesion.id, salto: 11),
                                grosor: 3.1
                            )
                            .fill(paleta.verde)
                            .frame(width: 19, height: 19)
                            .geometriaMovimiento("activa", en: indicador, propiedades: disposicion.propiedades)
                            .transition(movimiento.transicion(.opacity))
                            .accessibilityLabel("Activa")
                        }
                    }

                    Text(sesion.categoria)
                        .font(.system(size: categoriaTamano, weight: .semibold))
                        .foregroundStyle(activa ? paleta.azul : paleta.secundario)
                }

                Spacer(minLength: 4)

                VStack(alignment: .trailing, spacing: 1) {
                    Text("\(sesion.tiempos.count)")
                        .font(.system(size: conteoTamano, weight: .heavy, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(paleta.tinta)
                    Text("solves")
                        .font(.system(size: solvesTamano, weight: .medium))
                        .foregroundStyle(paleta.secundario)
                }
                .accessibilityLabel("\(sesion.categoria), \(sesion.tiempos.count) tiempos")
            }
            .padding(.horizontal, 4)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(activa ? .isSelected : [])
        .contextMenu {
            Button("Eliminar sesión", systemImage: "trash", role: .destructive) { porEliminar = sesion }
        }
    }
}

private struct PlumonNuevaSesion: View {
    @ObservedObject var vm: RubikViewModel
    @Environment(\.plumon) private var paleta
    @Environment(\.dismiss) private var cerrar
    @State private var nombre = ""
    @State private var puzzle = "3x3"
    @State private var evento = "3x3"
    @FocusState private var editandoNombre: Bool

    var body: some View {
        PlumonPanel(titulo: "Nueva sesión") {
            PlumonSeccion(titulo: "Nombre", semilla: 251) {
                TextField(
                    "",
                    text: $nombre,
                    prompt: Text("Nombre de la sesión").foregroundStyle(paleta.terciario)
                )
                .foregroundStyle(paleta.tinta)
                .tint(paleta.azul)
                .focused($editandoNombre)
                .submitLabel(.done)
                .onSubmit { editandoNombre = false }
                .padding(.horizontal, 12)
                .frame(minHeight: 46)
                .background(paleta.fondo, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay {
                    PlumonCajaForma(semilla: 253, grosor: 2.6, radio: 13, irregularidad: 2.1)
                        .fill(editandoNombre ? paleta.azul : paleta.tinta)
                        .allowsHitTesting(false)
                }
                .accessibilityIdentifier("plumon-nombre-sesion")
                .onChange(of: nombre) { _, nuevo in
                    if nuevo.count > 10 { nombre = String(nuevo.prefix(10)) }
                }

                Text("\(nombre.count)/10")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(paleta.secundario)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }

            PlumonSeccion(titulo: "Puzzle", semilla: 261) {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 66), spacing: 8)], spacing: 8) {
                    ForEach(Array(puzzleList.enumerated()), id: \.element.id) { idx, opcion in
                        botonPuzzle(opcion, semilla: 265 &+ idx * 37)
                    }
                }

                if let opcion = puzzleList.first(where: { $0.id == puzzle }), opcion.eventos.count > 1 {
                    PlumonDivisorTrazo(semilla: 271, grosor: 2.0, corto: false)
                        .padding(.vertical, 2)

                    VStack(spacing: 8) {
                        ForEach(Array(opcion.eventos.enumerated()), id: \.element.id) { idx, opcionEvento in
                            let elegido = evento == opcionEvento.id
                            Button {
                                evento = opcionEvento.id
                            } label: {
                                HStack {
                                    Text(LocalizedStringKey(opcionEvento.nombre))
                                        .font(PlumonTipografia.etiqueta(.subheadline, peso: elegido ? .bold : .semibold))
                                        .foregroundStyle(elegido ? paleta.azul : paleta.tinta)
                                    Spacer()
                                    if !opcionEvento.badge.isEmpty {
                                        Text(opcionEvento.badge)
                                            .font(.caption)
                                            .foregroundStyle(paleta.secundario)
                                    }
                                    if elegido {
                                        PlumonCheckForma(semilla: 275 &+ idx * 17, grosor: 2.7)
                                            .fill(paleta.verde)
                                            .frame(width: 16, height: 16)
                                    }
                                }
                                .padding(.horizontal, 12)
                                .frame(minHeight: 44)
                                .background(paleta.fondo, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .overlay {
                                    PlumonCajaForma(
                                        semilla: 277 &+ idx * 43,
                                        grosor: elegido ? 2.9 : 2.1,
                                        radio: 12,
                                        irregularidad: 2.1
                                    )
                                    .fill(elegido ? paleta.azul : paleta.trazoMedio)
                                    .allowsHitTesting(false)
                                }
                            }
                            .buttonStyle(.plain)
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
                PlumonDivisorTrazo(semilla: 280, grosor: 2.0, corto: false)
                    .padding(.horizontal, 18)

                Button {
                    if vm.crearSesion(nombre: nombre, categoria: evento) { cerrar() }
                } label: {
                    Text("Crear sesión")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(BotonPlumon(color: paleta.azul, semilla: 281))
                .disabled(nombre.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
            }
            .background(paleta.fondo)
        }
    }

    private func botonPuzzle(_ opcion: PuzzleOption, semilla: Int) -> some View {
        let seleccionada = opcion.id == puzzle
        return Button {
            if !seleccionada {
                puzzle = opcion.id
                evento = opcion.eventos[0].id
            }
        } label: {
            VStack(spacing: 4) {
                IconoPuzzle(categoria: opcion.id, size: 24, multiplicadorTrazo: 1.3)
                    .foregroundStyle(seleccionada ? paleta.azul : paleta.tinta)
                Text(opcion.display)
                    .font(.caption2.weight(seleccionada ? .bold : .semibold))
                    .foregroundStyle(seleccionada ? paleta.azul : paleta.tinta)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                if seleccionada {
                    PlumonSubrayadoForma(semilla: semilla &+ 3, grosor: 2.0)
                        .fill(paleta.azul)
                        .frame(width: 24, height: 3)
                        .accessibilityHidden(true)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 62)
            .background(paleta.fondo, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay {
                PlumonCajaForma(
                    semilla: semilla,
                    grosor: seleccionada ? 3.0 : 2.0,
                    radio: 12,
                    irregularidad: 2.2
                )
                .fill(seleccionada ? paleta.azul : paleta.trazoMedio)
                .allowsHitTesting(false)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(seleccionada ? .isSelected : [])
    }
}
