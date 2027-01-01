import SwiftUI
import UIKit

let limiteNombreSesion = 12
func limitarEdicionNombreSesion(anterior: String, nuevo: String) -> String {
    guard nuevo.count > limiteNombreSesion else { return nuevo }
    if anterior.count >= limiteNombreSesion { return anterior }
    return String(nuevo.prefix(limiteNombreSesion))
}

let columnasPuzzleSesion = 3
private let alturaPuzzleSesion: CGFloat = 70
let tamanoIconoPuzzleSesion: CGFloat = 48
private let separacionIconoPuzzleSesion: CGFloat = 6

struct ContenidoPuzzleSesion<Icono: View, Etiqueta: View>: View {
    let nombre: String
    @ViewBuilder var icono: () -> Icono
    @ViewBuilder var etiqueta: (String) -> Etiqueta

    private var nombreVisible: String {
        switch nombre.lowercased().replacingOccurrences(of: "×", with: "x") {
        case "megaminx": "Mega"
        case "pyraminx": "Pyra"
        case "square-1", "square 1": "SQ1"
        default: nombre
        }
    }

    var body: some View {
        Color.clear.frame(height: alturaPuzzleSesion)
            .overlay {
                HStack(spacing: separacionIconoPuzzleSesion) {
                    icono().frame(width: tamanoIconoPuzzleSesion, height: tamanoIconoPuzzleSesion)
                    etiqueta(nombreVisible)
                        .accessibilityLabel(Text(verbatim: nombre))
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                        .frame(height: 24)
                }
                .padding(.horizontal, 4)
            }
    }
}

let margenSuperiorCrearSesion: CGFloat = 30
let margenInferiorCrearSesion: CGFloat = 5
let separacionAntesDeCrearSesion: CGFloat = 25

struct AlturaFormularioSesion {
    var contenido: CGFloat = 0

    func altura(inicial: CGFloat, extra: CGFloat = 0) -> CGFloat {
        contenido > 0 ? (contenido + extra).rounded(.up) : inicial
    }
}

private struct AlturaHojaSesion: UIViewControllerRepresentable {
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    let altura: CGFloat

    func makeUIViewController(context: Context) -> Ancla {
        Ancla()
    }

    func updateUIViewController(_ ancla: Ancla, context: Context) {
        ancla.alturaSolicitada = altura
        ancla.reducirMovimiento = reducirMovimiento
        ancla.programarAjuste()
    }

    final class Ancla: UIViewController {
        private static let identificador = UISheetPresentationController.Detent.Identifier("alturaFormularioSesion")
        private weak var hojaConfigurada: UISheetPresentationController?
        private var alturaAplicada: CGFloat = 0
        private var ajustePendiente = false
        var alturaSolicitada: CGFloat = 0
        var reducirMovimiento = false

        override func viewWillAppear(_ animated: Bool) {
            super.viewWillAppear(animated)
            programarAjuste()
        }

        func programarAjuste() {
            guard !ajustePendiente else { return }
            ajustePendiente = true
            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                ajustePendiente = false
                ajustarHoja()
            }
        }

        private func ajustarHoja() {
            var padre = parent
            while let actual = padre {
                if let hoja = actual.presentationController as? UISheetPresentationController,
                   hoja.presentedViewController === actual {
                    ajustar(hoja)
                    return
                }
                padre = actual.parent
            }
        }

        private func ajustar(_ hoja: UISheetPresentationController) {
            if hojaConfigurada !== hoja || hoja.detents.first?.identifier != Self.identificador {
                alturaAplicada = alturaSolicitada
                hojaConfigurada = hoja
                // La hoja conserva el mismo punto de altura durante toda la presentación.
                hoja.detents = [.custom(identifier: Self.identificador) { [weak self] contexto in
                    min(self?.alturaAplicada ?? contexto.maximumDetentValue, contexto.maximumDetentValue)
                }]
                hoja.selectedDetentIdentifier = Self.identificador
            } else if alturaAplicada != alturaSolicitada {
                alturaAplicada = alturaSolicitada
                if reducirMovimiento || viewIfLoaded?.window == nil {
                    hoja.invalidateDetents()
                } else {
                    hoja.animateChanges { hoja.invalidateDetents() }
                }
            }
        }
    }
}

private struct AnimarCambioFormularioSesion<Valor: Equatable>: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    let valor: Valor

    func body(content: Content) -> some View {
        content.animation(reducirMovimiento ? nil : .easeInOut(duration: 0.42), value: valor)
    }
}

extension AnyTransition {
    static var selectorEventosSesion: AnyTransition {
        .opacity.combined(with: .offset(y: -6))
            .combined(with: RespuestaMovimiento.salidaSinInteraccion)
    }
}

extension View {
    func animarCambioFormularioSesion(alCambiar valor: some Equatable) -> some View {
        modifier(AnimarCambioFormularioSesion(valor: valor))
    }

    func ajustarAlturaHojaSesion(_ altura: AlturaFormularioSesion, inicial: CGFloat, extra: CGFloat = 0) -> some View {
        background {
            AlturaHojaSesion(altura: altura.altura(inicial: inicial, extra: extra))
                .frame(width: 0, height: 0)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        .presentationDetents([.height(inicial)])
    }

    func medirAlturaFormularioSesion(_ altura: Binding<CGFloat>) -> some View {
        onGeometryChange(for: CGFloat.self) { $0.size.height.rounded(.up) } action: {
            altura.wrappedValue = $0
        }
    }

    func margenBotonCrearSesion(espaciado: CGFloat, salidaSuperior: CGFloat = 0, salidaInferior: CGFloat = 0) -> some View {
        padding(.top, separacionAntesDeCrearSesion - espaciado + salidaSuperior)
            .padding(.bottom, margenInferiorCrearSesion + salidaInferior)
    }
}

// MARK: - Vista principal

struct CrearCategoriaView: View {

