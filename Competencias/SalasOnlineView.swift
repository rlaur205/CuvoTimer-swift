import SwiftUI

struct SalasOnlineView: View {
    let diseno: DisenoApp
    @EnvironmentObject private var cuenta: CuentaViewModel
    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon
    @Environment(\.dismiss) private var volver
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var modelo = SalasOnlineViewModel()
    @State private var nombre = ""
    @State private var codigo = ""
    @State private var categoria = "3x3"
    @State private var unir = false
    @State private var presentarRonda = false
    @State private var confirmarSalidaTerminal = false
    @State private var salirAlFormulario = false
    @State private var mostrarCategoriasTerminal = false
    @State private var marcoCategoriasTerminal = CGRect.zero
    @FocusState private var campoActivo: String?
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento

    private var estiloRetro: Bool { diseno == .retro }
    private var estiloHorizonte: Bool { diseno == .horizonte }
    private var estiloPlumon: Bool { diseno == .plumon }

    private var nombreValido: Bool {
        let valor = nombre.trimmingCharacters(in: .whitespacesAndNewlines)
        return !valor.isEmpty && valor.unicodeScalars.count <= 30
            && !valor.unicodeScalars.contains(where: { CharacterSet.controlCharacters.contains($0) })
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if let sala = modelo.sala {
                    if diseno == .terminal || diseno == .diario || diseno == .arcade || diseno == .ticket || diseno == .plano {
                        salaTerminal(sala)
                    } else {
                        salaView(sala)
                    }
                } else {
                    if let codigo = modelo.codigoParaVolver {
                        accion("Volver a la sala \(codigo)", id: "salas-volver-guardada", destacado: true,
                               deshabilitado: modelo.conectando) {
                            Task { await modelo.volverSalaGuardada() }
                        }
                    }
                    entrada
                }
                if modelo.relevoPendiente { Text("Esperando al anfitrión o su relevo").font(.footnote) }
                if let error = modelo.error {
                    if estiloPlumon {
                        HStack(spacing: 6) {
                            PlumonTacheForma(semilla: 1509, grosor: 1.8)
                                .fill(plumon.rojo)
                                .frame(width: 11, height: 11)
                                .accessibilityHidden(true)
                            Text(error)
                                .font(PlumonTipografia.etiqueta(.footnote, peso: .semibold))
                                .foregroundStyle(plumon.rojo)
                        }
                        .accessibilityIdentifier("salas-error")
                    } else {
                        Text(error)
                            .font(diseno == .terminal ? TerminalFuente.media.font(14) : .footnote)
                            .foregroundStyle(diseno == .terminal ? tema.paletaTerminal.rojo
                                             : estiloRetro ? paleta.coral : (estiloHorizonte ? horizonte.peligro : .red))
                            .accessibilityIdentifier("salas-error")
                    }
                }
            }
            .padding(diseno == .terminal || diseno == .diario || diseno == .arcade || diseno == .ticket || diseno == .plano ? 16 : 20)
            .frame(maxWidth: 580)
            .frame(maxWidth: .infinity, alignment: .top)
        }
        .background {
            if diseno == .plano {
                FondoPlano(paleta: tema.paletaPlano).ignoresSafeArea()
            } else if diseno == .ticket {
                FondoTicket(paleta: tema.paletaTicket).ignoresSafeArea()
            } else if diseno == .arcade {
                FondoArcade(paleta: tema.paletaArcade).ignoresSafeArea()
            } else if diseno == .diario {
                FondoPapelDiario(paleta: tema.paletaDiario).ignoresSafeArea()
            } else if estiloHorizonte {
                HorizontePaisajeView(modo: .sutil(altura: 110))
            } else if estiloPlumon {
                plumon.fondo.ignoresSafeArea()
            } else {
                (estiloRetro ? paleta.fondo : tema.fondo).ignoresSafeArea()
            }
        }
        .foregroundStyle(estiloRetro ? paleta.texto : (estiloHorizonte ? horizonte.texto : (estiloPlumon ? plumon.tinta : tema.texto)))
        .tint(estiloRetro ? paleta.texto : (estiloHorizonte ? horizonte.acento : (estiloPlumon ? plumon.azul : tema.acento)))
        .navigationTitle(Text(modelo.sala == nil ? LocalizedStringKey("Jugar con amigos") : LocalizedStringKey("Sala privada")))
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: scenePhase, initial: true) { _, fase in
            modelo.actualizarPrimerPlano(fase == .active)
        }
        .toolbar(diseno == .terminal || diseno == .diario || diseno == .arcade || diseno == .ticket || diseno == .plano ? .hidden : .automatic, for: .navigationBar)
        .safeAreaInset(edge: .top, spacing: 0) {
            if diseno == .plano {
                CabeceraPlano(titulo: modelo.sala == nil ? "Jugar con amigos" : "Sala privada", volver: volverSala) {}
            } else if diseno == .ticket {
                CabeceraTicket(titulo: modelo.sala == nil ? "Jugar con amigos" : "Sala privada", volver: volverSala) {}
            } else if diseno == .arcade {
                CabeceraArcade(titulo: modelo.sala == nil ? "Jugar con amigos" : "Sala privada", volver: volverSala) {}
            } else if diseno == .diario {
                CabeceraDiario(titulo: modelo.sala == nil ? "Jugar con amigos" : "Sala privada",
                              volver: volverSala, iconoVolver: "chevron.left") {}
                    .padding(.horizontal, 16)
                    .padding(.vertical, 6)
            } else if diseno == .terminal {
                PestanaTerminal(titulo: Text(modelo.sala == nil ? LocalizedStringKey("Jugar con amigos") : LocalizedStringKey("Sala privada")),
                               volver: {
                                   if modelo.sala == nil { cambiarPantallaTerminal { volver() } }
                                   else {
                                       salirAlFormulario = false
                                       confirmarSalidaTerminal = true
                                   }
                               }) {}
            }
        }
        .overlay {
            if confirmarSalidaTerminal && diseno == .plano {
                DialogoPlano(titulo: "¿Salir de la sala?", detalle: Text("Saldrás de esta sala."), aceptar: "Salir", cancelarTitulo: "Quedarme", estiloSala: true) {
                    confirmarSalidaTerminal = false
                } confirmar: {
                    confirmarSalidaTerminal = false
                    modelo.salir()
                    if !salirAlFormulario { volver() }
                }
            } else if confirmarSalidaTerminal && diseno == .ticket {
                DialogoTicket(titulo: "¿Salir de la sala?", detalle: Text("Saldrás de esta sala."), aceptar: "Salir") {
                    confirmarSalidaTerminal = false
                } confirmar: {
                    confirmarSalidaTerminal = false
                    modelo.salir()
                    if !salirAlFormulario { volver() }
                }
            } else if confirmarSalidaTerminal && diseno == .arcade {
                DialogoArcade(titulo: "¿Salir de la sala?",
                              detalle: Text(modelo.resultadoPendiente ? "Hay un tiempo pendiente de envío." : "Saldrás de esta sala."),
                              confirmarTitulo: "Salir") {
                    confirmarSalidaTerminal = false
                } confirmar: {
                    confirmarSalidaTerminal = false
                    modelo.salir()
                    if !salirAlFormulario { volver() }
                }
            } else if confirmarSalidaTerminal && diseno == .diario {
                ConfirmacionSalidaSalaDiario(resultadoPendiente: modelo.resultadoPendiente) {
                    confirmarSalidaTerminal = false
                } confirmar: {
                    confirmarSalidaTerminal = false
                    modelo.salir()
                    if !salirAlFormulario { volver() }
                }
            } else if confirmarSalidaTerminal {
                ConfirmacionSalidaSalaTerminal(resultadoPendiente: modelo.resultadoPendiente) {
                    confirmarSalidaTerminal = false
                } confirmar: {
                    confirmarSalidaTerminal = false
                    modelo.salir()
                    if !salirAlFormulario { cambiarPantallaTerminal { volver() } }
                }
            }
        }
        .overlay { menuCategoriasTerminal }
        .coordinateSpace(name: "sala-terminal")
        .toolbarBackground(estiloPlumon ? plumon.fondo : .clear, for: .navigationBar)
        .toolbarColorScheme(estiloPlumon ? (plumon.oscura ? .dark : .light) : nil, for: .navigationBar)
        .onAppear {
            if nombre.isEmpty { nombre = cuenta.usuario?.username ?? "" }
        }
        .onChange(of: modelo.sala?.ronda?.id) { _, rondaID in
            if rondaID != nil { mostrarRonda(true) }
            else if modelo.salaCaducada { mostrarRonda(false) }
        }
        .fullScreenCover(isPresented: $presentarRonda, onDismiss: {
            if modelo.sala?.ronda != nil { modelo.salir() }
            if diseno == .terminal, !modelo.salaCaducada { cambiarPantallaTerminal { volver() } }
        }) {
            if let ronda = modelo.sala?.ronda {
                ContenedorSalaView(ronda: ronda, modelo: modelo, diseno: diseno) {
                    modelo.salir()
                    mostrarRonda(false)
                }
                .interactiveDismissDisabled()
            }
        }
        .onDisappear {
            if !presentarRonda { modelo.salir(voluntaria: false) }
        }
    }

    private func volverSala() {
        if modelo.sala == nil { volver() }
        else {
            salirAlFormulario = false
            confirmarSalidaTerminal = true
        }
    }

    private func mostrarRonda(_ visible: Bool) {
        guard diseno == .terminal else {
            presentarRonda = visible
            return
        }
        cambiarPantallaTerminal { presentarRonda = visible }
    }

    @ViewBuilder
    private var entrada: some View {
        if diseno == .terminal || diseno == .diario || diseno == .arcade || diseno == .ticket || diseno == .plano {
            entradaTerminal
        } else if unir {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Unirse a sala").font(diseno == .terminal ? TerminalFuente.negrita.font(20) : estiloHorizonte ? HorizonteTipografia.titulo(.title2, peso: .bold) : (estiloPlumon ? PlumonTipografia.titulo(.title2, peso: .bold) : .title2.bold()))
                    if estiloPlumon {
                        PlumonSubrayadoForma(semilla: 1511, grosor: 2.5)
                            .fill(plumon.azul)
                            .frame(width: 72, height: 4)
                            .accessibilityHidden(true)
                    }
                }
                Text("Pide el código al anfitrión.").font(estiloPlumon ? PlumonTipografia.etiqueta(.subheadline, peso: .regular) : .subheadline)
                    .foregroundStyle(estiloHorizonte ? horizonte.secundario : (estiloPlumon ? plumon.secundario : .primary))
                campoNombre
                Text("Código de sala").font(estiloPlumon ? PlumonTipografia.etiqueta(.subheadline, peso: .semibold) : .subheadline.weight(.semibold))
                TextField("Código de sala", text: $codigo)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                    .estiloCampoSala(diseno: diseno, semilla: 1513)
                    .accessibilityIdentifier("salas-codigo-entrada")
                accion("Unirse", id: "salas-confirmar-union", destacado: true, deshabilitado: !nombreValido || codigo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || modelo.conectando) {
                    Task { await modelo.unirse(codigo: codigo, nombre: nombre) }
                }
                if estiloPlumon {
                    Button("Volver") {
                        unir = false
                        modelo.limpiarError()
                    }
                    .frame(maxWidth: .infinity)
                    .buttonStyle(BotonPlumon(color: plumon.tinta, semilla: 1517))
                } else {
                    Button("Volver") {
                        unir = false
                        modelo.limpiarError()
                    }
                }
            }
            .tarjetaSala(diseno: diseno, semilla: 1510)
        } else {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 2) {
                    Label("Jugar con amigos", systemImage: "person.2.fill")
                        .font(diseno == .terminal ? TerminalFuente.negrita.font(20) : estiloHorizonte ? HorizonteTipografia.titulo(.title2, peso: .bold) : (estiloPlumon ? PlumonTipografia.titulo(.title2, peso: .bold) : .title2.bold()))
                    if estiloPlumon {
                        PlumonSubrayadoForma(semilla: 1502, grosor: 2.5)
                            .fill(plumon.azul)
                            .frame(width: 82, height: 4)
                            .accessibilityHidden(true)
                    }
                }
                Text("Comparte una sala con tus amigos.")
                    .font(estiloPlumon ? PlumonTipografia.etiqueta(.subheadline, peso: .regular) : .subheadline)
                    .foregroundStyle(estiloHorizonte ? horizonte.secundario : (estiloPlumon ? plumon.secundario : .primary))
                campoNombre
                if estiloPlumon {
                    PlumonDivisorTrazo(semilla: 1506, grosor: 1.9, corto: false)
                    HStack(spacing: 10) {
                        Text("Categoría de la sala")
                            .font(PlumonTipografia.etiqueta(.subheadline, peso: .semibold))
                        Spacer(minLength: 8)
                        Picker("Categoría de la sala", selection: $categoria) {
                            ForEach(puzzleList.flatMap(\.eventos).filter { ScrambleEngine.Puzzle(categoria: $0.id) != nil }) { evento in
                                Text(evento.id).tag(evento.id)
                            }
                        }
                        .labelsHidden()
                        .tint(plumon.azul)
                        .accessibilityIdentifier("salas-categoria-crear")
                    }
                    .frame(minHeight: 36)
                } else {
                    Picker("Categoría de la sala", selection: $categoria) {
                        ForEach(puzzleList.flatMap(\.eventos).filter { ScrambleEngine.Puzzle(categoria: $0.id) != nil }) { evento in
                            Text(evento.id).tag(evento.id)
                        }
                    }
                    .accessibilityIdentifier("salas-categoria-crear")
                }
                accion("Crear sala", id: "salas-crear", destacado: true, deshabilitado: !nombreValido || modelo.conectando) {
                    Task { await modelo.crearSala(nombre: nombre, categoria: categoria) }
                }
                accion("Unirse con código", id: "salas-unirse", destacado: false, deshabilitado: modelo.conectando) {
                    modelo.limpiarError()
                    unir = true
                }
            }
            .tarjetaSala(diseno: diseno, semilla: 1501)
        }
        if modelo.conectando {
            ProgressView("Conectando…")
                .tint(estiloPlumon ? plumon.azul : nil)
                .accessibilityIdentifier("salas-conectando")
                .frame(maxWidth: .infinity)
        }
    }

    private var entradaTerminal: some View {
        let paleta = tema.paletaTerminal
        let diario = tema.paletaDiario
        let arcade = diseno == .arcade
        let editorial = diseno == .diario || arcade || diseno == .ticket || diseno == .plano
        let secundario = diseno == .plano ? tema.paletaPlano.secundario : diseno == .ticket ? tema.paletaTicket.secundario : arcade ? tema.paletaArcade.secundario : editorial ? diario.secundario : paleta.secundario
        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                if diseno == .plano { IconoSalaPlano() }
                else if diseno == .ticket { IconoSalaTicket() }
                else if arcade { IconoSalaArcade(icono: "person.crop.circle") }
                else if editorial {
                    IconoSalaDiario(icono: "person.crop.circle")
                } else {
                    GlifoTerminal(sistema: "person.crop.circle", tamano: 21)
                    .foregroundStyle(paleta.azul)
                    .frame(width: 44, height: 44)
                    .background(paleta.fondo)
                    .overlay { Rectangle().strokeBorder(paleta.borde, lineWidth: 1) }
                    .accessibilityHidden(true)
                }
                Text(unir ? "Unirse a sala" : "Jugar con amigos")
                    .font(diseno == .plano ? FuentePlano.titulo(20) : diseno == .ticket ? FuenteTicket.titulo(23) : arcade ? FuenteArcade.pixel(20) : editorial ? FuenteDiario.negrita.font(22) : TerminalFuente.negrita.font(21))
                    .accessibilityAddTraits(.isHeader)
            }
            Text(unir && editorial ? "Pide el código al anfitrión." : "Comparte una sala con tus amigos.")
                .font(editorial ? .system(size: 16, weight: .medium) : TerminalFuente.media.font(16))
                .foregroundStyle(secundario)

            VStack(alignment: .leading, spacing: 4) {
                campoTerminal("Tu nombre", valor: $nombre, id: "salas-nombre", invalido: !nombre.isEmpty && !nombreValido)
                    .textInputAutocapitalization(.words)
                Text(nombre.isEmpty || nombreValido ? "Hasta 30 caracteres" : "Introduce un nombre válido de hasta 30 caracteres.")
                    .font(editorial ? .system(size: 12, weight: .medium) : TerminalFuente.media.font(12))
                    .foregroundStyle(nombre.isEmpty || nombreValido ? (secundario) : (editorial ? diario.acento(.bermellon) : paleta.rojo))
                    .padding(.horizontal, 16)
            }
            if unir {
                campoTerminal("Código de sala", valor: $codigo, id: "salas-codigo-entrada")
                    .textInputAutocapitalization(.characters)
                accion("Unirse", id: "salas-confirmar-union", destacado: true,
                       deshabilitado: !nombreValido || codigo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || modelo.conectando) {
                    Task { await modelo.unirse(codigo: codigo, nombre: nombre) }
                }
                accion("Cancelar", id: "salas-cancelar-union", destacado: false, deshabilitado: modelo.conectando) {
                    unir = false
                    modelo.limpiarError()
                }
            } else {
                Button {
                    campoActivo = nil
                    mostrarCategoriasTerminal = true
                } label: {
                    Text("Categoría: \(categoria)")
                        .font(editorial ? .system(size: 14, weight: .medium) : TerminalFuente.seminegrita.font(14))
                        .foregroundStyle(secundario)
                        .padding(.horizontal, 24)
                        .frame(minHeight: editorial ? 40 : 44)
                        .overlay {
                            if editorial { RoundedRectangle(cornerRadius: arcade ? 0 : 6).strokeBorder(tema.linea, lineWidth: 1.5) }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .onGeometryChange(for: CGRect.self) { espacio in
                    espacio.frame(in: .named("sala-terminal"))
                } action: { marcoCategoriasTerminal = $0 }
                .accessibilityIdentifier("salas-categoria-crear")
                .disabled(modelo.conectando)
                accion("Crear sala", id: "salas-crear", destacado: true, deshabilitado: !nombreValido || modelo.conectando) {
                    Task { await modelo.crearSala(nombre: nombre, categoria: categoria) }
                }
                accion("Unirse con código", id: "salas-unirse", destacado: false, deshabilitado: modelo.conectando) {
                    modelo.limpiarError()
                    unir = true
                }
            }
            if modelo.conectando {
                ProgressView().tint(paleta.azul)
            }
        }
        .tarjetaSala(diseno: diseno)
    }

    private var menuCategoriasTerminal: some View {
        GeometryReader { espacio in
            if mostrarCategoriasTerminal {
                let paleta = tema.paletaTerminal
                let ancho = min(224, espacio.size.width)
                let alto = min(288, espacio.size.height)
                let x = max(0, min(marcoCategoriasTerminal.minX, espacio.size.width - ancho))
                let y = max(0, min(marcoCategoriasTerminal.maxY, espacio.size.height - alto))
                ZStack(alignment: .topLeading) {
                    Color.clear
                        .contentShape(Rectangle())
                        .onTapGesture { mostrarCategoriasTerminal = false }
                        .accessibilityHidden(true)
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 0) {
                            ForEach(puzzleList.flatMap(\.eventos).filter { ScrambleEngine.Puzzle(categoria: $0.id) != nil }) { evento in
                                Button {
                                    categoria = evento.id
                                    mostrarCategoriasTerminal = false
                                } label: {
                                    Text(evento.id)
                                        .font(TerminalFuente.media.font(14))
                                        .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                                        .padding(.horizontal, 16)
                                        .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .accessibilityAddTraits(categoria == evento.id ? .isSelected : [])
                            }
                        }
                        .padding(.vertical, 8)
                    }
                    .frame(width: ancho, height: alto)
                    .background {
                        if diseno == .plano {
                            Color.clear.placaPlano(tema.paletaPlano, corte: 5)
                        } else if diseno == .diario {
                            RoundedRectangle(cornerRadius: 8).fill(tema.superficie)
                                .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(tema.linea, lineWidth: 1.5) }
                        } else {
                            Rectangle().fill(paleta.superficie).overlay { Rectangle().strokeBorder(paleta.borde) }
                        }
                    }
                    .offset(x: x, y: y)
                    .accessibilityElement(children: .contain)
                    .accessibilityAddTraits(.isModal)
                    .accessibilityAction(.escape) { mostrarCategoriasTerminal = false }
                }
                .transition(reducirMovimiento ? .identity : .opacity)
            }
        }
        .animation(reducirMovimiento ? nil : .terminalFundido(mostrarCategoriasTerminal ? 0.12 : 0.075),
                   value: mostrarCategoriasTerminal)
        .allowsHitTesting(mostrarCategoriasTerminal)
    }

    private func campoTerminal(_ etiqueta: LocalizedStringKey, valor: Binding<String>, id: String, invalido: Bool = false) -> some View {
        let paleta = tema.paletaTerminal
        let editorial = diseno == .diario || diseno == .arcade || diseno == .ticket || diseno == .plano
        let diario = tema.paletaDiario
        let superficie = diseno == .arcade || diseno == .plano ? tema.superficie : editorial ? diario.superficie : paleta.superficie
        let secundario = diseno == .plano ? tema.paletaPlano.secundario : diseno == .arcade ? tema.paletaArcade.secundario : editorial ? diario.secundario : paleta.secundario
        let enfocado = campoActivo == id
        let borde = invalido ? (diseno == .plano ? tema.paletaPlano.coral : editorial ? diario.acento(.bermellon) : paleta.rojo) : enfocado ? tema.acento : tema.linea
        return TextField(etiqueta, text: valor, prompt: Text(etiqueta).foregroundStyle(enfocado ? .clear : secundario))
            .font(diseno == .plano ? FuentePlano.titulo(16) : editorial ? .system(size: 16) : TerminalFuente.media.font(16))
            .foregroundStyle(tema.texto)
            .focused($campoActivo, equals: id)
            .autocorrectionDisabled()
            .disabled(modelo.conectando)
            .padding(.horizontal, 16)
            .frame(minHeight: 56)
            .background(superficie)
            .overlay {
                RoundedRectangle(cornerRadius: diseno == .diario ? 4 : 0).strokeBorder(borde, lineWidth: enfocado ? 2 : 1)
                    .overlay(alignment: .topLeading) {
                        if enfocado || !valor.wrappedValue.isEmpty {
                            Text(etiqueta)
                                .font(editorial ? .system(size: 12) : TerminalFuente.media.font(12))
                                .foregroundStyle(invalido || enfocado ? borde : secundario)
                                .padding(.horizontal, 4)
                                .background(superficie)
                                .padding(.leading, 12)
                                .offset(y: -8)
                                .accessibilityHidden(true)
                        }
                    }
                    .allowsHitTesting(false)
            }
            .accessibilityIdentifier(id)
    }

    private var campoNombre: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("Tu nombre").font(estiloPlumon ? PlumonTipografia.etiqueta(.subheadline, peso: .semibold) : .subheadline.weight(.semibold))
            TextField("Tu nombre", text: $nombre)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .estiloCampoSala(diseno: diseno, semilla: 1503)
                .accessibilityIdentifier("salas-nombre")
        }
    }

    private func salaTerminal(_ sala: SalaOnline) -> some View {
        let paleta = tema.paletaTerminal
        let diario = tema.paletaDiario
        let arcade = diseno == .arcade
        let editorial = diseno == .diario || arcade || diseno == .ticket || diseno == .plano
        let secundario = diseno == .plano ? tema.paletaPlano.secundario : diseno == .ticket ? tema.paletaTicket.secundario : arcade ? tema.paletaArcade.secundario : editorial ? diario.secundario : paleta.secundario
        return VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Código de sala").font(arcade ? FuenteArcade.pixel(16) : editorial ? FuenteDiario.negrita.font(16) : TerminalFuente.negrita.font(16))
                HStack {
                    Text(sala.codigo)
                        .font(arcade ? TerminalFuente.negrita.font(26) : editorial ? FuenteDiario.negrita.font(26) : TerminalFuente.negrita.font(26))
                        .tracking(2)
                        .textSelection(.enabled)
                        .accessibilityIdentifier("salas-codigo")
                    Spacer(minLength: 6)
                    ShareLink(item: invitacionSala(codigo: sala.codigo)) {
                        Text("Compartir")
                            .font(TerminalFuente.seminegrita.font(14))
                            .padding(.horizontal, 12)
                            .frame(minHeight: 44)
                    }
                    .buttonStyle(.plain)
                }
            }
            .tarjetaSala(diseno: diseno)

            HStack(spacing: 10) {
                GlifoTerminal(sistema: "cube.transparent", tamano: 24)
                categoriaVisible(sala)
                    .font(editorial ? .system(size: 16, weight: .medium) : TerminalFuente.seminegrita.font(16))
            }
            .tarjetaSala(diseno: diseno)

            VStack(alignment: .leading, spacing: 12) {
                Text("Jugadores").font(arcade ? FuenteArcade.pixel(16) : editorial ? FuenteDiario.negrita.font(18) : TerminalFuente.negrita.font(18))
                ForEach(sala.participantes) { jugador in
                    HStack(spacing: 12) {
                        if diseno == .plano { IconoSalaPlano() }
                        else if diseno == .ticket { IconoSalaTicket() }
                        else if arcade { IconoSalaArcade(icono: "person.crop.circle") }
                        else if editorial {
                            IconoSalaDiario(icono: "person.crop.circle")
                        } else {
                            GlifoTerminal(sistema: "person.crop.circle", tamano: 21)
                            .foregroundStyle(paleta.azul)
                            .frame(width: 44, height: 44)
                            .background(paleta.fondo)
                            .overlay { Rectangle().strokeBorder(paleta.borde, lineWidth: 1) }
                            .accessibilityHidden(true)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(modelo.nombreVisible(jugador.nombre, id: jugador.id)).font(editorial ? .system(size: 16, weight: .medium) : TerminalFuente.seminegrita.font(16))
                            Text(jugador.rol == .anfitrion ? "Anfitrión" : "Invitado")
                                .font(editorial ? .system(size: 12) : TerminalFuente.media.font(12))
                                .foregroundStyle(secundario)
                        }
                    }
                }
            }
            .tarjetaSala(diseno: diseno)
            .accessibilityIdentifier("salas-participantes")

            Text(modelo.desconectada ? "Desconectado" : modelo.conectando ? "Conectando" : "Conectado")
                .font(editorial ? .system(size: 16) : TerminalFuente.media.font(16))
                .foregroundStyle(secundario)
            if modelo.desconectada {
                accion("Reconectar", id: "salas-reconectar", destacado: false, deshabilitado: modelo.conectando) {
                    Task { await modelo.reconectar() }
                }
            }
            if sala.esAnfitrion {
                accion("Empezar ronda", id: "salas-empezar-ronda", destacado: true,
                       deshabilitado: !modelo.puedeIniciarPrimeraRonda) {
                    Task { await modelo.iniciarRonda() }
                }
                if modelo.iniciandoRonda {
                    ProgressView("Preparando scramble…").frame(maxWidth: .infinity)
                }
            }
            CederAnfitrionSalaView(modelo: modelo)
            accion("Salir de la sala", id: "salas-salir", destacado: false) {
                salirAlFormulario = true
                confirmarSalidaTerminal = true
            }
        }
    }

    private func categoriaVisible(_ sala: SalaOnline) -> Text {
        if let categoria = sala.categoria { return Text(verbatim: categoria) }
        if let provisional = sala.categoriaProvisional { return Text("\(provisional) (por confirmar)") }
        return Text("Categoría pendiente de confirmar")
    }

    private func salaView(_ sala: SalaOnline) -> some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 12) {
                Text("Código de sala").font(estiloPlumon ? PlumonTipografia.etiqueta(.subheadline, peso: .semibold) : .subheadline.weight(.semibold))
                    .foregroundStyle(estiloPlumon ? plumon.secundario : .primary)
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(sala.codigo)
                            .font(.system(.title2, design: .monospaced, weight: .bold))
                            .textSelection(.enabled)
                            .accessibilityIdentifier("salas-codigo")
                        if estiloPlumon {
                            PlumonSubrayadoForma(semilla: 1522, grosor: 2.2)
                                .fill(plumon.azul)
                                .frame(width: 72, height: 3)
                                .accessibilityHidden(true)
                        }
                    }
                    Spacer()
                    if estiloPlumon {
                        ShareLink(item: sala.codigo) {
                            Label("Compartir", systemImage: "square.and.arrow.up")
                                .font(PlumonTipografia.etiqueta(.subheadline, peso: .bold))
                                .foregroundStyle(plumon.azul)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(plumon.fondo, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                                .overlay {
                                    PlumonCajaForma(semilla: 1523, grosor: 2.2, radio: 11, irregularidad: 1.8)
                                        .fill(plumon.azul)
                                        .allowsHitTesting(false)
                                }
                        }
                    } else {
                        ShareLink(item: sala.codigo) {
                            Label("Compartir", systemImage: "square.and.arrow.up")
                        }
                    }
                }
            }
            .tarjetaSala(diseno: diseno, semilla: 1521)

            Group {
                if estiloPlumon {
                    HStack(spacing: 10) {
                        Group {
                            if let categoria = sala.categoria ?? sala.categoriaProvisional {
                                IconoPuzzle(categoria: categoria, size: 22, multiplicadorTrazo: 1.4)
                            } else {
                                Image(systemName: "cube.transparent")
                            }
                        }
                        .foregroundStyle(plumon.azul)
                        .accessibilityHidden(true)
                        Text("Categoría")
                            .font(PlumonTipografia.etiqueta(.subheadline, peso: .semibold))
                            .foregroundStyle(plumon.secundario)
                        Spacer(minLength: 8)
                        categoriaVisible(sala)
                            .font(PlumonTipografia.cifra(.headline, peso: .bold))
                            .foregroundStyle(plumon.tinta)
                    }
                    .accessibilityElement(children: .combine)
                } else {
                    Label {
                        categoriaVisible(sala)
                    } icon: {
                        Image(systemName: "cube")
                    }
                    .font(.headline)
                }
            }
            .tarjetaSala(diseno: diseno, semilla: 1525)

            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 6) {
                    Text("Jugadores")
                        .font(estiloPlumon ? PlumonTipografia.titulo(.headline, peso: .bold) : .headline)
                    if estiloPlumon {
                        Text("\(sala.participantes.count)")
                            .font(PlumonTipografia.cifra(.subheadline, peso: .bold))
                            .monospacedDigit()
                            .foregroundStyle(plumon.azul)
                    }
                }
                ForEach(Array(sala.participantes.enumerated()), id: \.element.id) { idx, participante in
                    if estiloPlumon && idx > 0 {
                        PlumonDivisorTrazo(semilla: semillaPlumonEstable(participante.id, salto: 13), grosor: 1.6, corto: false)
                    }
                    HStack(spacing: 12) {
                        Image(systemName: "person.crop.circle.fill")
                            .font(.title2)
                            .foregroundStyle(estiloRetro ? paleta.texto : (estiloHorizonte ? horizonte.acento : (estiloPlumon ? (participante.rol == .anfitrion ? plumon.azul : plumon.tinta) : tema.acento)))
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(modelo.nombreVisible(participante.nombre, id: participante.id))
                                .font(estiloPlumon ? PlumonTipografia.etiqueta(.body, peso: .bold) : .body.weight(.semibold))
                            HStack(spacing: 4) {
                                if estiloPlumon && participante.rol == .anfitrion {
                                    PlumonEstrellaForma(semilla: semillaPlumonEstable(participante.id, salto: 17), grosor: 1.5)
                                        .fill(plumon.amarillo)
                                        .frame(width: 12, height: 12)
                                        .accessibilityHidden(true)
                                }
                                Text(participante.rol == .anfitrion ? "Anfitrión" : "Invitado")
                                    .font(estiloPlumon ? PlumonTipografia.etiqueta(.caption, peso: participante.rol == .anfitrion ? .bold : .medium) : .caption)
                                    .foregroundStyle(estiloRetro ? paleta.secundario : (estiloHorizonte ? horizonte.secundario : (estiloPlumon ? (participante.rol == .anfitrion ? plumon.azul : plumon.secundario) : tema.texto.opacity(0.7))))
                            }
                        }
                        Spacer()
                    }
                }
            }
            .tarjetaSala(diseno: diseno, semilla: 1531)
            .accessibilityIdentifier("salas-participantes")

            if sala.esAnfitrion {
                accion("Empezar ronda", id: "salas-empezar-ronda", destacado: true,
                       deshabilitado: !modelo.puedeIniciarPrimeraRonda) {
                    Task { await modelo.iniciarRonda() }
                }
                if modelo.iniciandoRonda {
                    ProgressView("Preparando scramble…")
                        .tint(estiloPlumon ? plumon.azul : nil)
                        .frame(maxWidth: .infinity)
                }
            } else {
                VStack(spacing: 3) {
                    Text("Esperando al anfitrión")
                        .font(estiloPlumon ? PlumonTipografia.etiqueta(.subheadline, peso: .semibold) : .subheadline.weight(.semibold))
                        .foregroundStyle(estiloPlumon ? plumon.secundario : .primary)
                    if estiloPlumon {
                        PlumonSubrayadoForma(semilla: 1539, grosor: 1.8)
                            .fill(plumon.azul.opacity(0.6))
                            .frame(width: 92, height: 3)
                            .accessibilityHidden(true)
                    }
                }
                .frame(maxWidth: .infinity)
                .accessibilityIdentifier("salas-esperando-anfitrion")
            }

            if modelo.desconectada {
                if estiloPlumon {
                    HStack(spacing: 6) {
                        PlumonTacheForma(semilla: 1541, grosor: 1.8)
                            .fill(plumon.rojo)
                            .frame(width: 11, height: 11)
                            .accessibilityHidden(true)
                        Text("Conexión interrumpida")
                            .font(PlumonTipografia.etiqueta(.subheadline, peso: .bold))
                            .foregroundStyle(plumon.rojo)
                    }
                } else {
                    Text("Conexión interrumpida")
                        .font(.subheadline.weight(.semibold))
                }
                accion("Reconectar", id: "salas-reconectar", destacado: true, deshabilitado: modelo.conectando) {
                    Task { await modelo.reconectar() }
                }
            }
            CederAnfitrionSalaView(modelo: modelo)
            accion("Salir de la sala", id: "salas-salir", destacado: false) {
                modelo.salir()
            }
        }
    }

    @ViewBuilder
    private func accion(_ titulo: LocalizedStringKey, id: String, destacado: Bool, deshabilitado: Bool = false, accion: @escaping () -> Void) -> some View {
        switch diseno {
        case .retro:
            Button(titulo, action: accion)
                .frame(maxWidth: .infinity)
                .buttonStyle(BotonRetro(relleno: destacado ? paleta.naranja : nil))
                .disabled(deshabilitado)
                .accessibilityIdentifier(id)
        case .horizonte:
            Button(titulo, action: accion)
                .frame(maxWidth: .infinity)
                .buttonStyle(BotonHorizonte(estilo: destacado ? .primario : .secundario))
                .disabled(deshabilitado)
                .accessibilityIdentifier(id)
        case .plumon:
            let color: Color = id == "salas-salir" ? plumon.rojo : (destacado ? plumon.azul : plumon.tinta)
            Button(action: accion) {
                Text(titulo).frame(maxWidth: .infinity)
            }
            .buttonStyle(BotonPlumon(color: color, semilla: semillaPlumonEstable(id, salto: 7)))
            .disabled(deshabilitado)
            .accessibilityIdentifier(id)
        case .terminal:
            Button(action: accion) {
                Text(titulo)
                    .font(TerminalFuente.seminegrita.font(14))
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .foregroundStyle(deshabilitado ? tema.paletaTerminal.secundario : destacado ? tema.textoSobreAcento : tema.paletaTerminal.codigo)
                    .background(destacado ? (deshabilitado ? tema.texto.opacity(0.12) : tema.acento) : .clear)
            }
            .buttonStyle(.plain)
            .disabled(deshabilitado)
            .accessibilityIdentifier(id)
        case .plano:
            Button(action: accion) { Text(titulo).frame(maxWidth: .infinity) }
                .buttonStyle(AccionSalaPlano(destacado: destacado))
                .disabled(deshabilitado)
                .accessibilityIdentifier(id)
        case .ticket:
            Button(action: accion) { Text(titulo).frame(maxWidth: .infinity) }
                .buttonStyle(BotonTicket(tinta: destacado ? .coral : .indigo, relleno: destacado))
                .disabled(deshabilitado)
                .accessibilityIdentifier(id)
        case .arcade:
            Button(titulo, action: accion)
                .buttonStyle(BotonRectangularArcade(acento: destacado ? .amarillo : nil, relleno: destacado))
                .disabled(deshabilitado)
                .accessibilityIdentifier(id)
        case .diario:
            Button(titulo, action: accion)
                .buttonStyle(BotonDiario(tinta: destacado ? .bermellon : nil, relleno: destacado, anchoCompleto: true))
                .disabled(deshabilitado)
                .accessibilityIdentifier(id)
        case .clasico:
            Button(action: accion) {
                Text(titulo).frame(maxWidth: .infinity, minHeight: 44)
            }
            .font(.headline)
            .foregroundStyle(destacado && !deshabilitado ? tema.textoSobreAcento : tema.texto)
            .background(destacado && !deshabilitado ? tema.acento : tema.texto.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
            .buttonStyle(.plain)
            .disabled(deshabilitado)
            .accessibilityIdentifier(id)
        }
    }
}

