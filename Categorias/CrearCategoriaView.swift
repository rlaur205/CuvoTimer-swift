import SwiftUI

// MARK: - Vista principal

struct CrearCategoriaView: View {

    @ObservedObject var vm: RubikViewModel
    @Environment(\.temaApp) private var temaApp
    @Binding var mostrarFormulario: Bool
    @Binding var mostrarAlertaNombreInvalido: Bool
    private var movimiento = Movimiento()

    @State private var nuevoNombre = ""
    @State private var alturaTerminal: CGFloat = 0
    @State private var puzzleIdx: Int = 1          // 3×3 por defecto
    @State private var eventoId: String = "3x3"    // Normal por defecto
    // Puzzle cuyo popover de eventos está abierto (nil = ninguno)
    @State private var popoverPuzzleIdx: Int? = nil

    // MARK: Computed helpers
    private var puzzle: PuzzleOption { puzzleList[puzzleIdx] }

    private var textoCrearComo: String {
        let ev = puzzle.eventos.first(where: { $0.id == eventoId }) ?? puzzle.eventos[0]
        if ev.badge.isEmpty { return puzzle.display }
        return "\(puzzle.display) \(ev.badge)"
    }

    // MARK: Body
    var body: some View {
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
        .onChange(of: nuevoNombre) { _, nombre in
            if nombre.count > 10 { nuevoNombre = String(nombre.prefix(10)) }
        }
        .tint(temaApp.acento)
        .foregroundStyle(temaApp.texto)
        .background(temaApp.fondo)
        .alert("Nombre inválido", isPresented: $mostrarAlertaNombreInvalido) {
            Button("Aceptar") {}
        } message: {
            Text("El nombre no puede estar vacío y tiene un máximo de 10 caracteres.")
        }
        .presentationDetents(temaApp.esArcade || temaApp.esDiario || temaApp.esTicket || temaApp.esPlano ? [.fraction(0.94), .large] : [.height(480)])
        .presentationCornerRadius(temaApp.esPlano ? 8 : temaApp.esArcade ? 0 : temaApp.esTicket ? 16 : temaApp.esDiario ? 12 : nil)
        .presentationDragIndicator(temaApp.esArcade ? .hidden : .visible)
        .presentationBackground(temaApp.fondo)
        .fondoHojaTerminal(temaApp, altura: alturaTerminal)
    }

    private var contenidoClasico: some View {
        VStack(spacing: 0) {

            // ── Contenido ────────────────────────────────────────────
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {

                    // — Nombre ——————————————————————————————————
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("Nombre")
                                .font(.subheadline).fontWeight(.medium)
                                .foregroundStyle(temaApp.texto.opacity(0.65))

                            Spacer()
                            Text("\(nuevoNombre.count)/10")
                                .font(.caption)
                                .foregroundStyle(nuevoNombre.count >= 10 ? Color.red : temaApp.texto.opacity(0.65))
                        }
                        TextField("Nombre de la sesión", text: $nuevoNombre)
                            .padding(12)
                            .background(temaApp.superficie)
                            .foregroundStyle(temaApp.texto)
                            .cornerRadius(10)
                            .overlay {
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(temaApp.linea, lineWidth: 1)
                            }
                    }

                    // — Puzzle ——————————————————————————————————
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Puzzle")
                            .font(.subheadline).fontWeight(.medium)
                            .foregroundStyle(temaApp.texto.opacity(0.65))

                        LazyVGrid(
                            columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4),
                            spacing: 10
                        ) {
                            ForEach(Array(puzzleList.enumerated()), id: \.element.id) { idx, p in
                                puzzleCell(p, idx: idx)
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 24)
                .padding(.bottom, 16)
            }
            .scrollBounceBehavior(.basedOnSize)

            Spacer(minLength: 0)

