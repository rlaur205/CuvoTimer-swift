import SwiftUI

struct SalasOnlineView: View {
    let diseno: DisenoApp
    @EnvironmentObject private var cuenta: CuentaViewModel
    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon
    @Environment(\.dismiss) private var volver
    @StateObject private var modelo = SalasOnlineViewModel()
    @State private var nombre = ""
    @State private var codigo = ""
    @State private var categoria = "3x3"
    @State private var unir = false
    @State private var presentarRonda = false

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
                    if diseno == .terminal {
                        salaTerminal(sala)
                    } else {
                        salaView(sala)
                    }
                } else {
                    entrada
                }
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
                            .font(.footnote)
                            .foregroundStyle(estiloRetro ? paleta.coral : (estiloHorizonte ? horizonte.peligro : .red))
                            .accessibilityIdentifier("salas-error")
                    }
                }
            }
            .padding(diseno == .terminal ? 16 : 20)
            .frame(maxWidth: 580)
            .frame(maxWidth: .infinity, alignment: .top)
        }
        .background {
            if estiloHorizonte {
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
        .toolbar(diseno == .terminal ? .hidden : .automatic, for: .navigationBar)
        .safeAreaInset(edge: .top, spacing: 0) {
            if diseno == .terminal {
                PestanaTerminal(titulo: Text(modelo.sala == nil ? LocalizedStringKey("Jugar con amigos") : LocalizedStringKey("Sala privada")),
                               volver: { volver() }) {}
            }
        }
        .toolbarBackground(estiloPlumon ? plumon.fondo : .clear, for: .navigationBar)
        .toolbarColorScheme(estiloPlumon ? (plumon.oscura ? .dark : .light) : nil, for: .navigationBar)
        .onAppear {
            if nombre.isEmpty { nombre = cuenta.usuario?.username ?? "" }
        }
        .onChange(of: modelo.sala?.ronda?.id) { _, rondaID in
            if rondaID != nil { presentarRonda = true }
        }
        .fullScreenCover(isPresented: $presentarRonda, onDismiss: {
            if modelo.sala?.ronda != nil { modelo.salir() }
        }) {
            if let ronda = modelo.sala?.ronda {
                ContenedorSalaView(ronda: ronda, modelo: modelo, diseno: diseno) {
                    modelo.salir()
                    presentarRonda = false
                }
                .interactiveDismissDisabled()
            }
        }
        .onDisappear {
            if !presentarRonda { modelo.salir() }
        }
    }

    @ViewBuilder
    private var entrada: some View {
        if diseno == .terminal {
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
        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                GlifoTerminal(sistema: "person.crop.circle", tamano: 21)
                    .foregroundStyle(paleta.azul)
                    .frame(width: 44, height: 44)
                    .background(paleta.fondo)
                    .overlay { Rectangle().strokeBorder(paleta.borde, lineWidth: 1) }
                    .accessibilityHidden(true)
                Text(unir ? "Unirse a sala" : "Jugar con amigos")
                    .font(TerminalFuente.negrita.font(21))
                    .accessibilityAddTraits(.isHeader)
            }
            Text("Comparte una sala con tus amigos.")
                .font(TerminalFuente.media.font(16))
                .foregroundStyle(paleta.secundario)

            VStack(alignment: .leading, spacing: 4) {
                campoTerminal("Tu nombre", valor: $nombre, id: "salas-nombre")
                    .textInputAutocapitalization(.words)
                Text(nombre.isEmpty || nombreValido ? "Hasta 30 caracteres" : "Introduce un nombre válido de hasta 30 caracteres.")
                    .font(TerminalFuente.media.font(12))
                    .foregroundStyle(nombre.isEmpty || nombreValido ? paleta.secundario : paleta.rojo)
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
                Menu {
                    ForEach(puzzleList.flatMap(\.eventos).filter { ScrambleEngine.Puzzle(categoria: $0.id) != nil }) { evento in
                        Button(evento.id) { categoria = evento.id }
                    }
                } label: {
                    Text("Categoría: \(categoria)")
                        .font(TerminalFuente.seminegrita.font(14))
                        .foregroundStyle(paleta.secundario)
                        .padding(.horizontal, 24)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityIdentifier("salas-categoria-crear")
                accion("Crear sala", id: "salas-crear", destacado: true, deshabilitado: !nombreValido || modelo.conectando) {
                    Task { await modelo.crearSala(nombre: nombre, categoria: categoria) }
                }
                accion("Unirse con código", id: "salas-unirse", destacado: false, deshabilitado: modelo.conectando) {
                    modelo.limpiarError()
                    unir = true
                }
            }
        }
        .tarjetaSala(diseno: diseno)
    }

    private func campoTerminal(_ etiqueta: LocalizedStringKey, valor: Binding<String>, id: String) -> some View {
        let paleta = tema.paletaTerminal
        return TextField(etiqueta, text: valor, prompt: Text(etiqueta).foregroundStyle(paleta.secundario))
            .font(TerminalFuente.media.font(16))
            .autocorrectionDisabled()
            .padding(.horizontal, 16)
            .frame(minHeight: 56)
            .background(paleta.superficie)
            .overlay { Rectangle().strokeBorder(paleta.borde, lineWidth: 1) }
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
        return VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Código de sala").font(TerminalFuente.negrita.font(16))
                HStack {
                    Text(sala.codigo)
                        .font(TerminalFuente.negrita.font(26))
                        .tracking(2)
                        .textSelection(.enabled)
                        .accessibilityIdentifier("salas-codigo")
                    Spacer(minLength: 6)
                    ShareLink(item: sala.codigo) {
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
                Text(sala.categoria).font(TerminalFuente.seminegrita.font(16))
            }
            .tarjetaSala(diseno: diseno)

            VStack(alignment: .leading, spacing: 12) {
                Text("Jugadores").font(TerminalFuente.negrita.font(18))
                ForEach(sala.participantes) { jugador in
                    HStack(spacing: 12) {
                        GlifoTerminal(sistema: "person.crop.circle", tamano: 21)
                            .foregroundStyle(paleta.azul)
                            .frame(width: 44, height: 44)
                            .background(paleta.fondo)
                            .overlay { Rectangle().strokeBorder(paleta.borde, lineWidth: 1) }
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(jugador.nombre).font(TerminalFuente.seminegrita.font(16))
                            Text(jugador.rol == .anfitrion ? "Anfitrión" : "Invitado")
                                .font(TerminalFuente.media.font(12))
                                .foregroundStyle(paleta.secundario)
                        }
                    }
                }
            }
            .tarjetaSala(diseno: diseno)
            .accessibilityIdentifier("salas-participantes")

            Text(modelo.desconectada ? "Desconectado" : modelo.conectando ? "Conectando" : "Conectado")
                .font(TerminalFuente.media.font(16))
                .foregroundStyle(paleta.secundario)
            if modelo.desconectada {
                accion("Reconectar", id: "salas-reconectar", destacado: false, deshabilitado: modelo.conectando) {
                    Task { await modelo.reconectar() }
                }
            }
            if sala.esAnfitrion {
                accion("Empezar ronda", id: "salas-empezar-ronda", destacado: true,
                       deshabilitado: modelo.iniciandoRonda || modelo.desconectada || modelo.conectando) {
                    Task { await modelo.iniciarRonda() }
                }
                if modelo.iniciandoRonda {
                    ProgressView("Preparando scramble…").frame(maxWidth: .infinity)
                }
            }
            accion("Salir de la sala", id: "salas-salir", destacado: false, accion: modelo.salir)
        }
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
                        IconoPuzzle(categoria: sala.categoria, size: 22, multiplicadorTrazo: 1.4)
                            .foregroundStyle(plumon.azul)
                            .accessibilityHidden(true)
                        Text("Categoría")
                            .font(PlumonTipografia.etiqueta(.subheadline, peso: .semibold))
                            .foregroundStyle(plumon.secundario)
                        Spacer(minLength: 8)
                        Text(sala.categoria)
                            .font(PlumonTipografia.cifra(.headline, peso: .bold))
                            .foregroundStyle(plumon.tinta)
                    }
                    .accessibilityElement(children: .combine)
                } else {
                    Label(sala.categoria, systemImage: "cube")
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
                            Text(participante.nombre)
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
                       deshabilitado: modelo.iniciandoRonda || modelo.desconectada || modelo.conectando) {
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

    func body(content: Content) -> some View {
        let retro = diseno == .retro
        let esHorizonte = diseno == .horizonte
        let esPlumon = diseno == .plumon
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
