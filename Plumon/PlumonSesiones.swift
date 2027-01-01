import SwiftUI

struct PlumonSesiones<Fuente: FuenteSesionesTematicas>: View {
    @ScaledMetric(relativeTo: .title3) private var nombreTamano: CGFloat = 24
    @ScaledMetric(relativeTo: .caption) private var categoriaTamano: CGFloat = 14.4
    @ObservedObject var vm: Fuente
    var nuevaSesion: (() -> Void)? = nil
    @Environment(\.plumon) private var paleta
    @State private var mostrarFormulario = false
    @State private var mostrarOrden = false
    @State private var porEliminar: Sesion?
    private var movimiento = Movimiento()
    @Namespace private var indicador
    private var disposicion = MovimientoDisposicion()

    var body: some View {
        let sesiones = vm.sesionesOrdenadas
        PlumonPantalla(margenSuperior: 13) {
            PlumonEncabezado(titulo: "Sesiones", contador: sesiones.count) {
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
                        if let nuevaSesion { nuevaSesion() }
                        else { mostrarFormulario = true }
                    }
                }
            }
            .padding(.top, 4)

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
            .padding(.top, -14)
        }
        .animarMovimiento(.estructura, valor: sesiones.map(\.id))
        .animarMovimiento(.estructura, valor: vm.sesionActual.id)
        .sheet(isPresented: $mostrarFormulario) {
            if let principal = vm as? RubikViewModel {
                PlumonNuevaSesion(crear: { principal.crearSesion(nombre: $0, categoria: $1) })
            }
        }
        .sheet(item: $porEliminar) { sesion in
            if sesiones.count > 1 {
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
                    Text(sesion.nombre)
                        .font(.system(size: nombreTamano, weight: .bold, design: .rounded))
                        .foregroundStyle(paleta.tinta)
                        .lineLimit(1)
                    Text("\(sesion.categoria) · \(sesion.tiempos.count) resoluciones")
                        .font(.system(size: categoriaTamano, weight: .semibold))
                        .foregroundStyle(activa ? paleta.azul : paleta.secundario)
                }

                Spacer(minLength: 4)
                EspacioIndicadorSesion {
                    if activa {
                        PlumonCheckForma(
                            semilla: semillaPlumonEstable(sesion.id, salto: 11),
                            grosor: 3.1
                        )
                        .fill(paleta.verde)
                        .frame(width: 22, height: 22)
                        .geometriaMovimiento("activa", en: indicador, propiedades: disposicion.propiedades)
                        .transition(movimiento.transicion(.opacity))
                    }
                }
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

struct PlumonNuevaSesion: View {
    @ScaledMetric(relativeTo: .caption) private var tamanoEtiquetaPuzzle: CGFloat = 14.4
    let crear: (String, String) -> Bool
    var fases: AnyView? = nil
    var permiteCrear = true
    @Environment(\.plumon) private var paleta
    @Environment(\.dismiss) private var cerrar
    @State private var nombre = ""
    @State private var puzzle = "3x3"
    @State private var evento = "3x3"
    @State private var alturaFormulario = AlturaFormularioSesion()
    @FocusState private var editandoNombre: Bool
    private var puzzleActual: PuzzleOption? { puzzleList.first { $0.id == puzzle } }
    private var compacto: Bool { fases != nil }

    var body: some View {
        PlumonPanel(
            titulo: "Nueva sesión", alturaContenido: $alturaFormulario.contenido,
            margenSuperior: compacto ? 22 : margenSuperiorCrearSesion, margenInferior: 0, muestraCerrar: false
        ) {
            BotonCerrarNuevaSesion(diseno: .plumon) { cerrar() }
        } contenido: {
            PlumonSeccion(titulo: "Nombre", semilla: 251, paddingInterno: compacto ? 9 : 14) {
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
                        .fill(nombre.count >= limiteNombreSesion ? Color.red : (editandoNombre ? paleta.azul : paleta.tinta))
                        .allowsHitTesting(false)
                }
                .accessibilityIdentifier("plumon-nombre-sesion")
                .onChange(of: nombre) { anterior, nuevo in
                    nombre = limitarEdicionNombreSesion(anterior: anterior, nuevo: nuevo)
                }
            }

            PlumonSeccion(titulo: "Puzzle", semilla: 261, paddingInterno: compacto ? 9 : 14) {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: columnasPuzzleSesion),
                          spacing: compacto ? 5 : 8) {
                    ForEach(Array(puzzleList.enumerated()), id: \.element.id) { idx, opcion in
                        botonPuzzle(opcion, semilla: 265 &+ idx * 37)
                    }
                }
                .animarMovimiento(.estructura, valor: puzzle)

                if let opcion = puzzleActual, opcion.eventos.count > 1 {
                    VStack(alignment: .leading, spacing: 12) {
                        PlumonDivisorTrazo(semilla: 271, grosor: 2.0, corto: false)
                            .padding(.vertical, 2)

                        HStack(spacing: 8) {
                            ForEach(Array(opcion.eventos.enumerated()), id: \.element.id) { idx, opcionEvento in
                                let elegido = evento == opcionEvento.id
                                Button {
                                    evento = opcionEvento.id
                                } label: {
                                    Text(LocalizedStringKey(opcionEvento.nombre))
                                        .font(PlumonTipografia.etiqueta(.footnote, peso: elegido ? .bold : .semibold))
                                        .foregroundStyle(elegido ? paleta.azul : paleta.tinta)
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.75)
                                        .padding(.horizontal, 6)
                                        .frame(maxWidth: .infinity, minHeight: 44)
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
                    .transition(.selectorEventosSesion)
                }
            }
            VStack(spacing: 8) {
                fases
                Button {
                    if crear(nombre, evento) { cerrar() }
                } label: {
                    Text("Crear sesión")
                        .frame(maxWidth: .infinity, minHeight: 48)
                }
                .buttonStyle(BotonPlumon(color: paleta.azul, semilla: 281))
                .disabled(!permiteCrear || nombre.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .margenBotonCrearSesion(espaciado: compacto ? 8 : 16, salidaSuperior: 5, salidaInferior: 5)
            }
        }
        .animarMovimiento(.seleccion, valor: evento)
        .animarCambioFormularioSesion(alCambiar: (puzzleActual?.eventos.count ?? 0) > 1)
        .ajustarAlturaHojaSesion(alturaFormulario, inicial: 580)
        .presentationDragIndicator(.visible)
    }

    private func botonPuzzle(_ opcion: PuzzleOption, semilla: Int) -> some View {
        let seleccionada = opcion.id == puzzle
        return Button {
            if !seleccionada {
                puzzle = opcion.id
                evento = opcion.eventos[0].id
            }
        } label: {
            ContenidoPuzzleSesion(nombre: opcion.display) {
                IconoPuzzle(categoria: opcion.id, size: tamanoIconoPuzzleSesion, multiplicadorTrazo: 1.3)
                    .foregroundStyle(seleccionada ? paleta.azul : paleta.tinta)
            } etiqueta: { nombreVisible in
                Text(verbatim: nombreVisible)
                    .font(.system(size: tamanoEtiquetaPuzzle, weight: seleccionada ? .bold : .semibold))
                    .foregroundStyle(seleccionada ? paleta.azul : paleta.tinta)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .overlay(alignment: .bottom) {
                        if seleccionada {
                            PlumonSubrayadoForma(semilla: semilla &+ 3, grosor: 2.0)
                                .fill(paleta.azul)
                                .frame(width: 24, height: 3)
                                .offset(y: 4)
                                .accessibilityHidden(true)
                        }
                    }
            }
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