            // ── Barra inferior ───────────────────────────────────────
            VStack(spacing: 0) {
                Button(action: crearSesion) {
                    Text("Crear sesión")
                        .font(.headline)
                        .foregroundStyle(temaApp.textoSobreAcento)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                }
                .accionPrincipal()
                .controlSize(.large)
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var contenidoPlano: some View {
        let paleta = temaApp.paletaPlano
        return ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Nueva sesión").textCase(.uppercase).font(FuentePlano.titulo(26)).tracking(0.8).accessibilityAddTraits(.isHeader)
                CotaPlano(titulo: "Nombre de la sesión")
                TextField("Nombre", text: $nuevoNombre)
                    .font(TerminalFuente.negrita.font(18))
                    .padding(14)
                    .marcoPlano(paleta)
                CotaPlano(titulo: "Puzzle")
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                    ForEach(puzzleList.indices, id: \.self) { indice in
                        let opcion = puzzleList[indice]
                        let activa = puzzleIdx == indice
                        Button {
                            puzzleIdx = indice
                            eventoId = opcion.eventos[0].id
                        } label: {
                            VStack(spacing: 5) {
                                IconoPuzzle(categoria: opcion.id, size: 24, multiplicadorTrazo: 1.25)
                                    .foregroundStyle(activa ? Color.white : paleta.capas[indice % paleta.capas.count])
                                Text(opcion.display.replacingOccurrences(of: "x", with: "×")).font(FuentePlano.titulo(12.5)).lineLimit(1)
                            }
                            .foregroundStyle(activa ? Color.white : paleta.texto)
                            .frame(maxWidth: .infinity, minHeight: 70)
                            .placaPlano(paleta, fondo: activa ? paleta.hero : nil, borde: activa ? paleta.cian : nil, corte: 7)
                        }
                        .buttonStyle(PulsacionPlano())
                        .accessibilityAddTraits(activa ? .isSelected : [])
                    }
                }
                if puzzle.eventos.count > 1 {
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
                }
                Button(action: crearSesion) { Text("Crear sesión").textCase(.uppercase).frame(maxWidth: .infinity) }
                    .buttonStyle(BotonPlano())
                    .disabled(nuevoNombre.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding(.horizontal, 18).padding(.top, 8).padding(.bottom, 28)
        }
        .animarMovimiento(.estructura, valor: puzzleIdx)
    }