    @Environment(\.temaApp) private var temaApp
    @Environment(\.dismiss) private var cerrarHoja
    @Environment(\.cerrarHojaSuperpuesta) private var cerrarHojaSuperpuesta
    @Binding var mostrarFormulario: Bool
    @Binding var mostrarAlertaNombreInvalido: Bool
    private let fases: AnyView?
    private let permiteCrear: Bool
    private let onGuardar: (String, String) -> Bool
    private var movimiento = Movimiento()

    @State private var nuevoNombre = ""
    @State private var alturaTerminal: CGFloat = 0
    @State private var alturaFormulario = AlturaFormularioSesion()
    @State private var puzzleIdx: Int = 1          // 3×3 por defecto
    @State private var eventoId: String = "3x3"    // Normal por defecto
    @FocusState private var editandoNombreEditorial: Bool

    init(vm: RubikViewModel, mostrarFormulario: Binding<Bool>, mostrarAlertaNombreInvalido: Binding<Bool>) {
        self.init(mostrarFormulario: mostrarFormulario, mostrarAlertaNombreInvalido: mostrarAlertaNombreInvalido,
                  onGuardar: { vm.crearSesion(nombre: $0, categoria: $1) })
    }

    init(mostrarFormulario: Binding<Bool>, mostrarAlertaNombreInvalido: Binding<Bool>,
         fases: AnyView? = nil, permiteCrear: Bool = true,
         onGuardar: @escaping (String, String) -> Bool) {
        _mostrarFormulario = mostrarFormulario
        _mostrarAlertaNombreInvalido = mostrarAlertaNombreInvalido
        self.fases = fases
        self.permiteCrear = permiteCrear
        self.onGuardar = onGuardar
    }

    // MARK: Computed helpers
    private var puzzle: PuzzleOption { puzzleList[puzzleIdx] }
    private var muestraEventos: Bool { puzzle.eventos.count > 1 }
    @ScaledMetric(relativeTo: .caption) private var tamanoEtiquetaPuzzle: CGFloat = 14.4

