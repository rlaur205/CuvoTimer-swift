import SwiftUI

struct SalasOnlineView: View {
    let diseno: DisenoApp
    @EnvironmentObject private var cuenta: CuentaViewModel
    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    @StateObject private var modelo = SalasOnlineViewModel()
    @State private var nombre = ""
    @State private var codigo = ""
    @State private var categoria = "3x3"
    @State private var unir = false
    @State private var presentarRonda = false

    private var estiloRetro: Bool { diseno == .retro }
    private var estiloHorizonte: Bool { diseno == .horizonte }

    private var nombreValido: Bool {
        let valor = nombre.trimmingCharacters(in: .whitespacesAndNewlines)
        return !valor.isEmpty && valor.unicodeScalars.count <= 30
            && !valor.unicodeScalars.contains(where: { CharacterSet.controlCharacters.contains($0) })
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if let sala = modelo.sala {
                    salaView(sala)
                } else {
                    entrada
                }
                if let error = modelo.error {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(estiloRetro ? paleta.coral : (estiloHorizonte ? horizonte.peligro : .red))
                        .accessibilityIdentifier("salas-error")
                }
            }
            .padding(20)
            .frame(maxWidth: 580)
            .frame(maxWidth: .infinity, alignment: .top)
        }
        .background {
            if estiloHorizonte {
                HorizontePaisajeView(modo: .sutil(altura: 110))
            } else {
                (estiloRetro ? paleta.fondo : tema.fondo).ignoresSafeArea()
            }
        }
        .foregroundStyle(estiloRetro ? paleta.texto : (estiloHorizonte ? horizonte.texto : tema.texto))
        .tint(estiloRetro ? paleta.texto : (estiloHorizonte ? horizonte.acento : tema.acento))
        .navigationTitle(Text(modelo.sala == nil ? LocalizedStringKey("Jugar con amigos") : LocalizedStringKey("Sala privada")))
        .navigationBarTitleDisplayMode(.inline)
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
        if unir {
            VStack(alignment: .leading, spacing: 14) {
                Text("Unirse a sala").font(estiloHorizonte ? HorizonteTipografia.titulo(.title2, peso: .bold) : .title2.bold())
                Text("Pide el código al anfitrión.").font(.subheadline)
                    .foregroundStyle(estiloHorizonte ? horizonte.secundario : .primary)
                campoNombre
                Text("Código de sala").font(.subheadline.weight(.semibold))
                TextField("Código de sala", text: $codigo)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                    .estiloCampoSala(diseno: diseno)
                    .accessibilityIdentifier("salas-codigo-entrada")
                accion("Unirse", id: "salas-confirmar-union", destacado: true, deshabilitado: !nombreValido || codigo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || modelo.conectando) {
                    Task { await modelo.unirse(codigo: codigo, nombre: nombre) }
                }
                Button("Volver") {
                    unir = false
                    modelo.limpiarError()
                }
            }
            .tarjetaSala(diseno: diseno)
        } else {
            VStack(alignment: .leading, spacing: 14) {
                Label("Jugar con amigos", systemImage: "person.2.fill")
                    .font(estiloHorizonte ? HorizonteTipografia.titulo(.title2, peso: .bold) : .title2.bold())
                Text("Comparte una sala con tus amigos.")
                    .font(.subheadline)
                    .foregroundStyle(estiloHorizonte ? horizonte.secundario : .primary)
                campoNombre
                Picker("Categoría de la sala", selection: $categoria) {
                    ForEach(puzzleList.flatMap(\.eventos).filter { ScrambleEngine.Puzzle(categoria: $0.id) != nil }) { evento in
                        Text(evento.id).tag(evento.id)
                    }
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
            .tarjetaSala(diseno: diseno)
        }
        if modelo.conectando {
            ProgressView("Conectando…")
                .accessibilityIdentifier("salas-conectando")
                .frame(maxWidth: .infinity)
        }
    }

    private var campoNombre: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("Tu nombre").font(.subheadline.weight(.semibold))
            TextField("Tu nombre", text: $nombre)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .estiloCampoSala(diseno: diseno)
                .accessibilityIdentifier("salas-nombre")
        }
    }

    private func salaView(_ sala: SalaOnline) -> some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 12) {
                Text("Código de sala").font(.subheadline.weight(.semibold))
                HStack {
                    Text(sala.codigo)
                        .font(.system(.title2, design: .monospaced, weight: .bold))
                        .textSelection(.enabled)
                        .accessibilityIdentifier("salas-codigo")
                    Spacer()
                    ShareLink(item: sala.codigo) {
                        Label("Compartir", systemImage: "square.and.arrow.up")
                    }
                }
            }
            .tarjetaSala(diseno: diseno)

            Label(sala.categoria, systemImage: "cube")
                .font(.headline)
                .tarjetaSala(diseno: diseno)

            VStack(alignment: .leading, spacing: 12) {
                Text("Jugadores").font(.headline)
                ForEach(sala.participantes) { participante in
                    HStack(spacing: 12) {
                        Image(systemName: "person.crop.circle.fill")
                            .font(.title2)
                            .foregroundStyle(estiloRetro ? paleta.texto : (estiloHorizonte ? horizonte.acento : tema.acento))
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(participante.nombre).font(.body.weight(.semibold))
                            Text(participante.rol == .anfitrion ? "Anfitrión" : "Invitado")
                                .font(.caption)
                                .foregroundStyle(estiloRetro ? paleta.secundario : (estiloHorizonte ? horizonte.secundario : tema.texto.opacity(0.7)))
                        }
                        Spacer()
                    }
                }
            }
            .tarjetaSala(diseno: diseno)
            .accessibilityIdentifier("salas-participantes")

            if sala.esAnfitrion {
                accion("Empezar ronda", id: "salas-empezar-ronda", destacado: true,
                       deshabilitado: modelo.iniciandoRonda || modelo.desconectada || modelo.conectando) {
                    Task { await modelo.iniciarRonda() }
                }
                if modelo.iniciandoRonda {
                    ProgressView("Preparando scramble…")
                        .frame(maxWidth: .infinity)
                }
            } else {
                Text("Esperando al anfitrión")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .accessibilityIdentifier("salas-esperando-anfitrion")
            }

            if modelo.desconectada {
                Text("Conexión interrumpida")
                    .font(.subheadline.weight(.semibold))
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
    func tarjetaSala(diseno: DisenoApp) -> some View {
        modifier(TarjetaSala(diseno: diseno))
    }

    func estiloCampoSala(diseno: DisenoApp) -> some View {
        modifier(CampoSala(diseno: diseno))
    }
}