    private var contenidoTicket: some View {
        let paleta = temaApp.paletaTicket
        return ScrollView {
            VStack(alignment: .leading, spacing: 15) {
                Text("Nueva sesión").textCase(.uppercase).font(FuenteTicket.titulo(26)).accessibilityAddTraits(.isHeader)
                CorteSeccionTicket(titulo: "Nombre de la sesión")
                TextField("Nombre", text: $nuevoNombre)
                    .font(TerminalFuente.negrita.font(16))
                    .padding(14)
                    .marcoTicket(paleta, corte: .recibo(doble: true))
                CorteSeccionTicket(titulo: "Puzzle", tinta: .coral)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                    ForEach(puzzleList.indices, id: \.self) { indice in
                        let opcion = puzzleList[indice]
                        let activa = puzzleIdx == indice
                        Button {
                            puzzleIdx = indice
                            eventoId = opcion.eventos[0].id
                        } label: {
                            VStack(spacing: 5) {
                                IconoPuzzle(categoria: opcion.id, size: 24, multiplicadorTrazo: 1.25)
                                Text(opcion.display.replacingOccurrences(of: "x", with: "×")).font(FuenteTicket.titulo(14)).lineLimit(1)
                            }
                            .foregroundStyle(activa ? paleta.acento : paleta.texto)
                            .frame(maxWidth: .infinity, minHeight: 62)
                            .marcoTicket(paleta, corte: .esquinas, fondo: activa ? paleta.suave(.coral) : nil,
                                         borde: activa ? paleta.acento : nil, mordida: 4.5)
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(activa ? .isSelected : [])
                    }
                }
                if puzzle.eventos.count > 1 {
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
                Button(action: crearSesion) { Text("Crear sesión").textCase(.uppercase).frame(maxWidth: .infinity) }
                    .buttonStyle(BotonTicket())
                    .disabled(nuevoNombre.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding(16)
        }
        .animarMovimiento(.estructura, valor: puzzleIdx)
    }

    private var contenidoArcade: some View {
        let paleta = temaApp.paletaArcade
        return VStack(spacing: 0) {
            TiradorArcade()
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Nueva sesión").font(FuenteArcade.pixel(20)).accessibilityAddTraits(.isHeader)
                    SelloArcade(titulo: "Nombre de la sesión", tinta: .cian)
                    TextField("Nombre", text: $nuevoNombre)
                        .font(TerminalFuente.negrita.font(16))
                        .padding(13)
                        .marcoArcade(paleta, fondo: paleta.profunda, doble: true)
                    SelloArcade(titulo: "Puzzle", tinta: .amarillo)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                        ForEach(puzzleList.indices, id: \.self) { indice in
                            let opcion = puzzleList[indice]
                            let activo = indice == puzzleIdx
                            Button {
                                puzzleIdx = indice
                                eventoId = opcion.eventos[0].id
                            } label: {
                                VStack(spacing: 6) {
                                    IconoPuzzle(categoria: opcion.id, size: 22)
                                    Text(opcion.display).font(FuenteArcade.pixel(10)).lineLimit(1).minimumScaleFactor(0.62)
                                }
                                .foregroundStyle(activo ? paleta.tinta(.amarillo) : paleta.texto)
                                .frame(maxWidth: .infinity, minHeight: 67)
                                .marcoArcade(paleta, fondo: activo ? paleta.suave(.amarillo) : paleta.profunda,
                                             borde: activo ? paleta.tinta(.amarillo) : paleta.borde)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(activo ? .isSelected : [])
                        }
                    }
                    if puzzle.eventos.count > 1 {
                        SelloArcade(titulo: "Evento", tinta: .verde)
                        HStack(spacing: 8) {
                            ForEach(puzzle.eventos) { evento in
                                Button(LocalizedStringKey(evento.nombre)) { eventoId = evento.id }
                                    .buttonStyle(BotonArcade(tinta: .verde, relleno: eventoId == evento.id, anchoCompleto: true))
                                    .accessibilityAddTraits(eventoId == evento.id ? .isSelected : [])
                            }
                        }
                    }
                    Button("Crear sesión", action: crearSesion)
                        .buttonStyle(BotonArcade(tinta: .cian, anchoCompleto: true))
                        .disabled(nuevoNombre.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
                .padding(16)
            }
        }
    }

    private var contenidoDiario: some View {
        let paleta = temaApp.paletaDiario
        let valido = !nuevoNombre.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        return ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Nueva sesión")
                    .font(FuenteDiario.negrita.font(26, relativa: .title))
                    .accessibilityAddTraits(.isHeader)
                EncabezadoSeccionDiario(titulo: "Nombre de la sesión", tinta: .cobalto)
                TextField("Nombre", text: $nuevoNombre)
                    .font(FuenteDiario.negrita.font(16))
                    .padding(13)
                    .recorteDiario(paleta, radio: 5, doble: true)
                EncabezadoSeccionDiario(titulo: "Puzzle", tinta: .bermellon)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 9), count: 3), spacing: 9) {
                    ForEach(puzzleList.indices, id: \.self) { indice in
                        let opcion = puzzleList[indice]
                        let activo = indice == puzzleIdx
                        Button {
                            if !activo {
                                puzzleIdx = indice
                                eventoId = opcion.eventos[0].id
                            }
                        } label: {
                            VStack(spacing: 5) {
                                IconoPuzzle(categoria: opcion.id, size: 23)
                                Text(verbatim: opcion.display)
                                    .font(TerminalFuente.negrita.font(10))
                            }
                            .foregroundStyle(activo ? paleta.acento(.bermellon) : paleta.texto)
                            .frame(maxWidth: .infinity, minHeight: 70)
                            .recorteDiario(paleta, tinta: activo ? .bermellon : nil, radio: 6, sombra: 0)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(activo ? .isSelected : [])
                    }
                }
                if puzzle.eventos.count > 1 {
                    EncabezadoSeccionDiario(titulo: "Evento", tinta: .esmeralda)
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
                Button(action: crearSesion) {
                    Text("Crear sesión")
                        .textCase(.uppercase)
                        .font(TerminalFuente.negrita.font(13))
                        .tracking(0.8)
                        .foregroundStyle(paleta.sobre(.bermellon))
                        .frame(maxWidth: .infinity, minHeight: 49)
                        .background(paleta.acento(.bermellon).opacity(valido ? 1 : 0.4), in: RoundedRectangle(cornerRadius: 6))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(!valido)
            }
            .padding(16)
        }
        .scrollBounceBehavior(.basedOnSize)
    }

    private var contenidoTerminal: some View {
        let paleta = temaApp.paletaTerminal
        let puedeCrear = !nuevoNombre.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        return ScrollView {
            VStack(spacing: 0) {
                TiradorTerminal()
                PestanaTerminal(titulo: Text("Nueva sesión"), marcoPestana: false) {
                    BotonTerminal("Cerrar", icono: "xmark", color: paleta.texto) { mostrarFormulario = false }
                }
                EncabezadoPanelTerminal(titulo: "Nombre", acento: paleta.oro)
                VStack(alignment: .trailing, spacing: 8) {
                    TextField("Nombre de la sesión", text: $nuevoNombre,
                              prompt: Text("Nombre de la sesión").foregroundStyle(paleta.terciario))
                        .font(TerminalFuente.negrita.font(14))
                        .padding(12)
                        .background(paleta.fondo)
                        .overlay { Rectangle().strokeBorder(paleta.borde, lineWidth: 1) }
                    Text("\(nuevoNombre.count)/10")
                        .font(TerminalFuente.media.font(11, relativa: .caption))
                        .foregroundStyle(nuevoNombre.count >= 10 ? paleta.rojo : paleta.secundario)
                }
                .padding(14)
                .background(paleta.superficie)
                paleta.borde.frame(height: 1)
                EncabezadoPanelTerminal(titulo: "Puzzle", acento: paleta.azul)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(minimum: 0), spacing: 1), count: 4), spacing: 1) {
                    ForEach(puzzleList.indices, id: \.self) { indice in
                        let opcion = puzzleList[indice]
                        let activa = puzzleIdx == indice
                        CeldaSelectorTerminal(activa: activa, acento: paleta.azul, alto: 66) {
                            guard indice != puzzleIdx else { return }
                            puzzleIdx = indice
                            eventoId = opcion.eventos[0].id
                        } contenido: {
                            VStack(spacing: 4) {
                                IconoPuzzle(categoria: opcion.id, size: 22)
                                Text(verbatim: opcion.display)
                                    .font((activa ? TerminalFuente.negrita : .media).font(10, relativa: .caption))
                                    .lineLimit(1)
                            }
                            .padding(.horizontal, 4)
                            .foregroundStyle(activa ? paleta.azul : paleta.texto)
                        }
                    }
                    ForEach(0..<((4 - puzzleList.count % 4) % 4), id: \.self) { _ in
                        paleta.superficie.frame(height: 66)
                    }
                }
                .background(paleta.divisor)
                paleta.borde.frame(height: 1)
                if puzzle.eventos.count > 1 {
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
                Button(action: crearSesion) {
                    Text("Crear sesión")
                        .textCase(.uppercase)
                        .tracking(0.7)
                        .font(TerminalFuente.negrita.font(12.5))
                        .foregroundStyle(puedeCrear ? temaApp.textoSobreAcento : paleta.secundario)
                        .frame(maxWidth: .infinity, minHeight: 46)
                        .background(puedeCrear ? paleta.azul : paleta.azul.opacity(0.58))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(!puedeCrear)
                .padding(.horizontal, 14)
                .padding(.top, 16)
            }
            .padding(.bottom, 24)
            .onGeometryChange(for: CGFloat.self) { $0.size.height.rounded(.up) } action: { alturaTerminal = $0 }
        }
        .scrollBounceBehavior(.basedOnSize)
    }