    private var nombreAlLimite: Bool { nuevoNombre.count >= limiteNombreSesion }
    private var tieneNombre: Bool { !nuevoNombre.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    private var textoCrearComo: String {
        let ev = puzzle.eventos.first(where: { $0.id == eventoId }) ?? puzzle.eventos[0]
        if ev.badge.isEmpty { return puzzle.display }
        return "\(puzzle.display) \(ev.badge)"
    }

    // MARK: Body
    var body: some View {
        Group {
            if temaApp.esTerminal {
                contenidoFormulario
            } else {
                contenidoFormulario.ajustarAlturaHojaSesion(
                    alturaFormulario, inicial: 600, extra: temaApp.esArcade ? 24 : 0
                )
            }
        }
        .presentationCornerRadius(temaApp.esPlano ? 8 : temaApp.esArcade ? 0 : temaApp.esTicket ? 16 : temaApp.esDiario ? 12 : nil)
        .presentationDragIndicator(temaApp.esArcade ? .hidden : .visible)
        .presentationBackground(temaApp.fondo)
        .fondoHojaTerminal(temaApp, altura: alturaTerminal)
        .animarCambioFormularioSesion(alCambiar: fases == nil && temaApp.esTerminal ? alturaTerminal : 0)
    }

    private var contenidoFormulario: some View {
        Group {
            if temaApp.esPlano { contenidoPlano }
            else if temaApp.esTicket {
                contenidoTicket
            } else if temaApp.esArcade {
                contenidoArcade
            } else if temaApp.esDiario {
                contenidoDiario
            } else if temaApp.esTerminal {
                contenidoTerminal
            } else {
                contenidoClasico
            }
        }
        .animarCambioFormularioSesion(alCambiar: muestraEventos)
        .onChange(of: nuevoNombre) { anterior, nombre in
            nuevoNombre = limitarEdicionNombreSesion(anterior: anterior, nuevo: nombre)
        }
        .tint(temaApp.acento)
        .foregroundStyle(temaApp.texto)
        .background(temaApp.fondo)
        .alert("Nombre inválido", isPresented: $mostrarAlertaNombreInvalido) {
            Button("Aceptar") {}
        } message: {
            Text("El nombre no puede estar vacío y tiene un máximo de 12 caracteres.")
        }
    }

    private var contenidoClasico: some View {
        VStack(spacing: 0) {

            // ── Contenido ────────────────────────────────────────────
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    cabeceraNuevaSesion {
                        Text("Nueva sesión").font(.title2.weight(.bold))
                    } cerrar: {
                        BotonCerrarNuevaSesion(diseno: .clasico, accion: cerrarFormulario)
                    }

                    // — Nombre ——————————————————————————————————
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Nombre")
                            .font(.subheadline).fontWeight(.medium)
                            .foregroundStyle(temaApp.texto.opacity(0.65))
                        TextField("Nombre de la sesión", text: $nuevoNombre)
                            .padding(12)
                            .background(temaApp.superficie)
                            .foregroundStyle(temaApp.texto)
                            .cornerRadius(10)
                            .overlay {
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(nombreAlLimite ? Color.red : temaApp.linea, lineWidth: 1)
                            }
                            .focused($editandoNombreEditorial)
                            .submitLabel(fases == nil ? .return : .done)
                            .onSubmit { if fases != nil { editandoNombreEditorial = false } }
                    }

                    // — Puzzle ——————————————————————————————————
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Puzzle")
                            .font(.subheadline).fontWeight(.medium)
                            .foregroundStyle(temaApp.texto.opacity(0.65))

                        LazyVGrid(
                            columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: columnasPuzzleSesion),
                            spacing: 10
                        ) {
                            ForEach(Array(puzzleList.enumerated()), id: \.element.id) { idx, p in
                                puzzleCell(p, idx: idx)
                            }
                        }
                        if muestraEventos {
                            selectorEventosClasico.transition(.selectorEventosSesion)
                        }
                    }
                    if let fases {
                        fases
                        botonCrearClasico
                    } else {
                        botonCrearClasico.margenBotonCrearSesion(espaciado: 16)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, margenSuperiorCrearSesion)
                .padding(.bottom, fases == nil ? 0 : 12)
                .medirAlturaFormularioSesion($alturaFormulario.contenido)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollDismissesKeyboard(fases == nil ? .automatic : .interactively)

        }
    }

    private func cabeceraNuevaSesion<Titulo: View, Cerrar: View>(
        @ViewBuilder titulo: () -> Titulo,
        @ViewBuilder cerrar: () -> Cerrar
    ) -> some View {
        HStack(spacing: 12) {
            titulo().accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            cerrar()
        }
    }

    private func cerrarFormulario() {
        if let cerrarHojaSuperpuesta, fases != nil {
            cerrarHojaSuperpuesta()
        } else if fases != nil {
            cerrarHoja()
        } else {
            mostrarFormulario = false
        }
    }

    @ViewBuilder
    private var selectorEventosClasico: some View {
        if #available(iOS 26, *) {
            GlassEffectContainer(spacing: 8) {
                botonesEventosClasico
            }
        } else {
            botonesEventosClasico
        }
    }

    private var botonesEventosClasico: some View {
        HStack(spacing: 8) {
            ForEach(puzzle.eventos) { evento in
                let seleccionado = eventoId == evento.id
                Button {
                    eventoId = evento.id
                } label: {
                    let etiqueta = Text(LocalizedStringKey(evento.nombre))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(seleccionado ? temaApp.textoSobreAcento : temaApp.texto)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .padding(.horizontal, 6)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(Capsule())

                    if #available(iOS 26, *) {
                        etiqueta.glassEffect(.regular.tint(seleccionado ? temaApp.acento : nil).interactive(), in: .capsule)
                    } else {
                        etiqueta
                            .background(
                                seleccionado ? AnyShapeStyle(temaApp.acento) : AnyShapeStyle(Material.regular),
                                in: Capsule()
                            )
                    }
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(seleccionado ? .isSelected : [])
            }
        }
    }

    private var botonCrearClasico: some View {
        Button(action: crearSesion) {
            Text("Crear sesión")
        }
        .buttonStyle(BotonCrearSesionRedondeado(
            acento: temaApp.acento, tinta: temaApp.textoSobreAcento,
            superficie: temaApp.superficie, tintaDesactivada: temaApp.texto, radio: 12
        ))
        .disabled(!permiteCrear)
    }

    private var contenidoPlano: some View {
        let paleta = temaApp.paletaPlano
        return VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: fases == nil ? 16 : 9) {
                    cabeceraNuevaSesion {
                        Text("Nueva sesión").textCase(.uppercase).font(FuentePlano.titulo(26)).tracking(0.8)
                    } cerrar: {
                        BotonCerrarNuevaSesion(diseno: .plano, accion: cerrarFormulario)
                    }
                    CotaPlano(titulo: "Nombre de la sesión")
                    TextField("Nombre", text: $nuevoNombre)
                        .font(TerminalFuente.negrita.font(18))
                        .padding(14)
                        .marcoPlano(paleta)
                        .focused($editandoNombreEditorial)
                        .submitLabel(fases == nil ? .return : .done)
                        .onSubmit { if fases != nil { editandoNombreEditorial = false } }
                        .overlay {
                            if nombreAlLimite { Rectangle().strokeBorder(Color.red, lineWidth: 1.5).allowsHitTesting(false) }
                        }
                    CotaPlano(titulo: "Puzzle")
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: columnasPuzzleSesion), spacing: 8) {
                        ForEach(puzzleList.indices, id: \.self) { indice in
                            let opcion = puzzleList[indice]
                            let activa = puzzleIdx == indice
                            Button {
                                puzzleIdx = indice
                                eventoId = opcion.eventos[0].id
                            } label: {
                                ContenidoPuzzleSesion(nombre: opcion.display.replacingOccurrences(of: "x", with: "×")) {
                                    IconoPuzzle(categoria: opcion.id, size: tamanoIconoPuzzleSesion, multiplicadorTrazo: 1.25)
                                        .foregroundStyle(activa ? Color.white : paleta.capas[indice % paleta.capas.count])
                                } etiqueta: { nombreVisible in
                                    Text(verbatim: nombreVisible).font(FuentePlano.titulo(16.2)).lineLimit(1)
                                }
                                .foregroundStyle(activa ? Color.white : paleta.texto)
                                .placaPlano(paleta, fondo: activa ? paleta.hero : nil, borde: activa ? paleta.cian : nil, corte: 7)
                            }
                            .buttonStyle(PulsacionPlano())
                            .accessibilityAddTraits(activa ? .isSelected : [])
                        }
                    }
                    .animarMovimiento(.estructura, valor: puzzleIdx, habilitado: fases == nil)
                    if muestraEventos {
                        HStack(spacing: 8) {
                            ForEach(puzzle.eventos) { evento in
                                Button { eventoId = evento.id } label: {
                                    Text(evento.id.uppercased()).font(FuentePlano.titulo(13.5))
                                        .lineLimit(1).minimumScaleFactor(0.65)
                                        .foregroundStyle(eventoId == evento.id ? paleta.sobre(paleta.cian) : paleta.texto)
                                        .frame(maxWidth: .infinity, minHeight: 40)
                                        .placaPlano(paleta, fondo: eventoId == evento.id ? paleta.cian : paleta.profunda,
                                                    borde: eventoId == evento.id ? paleta.cian : paleta.borde, corte: 6)
                                        .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .accessibilityAddTraits(eventoId == evento.id ? .isSelected : [])
                            }
                        }
                        .transition(fases == nil ? .selectorEventosSesion : .identity)
                    }
                    if let fases {
                        fases
                        botonCrearPlano
                    } else {
                        botonCrearPlano.margenBotonCrearSesion(espaciado: 16)
                    }
                }
                .padding(.horizontal, 18).padding(.top, fases == nil ? margenSuperiorCrearSesion : 8).padding(.bottom, fases == nil ? 0 : 16)
                .medirAlturaFormularioSesion($alturaFormulario.contenido)
            }
            .scrollDismissesKeyboard(fases == nil ? .automatic : .interactively)

        }
        .animarMovimiento(.estructura, valor: puzzleIdx, habilitado: fases != nil)
    }

    private var botonCrearPlano: some View {
        Button(action: crearSesion) {
            Text("Crear sesión").textCase(.uppercase).frame(maxWidth: .infinity)
        }
        .buttonStyle(BotonPlano(atenuaDeshabilitado: false))
        .disabled(!tieneNombre || !permiteCrear)
        .compositingGroup()
        .opacity(tieneNombre ? 1 : 0.42)
    }

    private var contenidoTicket: some View {
        let paleta = temaApp.paletaTicket
        return VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: fases == nil ? 15 : 10) {
                    cabeceraNuevaSesion {
                        Text("Nueva sesión").textCase(.uppercase).font(FuenteTicket.titulo(26))
                    } cerrar: {
                        BotonCerrarNuevaSesion(diseno: .ticket, accion: cerrarFormulario)
                    }
                    CorteSeccionTicket(titulo: "Nombre de la sesión")
                    TextField("Nombre", text: $nuevoNombre)
                        .font(TerminalFuente.negrita.font(16))
                        .padding(14)
                        .marcoTicket(paleta, corte: .recibo(doble: true), borde: nombreAlLimite ? Color.red : nil)
                        .focused($editandoNombreEditorial)
                        .submitLabel(fases == nil ? .return : .done)
                        .onSubmit { if fases != nil { editandoNombreEditorial = false } }
                    CorteSeccionTicket(titulo: "Puzzle", tinta: .coral)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: columnasPuzzleSesion),
                              spacing: fases == nil ? 8 : 6) {
                        ForEach(puzzleList.indices, id: \.self) { indice in
                            let opcion = puzzleList[indice]
                            let activa = puzzleIdx == indice
                            Button {
                                puzzleIdx = indice
                                eventoId = opcion.eventos[0].id
                            } label: {
                                ContenidoPuzzleSesion(nombre: opcion.display.replacingOccurrences(of: "x", with: "×")) {
                                    IconoPuzzle(categoria: opcion.id, size: tamanoIconoPuzzleSesion, multiplicadorTrazo: 1.25)
                                } etiqueta: { nombreVisible in
                                    Text(verbatim: nombreVisible).font(FuenteTicket.titulo(18)).lineLimit(1)
                                }
                                .foregroundStyle(activa ? paleta.acento : paleta.texto)
                                .marcoTicket(paleta, corte: .esquinas, fondo: activa ? paleta.suave(.coral) : nil,
                                             borde: activa ? paleta.acento : nil, mordida: 4.5)
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(activa ? .isSelected : [])
                        }
                    }
                    .animarMovimiento(.estructura, valor: puzzleIdx, habilitado: fases == nil)
                    if muestraEventos {
                        VStack(alignment: .leading, spacing: 15) {
                            CorteSeccionTicket(titulo: "Evento", tinta: .teal)
                            HStack(spacing: 8) {
                                ForEach(puzzle.eventos) { evento in
                                    Button { eventoId = evento.id } label: {
                                        Text(LocalizedStringKey(evento.nombre)).lineLimit(1).minimumScaleFactor(0.65)
                                            .frame(maxWidth: .infinity)
                                    }
                                    .buttonStyle(BotonTicket(tinta: .teal, relleno: eventoId == evento.id))
                                    .accessibilityAddTraits(eventoId == evento.id ? .isSelected : [])
                                }
                            }
                        }
                        .transition(fases == nil ? .selectorEventosSesion : .identity)
                    }
                    if fases == nil {
                        botonCrearTicket.margenBotonCrearSesion(espaciado: 15, salidaSuperior: 1.55, salidaInferior: 0.55)
                    } else {
                        VStack(spacing: 8) {
                            fases
                            botonCrearTicket
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, fases == nil ? margenSuperiorCrearSesion : 12)
                .padding(.bottom, fases == nil ? 0 : 16)
                .medirAlturaFormularioSesion($alturaFormulario.contenido)
            }
            .scrollDismissesKeyboard(fases == nil ? .automatic : .interactively)

        }
        .animarMovimiento(.estructura, valor: puzzleIdx, habilitado: fases != nil)
    }

    private var botonCrearTicket: some View {
        Button(action: crearSesion) {
            Text("Crear sesión").frame(maxWidth: .infinity)
        }
        .buttonStyle(BotonTicket(estiloSalaEspera: true, atenuaDeshabilitado: false))
        .disabled(!tieneNombre || !permiteCrear)
        .compositingGroup()
        .opacity(tieneNombre ? 1 : 0.45)
    }

    private var contenidoArcade: some View {
        let paleta = temaApp.paletaArcade
        let altoTirador: CGFloat = 24
        return VStack(spacing: 0) {
            TiradorArcade(alto: altoTirador, fondo: temaApp.fondo)
            ScrollView {
                VStack(alignment: .leading, spacing: fases == nil ? 14 : 8) {
                    cabeceraNuevaSesion {
                        Text("Nueva sesión").font(FuenteArcade.pixel(20))
                    } cerrar: {
                        BotonCerrarNuevaSesion(diseno: .arcade, accion: cerrarFormulario)
                    }
                    SelloArcade(titulo: "Nombre de la sesión", tinta: .cian, fondoFormulario: paleta.cianFormulario)
                    TextField("Nombre", text: $nuevoNombre)
                        .font(TerminalFuente.negrita.font(16))
                        .padding(13)
                        .marcoArcade(paleta, fondo: paleta.profunda, borde: nombreAlLimite ? Color.red : nil, doble: false)
                        .focused($editandoNombreEditorial)
                        .submitLabel(fases == nil ? .return : .done)
                        .onSubmit { if fases != nil { editandoNombreEditorial = false } }
                    SelloArcade(titulo: "Puzzle", tinta: .amarillo, fondoFormulario: paleta.tinta(.amarillo))
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: columnasPuzzleSesion), spacing: 8) {
                        ForEach(puzzleList.indices, id: \.self) { indice in
                            let opcion = puzzleList[indice]
                            let activo = indice == puzzleIdx
                            Button {
                                puzzleIdx = indice
                                eventoId = opcion.eventos[0].id
                            } label: {
                                ContenidoPuzzleSesion(nombre: opcion.display) {
                                    IconoPuzzle(categoria: opcion.id, size: tamanoIconoPuzzleSesion, multiplicadorTrazo: 1.25)
                                } etiqueta: { nombreVisible in
                                    Text(verbatim: nombreVisible).font(FuenteArcade.pixel(13.2)).lineLimit(1).minimumScaleFactor(0.62)
                                }
                                .foregroundStyle(activo ? paleta.tinta(.amarillo) : paleta.texto)
                                .marcoArcade(paleta, fondo: activo ? paleta.suave(.amarillo) : paleta.profunda,
                                             borde: activo ? paleta.tinta(.amarillo) : paleta.borde)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(activo ? .isSelected : [])
                        }
                    }
                    if muestraEventos {
                        VStack(alignment: .leading, spacing: fases == nil ? 14 : 8) {
                            SelloArcade(titulo: "Evento", tinta: .verde, fondoFormulario: paleta.verdeFormulario)
                            HStack(spacing: 8) {
                                ForEach(puzzle.eventos) { evento in
                                    Button(LocalizedStringKey(evento.nombre)) { eventoId = evento.id }
                                        .buttonStyle(BotonArcade(tinta: .verde, relleno: eventoId == evento.id, anchoCompleto: true,
                                                                rellenoPersonalizado: paleta.verdeFormulario))
                                        .accessibilityAddTraits(eventoId == evento.id ? .isSelected : [])
                                }
                            }
                            // Reserva la salida inferior de la sombra pixelada dentro del ScrollView.
                            .padding(.bottom, 3)
                        }
                        .transition(fases == nil ? .selectorEventosSesion : .identity)
                    }
                    if let fases {
                        fases
                        botonCrearArcade
                    } else {
                        botonCrearArcade.margenBotonCrearSesion(espaciado: 14, salidaSuperior: 2, salidaInferior: 3)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, fases == nil ? margenSuperiorCrearSesion - altoTirador : 6)
                .padding(.bottom, fases == nil ? 0 : 16)
                .medirAlturaFormularioSesion($alturaFormulario.contenido)
            }
            .scrollDismissesKeyboard(fases == nil ? .automatic : .interactively)

        }
        .animarMovimiento(.estructura, valor: puzzleIdx, habilitado: fases != nil)
    }

    private var botonCrearArcade: some View {
        Button(action: crearSesion) {
            Text("Crear sesión").textCase(.uppercase).frame(minHeight: 48)
        }
        .buttonStyle(BotonArcade(tinta: .cian, anchoCompleto: true, paso: 4.5, atenuaDeshabilitado: false))
        .disabled(!tieneNombre || !permiteCrear)
        .compositingGroup()
        .opacity(tieneNombre ? 1 : 0.45)
    }

    private var contenidoDiario: some View {
        let paleta = temaApp.paletaDiario
        return VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: fases == nil ? 16 : 10) {
                    cabeceraNuevaSesion {
                        Text("Nueva sesión").font(FuenteDiario.negrita.font(26, relativa: .title))
                    } cerrar: {
                        BotonCerrarNuevaSesion(diseno: .diario, accion: cerrarFormulario)
                    }
                    EncabezadoSeccionDiario(titulo: "Nombre de la sesión", tinta: .cobalto, mostrarReglaInferior: fases != nil)
                    TextField("Nombre", text: $nuevoNombre)
                        .font(FuenteDiario.negrita.font(16))
                        .padding(13)
                        .recorteDiario(paleta, tinta: nombreAlLimite ? .bermellon : nil, radio: 5, doble: true, fondo: paleta.superficie)
                        .focused($editandoNombreEditorial)
                        .submitLabel(fases == nil ? .return : .done)
                        .onSubmit { if fases != nil { editandoNombreEditorial = false } }
                    EncabezadoSeccionDiario(titulo: "Puzzle", tinta: .bermellon, mostrarReglaInferior: fases != nil)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 9), count: columnasPuzzleSesion),
                              spacing: fases == nil ? 9 : 6) {
                        ForEach(puzzleList.indices, id: \.self) { indice in
                            let opcion = puzzleList[indice]
                            let activo = indice == puzzleIdx
                            Button {
                                if !activo {
                                    puzzleIdx = indice
                                    eventoId = opcion.eventos[0].id
                                }
                            } label: {
                                ContenidoPuzzleSesion(nombre: opcion.display) {
                                    IconoPuzzle(categoria: opcion.id, size: tamanoIconoPuzzleSesion)
                                } etiqueta: { nombreVisible in
                                    Text(verbatim: nombreVisible)
                                        .font(TerminalFuente.negrita.font(13.2))
                                }
                                .foregroundStyle(activo ? paleta.acento(.bermellon) : paleta.texto)
                                .recorteDiario(paleta, tinta: activo ? .bermellon : nil, radio: 6, sombra: 0)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(activo ? .isSelected : [])
                        }
                    }
                    if muestraEventos {
                        VStack(alignment: .leading, spacing: 16) {
                            EncabezadoSeccionDiario(titulo: "Evento", tinta: .esmeralda, mostrarReglaInferior: fases != nil)
                            HStack(spacing: 8) {
                                ForEach(puzzle.eventos) { evento in
                                    Button {
                                        eventoId = evento.id
                                    } label: {
                                        Text(LocalizedStringKey(evento.nombre))
                                            .font(TerminalFuente.negrita.font(11))
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.65)
                                            .frame(maxWidth: .infinity, minHeight: 38)
                                            .foregroundStyle(eventoId == evento.id ? paleta.sobre(.esmeralda) : paleta.texto)
                                            .background(eventoId == evento.id ? paleta.acento(.esmeralda) : paleta.superficie,
                                                        in: RoundedRectangle(cornerRadius: 6))
                                            .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(paleta.borde.opacity(0.5)) }
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityAddTraits(eventoId == evento.id ? .isSelected : [])
                                }
                            }
                        }
                        .transition(fases == nil ? .selectorEventosSesion : .identity)
                    }
                    if fases == nil {
                        botonCrearDiario.margenBotonCrearSesion(espaciado: 16)
                    } else {
                        VStack(spacing: 8) {
                            fases
                            botonCrearDiario
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, fases == nil ? margenSuperiorCrearSesion : 12)
                .padding(.bottom, fases == nil ? 0 : 16)
                .medirAlturaFormularioSesion($alturaFormulario.contenido)
            }
            .scrollDismissesKeyboard(fases == nil ? .automatic : .interactively)

        }
        .scrollBounceBehavior(.basedOnSize)
    }

    private var botonCrearDiario: some View {
        let paleta = temaApp.paletaDiario
        return Button(action: crearSesion) {
            Text("Crear sesión")
                .textCase(.uppercase)
                .font(TerminalFuente.negrita.font(13))
                .tracking(0.8)
                .foregroundStyle(paleta.sobre(.bermellon))
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(paleta.acento(.bermellon), in: RoundedRectangle(cornerRadius: 6))
                .contentShape(Rectangle())
        }
        .buttonStyle(PulsacionCrearSesion())
        .disabled(!tieneNombre || !permiteCrear)
        .compositingGroup()
        .opacity(tieneNombre ? 1 : 0.42)
    }

    private var contenidoTerminal: some View {
        let paleta = temaApp.paletaTerminal
        return ScrollView {
            VStack(spacing: 0) {
                TiradorTerminal(alto: fases == nil ? margenSuperiorCrearSesion : 24)
                PestanaTerminal(titulo: Text("Nueva sesión"), marcoPestana: false) {
                    BotonCerrarNuevaSesion(diseno: .terminal, accion: cerrarFormulario)
                        .padding(.trailing, 12)
                }
                EncabezadoPanelTerminal(titulo: "Nombre", acento: paleta.oro)
                TextField("Nombre de la sesión", text: $nuevoNombre,
                          prompt: Text("Nombre de la sesión").foregroundStyle(paleta.terciario))
                    .font(TerminalFuente.negrita.font(14))
                    .padding(12)
                    .background(paleta.fondo)
                    .overlay { Rectangle().strokeBorder(nombreAlLimite ? paleta.rojo : paleta.borde, lineWidth: 1) }
                    .padding(fases == nil ? 14 : 8)
                    .background(paleta.superficie)
                    .focused($editandoNombreEditorial)
                    .submitLabel(fases == nil ? .return : .done)
                    .onSubmit { if fases != nil { editandoNombreEditorial = false } }
                paleta.borde.frame(height: 1)
                EncabezadoPanelTerminal(titulo: "Puzzle", acento: paleta.azul)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(minimum: 0), spacing: 1), count: columnasPuzzleSesion), spacing: 1) {
                    ForEach(puzzleList.indices, id: \.self) { indice in
                        let opcion = puzzleList[indice]
                        let activa = puzzleIdx == indice
                        CeldaSelectorTerminal(activa: activa, acento: paleta.azul, alto: 0) {
                            guard indice != puzzleIdx else { return }
                            puzzleIdx = indice
                            eventoId = opcion.eventos[0].id
                        } contenido: {
                            ContenidoPuzzleSesion(nombre: opcion.display) {
                                IconoPuzzle(categoria: opcion.id, size: tamanoIconoPuzzleSesion)
                            } etiqueta: { nombreVisible in
                                Text(verbatim: nombreVisible)
                                    .font((activa ? TerminalFuente.negrita : .media).font(13.2, relativa: .caption))
                                    .lineLimit(1)
                            }
                            .foregroundStyle(activa ? paleta.azul : paleta.texto)
                        }
                    }
                    ForEach(0..<((columnasPuzzleSesion - puzzleList.count % columnasPuzzleSesion) % columnasPuzzleSesion), id: \.self) { _ in
                        paleta.superficie.frame(height: alturaPuzzleSesion)
                    }
                }
                .background(paleta.divisor)
                paleta.borde.frame(height: 1)
                if muestraEventos {
                    VStack(alignment: .leading, spacing: 0) {
                        HStack(spacing: 1) {
                            ForEach(puzzle.eventos) { evento in
                                let activo = eventoId == evento.id
                                CeldaSelectorTerminal(activa: activo, acento: paleta.oro, alto: 44) {
                                    eventoId = evento.id
                                } contenido: {
                                    Text(LocalizedStringKey(evento.nombre))
                                        .font((activo ? TerminalFuente.negrita : .media).font(12))
                                        .lineLimit(1)
                                }
                            }
                        }
                        .background(paleta.borde)
                        paleta.borde.frame(height: 1)
                    }
                    .transition(fases == nil ? .selectorEventosSesion : .identity)
                }
                if let fases {
                    fases.padding(.horizontal, 14).padding(.vertical, 8)
                }
                Button {
                    if tieneNombre { crearSesion() }
                } label: {
                    Text("Crear sesión")
                        .textCase(.uppercase)
                        .tracking(0.8)
                        .font(TerminalFuente.negrita.font(13))
                        .foregroundStyle(temaApp.textoSobreAcento)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(paleta.azul)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PulsacionCrearSesion())
                .disabled(!tieneNombre || !permiteCrear)
                .compositingGroup()
                .opacity(tieneNombre ? 1 : 0.42)
                .padding(.horizontal, 14)
                .padding(.top, fases == nil ? separacionAntesDeCrearSesion : 0)
            }
            .padding(.bottom, fases == nil ? margenInferiorCrearSesion : 12)
            .onGeometryChange(for: CGFloat.self) { $0.size.height.rounded(.up) } action: { alturaTerminal = $0 }
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollDismissesKeyboard(fases == nil ? .automatic : .interactively)
    }

    // MARK: - Subvistas

    @ViewBuilder
    private func puzzleCell(_ p: PuzzleOption, idx: Int) -> some View {
        let isSelected = puzzleIdx == idx
        let iconCategoria = isSelected ? eventoId : p.id

        Button {
            let cambioDePuzzle = puzzleIdx != idx
            puzzleIdx = idx
            // Al cambiar de puzzle se empieza por su primer evento (Normal).
            if cambioDePuzzle { eventoId = p.eventos[0].id }

        } label: {
            ContenidoPuzzleSesion(nombre: textoCelda(p, isSelected: isSelected)) {
                IconoPuzzle(categoria: iconCategoria, size: tamanoIconoPuzzleSesion)
                    .foregroundStyle(isSelected ? (temaApp.colorScheme == .dark ? Color.black : Color.white) : temaApp.texto)
            } etiqueta: { nombreVisible in
                Text(verbatim: nombreVisible)
                    .font(.system(size: tamanoEtiquetaPuzzle))
                    .foregroundStyle(isSelected ? (temaApp.colorScheme == .dark ? Color.black : Color.white) : temaApp.texto)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .sustituirContenido(alCambiar: iconCategoria)
            }
            .background(isSelected ? temaApp.acento : temaApp.superficie)
            .cornerRadius(12)
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(temaApp.linea, lineWidth: isSelected ? 0 : 1)
            }
            .animarMovimiento(.seleccion, valor: isSelected)
        }
        .buttonStyle(PulsacionPlana())
    }

    /// Texto del botón del grid; añade el badge del evento cuando está elegido.
    private func textoCelda(_ p: PuzzleOption, isSelected: Bool) -> String {
        guard isSelected else { return p.display }
        let ev = p.eventos.first(where: { $0.id == eventoId }) ?? p.eventos[0]
        return ev.badge.isEmpty ? p.display : "\(p.display) \(ev.badge)"
    }

    // MARK: - Acción

    private func crearSesion() {
        guard onGuardar(nuevoNombre, eventoId) else {
            mostrarAlertaNombreInvalido = true
            return
        }
        nuevoNombre = ""
        mostrarFormulario = false
    }
}