func invitacionSala(codigo: String) -> String {
    String(localized: "Únete a mi sala de CuvoTimer con el código \(codigo)")
}

private extension View {
    func tarjetaSala(diseno: DisenoApp, semilla: Int = 1501) -> some View {
        modifier(TarjetaSala(diseno: diseno, semilla: semilla))
    }

    func estiloCampoSala(diseno: DisenoApp, semilla: Int = 1503) -> some View {
        modifier(CampoSala(diseno: diseno, semilla: semilla))
    }
}

private struct TarjetaSala: ViewModifier {
    let diseno: DisenoApp
    let semilla: Int
    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon

    @ViewBuilder
    func body(content: Content) -> some View {
        let retro = diseno == .retro
        let esHorizonte = diseno == .horizonte
        let esPlumon = diseno == .plumon
        if diseno == .plano {
            content.padding(16).frame(maxWidth: .infinity, alignment: .leading)
                .font(FuentePlano.cuerpo(16)).placaPlano(tema.paletaPlano, corte: 6)
        } else if diseno == .ticket {
            content.padding(16).frame(maxWidth: .infinity, alignment: .leading).marcoTicket(tema.paletaTicket, radio: 12)
        } else if diseno == .arcade {
            content.padding(16).frame(maxWidth: .infinity, alignment: .leading)
                .marcoArcade(tema.paletaArcade, paso: 5, doble: true, sombra: CGSize(width: 2, height: 4))
        } else if diseno == .diario {
            content.padding(16).frame(maxWidth: .infinity, alignment: .leading)
                .recorteDiario(tema.paletaDiario, radio: 8)
        } else {
            content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(retro ? paleta.papel : (esHorizonte ? horizonte.superficie : (esPlumon ? plumon.fondo : tema.superficie)), in: RoundedRectangle(cornerRadius: diseno == .terminal ? 0 : retro ? 12 : 18, style: .continuous))
            .overlay {
                if esPlumon {
                    PlumonMarcoSeccionForma(semilla: semilla, grosor: 3.4, radio: 18)
                        .fill(plumon.tinta)
                        .allowsHitTesting(false)
                } else {
                    RoundedRectangle(cornerRadius: diseno == .terminal ? 0 : retro ? 12 : 18)
                        .strokeBorder(diseno == .terminal ? tema.linea : retro ? paleta.linea : (esHorizonte ? horizonte.borde : tema.texto.opacity(0.08)), lineWidth: retro ? 1.6 : 1)
                }
            }
        }
    }
}