    // MARK: - Subvistas

    @ViewBuilder
    private func puzzleCell(_ p: PuzzleOption, idx: Int) -> some View {
        let isSelected = puzzleIdx == idx
        let tieneVariosEventos = p.eventos.count > 1
        let iconCategoria = isSelected ? eventoId : p.id

        Button {
            let cambioDePuzzle = puzzleIdx != idx
            puzzleIdx = idx
            // Al cambiar de puzzle se empieza por su primer evento (Normal).
            if cambioDePuzzle { eventoId = p.eventos[0].id }

            if tieneVariosEventos {
                popoverPuzzleIdx = idx
            } else {
                popoverPuzzleIdx = nil
            }
        } label: {
            VStack(spacing: 6) {
                IconoPuzzle(categoria: iconCategoria, size: 26)
                    .foregroundStyle(isSelected ? (temaApp.colorScheme == .dark ? Color.black : Color.white) : temaApp.texto)
                Text(textoCelda(p, isSelected: isSelected))
                    .font(.caption2)
                    .foregroundStyle(isSelected ? (temaApp.colorScheme == .dark ? Color.black : Color.white) : temaApp.texto)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .sustituirContenido(alCambiar: iconCategoria)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 62)
            .background(isSelected ? temaApp.acento : temaApp.superficie)
            .cornerRadius(12)
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(temaApp.linea, lineWidth: isSelected ? 0 : 1)
            }
            .animarMovimiento(.seleccion, valor: isSelected)
        }
        .buttonStyle(PulsacionPlana())
        .popover(
            isPresented: Binding(
                get: { popoverPuzzleIdx == idx },
                set: { if !$0 { popoverPuzzleIdx = nil } }
            ),
            arrowEdge: .top
        ) {
            popoverEventos(p)
        }
    }

    @ViewBuilder
    private func popoverEventos(_ p: PuzzleOption) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Evento · \(p.display)")
                .font(.caption).fontWeight(.semibold)
                .foregroundStyle(temaApp.texto.opacity(0.65))
                .padding(.bottom, 2)

            ForEach(p.eventos) { ev in
                let seleccionado = eventoId == ev.id

                Button {
                    eventoId = ev.id
                    popoverPuzzleIdx = nil
                } label: {
                    HStack(spacing: 8) {
                        Text(LocalizedStringKey(ev.nombre))
                            .font(.subheadline)
                            .foregroundStyle(temaApp.texto)

                        if !ev.badge.isEmpty {
                            Text(ev.badge)
                                .font(.caption2).bold()
                                .foregroundStyle(temaApp.acento)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(temaApp.acento.opacity(0.15))
                                .clipShape(Capsule())
                        }

                        Spacer(minLength: 12)

                        if seleccionado {
                            Image(systemName: "checkmark")
                                .font(.footnote).bold()
                                .foregroundStyle(temaApp.acento)
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(seleccionado ? temaApp.acento.opacity(0.12) : Color.clear)
                    .cornerRadius(8)
                }
                .buttonStyle(PulsacionPlana())
            }
        }
        .padding(14)
        .frame(width: 210)
        .foregroundStyle(temaApp.texto)
        .background(temaApp.fondo)
        .presentationCompactAdaptation(.popover)
    }

    /// Texto del botón del grid; añade el badge del evento cuando está elegido.
    private func textoCelda(_ p: PuzzleOption, isSelected: Bool) -> String {
        guard isSelected else { return p.display }
        let ev = p.eventos.first(where: { $0.id == eventoId }) ?? p.eventos[0]
        return ev.badge.isEmpty ? p.display : "\(p.display) \(ev.badge)"
    }

    // MARK: - Acción

    private func crearSesion() {
        guard vm.crearSesion(nombre: nuevoNombre, categoria: eventoId) else {
            mostrarAlertaNombreInvalido = true
            return
        }
        nuevoNombre = ""
        mostrarFormulario = false
    }
}

#Preview {
    CrearCategoriaView(
        vm: RubikViewModel(),
        mostrarFormulario: .constant(true),
        mostrarAlertaNombreInvalido: .constant(false)
    )
}