struct BotonCrearSesionRedondeado: ButtonStyle {
    @Environment(\.isEnabled) private var habilitado
    @ScaledMetric(relativeTo: .subheadline) private var tamanoTexto: CGFloat = 15
    let acento: Color
    let tinta: Color
    let superficie: Color
    let tintaDesactivada: Color
    let radio: CGFloat

    func makeBody(configuration: Configuration) -> some View {
        let forma = RoundedRectangle(cornerRadius: radio)
        configuration.label
            .font(.system(size: tamanoTexto, weight: .semibold))
            .foregroundStyle(habilitado ? tinta : tintaDesactivada.opacity(0.7))
            .multilineTextAlignment(.center)
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(acento.opacity(habilitado ? 1 : 0.34), in: forma)
            .background {
                if !habilitado {
                    forma.fill(superficie)
                }
            }
            .contentShape(forma)
            .opacity(habilitado && configuration.isPressed ? 0.78 : 1)
            .animarMovimiento(configuration.isPressed ? .pulsacion : .liberacion, valor: configuration.isPressed)
    }
}

struct BotonCerrarNuevaSesion: View {
    let diseno: DisenoApp
    var colorIcono: Color? = nil
    var fondoRetro: Color? = nil
    var colorPlano: Color? = nil
    var icono: String = "xmark"
    var etiquetaAccesibilidad: LocalizedStringKey = "Cerrar"
    let accion: () -> Void

    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var retro
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon

    var body: some View {
        Button(action: accion) {
            superficie
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(PulsacionCrearSesion())
        .accessibilityLabel(etiquetaAccesibilidad)
    }

    private func glifo(_ color: Color) -> some View {
        GlifoTerminal(sistema: icono, tamano: 18)
            .foregroundStyle(colorIcono ?? color)
            .frame(width: 40, height: 40)
    }

    @ViewBuilder
    private var superficie: some View {
        switch diseno {
        case .clasico:
            if #available(iOS 26, *) {
                glifo(tema.texto).glassEffect(.regular.interactive(), in: .circle)
            } else {
                glifo(tema.texto).background(.regularMaterial, in: Circle())
            }
        case .retro:
            glifo(retro.tinta).cajaRetro(fondoRetro ?? retro.amarillo, radio: 9, desplazamiento: 2, grosor: 1.7)
        case .horizonte:
            let forma = RoundedRectangle(cornerRadius: 9)
            glifo(horizonte.texto).background(horizonte.superficieSolida, in: forma)
                .overlay { forma.strokeBorder(horizonte.borde, lineWidth: 1) }
        case .plumon:
            glifo(plumon.tinta)
                .background(plumon.fondo, in: ContornoCerrarPlumon())
                .overlay { ContornoCerrarPlumon().stroke(plumon.tinta, lineWidth: 2.4) }
        case .terminal:
            glifo(tema.texto).background(tema.paletaTerminal.fondo)
                .overlay { Rectangle().strokeBorder(tema.paletaTerminal.borde, lineWidth: 1) }
        case .diario:
            glifo(tema.texto).recorteDiario(tema.paletaDiario, radio: 6, sombra: 2)
        case .arcade:
            let paleta = tema.paletaArcade
            glifo(paleta.texto)
                .marcoArcade(paleta, fondo: paleta.superficie, borde: paleta.borde,
                             paso: 3.5, sombra: CGSize(width: 0, height: 2))
        case .ticket:
            glifo(tema.texto).marcoTicket(tema.paletaTicket, corte: .esquinas, mordida: 4.5)
        case .plano:
            let paleta = tema.paletaPlano
            let tintaPlano = colorPlano ?? paleta.cian
            glifo(tintaPlano).placaPlano(paleta, fondo: paleta.suave(tintaPlano),
                                         borde: tintaPlano, corte: 6, grosor: 1.2)
        }
    }
}