private struct CampoSala: ViewModifier {
    let diseno: DisenoApp
    let semilla: Int
    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon

    func body(content: Content) -> some View {
        let retro = diseno == .retro
        let esHorizonte = diseno == .horizonte
        let esPlumon = diseno == .plumon
        content
            .textFieldStyle(.plain)
            .foregroundStyle(retro ? paleta.texto : (esHorizonte ? horizonte.texto : (esPlumon ? plumon.tinta : tema.texto)))
            .tint(esPlumon ? plumon.azul : nil)
            .padding(.horizontal, 14)
            .frame(minHeight: 48)
            .background(retro ? paleta.fondo : (esHorizonte ? horizonte.fondo : (esPlumon ? plumon.fondo : tema.fondo)), in: RoundedRectangle(cornerRadius: diseno == .terminal ? 0 : esPlumon ? 12 : 10, style: .continuous))
            .overlay {
                if esPlumon {
                    PlumonCajaForma(semilla: semilla, grosor: 2.3, radio: 12, irregularidad: 1.9)
                        .fill(plumon.tinta)
                        .allowsHitTesting(false)
                } else {
                    RoundedRectangle(cornerRadius: diseno == .terminal ? 0 : 10)
                        .strokeBorder(diseno == .terminal ? tema.linea : retro ? paleta.linea : (esHorizonte ? horizonte.borde : tema.texto.opacity(0.25)), lineWidth: retro ? 1.5 : 1)
                }
            }
    }
}


private struct AccionSalaPlano: ButtonStyle {
    let destacado: Bool
    @Environment(\.temaApp) private var tema

    func makeBody(configuration: Configuration) -> some View {
        let p = tema.paletaPlano
        return PulsacionPlano().makeBody(configuration: configuration)
            .font(FuentePlano.titulo(14))
            .foregroundStyle(destacado ? p.sobre(p.cian) : p.cian)
            .frame(minHeight: 46)
            .background(destacado ? p.cian : p.superficie, in: RoundedRectangle(cornerRadius: 6))
            .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(p.borde, lineWidth: 1.4).allowsHitTesting(false) }
            .contentShape(Rectangle())
    }
}


private struct IconoSalaPlano: View {
    @Environment(\.temaApp) private var tema

    var body: some View {
        let p = tema.paletaPlano
        GlifoTerminal(sistema: "person.crop.circle", tamano: 21)
            .foregroundStyle(p.cian)
            .frame(width: 46, height: 46)
            .placaPlano(p, fondo: p.suave(p.cian), borde: p.cian, corte: 6)
            .accessibilityHidden(true)
    }
}