private struct TarjetaSala: ViewModifier {
    let diseno: DisenoApp
    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte

    func body(content: Content) -> some View {
        let retro = diseno == .retro
        let esHorizonte = diseno == .horizonte
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(retro ? paleta.papel : (esHorizonte ? horizonte.superficie : tema.superficie), in: RoundedRectangle(cornerRadius: retro ? 12 : 18))
            .overlay {
                RoundedRectangle(cornerRadius: retro ? 12 : 18)
                    .strokeBorder(retro ? paleta.linea : (esHorizonte ? horizonte.borde : tema.texto.opacity(0.08)), lineWidth: retro ? 1.6 : 1)
            }
    }
}

private struct CampoSala: ViewModifier {
    let diseno: DisenoApp
    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte

    func body(content: Content) -> some View {
        let retro = diseno == .retro
        let esHorizonte = diseno == .horizonte
        content
            .textFieldStyle(.plain)
            .foregroundStyle(retro ? paleta.texto : (esHorizonte ? horizonte.texto : tema.texto))
            .padding(.horizontal, 14)
            .frame(minHeight: 48)
            .background(retro ? paleta.fondo : (esHorizonte ? horizonte.fondo : tema.fondo), in: RoundedRectangle(cornerRadius: 10))
            .overlay {
                RoundedRectangle(cornerRadius: 10)
                    .strokeBorder(retro ? paleta.linea : (esHorizonte ? horizonte.borde : tema.texto.opacity(0.25)), lineWidth: retro ? 1.5 : 1)
            }
    }
}