private struct ContornoCerrarPlumon: Shape {
    func path(in rect: CGRect) -> Path {
        // Mismo recorrido de tinta que marcoPlumon con un lado de 40 y radio 11.
        var contorno = Path()
        contorno.move(to: CGPoint(x: 13.16, y: 3.63))
        contorno.addCurve(to: CGPoint(x: 26.84, y: 2.16), control1: CGPoint(x: 16.99, y: 5.83),
                          control2: CGPoint(x: 22.19, y: -1.51))
        contorno.addQuadCurve(to: CGPoint(x: 37.84, y: 13.16), control: CGPoint(x: 37.84, y: 2.16))
        contorno.addCurve(to: CGPoint(x: 37.84, y: 26.84), control1: CGPoint(x: 34.96, y: 18.08),
                          control2: CGPoint(x: 40.72, y: 21.92))
        contorno.addQuadCurve(to: CGPoint(x: 26.84, y: 37.84), control: CGPoint(x: 37.84, y: 37.84))
        contorno.addCurve(to: CGPoint(x: 13.16, y: 37.11), control1: CGPoint(x: 22.19, y: 34.17),
                          control2: CGPoint(x: 18.36, y: 41.51))
        contorno.addQuadCurve(to: CGPoint(x: 2.16, y: 26.84), control: CGPoint(x: 2.16, y: 37.11))
        contorno.addCurve(to: CGPoint(x: 2.16, y: 13.16), control1: CGPoint(x: 5.04, y: 21.92),
                          control2: CGPoint(x: -0.72, y: 18.08))
        contorno.addQuadCurve(to: CGPoint(x: 13.16, y: 3.63), control: CGPoint(x: 2.16, y: 3.63))
        contorno.closeSubpath()
        return contorno.applying(CGAffineTransform(a: rect.width / 40, b: 0, c: 0, d: rect.height / 40,
                                                 tx: rect.minX, ty: rect.minY))
    }
}

private struct PulsacionCrearSesion: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.78 : 1)
            .animarMovimiento(configuration.isPressed ? .pulsacion : .liberacion, valor: configuration.isPressed)
    }
}

#Preview {
    CrearCategoriaView(
        vm: RubikViewModel(),
        mostrarFormulario: .constant(true),
        mostrarAlertaNombreInvalido: .constant(false)
    )
}
