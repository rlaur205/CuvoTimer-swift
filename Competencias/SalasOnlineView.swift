import SwiftUI
import UIKit

struct SalasOnlineView: View {
    let diseno: DisenoApp
    @EnvironmentObject private var cuenta: CuentaViewModel
    @Environment(\.temaApp) private var temaHeredado
    @Environment(\.colorScheme) private var esquema
    private var tema: TemaApp { diseno.temaEntradaCompetencia(temaHeredado, esquema: esquema) }
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon
    @Environment(\.dismiss) private var volver
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var modelo: SalasOnlineViewModel
    @State private var nombre = ""
    @State private var codigo = ""
    @State private var categoria = "3x3"
    @State private var unir = false
    @State private var presentarRonda = false
    @State private var confirmarInicioTorneo = false
    @State private var confirmarSalidaTerminal = false
    @State private var salirAlFormulario = false
    @State private var mostrarCategoriasTerminal = false
    @State private var marcoCategoriasTerminal = CGRect.zero
    @FocusState private var campoActivo: String?
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    private var movimiento = Movimiento()
    @Environment(\.dynamicTypeSize) private var tipoDinamico

    init(diseno: DisenoApp, esTorneo: Bool = false) {
        self.diseno = diseno
        arte = PaletaTorneoOnline(diseno: diseno)
        _modelo = StateObject(wrappedValue: SalasOnlineViewModel(esTorneo: esTorneo))
    }

    private var arte: PaletaTorneoOnline
    private var estiloRetro: Bool { diseno == .retro }
    private var estiloHorizonte: Bool { diseno == .horizonte }
    private var estiloPlumon: Bool { diseno == .plumon }

    private var nombreValido: Bool {
        let valor = nombre.trimmingCharacters(in: .whitespacesAndNewlines)
        return !valor.isEmpty && valor.unicodeScalars.count <= 30
            && !valor.unicodeScalars.contains(where: { CharacterSet.controlCharacters.contains($0) })
    }

    var body: some View {
        Group {
            if diseno == .clasico { formularioNativo }
            else { formularioTematico }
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
                HorizontePaisajeView(modo: .completo(atenuado: false)).ignoresSafeArea()
            } else if estiloPlumon {
                plumon.fondo.ignoresSafeArea()
            } else {
                (estiloRetro ? paleta.fondo : tema.fondo).ignoresSafeArea()
            }
        }
        .foregroundStyle(estiloRetro ? paleta.texto : (estiloHorizonte ? horizonte.texto : (estiloPlumon ? plumon.tinta : tema.texto)))
        .environment(\.coloresAmigos, !modelo.esTorneo)
        .tint(estiloRetro ? paleta.texto : (estiloHorizonte ? horizonte.acento : (estiloPlumon ? plumon.azul : tema.acento)))
        .onChange(of: scenePhase, initial: true) { _, fase in
            modelo.actualizarPrimerPlano(fase == .active)
        }
        .toolbar(.hidden, for: .navigationBar)
        .overlay {
            if confirmarSalidaTerminal && diseno != .clasico {
                ConfirmacionSalidaSalaTematica(diseno: diseno, resultadoPendiente: modelo.resultadoPendiente,
                                              cancelar: cancelarSalida, confirmar: confirmarSalida)
            }
        }
        .alert("¿Salir de la sala?", isPresented: Binding(
            get: { diseno == .clasico && confirmarSalidaTerminal },
            set: { confirmarSalidaTerminal = $0 }
        )) {
            Button("Quedarme", role: .cancel, action: cancelarSalida)
            Button("Salir", role: .destructive, action: confirmarSalida)
        } message: {
            Text(modelo.resultadoPendiente ? "Tu tiempo seguirá pendiente para cuando vuelvas a esta sala." : "Saldrás de esta sala.")
        }
        .overlay { menuCategoriasTerminal }
        .alert("Este torneo ya está en curso", isPresented: Binding(
            get: { modelo.entradaEspectador != nil },
            set: { if !$0 { modelo.cancelarEntradaEspectador() } }
        ), presenting: modelo.entradaEspectador) { entrada in
            Button("Cancelar", role: .cancel) {}
            Button("Entrar como espectador") {
                Task { await modelo.unirse(codigo: entrada.codigo, nombre: entrada.nombre, comoEspectador: true) }
            }
            .accessibilityIdentifier("torneo-entrar-como-espectador")
        }
        .alert("¿Seguro que quieres iniciar el torneo?", isPresented: $confirmarInicioTorneo) {
            Button("Cancelar", role: .cancel) {}
            Button("Sí") { Task { await modelo.iniciarRonda() } }
                .accessibilityIdentifier("torneo-confirmar-inicio")
        } message: {
            Text("Los competidores quedarán inscritos. Quien llegue después podrá entrar como espectador.")
        }
        .coordinateSpace(name: "sala-terminal")
        .onAppear {
            if nombre.isEmpty { nombre = cuenta.usuario?.username ?? "" }
        }
        .onChange(of: modelo.sala?.ronda?.id) { _, rondaID in
            if rondaID != nil { mostrarRonda(true) }
            else if modelo.salaCaducada || modelo.esTorneo { mostrarRonda(false) }
        }
        .fullScreenCover(isPresented: $presentarRonda, onDismiss: {
            if !modelo.esTorneo && modelo.sala?.ronda != nil { modelo.salir() }
            if modelo.esTorneo && modelo.sala?.ronda != nil { mostrarRonda(true) }
            if diseno == .terminal, !modelo.salaCaducada { cambiarPantallaTerminal { volver() } }
        }) {
            if let ronda = modelo.sala?.ronda {
                ContenedorSalaView(ronda: ronda, modelo: modelo, diseno: diseno) {
                    modelo.salir()
                    mostrarRonda(false)
                }
                .environment(\.disenoTorneoOnline, diseno)
                .interactiveDismissDisabled()
            }
        }
        .environment(\.disenoTorneoOnline, diseno)
        .environment(\.temaApp, tema)
        .onDisappear {
            if !presentarRonda { modelo.salir(voluntaria: false) }
        }
    }

    private var formularioNativo: some View {
        let colores = PaletaSalaClasica(tema: tema)
        return PantallaConCabeceraDesplazable {
            cabeceraDesplazable
        } contenido: {
            VStack(alignment: .leading, spacing: 14) {
                if let sala = modelo.sala {
                    if modelo.esTorneo {
                        PanelSalaClasica {
                            LabeledContent {
                                Text(sala.codigo).monospaced().textSelection(.enabled)
                                    .accessibilityIdentifier("salas-codigo")
                            } label: {
                                Label("Código de torneo", systemImage: "number")
                            }
                            Divider().overlay(colores.borde)
                            LabeledContent { categoriaVisible(sala) } label: {
                                Label("Categoría", systemImage: "cube")
                            }
                            ShareLink(item: invitacionSala(codigo: sala.codigo)) {
                                Label("Compartir", systemImage: "square.and.arrow.up")
                            }
                            .buttonSalaNativo()
                        }
                        PanelSalaClasica("Participantes", icono: "person.2") {
                            ForEach(sala.participantes) { participante in
                                HStack(spacing: 8) {
                                    Label {
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(modelo.nombreVisible(participante.nombre, id: participante.id))
                                                .font(.subheadline.weight(.semibold))
                                                .lineLimit(1)
                                                .truncationMode(.middle)
                                            Text(participante.rol == .anfitrion ? "Anfitrión" : "Invitado")
                                                .font(.caption).foregroundStyle(colores.secundario)
                                        }
                                    } icon: {
                                        Image(systemName: "person.crop.circle")
                                            .foregroundStyle(colores.tintaAcento)
                                    }
                                    Spacer(minLength: 4)
                                    rolTorneo(participante)
                                }
                            }
                            .animarMovimiento(.estructura, valor: sala.participantes.map(\.id))
                        }
                        .accessibilityIdentifier("salas-participantes")
                        if sala.esAnfitrion {
                            ConfigurarTorneoOnlineView(inscritos: sala.competidores.count, formato: $modelo.formatoTorneo)
                                .disabled(modelo.iniciandoRonda)
                        }
                        PanelSalaClasica {
                            let conexion = modelo.desconectada ? "Desconectado" : modelo.conectando ? "Conectando" : "Conectado"
                            Label(LocalizedStringKey(conexion), systemImage: modelo.desconectada ? "wifi.slash" : "wifi")
                                .font(.subheadline)
                                .foregroundStyle(modelo.desconectada ? colores.peligro : colores.secundario)
                                .sustituirContenido(alCambiar: conexion)
                            if modelo.desconectada {
                                accion("Reconectar", id: "salas-reconectar", destacado: true, deshabilitado: modelo.conectando) {
                                    Task { await modelo.reconectar() }
                                }
                            }
                            if sala.esAnfitrion {
                                filaAccionesTorneo {
                                    accion("Iniciar torneo", id: "salas-empezar-ronda", destacado: true,
                                           deshabilitado: !modelo.puedeIniciarPrimeraRonda,
                                           icono: "play.fill", anchoCompleto: true) {
                                        confirmarInicioTorneo = true
                                    }
                                } segunda: {
                                    if !modelo.candidatosAnfitrion.isEmpty {
                                        CederAnfitrionSalaView(modelo: modelo, diseno: diseno, anchoCompleto: true)
                                    }
                                }
                                if modelo.gestionAnfitrion {
                                    filaAccionesTorneo {
                                        CerrarSalaControl(modelo: modelo, diseno: diseno, mostrarError: false, anchoCompleto: true)
                                    } segunda: {
                                        botonSalidaNativo(anchoCompleto: true, contorneado: true)
                                    }
                                    if let error = modelo.errorCierreSala {
                                        Text(error).font(.footnote).foregroundStyle(colores.peligro)
                                    }
                                } else {
                                    botonSalidaNativo(anchoCompleto: true)
                                }
                            } else {
                                Text("Esperando al anfitrión").accessibilityIdentifier("salas-esperando-anfitrion")
                                botonSalidaNativo()
                            }
                            if modelo.iniciandoRonda { ProgressView("Preparando scramble…") }
                        }
                    } else {
                        PanelSalaClasica {
                            HStack(alignment: .center, spacing: 10) {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text("Código de sala")
                                        .font(.caption.weight(.medium))
                                        .foregroundStyle(colores.secundario)
                                    Text(sala.codigo)
                                        .font(.system(size: 26, weight: .bold, design: .monospaced))
                                        .tracking(1.4)
                                        .textSelection(.enabled)
                                        .accessibilityIdentifier("salas-codigo")
                                }
                                Spacer(minLength: 8)
                                chipCategoriaSala(sala)
                            }
                            Divider().overlay(colores.borde)
                            ShareLink(item: invitacionSala(codigo: sala.codigo)) {
                                Label("Compartir", systemImage: "square.and.arrow.up")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(colores.tintaAcento)
                                    .frame(maxWidth: .infinity, minHeight: 38)
                                    .background(colores.campo, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                                    .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 8) {
                                Text("Jugadores")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(colores.secundario)
                                Text("\(sala.participantes.count)")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(colores.tintaAcento)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 2)
                                    .background(colores.campo, in: Capsule())
                            }
                            .padding(.horizontal, 4)

                            VStack(alignment: .leading, spacing: 0) {
                                let ordenados = modelo.esTorneo
                    ? sala.participantes.sorted { ($0.rol == .anfitrion ? 0 : 1) < ($1.rol == .anfitrion ? 0 : 1) }
                    : sala.participantes
                ForEach(Array(ordenados.enumerated()), id: \.element.id) { idx, participante in
                                    if idx > 0 {
                                        Divider().overlay(colores.borde).padding(.vertical, 8)
                                    }
                                    HStack(spacing: 12) {
                                        avatarSala(participante: true, esAnfitrion: participante.rol == .anfitrion)
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(modelo.nombreVisible(participante.nombre, id: participante.id))
                                                .font(.system(size: 16, weight: .semibold))
                                                .lineLimit(1)
                                                .truncationMode(.middle)
                                            Text(participante.rol == .anfitrion ? "Anfitrión" : "Invitado")
                                                .font(.caption)
                                                .foregroundStyle(colores.secundario)
                                        }
                                        Spacer(minLength: 4)
                                    }
                                }
                            }
                            .padding(14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .superficieSalaClasica(tema, radio: 18)
                        }
                        .accessibilityIdentifier("salas-participantes")

                        chipEstadoConexionSala

                        if modelo.desconectada {
                            accion("Reconectar", id: "salas-reconectar", destacado: true,
                                   deshabilitado: modelo.conectando, anchoCompleto: true) {
                                Task { await modelo.reconectar() }
                            }
                        }
                        if sala.esAnfitrion {
                            accion("Empezar ronda", id: "salas-empezar-ronda", destacado: true,
                                   deshabilitado: !modelo.puedeIniciarPrimeraRonda, anchoCompleto: true) {
                                Task { await modelo.iniciarRonda() }
                            }
                            if modelo.iniciandoRonda { ProgressView("Preparando scramble…").frame(maxWidth: .infinity) }
                            CederAnfitrionSalaView(modelo: modelo, diseno: diseno, anchoCompleto: true, neutroAmigos: true)
                            CerrarSalaControl(modelo: modelo, diseno: diseno, anchoCompleto: true, neutroAmigos: true)
                        } else {
                            bannerEsperandoAnfitrion
                        }
                        botonSalidaNativo(anchoCompleto: true)
                    }
                } else {
                    if let codigo = modelo.codigoParaVolver {
                        accion(modelo.esTorneo ? "Volver al torneo \(codigo)" : "Volver a la sala \(codigo)", id: "salas-volver-guardada", destacado: true,
                               deshabilitado: modelo.conectando, anchoCompleto: modelo.esTorneo) {
                            Task { await modelo.volverSalaGuardada() }
                        }
                    }
                    if modelo.esTorneo {
                        PanelSalaClasica(unir ? "Unirse a torneo" : nil) {
                            Text(unir ? "Pide el código al anfitrión." : "Organiza un torneo para 3 jugadores o más.")
                                .font(.subheadline).foregroundStyle(colores.secundario)
                                .sustituirContenido(alCambiar: unir)
                            VStack(alignment: .leading, spacing: 10) {
                                TextField("Tu nombre", text: $nombre)
                                    .textInputAutocapitalization(.words).autocorrectionDisabled()
                                    .accessibilityIdentifier("salas-nombre")
                                    .padding(11)
                                    .background(colores.campo, in: RoundedRectangle(cornerRadius: 10))
                                Text(nombre.isEmpty || nombreValido ? "Hasta 30 caracteres" : "Introduce un nombre válido de hasta 30 caracteres.")
                                    .font(.caption)
                                    .foregroundStyle(nombre.isEmpty || nombreValido ? colores.secundario : colores.peligro)
                                    .padding(.top, -4)
                                    .padding(.leading, 2)
                                if unir {
                                    TextField("Código de torneo", text: $codigo)
                                        .textInputAutocapitalization(.characters).autocorrectionDisabled()
                                        .accessibilityIdentifier("salas-codigo-entrada")
                                        .padding(11)
                                        .background(colores.campo, in: RoundedRectangle(cornerRadius: 10))
                                        .transition(movimiento.transicion(RespuestaMovimiento.elemento))
                                } else {
                                    Menu {
                                        ForEach(puzzleList.flatMap(\.eventos).filter { ScrambleEngine.Puzzle(categoria: $0.id) != nil }) { evento in
                                            Button {
                                                categoria = evento.id
                                            } label: {
                                                if categoria == evento.id { Label(evento.id, systemImage: "checkmark") }
                                                else { Text(evento.id) }
                                            }
                                        }
                                    } label: {
                                        HStack(spacing: 8) {
                                            Text("Categoría").foregroundStyle(tema.texto)
                                            Spacer()
                                            Text(categoria).foregroundStyle(colores.tintaAcento)
                                            Image(systemName: "chevron.right")
                                                .font(.caption.weight(.semibold))
                                                .foregroundStyle(colores.tintaAcento)
                                        }
                                        .padding(.horizontal, 11)
                                        .frame(maxWidth: .infinity, minHeight: 44)
                                        .background(colores.campo, in: RoundedRectangle(cornerRadius: 10))
                                        .contentShape(Rectangle())
                                    }
                                    .accessibilityIdentifier("salas-categoria-crear")
                                }
                            }
                            .disabled(modelo.conectando)
                            if unir {
                                filaAccionesTorneo {
                                    accion("Unirse", id: "salas-confirmar-union", destacado: true,
                                           deshabilitado: !nombreValido || codigo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || modelo.conectando,
                                           anchoCompleto: true) {
                                        Task { await modelo.unirse(codigo: codigo, nombre: nombre) }
                                    }
                                } segunda: {
                                    Button {
                                        unir = false
                                        modelo.limpiarError()
                                    } label: {
                                        Text("Cancelar").frame(maxWidth: .infinity, minHeight: 22)
                                    }
                                    .buttonSalaNativo()
                                    .accessibilityIdentifier("salas-cancelar-union")
                                }
                            } else {
                                GrupoAccionesSalaClasica {
                                    accion("Crear torneo", id: "salas-crear", destacado: true, deshabilitado: !nombreValido || modelo.conectando) {
                                        Task { await modelo.crearSala(nombre: nombre, categoria: categoria) }
                                    }
                                    Button("Unirse con código") { modelo.limpiarError(); unir = true }
                                        .buttonSalaNativo()
                                        .accessibilityIdentifier("salas-unirse")
                                        .disabled(modelo.conectando)
                                }
                            }
                            if modelo.conectando { ProgressView("Conectando…").accessibilityIdentifier("salas-conectando") }
                        }
                        .animarMovimiento(.estructura, valor: unir)
                        .animarMovimiento(.contenido, valor: modelo.conectando)
                    } else {
                        if unir {
                            Text("Unirse a sala")
                                .font(.subheadline)
                                .foregroundStyle(colores.secundario)
                                .padding(.horizontal, 16)
                                .accessibilityAddTraits(.isHeader)
                        }
                        VStack(alignment: .leading, spacing: 0) {
                            TextField("Tu nombre", text: $nombre)
                                .textInputAutocapitalization(.words).autocorrectionDisabled()
                                .accessibilityIdentifier("salas-nombre")
                                .frame(minHeight: 44)
                            Divider().overlay(colores.borde)
                            if unir {
                                TextField("Código de sala", text: $codigo)
                                    .textInputAutocapitalization(.characters).autocorrectionDisabled()
                                    .accessibilityIdentifier("salas-codigo-entrada")
                                    .frame(minHeight: 44)
                                    .transition(movimiento.transicion(RespuestaMovimiento.elemento))
                            } else {
                                Menu {
                                    ForEach(puzzleList.flatMap(\.eventos).filter { ScrambleEngine.Puzzle(categoria: $0.id) != nil }) { evento in
                                        Button {
                                            categoria = evento.id
                                        } label: {
                                            if categoria == evento.id { Label(evento.id, systemImage: "checkmark") }
                                            else { Text(evento.id) }
                                        }
                                    }
                                } label: {
                                    HStack(spacing: 8) {
                                        Text("Categoría").foregroundStyle(tema.texto)
                                        Spacer()
                                        Text(categoria).foregroundStyle(colores.tintaAcento)
                                        Image(systemName: "chevron.right")
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(colores.tintaAcento)
                                    }
                                    .frame(maxWidth: .infinity, minHeight: 44)
                                    .contentShape(Rectangle())
                                }
                                .accessibilityIdentifier("salas-categoria-crear")
                            }
                        }
                        .disabled(modelo.conectando)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 4)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .superficieSalaClasica(tema, radio: 18)

                        VStack(alignment: .leading, spacing: 3) {
                            Text(unir ? "Pide el código al anfitrión." : "Comparte una sala con tus amigos.")
                                .font(.footnote)
                                .foregroundStyle(colores.secundario)
                                .sustituirContenido(alCambiar: unir)
                            Text(nombre.isEmpty || nombreValido ? "Hasta 30 caracteres" : "Introduce un nombre válido de hasta 30 caracteres.")
                                .font(.footnote)
                                .foregroundStyle(nombre.isEmpty || nombreValido ? colores.secundario : colores.peligro)
                        }
                        .padding(.horizontal, 16)

                        Group {
                            if #available(iOS 26, *) {
                                GlassEffectContainer(spacing: 10) { botonesAmigosClasicos }
                            } else {
                                botonesAmigosClasicos
                            }
                        }
                        if modelo.conectando {
                            ProgressView("Conectando…")
                                .accessibilityIdentifier("salas-conectando")
                                .frame(maxWidth: .infinity)
                        }
                    }
                    historialTorneos
                }
                if modelo.relevoPendiente && (modelo.esTorneo || modelo.sala?.esAnfitrion == true) {
                    Text("Esperando al anfitrión o su relevo").foregroundStyle(colores.secundario)
                }
                if let error = modelo.error {
                    Text(error).foregroundStyle(colores.peligro).accessibilityIdentifier("salas-error")
                }
            }
            .animarMovimiento(.contenido, valor: modelo.sala?.codigo)
            .animarMovimiento(.contenido, valor: modelo.error != nil)
            .padding(16)
            .frame(maxWidth: 590)
            .frame(maxWidth: .infinity)
        }
        .foregroundStyle(tema.texto)
        .tint(colores.tintaAcento)
        .fondoSalaClasica(tema)
    }

    private var botonesAmigosClasicos: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 10) {
                accionesAmigosClasicos
            }
            VStack(spacing: 10) {
                accionesAmigosClasicos
            }
        }
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private var accionesAmigosClasicos: some View {
        if unir {
            accion("Unirse", id: "salas-confirmar-union", destacado: true,
                   deshabilitado: !nombreValido || codigo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || modelo.conectando,
                   anchoCompleto: true) {
                Task { await modelo.unirse(codigo: codigo, nombre: nombre) }
            }
            Button {
                unir = false
                modelo.limpiarError()
            } label: {
                Text("Cancelar").frame(maxWidth: .infinity, minHeight: 22)
            }
            .buttonSalaNativo()
            .accessibilityIdentifier("salas-cancelar-union")
        } else {
            accion("Crear sala", id: "salas-crear", destacado: true,
                   deshabilitado: !nombreValido || modelo.conectando, anchoCompleto: true) {
                Task { await modelo.crearSala(nombre: nombre, categoria: categoria) }
            }
            Button {
                modelo.limpiarError()
                unir = true
            } label: {
                Text("Unirse con código").frame(maxWidth: .infinity, minHeight: 22)
            }
            .buttonSalaNativo()
            .accessibilityIdentifier("salas-unirse")
            .disabled(modelo.conectando)
        }
    }

    private func botonSalidaNativo(anchoCompleto: Bool = false, contorneado: Bool = false) -> some View {
        let colores = PaletaSalaClasica(tema: tema)
        let boton = Button(role: .destructive) {
            salirAlFormulario = true
            confirmarSalidaTerminal = true
        } label: {
            Text("Salir de la sala")
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: anchoCompleto ? .infinity : nil, minHeight: anchoCompleto ? 22 : nil)
        }
        if contorneado {
            return AnyView(
                boton
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(colores.peligro)
                    .padding(.horizontal, 12)
                    .frame(minHeight: 44)
                    .background(colores.panel, in: Capsule())
                    .overlay { Capsule().strokeBorder(colores.borde, lineWidth: 1) }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("salas-salir")
            )
        }
        return AnyView(
            boton
                .buttonSalaNativo(peligro: true)
                .accessibilityIdentifier("salas-salir")
        )
    }

    @ViewBuilder
    private func filaAccionesTorneo<Primera: View, Segunda: View>(
        @ViewBuilder primera: () -> Primera, @ViewBuilder segunda: () -> Segunda
    ) -> some View {
        if tipoDinamico.isAccessibilitySize {
            VStack(spacing: 8) {
                primera()
                segunda()
            }
        } else {
            HStack(spacing: 8) {
                primera()
                segunda()
            }
        }
    }

    @ViewBuilder
    private func rolTorneo(_ participante: ParticipanteSala) -> some View {
        let espectador = participante.modoTorneo == .espectador
        let titulo: LocalizedStringKey = espectador ? "Espectador" : "Competidor"
        let editable = modelo.sala?.esAnfitrion == true || participante.id == modelo.jugadorLocalID
        let habilitado = modelo.puedeCambiarRolTorneo(participante.id)
        if editable {
            let esCuadrado = diseno == .terminal || diseno == .arcade
            let radioTrack: CGFloat = esCuadrado ? 2 : 12
            let radioPomo: CGFloat = esCuadrado ? 1 : 9
            let trackOn: Color = diseno == .clasico ? tema.acento : arte.lima
            let trackOff: Color = diseno == .clasico
                ? tema.texto.opacity(0.18)
                : diseno == .horizonte
                    ? horizonte.superficieSolida
                    : diseno == .retro
                        ? paleta.papel
                        : diseno == .plumon
                            ? plumon.fondo
                            : diseno == .terminal
                                ? tema.paletaTerminal.fondo
                                : diseno == .diario
                                    ? tema.paletaDiario.fondo
                                    : diseno == .arcade
                                        ? tema.paletaArcade.fondo
                                        : diseno == .ticket
                                            ? tema.paletaTicket.fondo
                                            : tema.paletaPlano.fondo
            let bordeTrack: Color = diseno == .clasico ? .clear : (estiloRetro ? paleta.linea : estiloHorizonte ? horizonte.borde : estiloPlumon ? plumon.tinta : tema.linea)
            let pomoColor: Color = espectador
                ? (diseno == .clasico ? tema.textoSobreAcento : arte.tinta)
                : (diseno == .clasico ? tema.superficie : (estiloRetro ? paleta.texto : estiloHorizonte ? horizonte.texto : estiloPlumon ? plumon.tinta : tema.texto))
            Button {
                Task { await modelo.cambiarRolTorneo(espectador ? .competidor : .espectador, id: participante.id) }
            } label: {
                HStack(spacing: 6) {
                    Text(titulo)
                        .font(.system(size: 12, weight: .regular))
                        .foregroundStyle(estiloRetro ? paleta.texto : estiloHorizonte ? horizonte.texto : estiloPlumon ? plumon.tinta : tema.texto)
                    ZStack(alignment: espectador ? .trailing : .leading) {
                        RoundedRectangle(cornerRadius: radioTrack, style: .continuous)
                            .fill(espectador ? trackOn : trackOff)
                            .frame(width: 40, height: 22)
                            .overlay {
                                if diseno != .clasico {
                                    RoundedRectangle(cornerRadius: radioTrack, style: .continuous)
                                        .strokeBorder(bordeTrack, lineWidth: estiloRetro ? 1.4 : 1)
                                }
                            }
                        RoundedRectangle(cornerRadius: radioPomo, style: .continuous)
                            .fill(pomoColor)
                            .frame(width: 16, height: 16)
                            .padding(.horizontal, 3)
                    }
                    .animarMovimiento(.estructura, valor: espectador, habilitado: diseno != .clasico)
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .fixedSize()
            .opacity(habilitado ? 1 : 0.85)
            .accessibilityLabel("Modo espectador de \(modelo.nombreVisible(participante.nombre, id: participante.id))")
            .disabled(!habilitado)
        } else {
            Text(titulo).font(.system(size: 12, weight: .regular))
                .foregroundStyle(estiloRetro ? paleta.secundario : PaletaSalaClasica(tema: tema).secundario)
        }
    }

    private var formularioTematico: some View {
        VStack(spacing: 0) {
            cabeceraDesplazable
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                if let sala = modelo.sala {
                    salaView(sala)
                } else {
                    if let codigo = modelo.codigoParaVolver {
                        accion(modelo.esTorneo ? "Volver al torneo \(codigo)" : "Volver a la sala \(codigo)", id: "salas-volver-guardada", destacado: true,
                               deshabilitado: modelo.conectando, codigoLegible: codigo) {
                            Task { await modelo.volverSalaGuardada() }
                        }
                    }
                    entrada
                    historialTorneos
                }
                if modelo.relevoPendiente && (modelo.esTorneo || modelo.sala?.esAnfitrion == true) {
                    Text("Esperando al anfitrión o su relevo").font(.footnote)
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
                            .font(diseno == .terminal ? TerminalFuente.media.font(14) : .footnote)
                            .foregroundStyle(diseno == .terminal ? tema.paletaTerminal.rojo
                                             : estiloRetro ? paleta.coral : (estiloHorizonte ? horizonte.peligro : .red))
                            .accessibilityIdentifier("salas-error")
                    }
                }
            }
            .animarMovimiento(.estructura, valor: modelo.sala?.codigo, habilitado: diseno != .clasico)
            .animarMovimiento(.contenido, valor: modelo.error != nil, habilitado: diseno != .clasico)
            .padding(.horizontal, 16)
            .padding(.vertical, 20)
            .frame(maxWidth: 580)
            .frame(maxWidth: .infinity, alignment: .top)
            }
            .clipped()
        }
    }

    @ViewBuilder
    private var historialTorneos: some View {
        if modelo.esTorneo {
            let historial = HistorialTorneoOnline.registros
            if !historial.isEmpty {
                PanelTorneoOnline("Torneos anteriores", icono: "clock.arrow.circlepath", diseno: diseno) {
                    ForEach(historial) { registro in
                        NavigationLink {
                            ClasificacionTorneoOnlineView(torneo: registro.torneo, categoria: registro.categoria,
                                                          nombre: { registro.nombres[$0.id] ?? $0.name }, diseno: diseno)
                        } label: {
                            LabeledContent {
                                Text(registro.fecha, format: .dateTime.day().month().year())
                            } label: {
                                Text("\(registro.categoria) · \(registro.id)")
                            }
                        }
                    }
                }
            }
        }
    }

    private func cancelarSalida() {
        confirmarSalidaTerminal = false
        salirAlFormulario = false
    }

    private func confirmarSalida() {
        confirmarSalidaTerminal = false
        modelo.salir()
        if !salirAlFormulario {
            if diseno == .terminal { cambiarPantallaTerminal { volver() } }
            else { volver() }
        }
        salirAlFormulario = false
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

    private var fuenteTituloSala: Font {
        if modelo.esTorneo && modelo.sala == nil {
            switch diseno {
            case .arcade: return FuenteArcade.pixel(18)
            case .diario: return FuenteDiario.negrita.font(23.5)
            case .ticket: return FuenteTicket.titulo(24)
            case .plano: return FuentePlano.titulo(23)
            case .terminal: return TerminalFuente.negrita.font(23.5)
            case .horizonte: return .system(size: 23.5, weight: .bold, design: .serif)
            case .plumon: return .system(size: 23.5, weight: .bold, design: .rounded)
            default: return .system(size: 23.5, weight: .bold)
            }
        }
        return switch diseno {
        case .arcade: FuenteArcade.pixel(15)
        case .diario: FuenteDiario.negrita.font(21)
        case .ticket: FuenteTicket.titulo(21)
        case .plano: FuentePlano.titulo(20)
        case .terminal: TerminalFuente.negrita.font(19)
        case .horizonte: HorizonteTipografia.titulo(.headline, peso: .bold)
        case .plumon: PlumonTipografia.titulo(.headline, peso: .bold)
        default: .system(size: 19, weight: .bold)
        }
    }

    private var fuenteCabeceraSala: Font {
        if modelo.esTorneo && [.retro, .horizonte, .plumon].contains(diseno) {
            return switch diseno {
            case .horizonte: .system(size: 22.5, weight: .bold, design: .serif)
            case .plumon: .system(size: 22.5, weight: .bold, design: .rounded)
            default: .system(size: 22.5, weight: .bold)
            }
        }
        return fuenteTituloSala
    }

    private var textoSecundario: Color {
        switch diseno {
        case .retro: paleta.secundario
        case .horizonte: horizonte.secundario
        case .plumon: plumon.secundario
        default: tema.texto.opacity(0.72)
        }
    }

    @ViewBuilder private var cabeceraDesplazable: some View {
        if diseno == .plano {
            CabeceraPlano(titulo: modelo.esTorneo ? "Torneo online" : modelo.sala == nil ? "Jugar con amigos" : "Sala privada", volver: volverSala, herramientasSolidas: true) {}
        } else if diseno == .ticket {
            CabeceraTicket(titulo: modelo.esTorneo ? "Torneo online" : modelo.sala == nil ? "Jugar con amigos" : "Sala privada", volver: volverSala) {}
        } else if diseno == .arcade {
            CabeceraArcade(titulo: modelo.esTorneo ? "Torneo online" : modelo.sala == nil ? "Jugar con amigos" : "Sala privada", volver: volverSala) {}
        } else if diseno == .diario {
            CabeceraDiario(titulo: modelo.esTorneo ? "Torneo online" : modelo.sala == nil ? "Jugar con amigos" : "Sala privada",
                          volver: volverSala, iconoVolver: "chevron.left") {}
                .padding(.horizontal, 16)
                .padding(.vertical, 6)
        } else if diseno == .terminal {
            PestanaTerminal(titulo: Text(modelo.esTorneo ? "Torneo online" : modelo.sala == nil ? "Jugar con amigos" : "Sala privada"),
                           volver: {
                               if modelo.sala == nil { cambiarPantallaTerminal { volver() } }
                               else {
                                   salirAlFormulario = false
                                   confirmarSalidaTerminal = true
                               }
                           }) {}
        } else if diseno != .clasico {
            cabeceraSala
        } else {
            CabeceraNativaDesplazable(titulo: Text(modelo.esTorneo ? "Torneo online" : modelo.sala == nil ? "Jugar con amigos" : "Sala privada"),
                                          alineacion: .leading) {
                BotonCabeceraClasica(titulo: "Volver", icono: "chevron.left", accion: volverSala)
            }
            .font(modelo.esTorneo ? .system(size: 19, weight: .semibold) : .headline)
        }
    }

    private var cabeceraSala: some View {
        Text(modelo.esTorneo ? "Torneo online" : (modelo.sala == nil ? "Jugar con amigos" : "Sala privada"))
            .font(fuenteCabeceraSala)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 58)
            .frame(maxWidth: .infinity, minHeight: 44)
            .accessibilityAddTraits(.isHeader)
            .overlay(alignment: .leading) {
                if estiloRetro {
                    IconoBotonRetro(titulo: "Volver", icono: "chevron.left", relleno: paleta.naranja, accion: volverSala)
                } else if estiloPlumon {
                    IconoBotonPlumon(titulo: "Volver", icono: "chevron.left", semilla: 1503, accion: volverSala)
                } else {
                    Button(action: volverSala) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 16, weight: .semibold))
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Volver")
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 6)
            .background(estiloRetro ? paleta.fondo : estiloPlumon ? plumon.fondo : estiloHorizonte ? .clear : tema.fondo)
    }

    private var entrada: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                avatarSala(participante: false)
                Text(unir ? (modelo.esTorneo ? "Unirse a torneo" : "Unirse a sala")
                     : (modelo.esTorneo ? "Torneo online" : "Jugar con amigos"))
                    .font(fuenteTituloSala)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .accessibilityAddTraits(.isHeader)
                    .sustituirContenido(alCambiar: unir)
            }
            if modelo.esTorneo && diseno != .clasico {
                franjaDetalleTorneo
            } else if estiloPlumon {
                PlumonSubrayadoForma(semilla: 1502, grosor: 2.5)
                    .fill(plumon.azul)
                    .frame(width: 78, height: 4)
                    .accessibilityHidden(true)
            }
            Text(unir ? "Pide el código al anfitrión."
                 : modelo.esTorneo ? "Organiza un torneo para 3 jugadores o más." : "Comparte una sala con tus amigos.")
                .font(.subheadline)
                .foregroundStyle(textoSecundario)
                .sustituirContenido(alCambiar: unir)

            let errorNombre = !nombre.isEmpty && !nombreValido
            campoSala("Tu nombre", valor: $nombre, id: "salas-nombre",
                      mayusculas: .words, invalido: errorNombre)
            Text(errorNombre ? "Introduce un nombre válido de hasta 30 caracteres." : "Hasta 30 caracteres")
                .font(.caption)
                .foregroundStyle(errorNombre ? .red : textoSecundario)
                .padding(.top, -8)
                .padding(.leading, 2)

            if unir {
                campoSala(modelo.esTorneo ? "Código de torneo" : "Código de sala", valor: $codigo, id: "salas-codigo-entrada", mayusculas: .characters)
                    .transition(movimiento.transicion(RespuestaMovimiento.elemento))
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
                    HStack(spacing: 7) {
                        if modelo.esTorneo && diseno != .clasico {
                            Image(systemName: "cube.transparent")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(colorDetalleCategoriaTorneo)
                                .accessibilityHidden(true)
                        }
                        Text("Categoría: \(categoria)")
                            .font(fuenteSelectorSala)
                            .textCase(diseno == .arcade || diseno == .plano ? .uppercase : nil)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                        Image(systemName: "chevron.down")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(modelo.esTorneo && diseno != .clasico ? colorDetalleCategoriaTorneo : colorSelectorSala)
                    }
                    .foregroundStyle(colorSelectorSala)
                    .frame(width: 220, height: 44)
                    .background { fondoSelectorSala }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .onGeometryChange(for: CGRect.self) { espacio in
                    espacio.frame(in: .named("sala-terminal"))
                } action: { marcoCategoriasTerminal = $0 }
                .accessibilityIdentifier("salas-categoria-crear")
                .disabled(modelo.conectando)
                accion(modelo.esTorneo ? "Crear torneo" : "Crear sala", id: "salas-crear", destacado: true, deshabilitado: !nombreValido || modelo.conectando) {
                    Task { await modelo.crearSala(nombre: nombre, categoria: categoria) }
                }
                accion("Unirse con código", id: "salas-unirse", destacado: false, deshabilitado: modelo.conectando) {
                    modelo.limpiarError()
                    unir = true
                }
            }
            if modelo.conectando {
                ProgressView("Conectando…")
                    .accessibilityIdentifier("salas-conectando")
                    .frame(maxWidth: .infinity)
            }
        }
        .tarjetaSala(diseno: diseno, semilla: 1501, acento: nil, sombraRetro: 6)
        .animarMovimiento(.estructura, valor: unir, habilitado: diseno != .clasico)
        .animarMovimiento(.contenido, valor: modelo.conectando, habilitado: diseno != .clasico)
    }

    private var colorDetalleCategoriaTorneo: Color {
        switch diseno {
        case .retro: paleta.oscura ? paleta.menta : Color(red: 0x16 / 255, green: 0x79 / 255, blue: 0x4B / 255)
        case .horizonte: horizonte.cielo
        case .plumon: plumon.azul
        case .terminal: tema.paletaTerminal.oro
        case .diario: tema.paletaDiario.acento(.esmeralda)
        case .arcade: tema.paletaArcade.tinta(.cian)
        case .ticket: tema.paletaTicket.tinta(.indigo)
        case .plano: tema.paletaPlano.cian
        default: tema.acento
        }
    }

    @ViewBuilder
    private var franjaDetalleTorneo: some View {
        switch diseno {
        case .retro:
            HStack(spacing: 10) {
                HStack(spacing: 0) {
                    paleta.menta.frame(height: 3)
                    paleta.amarillo.frame(height: 3)
                    paleta.lavanda.frame(height: 3)
                }
                .clipShape(Capsule())
                .overlay { Capsule().strokeBorder(paleta.tinta.opacity(0.28), lineWidth: 0.6) }
                HStack(spacing: 4) {
                    ForEach(0..<3, id: \.self) { i in
                        RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                            .fill(i == 0 ? paleta.menta : i == 1 ? paleta.amarillo : paleta.lavanda)
                            .frame(width: 8, height: 8)
                            .overlay { RoundedRectangle(cornerRadius: 2.5, style: .continuous).strokeBorder(paleta.tinta.opacity(0.35), lineWidth: 0.8) }
                    }
                }
            }
            .accessibilityHidden(true)
        case .horizonte:
            HStack(spacing: 10) {
                LinearGradient(colors: [horizonte.positivo, horizonte.dorado, horizonte.lavanda],
                               startPoint: .leading, endPoint: .trailing)
                    .frame(height: 2.5)
                    .clipShape(Capsule())
                HStack(spacing: 5) {
                    Circle().fill(horizonte.positivo).frame(width: 7, height: 7)
                    Circle().fill(horizonte.dorado).frame(width: 7, height: 7)
                    Circle().fill(horizonte.lavanda).frame(width: 7, height: 7)
                }
            }
            .accessibilityHidden(true)
        case .plumon:
            let verdePlumon = plumon.oscura ? Color(red: 0x5E/255, green: 0xB8/255, blue: 0x85/255) : Color(red: 0x15/255, green: 0x80/255, blue: 0x3D/255)
            let oroPlumon = plumon.oscura ? Color(red: 0xDF/255, green: 0xB8/255, blue: 0x58/255) : Color(red: 0xCA/255, green: 0x8A/255, blue: 0x04/255)
            let azulPlumon = plumon.oscura ? Color(red: 0x6B/255, green: 0xA3/255, blue: 0xE3/255) : Color(red: 0x1B/255, green: 0x5F/255, blue: 0xD9/255)
            HStack(spacing: 10) {
                Canvas { ctx, size in
                    let w = size.width
                    let mid = size.height * 0.5
                    let amp = size.height * 0.30
                    var path = Path()
                    path.move(to: CGPoint(x: 2, y: mid + amp * 0.25))
                    path.addCurve(to: CGPoint(x: w * 0.34, y: mid - amp * 0.2),
                                  control1: CGPoint(x: w * 0.12, y: mid - amp * 1.15),
                                  control2: CGPoint(x: w * 0.23, y: mid + amp * 0.95))
                    path.addCurve(to: CGPoint(x: w * 0.68, y: mid + amp * 0.15),
                                  control1: CGPoint(x: w * 0.45, y: mid - amp * 1.1),
                                  control2: CGPoint(x: w * 0.56, y: mid + amp * 1.05))
                    path.addCurve(to: CGPoint(x: w - 2, y: mid - amp * 0.2),
                                  control1: CGPoint(x: w * 0.80, y: mid - amp * 0.85),
                                  control2: CGPoint(x: w * 0.90, y: mid + amp * 0.65))
                    ctx.stroke(path, with: .color(verdePlumon), style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                }
                .frame(maxWidth: .infinity)
                .frame(height: 12)
                HStack(spacing: 5) {
                    Circle().fill(verdePlumon).frame(width: 7, height: 7).offset(y: -1)
                    Circle().fill(oroPlumon).frame(width: 7, height: 7).offset(y: 1)
                    Circle().fill(azulPlumon).frame(width: 7, height: 7).offset(y: -0.5)
                }
            }
            .accessibilityHidden(true)
        case .terminal:
            let p = tema.paletaTerminal
            HStack(spacing: 10) {
                Rectangle().fill(p.verde).frame(height: 1.5)
                HStack(spacing: 4) {
                    Rectangle().fill(p.verde).frame(width: 6, height: 6)
                    Rectangle().fill(p.oro).frame(width: 6, height: 6)
                    Rectangle().fill(p.azul).frame(width: 6, height: 6)
                }
            }
            .accessibilityHidden(true)
        case .diario:
            let p = tema.paletaDiario
            HStack(spacing: 10) {
                HStack(spacing: 2) {
                    p.acento(.esmeralda).frame(height: 2.5)
                    p.acento(.ocre).frame(height: 2.5)
                    p.acento(.cobalto).frame(height: 2.5)
                }
                HStack(spacing: 4) {
                    Circle().fill(p.acento(.esmeralda)).frame(width: 6, height: 6)
                    Circle().fill(p.acento(.ocre)).frame(width: 6, height: 6)
                    Circle().fill(p.acento(.cobalto)).frame(width: 6, height: 6)
                }
            }
            .accessibilityHidden(true)
        case .arcade:
            let p = tema.paletaArcade
            HStack(spacing: 10) {
                HStack(spacing: 0) {
                    p.tinta(.verde).frame(height: 3)
                    p.tinta(.amarillo).frame(height: 3)
                    arte.lavanda.frame(height: 3)
                }
                HStack(spacing: 4) {
                    Rectangle().fill(p.tinta(.verde)).frame(width: 7, height: 7)
                    Rectangle().fill(p.tinta(.amarillo)).frame(width: 7, height: 7)
                    Rectangle().fill(arte.lavanda).frame(width: 7, height: 7)
                }
            }
            .accessibilityHidden(true)
        case .ticket:
            let p = tema.paletaTicket
            HStack(spacing: 10) {
                GeometryReader { geo in
                    Path { path in
                        path.move(to: CGPoint(x: 0, y: 1.5))
                        path.addLine(to: CGPoint(x: geo.size.width, y: 1.5))
                    }
                    .stroke(p.tinta(.teal).opacity(0.8), style: StrokeStyle(lineWidth: 2, dash: [5, 4]))
                }
                .frame(height: 3)
                HStack(spacing: 5) {
                    Circle().fill(p.tinta(.teal)).frame(width: 6.5, height: 6.5)
                    Circle().fill(p.tinta(.oro)).frame(width: 6.5, height: 6.5)
                    Circle().fill(p.tinta(.indigo)).frame(width: 6.5, height: 6.5)
                }
            }
            .accessibilityHidden(true)
        case .plano:
            let p = tema.paletaPlano
            HStack(spacing: 10) {
                HStack(spacing: 0) {
                    Rectangle().fill(p.esmeralda).frame(width: 2, height: 8)
                    Rectangle().fill(p.cian).frame(height: 1.5)
                    Rectangle().fill(p.cian).frame(width: 2, height: 8)
                }
                HStack(spacing: 4) {
                    Rectangle().fill(p.esmeralda).frame(width: 7, height: 7)
                    Rectangle().fill(p.amarillo).frame(width: 7, height: 7)
                    Rectangle().fill(p.lila).frame(width: 7, height: 7)
                }
            }
            .accessibilityHidden(true)
        case .clasico:
            EmptyView()
        }
    }

    @ViewBuilder
    private func avatarSala(participante: Bool, esAnfitrion: Bool = false) -> some View {
        if !modelo.esTorneo {
            let usarSlotCero = !participante || esAnfitrion
            switch diseno {
            case .plano:
                let p = tema.paletaPlano
                let c = usarSlotCero ? p.naranja : p.cian
                GlifoTerminal(sistema: participante ? "person.crop.circle" : "person.2.fill", tamano: 20)
                    .foregroundStyle(c)
                    .frame(width: 44, height: 44)
                    .placaPlano(p, fondo: p.suave(c), borde: c, corte: 6)
                    .accessibilityHidden(true)
            case .ticket:
                let p = tema.paletaTicket
                let t: PaletaTicket.Tinta = usarSlotCero ? .coral : .indigo
                GlifoTerminal(sistema: participante ? "person.crop.circle" : "person.2.fill", tamano: 20)
                    .foregroundStyle(p.tinta(t))
                    .frame(width: 44, height: 44)
                    .marcoTicket(p, corte: .esquinas, fondo: p.suave(t), borde: p.tinta(t))
                    .accessibilityHidden(true)
            case .arcade:
                IconoSalaArcade(icono: participante ? "person.crop.circle" : "person.2.fill", tinta: usarSlotCero ? .naranja : .cian)
            case .diario:
                IconoSalaDiario(icono: participante ? "person.crop.circle" : "person.2.fill", tinta: usarSlotCero ? .terracota : .cobalto)
            case .terminal:
                let p = tema.paletaTerminal
                let c = usarSlotCero ? p.oro : p.azul
                GlifoTerminal(sistema: participante ? "person.crop.circle" : "person.2.fill", tamano: 20)
                    .foregroundStyle(c)
                    .frame(width: 42, height: 42)
                    .background(p.fondo)
                    .overlay { Rectangle().strokeBorder(c, lineWidth: 1) }
                    .accessibilityHidden(true)
            case .retro:
                let forma = RoundedRectangle(cornerRadius: 12)
                Image(systemName: participante ? "person.crop.circle" : "person.2.fill")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(paleta.tinta)
                    .frame(width: 44, height: 44)
                    .background(usarSlotCero ? paleta.naranja : paleta.lavanda, in: forma)
                    .overlay { forma.strokeBorder(paleta.tinta, lineWidth: 1.5) }
                    .accessibilityHidden(true)
            case .horizonte:
                let c = usarSlotCero
                    ? (horizonte.oscura ? Color(red: 0xFF / 255, green: 0xC7 / 255, blue: 0x5F / 255) : Color(red: 0xB4 / 255, green: 0x53 / 255, blue: 0x09 / 255))
                    : horizonte.cielo
                Image(systemName: participante ? "person.crop.circle" : "person.2.fill")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(c)
                    .frame(width: 44, height: 44)
                    .background(c.opacity(horizonte.oscura ? 0.22 : 0.14), in: RoundedRectangle(cornerRadius: 12))
                    .accessibilityHidden(true)
            case .plumon:
                let c = usarSlotCero
                    ? (plumon.oscura ? Color(red: 0xFB / 255, green: 0x92 / 255, blue: 0x3C / 255) : Color(red: 0xEA / 255, green: 0x58 / 255, blue: 0x0C / 255))
                    : plumon.azul
                Image(systemName: participante ? "person.crop.circle" : "person.2.fill")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(c)
                    .frame(width: 44, height: 44)
                    .overlay {
                        PlumonCajaForma(semilla: usarSlotCero ? 1502 : 1504, grosor: 2.5, radio: 12, irregularidad: 1.8).fill(c)
                    }
                    .accessibilityHidden(true)
            case .clasico:
                let estilo = usarSlotCero ? tema.estilo(.resumen) : tema.estilo(.promedios)
                Image(systemName: "person.crop.circle")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(estilo.acento)
                    .frame(width: 40, height: 40)
                    .background(estilo.superficie, in: RoundedRectangle(cornerRadius: 11))
                    .overlay { RoundedRectangle(cornerRadius: 11).strokeBorder(estilo.borde, lineWidth: 1) }
                    .accessibilityHidden(true)
            }
        } else if !participante {
            switch diseno {
            case .plano:
                let p = tema.paletaPlano
                GlifoTerminal(sistema: "globe", tamano: 21)
                    .foregroundStyle(p.esmeralda)
                    .frame(width: 46, height: 46)
                    .placaPlano(p, fondo: p.suave(p.esmeralda), borde: p.esmeralda, corte: 6)
                    .accessibilityHidden(true)
            case .ticket:
                let p = tema.paletaTicket
                GlifoTerminal(sistema: "globe", tamano: 21)
                    .foregroundStyle(p.tinta(.teal))
                    .frame(width: 46, height: 46)
                    .marcoTicket(p, corte: .esquinas, fondo: p.suave(.teal), borde: p.tinta(.teal))
                    .accessibilityHidden(true)
            case .arcade:
                IconoSalaArcade(icono: "globe", tinta: .verde)
            case .diario:
                IconoSalaDiario(icono: "globe", tinta: .esmeralda)
            case .terminal:
                let p = tema.paletaTerminal
                GlifoTerminal(sistema: "globe", tamano: 21)
                    .foregroundStyle(p.verde)
                    .frame(width: 42, height: 42)
                    .background(p.fondo)
                    .overlay { Rectangle().strokeBorder(p.verde, lineWidth: 1) }
                    .accessibilityHidden(true)
            case .retro:
                let forma = RoundedRectangle(cornerRadius: 12)
                Image(systemName: "globe")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(paleta.tinta)
                    .frame(width: 46, height: 46)
                    .background(paleta.menta, in: forma)
                    .overlay { forma.strokeBorder(paleta.tinta, lineWidth: 1.5) }
                    .accessibilityHidden(true)
            case .horizonte:
                let c = horizonte.positivo
                Image(systemName: "globe")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(c)
                    .frame(width: 46, height: 46)
                    .background(c.opacity(horizonte.oscura ? 0.22 : 0.14), in: RoundedRectangle(cornerRadius: 12))
                    .accessibilityHidden(true)
            case .plumon:
                let c = plumon.verde
                Image(systemName: "globe")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(c)
                    .frame(width: 46, height: 46)
                    .overlay {
                        PlumonCajaForma(semilla: 1502, grosor: 2.5, radio: 12, irregularidad: 1.8).fill(c)
                    }
                    .accessibilityHidden(true)
            case .clasico:
                let c = tema.acento
                Image(systemName: "globe")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(c)
                    .frame(width: 40, height: 40)
                    .background(c.opacity(tema.colorScheme == .dark ? 0.22 : 0.14), in: RoundedRectangle(cornerRadius: 11))
                    .accessibilityHidden(true)
            }
        } else {
            switch diseno {
            case .plano: IconoSalaPlano()
            case .ticket: IconoSalaTicket()
            case .arcade: IconoSalaArcade(icono: "person.crop.circle")
            case .diario: IconoSalaDiario(icono: "person.crop.circle")
            case .terminal:
                GlifoTerminal(sistema: "person.crop.circle", tamano: 21)
                    .foregroundStyle(tema.paletaTerminal.azul)
                    .frame(width: 46, height: 46)
                    .background(tema.paletaTerminal.fondo)
                    .overlay { Rectangle().strokeBorder(tema.paletaTerminal.borde, lineWidth: 1) }
                    .accessibilityHidden(true)
            default:
                let forma = RoundedRectangle(cornerRadius: 12)
                let color = estiloPlumon ? plumon.azul : estiloHorizonte ? horizonte.acento : tema.acento
                Image(systemName: "person.crop.circle")
                    .font(.system(size: 21, weight: .medium))
                    .foregroundStyle(estiloRetro ? paleta.tinta : color)
                    .frame(width: 46, height: 46)
                    .background(estiloRetro ? (participante ? paleta.lavanda : paleta.menta) : estiloPlumon ? plumon.fondo : color.opacity(0.12), in: forma)
                    .overlay {
                        if estiloRetro { forma.strokeBorder(paleta.linea, lineWidth: 1.5) }
                        if estiloPlumon {
                            PlumonCajaForma(semilla: 1502, grosor: 2.5, radio: 12, irregularidad: 1.8).fill(color)
                        }
                    }
                    .accessibilityHidden(true)
            }
        }
    }

    @ViewBuilder
    private var menuCategoriasTerminal: some View {
        if mostrarCategoriasTerminal {
            GeometryReader { espacio in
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
                                    HStack {
                                        Text(evento.id).font(fuenteSelectorSala)
                                        Spacer()
                                        if categoria == evento.id { Image(systemName: "checkmark") }
                                    }
                                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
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
                    .scrollIndicators(.visible)
                    .scrollBounceBehavior(.basedOnSize)
                    .background { fondoSelectorSala }
                    .entradaPanelMovimiento(habilitada: diseno != .clasico)
                    .offset(x: x, y: y)
                    .accessibilityElement(children: .contain)
                    .accessibilityAddTraits(.isModal)
                    .accessibilityAction(.escape) { mostrarCategoriasTerminal = false }
                }
                .transition(movimiento.transicion(.opacity))
            }
            .animarMovimiento(.panel, valor: mostrarCategoriasTerminal)
        }
    }

    private var fuenteSelectorSala: Font {
        switch diseno {
        case .arcade: FuenteArcade.pixel(13)
        case .plano: FuentePlano.cuerpo(15)
        case .ticket: FuenteTicket.titulo(16)
        case .diario: FuenteDiario.negrita.font(15)
        default: TerminalFuente.media.font(14)
        }
    }

    private var colorSelectorSala: Color {
        let neutroTorneo = modelo.esTorneo && [.retro, .plumon, .terminal, .diario, .ticket].contains(diseno)
        if neutroTorneo {
            return switch diseno {
            case .retro: paleta.texto
            case .plumon: plumon.tinta
            case .terminal: tema.paletaTerminal.texto
            case .diario: tema.paletaDiario.texto
            case .ticket: tema.paletaTicket.texto
            default: tema.texto
            }
        }
        return switch diseno {
        case .retro: paleta.oscura ? paleta.lavanda : paleta.tinta
        case .horizonte: horizonte.cielo
        case .plumon: plumon.oscura ? plumon.amarillo : plumon.tinta
        case .terminal: tema.paletaTerminal.oro
        case .diario: tema.paletaDiario.oscura ? tema.paletaDiario.acento(.ocre) : Color(red: 0x7A / 255, green: 0x4A / 255, blue: 0)
        case .arcade: tema.paletaArcade.tinta(.cian)
        case .ticket: tema.paletaTicket.oscura ? tema.paletaTicket.tinta(.oro) : Color(red: 0x8A / 255, green: 0x4E / 255, blue: 0)
        case .plano: modelo.esTorneo ? tema.paletaPlano.cian : (tema.paletaPlano.oscura ? tema.paletaPlano.amarillo : Color(red: 0x9A / 255, green: 0x53 / 255, blue: 0))
        default: tema.texto
        }
    }

    @ViewBuilder
    private var fondoSelectorSala: some View {
        let neutroTorneo = modelo.esTorneo && [.retro, .plumon, .terminal, .diario, .ticket].contains(diseno)
        switch diseno {
        case .terminal:
            let p = tema.paletaTerminal
            Rectangle().fill(p.superficie)
                .overlay { Rectangle().strokeBorder(neutroTorneo ? tema.linea : p.oro.opacity(p.oscura ? 0.72 : 0.65), lineWidth: 1) }
        case .diario:
            let p = tema.paletaDiario
            RoundedRectangle(cornerRadius: 6).fill(neutroTorneo || p.oscura ? p.superficie : p.suave(.ocre))
                .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(neutroTorneo ? p.borde : p.acento(.ocre), lineWidth: 1.4) }
        case .arcade:
            let p = tema.paletaArcade
            Color.clear.marcoArcade(p, fondo: p.oscura ? p.superficie : p.suave(.cian),
                                    borde: p.tinta(.cian), paso: 4, doble: false,
                                    sombra: CGSize(width: 2, height: 2))
        case .ticket:
            let p = tema.paletaTicket
            Color.clear.marcoTicket(p, corte: .lateral(0.5),
                                    fondo: neutroTorneo || p.oscura ? p.superficie : p.suave(.oro),
                                    borde: neutroTorneo ? p.borde : p.tinta(.oro), radio: 10, mordida: 4)
        case .plano:
            let p = tema.paletaPlano
            let acentoPlano = modelo.esTorneo ? p.cian : p.amarillo
            Color.clear.placaPlano(p, fondo: p.oscura ? p.superficie : p.suave(acentoPlano),
                                   borde: acentoPlano, corte: 6)
        case .retro:
            if neutroTorneo {
                Color.clear.cajaRetro(paleta.papel, radio: 10, desplazamiento: 2)
            } else if paleta.oscura {
                let forma = RoundedRectangle(cornerRadius: 10, style: .continuous)
                forma.fill(paleta.papel)
                    .background { forma.fill(paleta.sombra).offset(x: 2, y: 3) }
                    .overlay { forma.strokeBorder(paleta.lavanda, lineWidth: 1.6) }
            } else {
                Color.clear.cajaRetro(paleta.lavanda, radio: 10, desplazamiento: 2)
            }
        case .horizonte:
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(horizonte.cielo.opacity(horizonte.oscura ? 0.16 : 0.12))
                .overlay { RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(horizonte.cielo.opacity(horizonte.oscura ? 0.55 : 0.45), lineWidth: 1) }
        case .plumon:
            RoundedRectangle(cornerRadius: 12)
                .fill(neutroTorneo || plumon.oscura ? plumon.fondo : plumon.amarillo.opacity(0.14))
                .marcoPlumon(color: neutroTorneo ? plumon.tinta : plumon.amarillo, semilla: 1506, grosor: 2.5, radio: 12)
        default:
            RoundedRectangle(cornerRadius: 10).fill(tema.superficie)
                .overlay { RoundedRectangle(cornerRadius: 10).strokeBorder(tema.linea, lineWidth: 1) }
        }
    }

    private func campoSala(_ etiqueta: LocalizedStringKey, valor: Binding<String>, id: String,
                           mayusculas: TextInputAutocapitalization, invalido: Bool = false) -> some View {
        let enfocado = campoActivo == id
        let bordeBase: Color = switch diseno {
        case .retro: paleta.linea
        case .horizonte: horizonte.borde
        case .plumon: plumon.trazoMedio
        case .terminal: tema.paletaTerminal.borde
        case .diario: tema.paletaDiario.borde
        case .arcade: tema.paletaArcade.borde
        case .ticket: tema.paletaTicket.borde
        case .plano: tema.paletaPlano.borde
        default: tema.linea
        }
        let acentoFoco: Color = switch diseno {
        case .retro: paleta.texto
        case .horizonte: horizonte.acento
        case .plumon: plumon.azul
        case .terminal: tema.paletaTerminal.azul
        case .diario: tema.paletaDiario.acento(.terracota)
        case .arcade: tema.paletaArcade.tinta(.naranja)
        case .ticket: tema.paletaTicket.tinta(.coral)
        case .plano: tema.paletaPlano.cian
        default: tema.acento
        }
        let fondoCampo: Color = switch diseno {
        case .retro: paleta.fondo
        case .horizonte: horizonte.superficieSolida
        case .plumon: plumon.fondo
        case .terminal: tema.paletaTerminal.fondo
        case .diario: tema.paletaDiario.superficie
        case .arcade: tema.paletaArcade.superficie
        case .ticket: tema.paletaTicket.superficie
        case .plano: tema.paletaPlano.superficie
        default: tema.superficie
        }
        let borde: Color = invalido ? .red : enfocado ? acentoFoco : bordeBase
        return VStack(alignment: .leading, spacing: 4) {
            Text(etiqueta).font(.system(size: 13))
                .foregroundStyle(invalido || enfocado ? borde : textoSecundario)
                .accessibilityHidden(true)
            TextField(etiqueta, text: valor, prompt: Text(""))
                .font(diseno == .terminal ? TerminalFuente.media.font(16) : diseno == .plano ? FuentePlano.cuerpo(16) : diseno == .diario ? FuenteDiario.negrita.font(16) : .system(size: 16))
                .foregroundStyle(estiloRetro ? paleta.texto : estiloHorizonte ? horizonte.texto : estiloPlumon ? plumon.tinta : tema.texto)
                .textFieldStyle(.plain)
                .focused($campoActivo, equals: id)
                .textInputAutocapitalization(mayusculas)
                .autocorrectionDisabled()
                .disabled(modelo.conectando)
                .padding(.horizontal, 12)
                .frame(minHeight: 48)
                .background {
                    if diseno == .plano {
                        Color.clear.placaPlano(tema.paletaPlano, fondo: fondoCampo, borde: borde, corte: 6)
                    } else if diseno == .arcade {
                        Color.clear.marcoArcade(tema.paletaArcade, fondo: fondoCampo, borde: borde, paso: 4, doble: false)
                    } else if estiloPlumon {
                        RoundedRectangle(cornerRadius: 8).fill(fondoCampo)
                            .marcoPlumon(color: borde, semilla: semillaPlumonEstable(id, salto: 7), grosor: 2.2, radio: 8)
                    } else if diseno == .diario {
                        RoundedRectangle(cornerRadius: 6).fill(fondoCampo)
                            .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(borde, lineWidth: enfocado ? 2 : 1.5) }
                    } else {
                        let forma = RoundedRectangle(cornerRadius: diseno == .terminal ? 0 : 8)
                        forma.fill(fondoCampo)
                            .overlay { forma.strokeBorder(borde, lineWidth: enfocado ? 2 : (estiloRetro ? 1.5 : 1)) }
                    }
                }
                .accessibilityIdentifier(id)
        }
    }

    private func categoriaVisible(_ sala: SalaOnline) -> Text {
        if let categoria = sala.categoria { return Text(verbatim: categoria) }
        if let provisional = sala.categoriaProvisional { return Text("\(provisional) (por confirmar)") }
        return Text("Categoría pendiente de confirmar")
    }

    @ViewBuilder
    private func chipCategoriaSala(_ sala: SalaOnline) -> some View {
        let etiqueta = HStack(spacing: 5) {
            Image(systemName: "cube.transparent")
                .font(.system(size: 13, weight: .semibold))
                .accessibilityHidden(true)
            categoriaVisible(sala)
                .font(diseno == .arcade ? FuenteArcade.pixel(11) : diseno == .plano ? FuentePlano.titulo(13) : diseno == .ticket ? FuenteTicket.titulo(13) : diseno == .diario ? FuenteDiario.negrita.font(13) : .system(size: 13, weight: .bold))
                .textCase(diseno == .arcade || diseno == .plano ? .uppercase : nil)
        }
        switch diseno {
        case .plano:
            let p = tema.paletaPlano
            etiqueta.foregroundStyle(p.cian)
                .padding(.horizontal, 10).padding(.vertical, 5)
                .placaPlano(p, fondo: p.suave(p.cian), borde: p.cian, corte: 5)
        case .ticket:
            let p = tema.paletaTicket
            etiqueta.foregroundStyle(p.tinta(.indigo))
                .padding(.horizontal, 10).padding(.vertical, 5)
                .marcoTicket(p, corte: .esquinas, fondo: p.suave(.indigo), borde: p.tinta(.indigo), radio: 6, mordida: 2.5)
        case .arcade:
            let p = tema.paletaArcade
            etiqueta.foregroundStyle(p.tinta(.cian))
                .padding(.horizontal, 10).padding(.vertical, 6)
                .marcoArcade(p, fondo: p.suave(.cian), borde: p.tinta(.cian), paso: 3, doble: false)
        case .diario:
            let p = tema.paletaDiario
            etiqueta.foregroundStyle(p.acento(.cobalto))
                .padding(.horizontal, 10).padding(.vertical, 5)
                .background(p.suave(.cobalto), in: RoundedRectangle(cornerRadius: 4))
                .overlay { RoundedRectangle(cornerRadius: 4).strokeBorder(p.acento(.cobalto), lineWidth: 1.2) }
        case .terminal:
            let p = tema.paletaTerminal
            etiqueta.foregroundStyle(p.azul)
                .padding(.horizontal, 10).padding(.vertical, 5)
                .background(p.fondo)
                .overlay { Rectangle().strokeBorder(p.azul, lineWidth: 1) }
        case .retro:
            etiqueta.foregroundStyle(paleta.tinta)
                .padding(.horizontal, 10).padding(.vertical, 5)
                .background(paleta.lavanda, in: RoundedRectangle(cornerRadius: 8))
                .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(paleta.tinta, lineWidth: 1.4) }
        case .horizonte:
            etiqueta.foregroundStyle(horizonte.cielo)
                .padding(.horizontal, 10).padding(.vertical, 5)
                .background(horizonte.cielo.opacity(horizonte.oscura ? 0.18 : 0.12), in: RoundedRectangle(cornerRadius: 8))
                .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(horizonte.cielo.opacity(0.45), lineWidth: 1) }
        case .plumon:
            etiqueta.foregroundStyle(plumon.azul)
                .padding(.horizontal, 10).padding(.vertical, 5)
                .marcoPlumon(color: plumon.azul, semilla: 1511, grosor: 2, radio: 9)
        case .clasico:
            let c = PaletaSalaClasica(tema: tema)
            etiqueta.foregroundStyle(c.tintaAcento)
                .padding(.horizontal, 10).padding(.vertical, 5)
                .background(c.campo, in: Capsule())
        }
    }

    @ViewBuilder
    private func chipCompartirSala(_ codigo: String) -> some View {
        let contenido = HStack(spacing: 6) {
            Image(systemName: "square.and.arrow.up")
                .font(.system(size: 13, weight: .semibold))
            Text("Compartir")
                .font(diseno == .arcade ? FuenteArcade.pixel(11) : diseno == .plano ? FuentePlano.titulo(13) : diseno == .ticket ? FuenteTicket.titulo(14) : diseno == .diario ? FuenteDiario.negrita.font(13) : diseno == .terminal ? TerminalFuente.seminegrita.font(13) : .system(size: 13, weight: .semibold))
                .textCase(diseno == .arcade || diseno == .plano || diseno == .ticket ? .uppercase : nil)
        }
        ShareLink(item: invitacionSala(codigo: codigo)) {
            switch diseno {
            case .plano:
                let p = tema.paletaPlano
                contenido.foregroundStyle(p.esmeralda)
                    .padding(.horizontal, 12).frame(minHeight: 38)
                    .placaPlano(p, fondo: p.oscura ? p.superficie : p.suave(p.esmeralda), borde: p.esmeralda, corte: 5)
            case .ticket:
                let p = tema.paletaTicket
                contenido.foregroundStyle(p.tinta(.teal))
                    .padding(.horizontal, 12).frame(minHeight: 38)
                    .marcoTicket(p, corte: .lateral(0.5), fondo: p.oscura ? p.superficie : p.suave(.teal), borde: p.tinta(.teal), radio: 7, mordida: 3)
            case .arcade:
                let p = tema.paletaArcade
                contenido.foregroundStyle(p.tinta(.verde))
                    .padding(.horizontal, 11).frame(minHeight: 38)
                    .marcoArcade(p, fondo: p.oscura ? p.superficie : p.suave(.verde), borde: p.tinta(.verde), paso: 3, doble: false)
            case .diario:
                let p = tema.paletaDiario
                contenido.foregroundStyle(p.acento(.esmeralda))
                    .padding(.horizontal, 12).frame(minHeight: 38)
                    .background(p.oscura ? p.superficie : p.suave(.esmeralda), in: RoundedRectangle(cornerRadius: 6))
                    .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(p.acento(.esmeralda), lineWidth: 1.4) }
            case .terminal:
                let p = tema.paletaTerminal
                contenido.foregroundStyle(p.verde)
                    .padding(.horizontal, 12).frame(minHeight: 38)
                    .background(p.fondo)
                    .overlay { Rectangle().strokeBorder(p.verde.opacity(p.oscura ? 0.72 : 0.65), lineWidth: 1) }
            case .retro:
                contenido.foregroundStyle(paleta.tinta)
                    .padding(.horizontal, 12).frame(minHeight: 38)
                    .cajaRetro(paleta.menta, radio: 9, desplazamiento: 2, grosor: 1.4)
            case .horizonte:
                contenido.foregroundStyle(horizonte.lavanda)
                    .padding(.horizontal, 12).frame(minHeight: 38)
                    .background(horizonte.lavanda.opacity(horizonte.oscura ? 0.16 : 0.12), in: RoundedRectangle(cornerRadius: 9))
                    .overlay { RoundedRectangle(cornerRadius: 9).strokeBorder(horizonte.lavanda.opacity(0.55), lineWidth: 1) }
            case .plumon:
                contenido.foregroundStyle(plumon.verde)
                    .padding(.horizontal, 12).frame(minHeight: 38)
                    .background(plumon.verde.opacity(plumon.oscura ? 0.12 : 0.08), in: RoundedRectangle(cornerRadius: 10))
                    .marcoPlumon(color: plumon.verde, semilla: 1512, grosor: 2.2, radio: 10)
            case .clasico:
                contenido
            }
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var chipEstadoConexionSala: some View {
        let texto = modelo.desconectada ? "Desconectado" : modelo.conectando ? "Conectando" : "Conectado"
        let colorEstado: Color = {
            if modelo.desconectada {
                return diseno == .terminal ? tema.paletaTerminal.rojo : diseno == .diario ? tema.paletaDiario.acento(.bermellon) : diseno == .arcade ? tema.paletaArcade.tinta(.rojo) : diseno == .ticket ? tema.paletaTicket.tinta(.coral) : diseno == .plano ? tema.paletaPlano.coral : estiloPlumon ? plumon.rojo : estiloHorizonte ? horizonte.peligro : estiloRetro ? (paleta.oscura ? paleta.coral : Color(red: 0xC2 / 255, green: 0x34 / 255, blue: 0x26 / 255)) : PaletaSalaClasica(tema: tema).peligro
            }
            if modelo.conectando {
                let oscura = tema.colorScheme == .dark
                return diseno == .terminal ? tema.paletaTerminal.oro : diseno == .diario ? tema.paletaDiario.acento(.ocre) : diseno == .arcade ? tema.paletaArcade.tinta(.amarillo) : diseno == .ticket ? tema.paletaTicket.tinta(.oro) : diseno == .plano ? tema.paletaPlano.amarillo : estiloPlumon ? plumon.amarilloTexto : estiloHorizonte ? horizonte.advertencia : (diseno == .clasico ? (oscura ? Color(red: 1, green: 0.72, blue: 0.30) : Color(red: 0.72, green: 0.40, blue: 0)) : Color.orange)
            }
            let oscura = tema.colorScheme == .dark
            return diseno == .terminal ? tema.paletaTerminal.verde : diseno == .diario ? tema.paletaDiario.acento(.esmeralda) : diseno == .arcade ? tema.paletaArcade.tinta(.verde) : diseno == .ticket ? tema.paletaTicket.tinta(.teal) : diseno == .plano ? tema.paletaPlano.esmeralda : estiloPlumon ? plumon.verde : estiloHorizonte ? horizonte.positivo : estiloRetro ? (paleta.oscura ? paleta.menta : Color(red: 0x16 / 255, green: 0x79 / 255, blue: 0x4B / 255)) : (oscura ? Color(red: 0.42, green: 0.85, blue: 0.58) : Color(red: 0.08, green: 0.49, blue: 0.28))
        }()
        let fila = HStack(spacing: 7) {
            Circle().fill(colorEstado).frame(width: 8, height: 8)
            Text(LocalizedStringKey(texto))
                .font(diseno == .arcade ? FuenteArcade.pixel(11) : diseno == .plano ? FuentePlano.titulo(13) : diseno == .ticket ? FuenteTicket.titulo(13) : diseno == .diario ? FuenteDiario.negrita.font(13) : diseno == .terminal ? TerminalFuente.seminegrita.font(12) : .subheadline.weight(.semibold))
                .textCase(diseno == .arcade || diseno == .plano ? .uppercase : nil)
                .foregroundStyle(colorEstado)
                .sustituirContenido(alCambiar: texto)
        }
        switch diseno {
        case .plano:
            let p = tema.paletaPlano
            fila.padding(.horizontal, 12).padding(.vertical, 6)
                .placaPlano(p, fondo: p.suave(colorEstado), borde: colorEstado, corte: 5)
        case .ticket:
            let p = tema.paletaTicket
            fila.padding(.horizontal, 12).padding(.vertical, 6)
                .marcoTicket(p, corte: .esquinas, fondo: colorEstado.opacity(p.oscura ? 0.16 : 0.10), borde: colorEstado, radio: 7, mordida: 2.5)
        case .arcade:
            let p = tema.paletaArcade
            fila.padding(.horizontal, 12).padding(.vertical, 7)
                .marcoArcade(p, fondo: colorEstado.opacity(p.oscura ? 0.18 : 0.12), borde: colorEstado, paso: 3, doble: false)
        case .diario:
            fila.padding(.horizontal, 12).padding(.vertical, 6)
                .background(colorEstado.opacity(tema.colorScheme == .dark ? 0.16 : 0.10), in: RoundedRectangle(cornerRadius: 5))
                .overlay { RoundedRectangle(cornerRadius: 5).strokeBorder(colorEstado, lineWidth: 1.2) }
        case .terminal:
            fila.padding(.horizontal, 11).padding(.vertical, 6)
                .background(tema.paletaTerminal.superficie)
                .overlay { Rectangle().strokeBorder(colorEstado, lineWidth: 1) }
        case .retro:
            if paleta.oscura {
                let fondoRetro: Color = modelo.desconectada ? paleta.coral : modelo.conectando ? paleta.amarillo : paleta.menta
                let puntoRetro: Color = modelo.desconectada
                    ? Color(red: 0xA6 / 255, green: 0x26 / 255, blue: 0x19 / 255)
                    : modelo.conectando
                        ? Color(red: 0x9A / 255, green: 0x4D / 255, blue: 0x00 / 255)
                        : Color(red: 0x16 / 255, green: 0x79 / 255, blue: 0x4B / 255)
                HStack(spacing: 7) {
                    Circle().fill(puntoRetro).frame(width: 8, height: 8)
                    Text(LocalizedStringKey(texto))
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(paleta.tinta)
                        .sustituirContenido(alCambiar: texto)
                }
                .padding(.horizontal, 12).padding(.vertical, 6)
                .background(fondoRetro, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .strokeBorder(paleta.tinta.opacity(0.28), lineWidth: 1)
                        .allowsHitTesting(false)
                }
            } else {
                fila.padding(.horizontal, 12).padding(.vertical, 6)
                    .background(paleta.papel, in: RoundedRectangle(cornerRadius: 9))
                    .overlay { RoundedRectangle(cornerRadius: 9).strokeBorder(paleta.linea, lineWidth: 1.4) }
            }
        case .horizonte:
            fila.padding(.horizontal, 12).padding(.vertical, 6)
                .background(horizonte.superficie, in: Capsule())
                .overlay { Capsule().strokeBorder(colorEstado.opacity(0.45), lineWidth: 1) }
        case .plumon:
            fila.padding(.horizontal, 12).padding(.vertical, 6)
                .marcoPlumon(color: colorEstado, semilla: 1515, grosor: 2, radio: 10)
        case .clasico:
            fila.padding(.horizontal, 12).padding(.vertical, 6)
                .background(colorEstado.opacity(tema.colorScheme == .dark ? 0.18 : 0.12), in: Capsule())
        }
    }

    @ViewBuilder
    private var bannerEsperandoAnfitrion: some View {
        let mensaje: LocalizedStringKey = modelo.relevoPendiente
            ? "Esperando al anfitrión o su relevo"
            : "Esperando al anfitrión"
        let acentoEspera: Color = switch diseno {
        case .retro: paleta.amarillo
        case .horizonte: horizonte.dorado
        case .plumon: plumon.amarillo
        case .terminal: tema.paletaTerminal.oro
        case .diario: tema.paletaDiario.acento(.ocre)
        case .arcade: tema.paletaArcade.tinta(.amarillo)
        case .ticket: tema.paletaTicket.tinta(.oro)
        case .plano: tema.paletaPlano.amarillo
        case .clasico: PaletaSalaClasica(tema: tema).tintaAcento
        }
        let contenido = HStack(spacing: 10) {
            ProgressView().controlSize(.small).tint(acentoEspera)
            Text(mensaje)
                .font(diseno == .arcade ? FuenteArcade.pixel(12) : diseno == .diario ? FuenteDiario.negrita.font(14) : diseno == .terminal ? TerminalFuente.media.font(13) : .subheadline.weight(.semibold))
                .foregroundStyle(textoSecundario)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityIdentifier("salas-esperando-anfitrion")

        switch diseno {
        case .clasico:
            contenido.padding(14).superficieSalaClasica(tema, radio: 14)
        case .retro:
            let forma = RoundedRectangle(cornerRadius: 12, style: .continuous)
            if paleta.oscura {
                HStack(spacing: 12) {
                    ProgressView().controlSize(.small).tint(paleta.tinta)
                        .frame(width: 28, height: 28)
                        .background(paleta.amarillo, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                    Text(mensaje)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(paleta.texto)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier("salas-esperando-anfitrion")
                .padding(14)
                .background(paleta.papel, in: forma)
                .background { forma.fill(paleta.sombra).offset(x: 2, y: 3) }
                .overlay { forma.strokeBorder(paleta.linea, lineWidth: 1.6) }
            } else {
                contenido.padding(14)
                    .background(Color(red: 0xFF / 255, green: 0xF4 / 255, blue: 0xCC / 255), in: forma)
                    .background { forma.fill(paleta.sombra).offset(x: 2, y: 3) }
                    .overlay { forma.strokeBorder(paleta.linea, lineWidth: 1.6) }
            }
        case .horizonte:
            contenido.padding(14)
                .background(horizonte.superficie, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay { RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(acentoEspera.opacity(0.55), lineWidth: 1) }
        case .plumon:
            contenido.padding(14)
                .background(plumon.oscura ? plumon.fondo : plumon.amarillo.opacity(0.10), in: RoundedRectangle(cornerRadius: 14))
                .marcoPlumon(color: acentoEspera, semilla: 1538, grosor: 2.2, radio: 14)
        case .terminal:
            contenido.padding(14)
                .background(tema.paletaTerminal.superficie)
                .overlay { Rectangle().strokeBorder(acentoEspera.opacity(0.68), lineWidth: 1) }
        case .diario:
            let p = tema.paletaDiario
            contenido.padding(14)
                .background(p.oscura ? p.superficie : p.suave(.ocre), in: RoundedRectangle(cornerRadius: 8))
                .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(acentoEspera, lineWidth: 1.4) }
        case .arcade:
            let p = tema.paletaArcade
            contenido.padding(14)
                .marcoArcade(p, fondo: p.oscura ? p.superficie : p.suave(.amarillo), borde: acentoEspera, paso: 4, doble: false)
        case .ticket:
            let p = tema.paletaTicket
            contenido.padding(14)
                .marcoTicket(p, corte: .lateral(0.5), fondo: p.oscura ? p.superficie : p.suave(.oro), borde: acentoEspera, radio: 12, mordida: 4)
        case .plano:
            let p = tema.paletaPlano
            contenido.padding(14)
                .placaPlano(p, fondo: p.oscura ? p.superficie : Color(red: 0xFE / 255, green: 0xF6 / 255, blue: 0xDF / 255), borde: acentoEspera, corte: 6)
        }
    }

    private func salaView(_ sala: SalaOnline) -> some View {
        VStack(alignment: .leading, spacing: [.plano, .ticket, .arcade, .diario, .terminal, .plumon].contains(diseno) ? 12 : 16) {
            if diseno.arteTorneoOnline && modelo.esTorneo {
                PanelTorneoOnline("Código de torneo", icono: "number", diseno: diseno) {
                    let layout = tipoDinamico.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10)) : AnyLayout(HStackLayout(spacing: 10))
                    layout {
                        SelloTorneo(color: arte.amarillo, codigoGrande: true) {
                            Text(sala.codigo)
                                .textSelection(.enabled)
                                .accessibilityIdentifier("salas-codigo")
                        }
                        if !tipoDinamico.isAccessibilitySize { Spacer(minLength: 0) }
                        ShareLink(item: invitacionSala(codigo: sala.codigo)) {
                            Label("Compartir", systemImage: "square.and.arrow.up")
                        }
                        .buttonStyle(BotonAccionTematicoTorneo(diseno: diseno, color: arte.menta))
                    }
                    let colorCatTorneo: Color = switch diseno {
                    case .horizonte: horizonte.oscura ? Color(red: 0x15/255, green: 0x2E/255, blue: 0x52/255) : Color(red: 0xC8/255, green: 0xE3/255, blue: 0xFF/255)
                    case .diario, .ticket: arte.lavanda
                    default: arte.lima
                    }
                    DatoTematicoTorneo(titulo: "Categoría", icono: "cube.transparent", color: colorCatTorneo) {
                        categoriaVisible(sala)
                    }
                }
            } else if modelo.esTorneo {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Código de torneo").font(.subheadline.bold())
                    HStack(spacing: 8) {
                        Text(sala.codigo)
                            .font(.system(size: 26, weight: .bold, design: .monospaced))
                            .tracking(1.4)
                            .textSelection(.enabled)
                            .accessibilityIdentifier("salas-codigo")
                        Spacer(minLength: 0)
                        ShareLink(item: invitacionSala(codigo: sala.codigo)) {
                            Text("Compartir")
                                .font(.system(size: 14, weight: .semibold))
                                .padding(.horizontal, 12)
                                .frame(minHeight: 44)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .tarjetaSala(diseno: diseno, semilla: 1521, acento: nil)

                HStack(spacing: 10) {
                    Image(systemName: "cube.transparent").font(.system(size: 22))
                        .accessibilityHidden(true)
                    categoriaVisible(sala).font(.system(size: 16, weight: .semibold))
                }
                .tarjetaSala(diseno: diseno, semilla: 1525, acento: nil)
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .center, spacing: 8) {
                        Text("Código de sala")
                            .font(diseno == .arcade ? FuenteArcade.pixel(12) : diseno == .diario ? FuenteDiario.negrita.font(14) : diseno == .terminal ? TerminalFuente.seminegrita.font(13) : .subheadline.weight(.bold))
                            .foregroundStyle(textoSecundario)
                        Spacer(minLength: 8)
                        chipCategoriaSala(sala)
                    }
                    HStack(alignment: .center, spacing: 10) {
                        Text(sala.codigo)
                            .font(.system(size: 26, weight: .bold, design: .monospaced))
                            .tracking(1.4)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                            .textSelection(.enabled)
                            .accessibilityIdentifier("salas-codigo")
                        Spacer(minLength: 4)
                        chipCompartirSala(sala.codigo)
                    }
                }
                .tarjetaSala(diseno: diseno, semilla: 1521, acento: nil)
            }

            VStack(alignment: .leading, spacing: 10) {
                if diseno.arteTorneoOnline && modelo.esTorneo {
                    SelloTorneo(color: arte.menta, cabecera: true) {
                        HStack {
                            Label("Participantes", systemImage: "person.2")
                            Spacer(minLength: 0)
                        }
                        .font(diseno.tituloPanelTorneo)
                    }
                    if diseno == .ticket && arte.oscura {
                        Path { p in
                            p.move(to: .zero)
                            p.addLine(to: CGPoint(x: 1000, y: 0))
                        }
                        .stroke(Color(red: 0x4D/255, green: 0x45/255, blue: 0x68/255).opacity(0.85),
                                style: StrokeStyle(lineWidth: 1, lineCap: .round, dash: [5, 4]))
                        .frame(height: 1)
                        .clipped()
                    }
                } else {
                    HStack(spacing: 8) {
                        Text(modelo.esTorneo ? "Participantes" : "Jugadores").font(fuenteTituloSala)
                        if !modelo.esTorneo {
                            let colorConteo: Color = switch diseno {
                            case .retro: paleta.tinta
                            case .horizonte: horizonte.cielo
                            case .plumon: plumon.azul
                            case .terminal: tema.paletaTerminal.azul
                            case .diario: tema.paletaDiario.acento(.cobalto)
                            case .arcade: tema.paletaArcade.tinta(.cian)
                            case .ticket: tema.paletaTicket.tinta(.indigo)
                            case .plano: tema.paletaPlano.cian
                            case .clasico: tema.acento
                            }
                            let fondoConteo: Color = switch diseno {
                            case .retro: paleta.lavanda
                            case .horizonte: horizonte.cielo.opacity(horizonte.oscura ? 0.18 : 0.12)
                            case .plumon: plumon.fondo
                            case .terminal: tema.paletaTerminal.fondo
                            case .diario: tema.paletaDiario.oscura ? tema.paletaDiario.superficie : tema.paletaDiario.suave(.cobalto)
                            case .arcade: tema.paletaArcade.oscura ? tema.paletaArcade.superficie : tema.paletaArcade.suave(.cian)
                            case .ticket: tema.paletaTicket.oscura ? tema.paletaTicket.superficie : tema.paletaTicket.suave(.indigo)
                            case .plano: tema.paletaPlano.oscura ? tema.paletaPlano.superficie : tema.paletaPlano.suave(tema.paletaPlano.cian)
                            case .clasico: tema.acento.opacity(0.14)
                            }
                            Text("\(sala.participantes.count)")
                                .font(diseno == .arcade ? FuenteArcade.pixel(11) : .caption.weight(.bold))
                                .foregroundStyle(colorConteo)
                                .padding(.horizontal, 8).padding(.vertical, 2)
                                .background(fondoConteo, in: RoundedRectangle(cornerRadius: diseno == .terminal || diseno == .arcade ? 0 : 8))
                                .overlay {
                                    if diseno != .clasico && diseno != .horizonte {
                                        RoundedRectangle(cornerRadius: diseno == .terminal || diseno == .arcade ? 0 : 8)
                                            .strokeBorder(estiloRetro ? (paleta.oscura ? paleta.tinta.opacity(0.28) : paleta.linea) : colorConteo, lineWidth: diseno == .plumon ? 1.5 : 1.0)
                                    }
                                }
                        }
                    }
                }
                let ordenados = modelo.esTorneo
                    ? sala.participantes.sorted { ($0.rol == .anfitrion ? 0 : 1) < ($1.rol == .anfitrion ? 0 : 1) }
                    : sala.participantes
                ForEach(Array(ordenados.enumerated()), id: \.element.id) { idx, participante in
                    if !modelo.esTorneo && idx > 0 {
                        Divider().overlay(estiloRetro ? paleta.linea.opacity(0.35) : estiloHorizonte ? horizonte.separador : estiloPlumon ? plumon.trazoSuave : tema.linea.opacity(0.5))
                    }
                    HStack(spacing: 12) {
                        if diseno.arteTorneoOnline && modelo.esTorneo {
                            SelloTorneo(color: participante.rol == .anfitrion ? arte.amarillo : arte.lavanda) {
                                Image(systemName: "person.crop.circle")
                            }
                            .accessibilityHidden(true)
                        } else {
                            avatarSala(participante: true, esAnfitrion: participante.rol == .anfitrion)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(modelo.nombreVisible(participante.nombre, id: participante.id))
                                .font(.system(size: 16, weight: .semibold))
                                .lineLimit(1)
                                .truncationMode(.middle)
                            Text(participante.rol == .anfitrion ? "Anfitrión" : "Invitado")
                                .font(.caption)
                                .foregroundStyle(textoSecundario)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        if modelo.esTorneo { rolTorneo(participante) }
                    }
                    .transition(estiloRetro ? movimiento.transicion(RespuestaMovimiento.elemento) : .opacity)
                }
            }
            .animarMovimiento(.estructura, valor: sala.participantes.map(\.id), habilitado: diseno != .clasico)
            .modifier(TarjetaParticipantesTorneo(diseno: diseno, torneo: modelo.esTorneo))
            .accessibilityIdentifier("salas-participantes")

            if modelo.esTorneo && sala.esAnfitrion {
                ConfigurarTorneoOnlineView(inscritos: sala.competidores.count, formato: $modelo.formatoTorneo, diseno: diseno)
                    .disabled(modelo.iniciandoRonda)
            }
            if diseno.arteTorneoOnline && modelo.esTorneo {
                PanelTorneoOnline(diseno: diseno) { accionesSala(sala) }
            } else {
                accionesSala(sala)
            }
        }
    }

    @ViewBuilder
    private func accionesSala(_ sala: SalaOnline) -> some View {
        if diseno.arteTorneoOnline && modelo.esTorneo {
            SelloTorneo(color: modelo.desconectada ? arte.coral : arte.menta) {
                Label(modelo.desconectada ? "Desconectado" : modelo.conectando ? "Conectando" : "Conectado",
                      systemImage: "wifi")
            }
        } else if modelo.esTorneo {
            Text(modelo.desconectada ? "Desconectado" : modelo.conectando ? "Conectando" : "Conectado")
                .font(.subheadline)
                .foregroundStyle(textoSecundario)
        } else {
            chipEstadoConexionSala
        }
        if modelo.desconectada {
            accion("Reconectar", id: "salas-reconectar", destacado: true, deshabilitado: modelo.conectando) {
                Task { await modelo.reconectar() }
            }
        }
        if modelo.esTorneo && sala.esAnfitrion {
            filaAccionesTorneo {
                accion("Iniciar torneo", id: "salas-empezar-ronda", destacado: true,
                       deshabilitado: !modelo.puedeIniciarPrimeraRonda, icono: "play.fill") {
                    confirmarInicioTorneo = true
                }
            } segunda: {
                CederAnfitrionSalaView(modelo: modelo, diseno: diseno, anchoCompleto: true)
            }
            filaAccionesTorneo {
                CerrarSalaControl(modelo: modelo, diseno: diseno, mostrarError: false)
            } segunda: {
                accion("Salir de la sala", id: "salas-salir", destacado: false) {
                    salirAlFormulario = true
                    confirmarSalidaTerminal = true
                }
            }
            if let error = modelo.errorCierreSala {
                Text(error).font(.footnote).foregroundStyle(paleta.coral)
            }
        } else {
            if sala.esAnfitrion {
                accion("Empezar ronda", id: "salas-empezar-ronda", destacado: true,
                       deshabilitado: !modelo.puedeIniciarPrimeraRonda) {
                    Task { await modelo.iniciarRonda() }
                }
                if modelo.iniciandoRonda {
                    ProgressView("Preparando scramble…").frame(maxWidth: .infinity)
                }
            } else if !modelo.esTorneo {
                bannerEsperandoAnfitrion
            } else {
                Text("Esperando al anfitrión")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(textoSecundario)
                    .frame(maxWidth: .infinity)
                    .accessibilityIdentifier("salas-esperando-anfitrion")
            }
            CederAnfitrionSalaView(modelo: modelo, diseno: diseno, neutroAmigos: !modelo.esTorneo)
            CerrarSalaControl(modelo: modelo, diseno: diseno, neutroAmigos: !modelo.esTorneo)
            accion("Salir de la sala", id: "salas-salir", destacado: false) {
                salirAlFormulario = true
                confirmarSalidaTerminal = true
            }
        }
    }

    @ViewBuilder
    private func botonVolverSalaGuardada(titulo: LocalizedStringKey, deshabilitado: Bool, anchoCompleto: Bool,
                                         codigoLegible: String? = nil, accion: @escaping () -> Void) -> some View {
        let oscuro = tema.colorScheme == .dark
        let boton = Button(action: accion) {
            switch diseno {
            case .clasico:
                let fondo = tema.estilo(.progreso).acento
                let tinta: Color = fondo.textoContraste
                Text(titulo)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(tinta)
                    .frame(maxWidth: anchoCompleto ? .infinity : nil, minHeight: 44)
                    .padding(.horizontal, 20)
                    .background(fondo, in: Capsule())
            case .retro:
                let forma = RoundedRectangle(cornerRadius: 12, style: .continuous)
                Text(titulo)
                    .font(.system(.subheadline, design: .monospaced, weight: .bold))
                    .foregroundStyle(paleta.tinta)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(paleta.naranja, in: forma)
                    .background { forma.fill(paleta.sombra).offset(x: 3, y: 4) }
                    .overlay { forma.strokeBorder(paleta.linea, lineWidth: 1.6) }
            case .horizonte:
                Text(titulo)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(horizonte.oscura ? Color(red: 0x0D / 255, green: 0x12 / 255, blue: 0x2E / 255) : Color(red: 0xFF / 255, green: 0xFB / 255, blue: 0xF7 / 255))
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(horizonte.positivo, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            case .plumon:
                let naranja = plumon.oscura ? Color(red: 0xFB / 255, green: 0x92 / 255, blue: 0x3C / 255) : Color(red: 0xEA / 255, green: 0x58 / 255, blue: 0x0C / 255)
                Text(titulo)
                    .font(PlumonTipografia.titulo(.subheadline, peso: .bold))
                    .foregroundStyle(naranja)
                    .frame(maxWidth: .infinity, minHeight: 46)
                    .background(naranja.opacity(plumon.oscura ? 0.14 : 0.10), in: RoundedRectangle(cornerRadius: 12))
                    .marcoPlumon(color: naranja, semilla: 1523, grosor: 2.6, radio: 12)
            case .terminal:
                let p = tema.paletaTerminal
                Text(titulo)
                    .font(TerminalFuente.seminegrita.font(14))
                    .foregroundStyle(p.oscura ? p.superficie : .white)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(p.purpura)
                    .overlay { Rectangle().strokeBorder(tema.linea).allowsHitTesting(false) }
            case .diario:
                let p = tema.paletaDiario
                Text(titulo)
                    .font(FuenteDiario.negrita.font(15))
                    .foregroundStyle(p.sobre(.esmeralda))
                    .frame(maxWidth: .infinity, minHeight: 46)
                    .background(p.acento(.esmeralda), in: RoundedRectangle(cornerRadius: 6))
                    .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(p.borde, lineWidth: 1.5).allowsHitTesting(false) }
            case .arcade:
                let p = tema.paletaArcade
                Group {
                    if let codigoLegible {
                        textoConCodigoArcade(String(localized: "Volver a la sala \(codigoLegible)"),
                                             codigo: codigoLegible, pixelSize: 12, monoSize: 15)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                            .padding(.horizontal, 8)
                    } else {
                        Text(titulo).font(FuenteArcade.pixel(14))
                    }
                }
                .foregroundStyle(p.oscura ? p.textoSobreClaro : .white)
                .frame(maxWidth: .infinity, minHeight: 42)
                .marcoArcade(p, fondo: p.tinta(.magenta), borde: p.sombra, paso: 3, doble: false, sombra: CGSize(width: 2, height: 3))
            case .ticket:
                let p = tema.paletaTicket
                Text(titulo)
                    .font(FuenteTicket.titulo(15)).tracking(0.6).textCase(.uppercase)
                    .foregroundStyle(p.oscura ? Color(red: 0x12 / 255, green: 0x1A / 255, blue: 0x2B / 255) : .white)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .marcoTicket(p, corte: .esquinas, fondo: p.tinta(.violeta), borde: p.borde)
            case .plano:
                let p = tema.paletaPlano
                Text(titulo)
                    .font(FuentePlano.titulo(14)).textCase(.uppercase).tracking(0.8)
                    .foregroundStyle(p.oscura ? Color(red: 0x0B / 255, green: 0x22 / 255, blue: 0x52 / 255) : .white)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .placaPlano(p, fondo: p.lila, borde: p.borde, corte: 8)
            }
        }
        .buttonStyle(.plain)
        .opacity(deshabilitado ? 0.45 : 1)
        .disabled(deshabilitado)
        boton
    }

    @ViewBuilder
    private func botonUnirseEntrada(titulo: LocalizedStringKey, deshabilitado: Bool, accion: @escaping () -> Void) -> some View {
        let base = Button(action: accion) {
            Group {
                switch diseno {
                case .retro:
                    let forma = RoundedRectangle(cornerRadius: 12, style: .continuous)
                    let textoColor = paleta.oscura ? paleta.menta : paleta.tinta
                    Text(titulo)
                        .font(.system(.subheadline, design: .monospaced, weight: .bold))
                        .foregroundStyle(textoColor)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(paleta.oscura ? paleta.papel : paleta.menta, in: forma)
                        .background { forma.fill(paleta.sombra).offset(x: 3, y: 4) }
                        .overlay { forma.strokeBorder(paleta.oscura ? paleta.menta : paleta.linea, lineWidth: 1.6) }
                case .horizonte:
                    let forma = RoundedRectangle(cornerRadius: 9, style: .continuous)
                    Text(titulo)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(horizonte.lavanda)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(horizonte.lavanda.opacity(horizonte.oscura ? 0.18 : 0.12), in: forma)
                        .overlay { forma.strokeBorder(horizonte.lavanda.opacity(horizonte.oscura ? 0.55 : 0.50), lineWidth: 1) }
                case .plumon:
                    Text(titulo)
                        .font(PlumonTipografia.titulo(.subheadline, peso: .bold))
                        .foregroundStyle(plumon.verde)
                        .frame(maxWidth: .infinity, minHeight: 46)
                        .background(plumon.verde.opacity(plumon.oscura ? 0.12 : 0.08), in: RoundedRectangle(cornerRadius: 12))
                        .marcoPlumon(color: plumon.verde, semilla: 1519, grosor: 2.5, radio: 12)
                case .terminal:
                    let p = tema.paletaTerminal
                    Text(titulo)
                        .font(TerminalFuente.seminegrita.font(14))
                        .foregroundStyle(p.verde)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(p.superficie)
                        .overlay { Rectangle().strokeBorder(p.verde.opacity(p.oscura ? 0.72 : 0.65), lineWidth: 1) }
                case .diario:
                    let p = tema.paletaDiario
                    Text(titulo)
                        .font(FuenteDiario.negrita.font(15))
                        .foregroundStyle(p.acento(.cobalto))
                        .frame(maxWidth: .infinity, minHeight: 46)
                        .background(p.oscura ? p.superficie : p.suave(.cobalto), in: RoundedRectangle(cornerRadius: 6))
                        .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(p.acento(.cobalto), lineWidth: 1.5) }
                case .arcade:
                    let p = tema.paletaArcade
                    Text(titulo)
                        .font(FuenteArcade.pixel(14))
                        .foregroundStyle(p.tinta(.verde))
                        .frame(maxWidth: .infinity, minHeight: 42)
                        .marcoArcade(p, fondo: p.oscura ? p.superficie : p.suave(.verde),
                                     borde: p.tinta(.verde), paso: 3, doble: false, sombra: CGSize(width: 2, height: 3))
                case .ticket:
                    let p = tema.paletaTicket
                    Text(titulo)
                        .font(FuenteTicket.titulo(15)).tracking(0.6).textCase(.uppercase)
                        .foregroundStyle(p.tinta(.teal))
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .marcoTicket(p, corte: .esquinas, fondo: p.oscura ? p.superficie : p.suave(.teal), borde: p.tinta(.teal))
                case .plano:
                    let p = tema.paletaPlano
                    Text(titulo)
                        .font(FuentePlano.titulo(14)).textCase(.uppercase).tracking(0.8)
                        .foregroundStyle(p.esmeralda)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .placaPlano(p, fondo: p.oscura ? p.superficie : p.suave(p.esmeralda), borde: p.esmeralda, corte: 8)
                case .clasico:
                    Text(titulo)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .opacity(deshabilitado ? 0.45 : 1)
        .disabled(deshabilitado)
        base
    }

    private func textoConCodigoArcade(_ completo: String, codigo: String, pixelSize: CGFloat, monoSize: CGFloat) -> Text {
        guard let rango = completo.range(of: codigo) else {
            return Text(verbatim: completo).font(FuenteArcade.pixel(pixelSize))
        }
        let antes = Text(verbatim: String(completo[..<rango.lowerBound])).font(FuenteArcade.pixel(pixelSize))
        let medio = Text(verbatim: codigo).font(.system(size: monoSize, weight: .heavy, design: .monospaced))
        let despues = Text(verbatim: String(completo[rango.upperBound...])).font(FuenteArcade.pixel(pixelSize))
        return Text("\(antes)\(medio)\(despues)")
    }

    @ViewBuilder
    private func accion(_ titulo: LocalizedStringKey, id: String, destacado: Bool, deshabilitado: Bool = false,
                        icono: String? = nil, anchoCompleto: Bool = false, codigoLegible: String? = nil,
                        accion: @escaping () -> Void) -> some View {
        let destructiva = id == "salas-salir"
        let enLobbyAmigos = !modelo.esTorneo && modelo.sala == nil || (!modelo.esTorneo && modelo.sala?.ronda == nil)
        let enEntradaAmigos = !modelo.esTorneo && modelo.sala == nil
        let acento: AcentoSalaAmigos = destructiva ? .coral : id == "salas-confirmar-union" ? .menta : destacado ? .oro : .azul
        let relleno = (modelo.esTorneo || enLobbyAmigos) ? nil : acento.relleno(diseno, oscuro: tema.colorScheme == .dark, destacado: true)
        if enEntradaAmigos && id == "salas-volver-guardada" {
            botonVolverSalaGuardada(titulo: titulo, deshabilitado: deshabilitado, anchoCompleto: anchoCompleto,
                                    codigoLegible: codigoLegible, accion: accion)
                .accessibilityIdentifier(id)
        } else if enEntradaAmigos && id == "salas-unirse" && diseno != .clasico {
            botonUnirseEntrada(titulo: titulo, deshabilitado: deshabilitado, accion: accion)
                .accessibilityIdentifier(id)
        } else if enLobbyAmigos && destructiva && diseno != .clasico {
            botonPeligroContorneadoSala(titulo: titulo, diseno: diseno, tema: tema,
                                        paleta: paleta, horizonte: horizonte, plumon: plumon,
                                        deshabilitado: deshabilitado,
                                        solidoRetroOscuro: modelo.sala?.esAnfitrion != true,
                                        accion: accion)
                .accessibilityIdentifier(id)
        } else if let relleno, diseno.usaAcentosAmigosPropios {
            Button(action: accion) { Text(titulo).frame(maxWidth: .infinity) }
                .buttonStyle(BotonAccionTematicoTorneo(diseno: diseno, color: relleno, amigos: true))
                .disabled(deshabilitado)
                .accessibilityIdentifier(id)
        } else if modelo.esTorneo && diseno.accionIlustradaTorneo && destructiva {
            let colorBordeSalir: Color = switch diseno {
            case .arcade: tema.paletaArcade.tinta(.rojo)
            case .horizonte: horizonte.peligro
            case .plumon: plumon.rojo
            case .terminal: tema.paletaTerminal.rojo
            case .diario: tema.paletaDiario.acento(.bermellon)
            case .ticket: tema.paletaTicket.tinta(.coral)
            case .plano: tema.paletaPlano.coral
            default: arte.coral
            }
            let fondoSalir: Color = diseno == .plumon ? plumon.fondo : diseno == .horizonte ? horizonte.superficieSolida : tema.superficie
            Button(role: .destructive, action: accion) {
                Text(titulo)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(BotonAccionTematicoTorneo(
                diseno: diseno,
                color: fondoSalir,
                textoExplicito: colorBordeSalir,
                bordeExplicito: colorBordeSalir,
                unaLinea: true
            ))
            .disabled(deshabilitado)
            .accessibilityIdentifier(id)
        } else if modelo.esTorneo && diseno.accionIlustradaTorneo {
            Button(action: accion) {
                Group {
                    if id == "salas-empezar-ronda" { Label(titulo, systemImage: "play.fill") }
                    else if diseno == .arcade, let codigoLegible {
                        textoConCodigoArcade(String(localized: "Volver al torneo \(codigoLegible)"),
                                             codigo: codigoLegible, pixelSize: 11, monoSize: 14.5)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    } else { Text(titulo) }
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(BotonAccionTematicoTorneo(diseno: diseno,
                         color: destructiva ? arte.coral : id == "salas-confirmar-union" ? arte.menta : id == "salas-volver-guardada" ? arte.naranja : destacado ? arte.amarillo : arte.lavanda,
                         secundarioColorido: id == "salas-cancelar-union",
                         unaLinea: id == "salas-empezar-ronda"))
            .disabled(deshabilitado)
            .accessibilityIdentifier(id)
        } else {
            switch diseno {
            case .retro:
                if modelo.esTorneo && deshabilitado && (id == "salas-empezar-ronda" || id == "salas-confirmar-union") {
                    let forma = RoundedRectangle(cornerRadius: 12, style: .continuous)
                    HStack(spacing: 6) {
                        if id == "salas-empezar-ronda" {
                            Image(systemName: "play.fill").font(.caption.weight(.bold))
                        }
                        Text(titulo)
                    }
                    .font(.system(.subheadline, design: .monospaced, weight: .bold))
                    .foregroundStyle(paleta.secundario)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(paleta.papel, in: forma)
                    .overlay { forma.strokeBorder(paleta.linea.opacity(0.65), lineWidth: 1.5) }
                    .accessibilityIdentifier(id)
                } else if modelo.esTorneo && destructiva && (modelo.sala?.esAnfitrion == true) {
                    let forma = RoundedRectangle(cornerRadius: 12, style: .continuous)
                    let tintaSalir = paleta.oscura ? paleta.coral : Color(red: 0xC2 / 255, green: 0x34 / 255, blue: 0x26 / 255)
                    let bordeSalir = paleta.oscura ? paleta.linea : tintaSalir
                    Button(role: .destructive, action: accion) {
                        Text(titulo)
                            .font(.system(.subheadline, design: .monospaced, weight: .bold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.76)
                            .foregroundStyle(tintaSalir)
                            .padding(.horizontal, 9)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(paleta.papel, in: forma)
                            .background { forma.fill(paleta.sombra).offset(x: 3, y: 4) }
                            .overlay { forma.strokeBorder(bordeSalir, lineWidth: 1.6) }
                    }
                    .buttonStyle(.plain)
                    .disabled(deshabilitado)
                    .accessibilityIdentifier(id)
                } else if modelo.esTorneo && destructiva {
                    let forma = RoundedRectangle(cornerRadius: 12, style: .continuous)
                    Button(role: .destructive, action: accion) {
                        Text(titulo)
                            .font(.system(.subheadline, design: .monospaced, weight: .bold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.76)
                            .foregroundStyle(paleta.tinta)
                            .padding(.horizontal, 9)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(paleta.coral, in: forma)
                            .background { forma.fill(paleta.sombra).offset(x: 3, y: 4) }
                            .overlay { forma.strokeBorder(paleta.oscura ? paleta.tinta.opacity(0.28) : paleta.linea, lineWidth: paleta.oscura ? 1.2 : 1.6) }
                    }
                    .buttonStyle(.plain)
                    .disabled(deshabilitado)
                    .accessibilityIdentifier(id)
                } else if modelo.esTorneo && id == "salas-cancelar-union" {
                    let forma = RoundedRectangle(cornerRadius: 12, style: .continuous)
                    let fondoCancelar = paleta.oscura ? paleta.papel : Color(red: 0xED/255, green: 0xE6/255, blue: 0xFF/255)
                    let tintaCancelar = paleta.oscura ? paleta.lavanda : paleta.texto
                    Button(action: accion) {
                        Text(titulo)
                            .font(.system(.subheadline, design: .monospaced, weight: .bold))
                            .foregroundStyle(tintaCancelar)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(fondoCancelar, in: forma)
                            .background { forma.fill(paleta.sombra).offset(x: 4, y: 5) }
                            .overlay { forma.strokeBorder(paleta.linea, lineWidth: 1.8) }
                    }
                    .buttonStyle(.plain)
                    .disabled(deshabilitado)
                    .accessibilityIdentifier(id)
                } else if modelo.esTorneo && id == "salas-volver-guardada" {
                    let forma = RoundedRectangle(cornerRadius: 12, style: .continuous)
                    let fondoVolver = paleta.oscura ? arte.naranja : paleta.naranja
                    let tintaVolver = paleta.oscura ? arte.tintaSobre(arte.naranja) : paleta.tinta
                    Button(action: accion) {
                        Text(titulo)
                            .font(.system(.subheadline, design: .monospaced, weight: .bold))
                            .foregroundStyle(tintaVolver)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(fondoVolver, in: forma)
                            .background { forma.fill(paleta.sombra).offset(x: 5, y: 5.5) }
                            .overlay { forma.strokeBorder(paleta.linea, lineWidth: 1.8) }
                    }
                    .buttonStyle(.plain)
                    .disabled(deshabilitado)
                    .accessibilityIdentifier(id)
                } else if modelo.esTorneo && paleta.oscura {
                    let forma = RoundedRectangle(cornerRadius: 12, style: .continuous)
                    let colorDark: Color = destructiva ? arte.coral
                        : id == "salas-crear" ? arte.amarillo
                        : id == "salas-unirse" ? arte.lavanda
                        : id == "salas-confirmar-union" ? arte.menta
                        : id == "salas-empezar-ronda" ? arte.amarillo
                        : destacado ? arte.naranja : paleta.papel
                    let tintaDark = colorDark == paleta.papel ? paleta.texto : arte.tintaSobre(colorDark)
                    Button(action: accion) {
                        Group {
                            if let icono { Label(titulo, systemImage: icono) }
                            else { Text(titulo) }
                        }
                        .font(.system(.subheadline, design: .monospaced, weight: .bold))
                        .lineLimit(id == "salas-empezar-ronda" ? 1 : nil)
                        .minimumScaleFactor(id == "salas-empezar-ronda" ? 0.72 : 1)
                        .foregroundStyle(tintaDark)
                        .padding(.horizontal, id == "salas-empezar-ronda" ? 9 : 12)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(colorDark, in: forma)
                        .background { forma.fill(paleta.sombra).offset(x: 3, y: 4) }
                        .overlay { forma.strokeBorder(paleta.linea, lineWidth: 1.6) }
                    }
                    .buttonStyle(.plain)
                    .disabled(deshabilitado)
                    .accessibilityIdentifier(id)
                } else {
                    let rellenoRetro: Color? = relleno ?? (destructiva ? paleta.coral
                        : (enEntradaAmigos && id == "salas-crear") ? paleta.lima
                        : (modelo.esTorneo && id == "salas-crear") ? paleta.amarillo
                        : (modelo.esTorneo && id == "salas-unirse") ? paleta.lavanda
                        : (modelo.esTorneo && id == "salas-volver-guardada") ? paleta.naranja
                        : (modelo.esTorneo && id == "salas-empezar-ronda") ? paleta.amarillo
                        : (id == "salas-confirmar-union") ? paleta.menta
                        : destacado ? paleta.naranja : nil)
                    Button(action: accion) {
                        if let icono {
                            Label(titulo, systemImage: icono)
                                .lineLimit(id == "salas-empezar-ronda" ? 1 : nil)
                                .minimumScaleFactor(id == "salas-empezar-ronda" ? 0.72 : 1)
                                .frame(maxWidth: .infinity)
                        } else {
                            Text(titulo).frame(maxWidth: .infinity)
                        }
                    }
                    .buttonStyle(BotonRetro(relleno: rellenoRetro, margenHorizontal: id == "salas-empezar-ronda" ? 9 : 12))
                    .disabled(deshabilitado)
                    .accessibilityIdentifier(id)
                }
            case .horizonte:
                Button(action: accion) { Text(titulo).frame(maxWidth: .infinity) }
                    .buttonStyle(BotonHorizonte(estilo: destructiva ? .destructivo : destacado ? .primario : .secundario,
                                                 rellenoSala: relleno, tintaSala: relleno.map { _ in acento.tinta }))
                    .disabled(deshabilitado)
                    .accessibilityIdentifier(id)
            case .plumon:
                let color: Color = id == "salas-salir" ? plumon.rojo : (destacado ? plumon.azul : plumon.tinta)
                if enEntradaAmigos && id == "salas-crear" {
                    Button(action: accion) {
                        Text(titulo)
                            .font(PlumonTipografia.titulo(.subheadline, peso: .bold))
                            .foregroundStyle(color)
                            .frame(maxWidth: .infinity, minHeight: 46)
                            .background(color.opacity(plumon.oscura ? 0.14 : 0.10), in: RoundedRectangle(cornerRadius: 12))
                            .marcoPlumon(color: color, semilla: semillaPlumonEstable(id, salto: 7), grosor: 2.6, radio: 12)
                    }
                    .buttonStyle(.plain)
                    .opacity(deshabilitado ? 0.45 : 1)
                    .disabled(deshabilitado)
                    .accessibilityIdentifier(id)
                } else {
                    Button(action: accion) {
                        Text(titulo).frame(maxWidth: .infinity)
                    }
                    .buttonStyle(BotonPlumon(color: color, semilla: semillaPlumonEstable(id, salto: 7)))
                    .disabled(deshabilitado)
                    .accessibilityIdentifier(id)
                }
            case .terminal:
                Button(action: accion) {
                    Text(titulo)
                        .font(TerminalFuente.seminegrita.font(14))
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .foregroundStyle(deshabilitado ? tema.paletaTerminal.secundario : destacado ? tema.textoSobreAcento : destructiva ? tema.paletaTerminal.rojo : tema.paletaTerminal.codigo)
                        .background(destacado && !deshabilitado ? tema.acento : tema.superficie)
                        .overlay { Rectangle().strokeBorder(tema.linea).allowsHitTesting(false) }
                }
                .buttonStyle(.plain)
                .disabled(deshabilitado)
                .accessibilityIdentifier(id)
            case .plano:
                Button(action: accion) { Text(titulo).frame(maxWidth: .infinity) }
                    .buttonStyle(AccionSalaPlano(destacado: destacado, destructiva: destructiva))
                    .disabled(deshabilitado)
                    .accessibilityIdentifier(id)
            case .ticket:
                Button(action: accion) { Text(titulo).frame(maxWidth: .infinity) }
                    .buttonStyle(BotonTicket(tinta: destructiva || destacado ? .coral : .indigo, relleno: destacado, estiloSalaEspera: true))
                    .disabled(deshabilitado)
                    .accessibilityIdentifier(id)
            case .arcade:
                Button(titulo, action: accion)
                    .buttonStyle(BotonArcade(tinta: destructiva ? .rojo : destacado ? .amarillo : .cian, relleno: destacado, anchoCompleto: true, tamanoTexto: 14, salidaSala: destructiva))
                    .disabled(deshabilitado)
                    .accessibilityIdentifier(id)
            case .diario:
                if enLobbyAmigos {
                    let paletaDiario = tema.paletaDiario
                    Button(action: accion) {
                        Text(titulo)
                            .font(FuenteDiario.negrita.font(15))
                            .frame(maxWidth: .infinity, minHeight: 46)
                            .foregroundStyle(destacado ? paletaDiario.sobre(.bermellon) : paletaDiario.texto)
                            .background(destacado ? paletaDiario.acento(.bermellon) : paletaDiario.superficie,
                                        in: RoundedRectangle(cornerRadius: 6))
                            .overlay {
                                RoundedRectangle(cornerRadius: 6)
                                    .strokeBorder(paletaDiario.borde, lineWidth: 1.5)
                                    .allowsHitTesting(false)
                            }
                            .contentShape(RoundedRectangle(cornerRadius: 6))
                    }
                    .buttonStyle(.plain)
                    .opacity(deshabilitado ? 0.42 : 1)
                    .disabled(deshabilitado)
                    .accessibilityIdentifier(id)
                } else {
                    Button(titulo, action: accion)
                        .buttonStyle(BotonDiario(tinta: destructiva || destacado ? .bermellon : nil, relleno: destacado, anchoCompleto: true, papelNeutro: destructiva))
                        .disabled(deshabilitado)
                        .accessibilityIdentifier(id)
                }
            case .clasico:
                Button(role: destructiva ? .destructive : nil, action: accion) {
                    Group {
                        if let icono { Label(titulo, systemImage: icono) }
                        else { Text(titulo) }
                    }
                    .frame(maxWidth: anchoCompleto ? .infinity : nil, minHeight: anchoCompleto ? 22 : nil)
                }
                    .buttonSalaNativo(destacado: destacado, peligro: destructiva)
                    .disabled(deshabilitado)
                    .accessibilityIdentifier(id)
            }
        }
    }
}

struct PaletaSalaClasica {
    let tema: TemaApp

    private var oscura: Bool { tema.colorScheme == .dark }
    var fondo: Color { tema.fondo }
    var panel: Color { tema.superficie }
    var campo: Color { mezclar(tema.superficie, con: tema.acento, proporcion: oscura ? 0.11 : 0.08) }
    var realce: Color { tema.estilo(.resumen).superficie }
    var borde: Color { tema.linea.opacity(oscura ? 0.65 : 0.55) }
    var secundario: Color { tema.texto.opacity(oscura ? 0.72 : 0.68) }
    var tintaAcento: Color { oscura ? tema.acento : tema.estilo(.resumen).acento }
    var peligro: Color { oscura ? Color(red: 1, green: 0.50, blue: 0.52) : Color(red: 0.71, green: 0.14, blue: 0.18) }

    private func mezclar(_ base: Color, con otro: Color, proporcion: CGFloat) -> Color {
        func componentes(_ color: Color) -> SIMD3<Double>? {
            var rojo: CGFloat = 0
            var verde: CGFloat = 0
            var azul: CGFloat = 0
            guard UIColor(color).getRed(&rojo, green: &verde, blue: &azul, alpha: nil) else { return nil }
            return SIMD3(Double(rojo), Double(verde), Double(azul))
        }
        guard let a = componentes(base), let b = componentes(otro) else { return base }
        let resultado = a + (b - a) * Double(proporcion)
        return Color(red: Double(resultado.x), green: Double(resultado.y), blue: Double(resultado.z))
    }
}

struct PanelSalaClasica<Contenido: View>: View {
    var titulo: LocalizedStringKey? = nil
    let icono: String?
    @ViewBuilder var contenido: () -> Contenido
    @Environment(\.temaApp) private var tema

    init(_ titulo: LocalizedStringKey? = nil, icono: String? = nil, @ViewBuilder contenido: @escaping () -> Contenido) {
        self.titulo = titulo
        self.icono = icono
        self.contenido = contenido
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            if let titulo {
                Group {
                    if let icono {
                        Label {
                            Text(titulo)
                        } icon: {
                            Image(systemName: icono)
                                .font(.subheadline)
                                .foregroundStyle(PaletaSalaClasica(tema: tema).tintaAcento)
                                .accessibilityHidden(true)
                        }
                    } else {
                        Text(titulo)
                    }
                }
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            }
            contenido()
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .superficieSalaClasica(tema, radio: 18)
    }
}

struct GrupoAccionesSalaClasica<Acciones: View>: View {
    @ViewBuilder var acciones: () -> Acciones

    var body: some View {
        if #available(iOS 26, *) {
            GlassEffectContainer(spacing: 10) { fila }
        } else {
            fila
        }
    }

    private var fila: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 10) { acciones() }.fixedSize(horizontal: true, vertical: false)
            VStack(alignment: .leading, spacing: 10) { acciones() }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct BotonSalaClasica: ViewModifier {
    let destacado: Bool
    let peligro: Bool
    @Environment(\.temaApp) private var tema
    @Environment(\.isEnabled) private var habilitado

    func body(content: Content) -> some View {
        let colores = PaletaSalaClasica(tema: tema)
        let tinta: Color = destacado && !habilitado
            ? tema.texto.opacity(tema.colorScheme == .dark ? 0.64 : 0.56)
            : (destacado && peligro) ? colores.peligro.textoContraste
            : destacado ? tema.textoSobreAcento : peligro ? colores.peligro : colores.tintaAcento
        let tinteDestacado = peligro ? colores.peligro : tema.acento
        let boton = content.font(.subheadline.weight(.semibold))
            .foregroundStyle(tinta)
            .controlSize(.large)
        if #available(iOS 26, *) {
            if destacado {
                boton.tint(tinteDestacado).buttonStyle(.glassProminent)
            } else {
                boton.tint(peligro ? colores.peligro.opacity(0.13) : tema.acento.opacity(tema.colorScheme == .dark ? 0.18 : 0.11)).buttonStyle(.glass)
            }
        } else if destacado {
            boton.tint(tinteDestacado).buttonStyle(.borderedProminent)
        } else {
            boton.tint(peligro ? colores.peligro : colores.tintaAcento).buttonStyle(.bordered)
        }
    }
}

extension View {
    func buttonSalaNativo(destacado: Bool = false, peligro: Bool = false) -> some View {
        modifier(BotonSalaClasica(destacado: destacado, peligro: peligro))
    }

    func fondoSalaClasica(_ tema: TemaApp) -> some View {
        background(PaletaSalaClasica(tema: tema).fondo.ignoresSafeArea())
    }

    func superficieSalaClasica(_ tema: TemaApp, radio: CGFloat, resaltada: Bool = false) -> some View {
        let colores = PaletaSalaClasica(tema: tema)
        let forma = RoundedRectangle(cornerRadius: radio, style: .continuous)
        return background(resaltada ? colores.realce : colores.panel, in: forma)
            .overlay { forma.strokeBorder(colores.borde).allowsHitTesting(false) }
    }

}

func invitacionSala(codigo: String) -> String {
    if codigo.hasPrefix("T-") {
        return String(localized: "Únete a mi torneo online de CuvoTimer con el código \(codigo)")
    }
    return String(localized: "Únete a mi sala de CuvoTimer con el código \(codigo)")
}

@MainActor
@ViewBuilder
func botonPeligroContorneadoSala(
    titulo: LocalizedStringKey,
    diseno: DisenoApp,
    tema: TemaApp,
    paleta: PaletaRetro,
    horizonte: PaletaHorizonte,
    plumon: PaletaPlumon,
    deshabilitado: Bool = false,
    solidoRetroOscuro: Bool = false,
    accion: @escaping () -> Void
) -> some View {
    let color: Color = switch diseno {
    case .retro: paleta.oscura ? paleta.coral : Color(red: 0xC2 / 255, green: 0x34 / 255, blue: 0x26 / 255)
    case .horizonte: horizonte.peligro
    case .plumon: plumon.rojo
    case .terminal: tema.paletaTerminal.rojo
    case .diario: tema.paletaDiario.acento(.bermellon)
    case .arcade: tema.paletaArcade.tinta(.rojo)
    case .ticket: tema.paletaTicket.tinta(.coral)
    case .plano: tema.paletaPlano.coral
    case .clasico: PaletaSalaClasica(tema: tema).peligro
    }
    let fuente: Font = switch diseno {
    case .arcade: FuenteArcade.pixel(14)
    case .plano: FuentePlano.titulo(14)
    case .ticket: FuenteTicket.titulo(15)
    case .diario: FuenteDiario.negrita.font(15)
    case .terminal: TerminalFuente.seminegrita.font(14)
    case .retro: .system(.subheadline, design: .monospaced, weight: .bold)
    default: .system(size: 15, weight: .bold)
    }
    let etiqueta = Text(titulo)
        .font(fuente)
        .textCase(diseno == .arcade || diseno == .plano || diseno == .ticket ? .uppercase : nil)
        .foregroundStyle(color)
        .frame(maxWidth: .infinity, minHeight: 46)
    Button(role: .destructive, action: accion) {
        switch diseno {
        case .plano:
            etiqueta.placaPlano(tema.paletaPlano, fondo: tema.paletaPlano.superficie, borde: color, corte: 8)
        case .ticket:
            etiqueta.marcoTicket(tema.paletaTicket, corte: .esquinas, fondo: tema.paletaTicket.superficie, borde: color)
        case .arcade:
            etiqueta.marcoArcade(tema.paletaArcade, fondo: tema.paletaArcade.superficie, borde: color, paso: 3, doble: false)
        case .diario:
            etiqueta.background(tema.paletaDiario.superficie, in: RoundedRectangle(cornerRadius: 6))
                .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(color, lineWidth: 1.5).allowsHitTesting(false) }
        case .terminal:
            etiqueta.background(tema.paletaTerminal.superficie)
                .overlay { Rectangle().strokeBorder(color, lineWidth: 1).allowsHitTesting(false) }
        case .retro:
            let forma = RoundedRectangle(cornerRadius: 12, style: .continuous)
            if paleta.oscura {
                let rellenoRetro = solidoRetroOscuro ? paleta.coral : paleta.papel
                let tintaRetro = solidoRetroOscuro ? paleta.tinta : paleta.coral
                Text(titulo)
                    .font(fuente)
                    .foregroundStyle(tintaRetro)
                    .frame(maxWidth: .infinity, minHeight: 46)
                    .background(rellenoRetro, in: forma)
                    .background { forma.fill(paleta.sombra).offset(x: 3, y: 4) }
                    .overlay { forma.strokeBorder(paleta.linea, lineWidth: 1.6).allowsHitTesting(false) }
            } else {
                etiqueta
                    .background(paleta.papel, in: forma)
                    .background { forma.fill(paleta.sombra).offset(x: 3, y: 4) }
                    .overlay { forma.strokeBorder(color, lineWidth: 1.6).allowsHitTesting(false) }
            }
        case .horizonte:
            etiqueta.background(horizonte.superficieSolida, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                .overlay { RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(color, lineWidth: 1.2).allowsHitTesting(false) }
        case .plumon:
            etiqueta.background(plumon.fondo, in: RoundedRectangle(cornerRadius: 12))
                .marcoPlumon(color: color, semilla: 1599, grosor: 2.8, radio: 12)
        case .clasico:
            etiqueta
        }
    }
    .buttonStyle(.plain)
    .opacity(deshabilitado ? 0.45 : 1)
    .disabled(deshabilitado)
}

extension View {
    func tarjetaSala(diseno: DisenoApp, semilla: Int = 1501, acento: AcentoSalaAmigos? = nil, sombraRetro: CGFloat = 2) -> some View {
        modifier(TarjetaSala(diseno: diseno, semilla: semilla, acento: acento, sombraRetro: sombraRetro))
    }

}

private struct TarjetaSala: ViewModifier {
    let diseno: DisenoApp
    let semilla: Int
    let acento: AcentoSalaAmigos?
    let sombraRetro: CGFloat
    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon

    @ViewBuilder
    func body(content: Content) -> some View {
        let retro = diseno == .retro
        let esHorizonte = diseno == .horizonte
        let esPlumon = diseno == .plumon
        let rellenoAmigos = acento?.relleno(diseno, oscuro: tema.colorScheme == .dark)
        if diseno == .plano {
            content.padding(16).frame(maxWidth: .infinity, alignment: .leading)
                .font(FuentePlano.cuerpo(16)).placaPlano(tema.paletaPlano, fondo: rellenoAmigos, corte: 6)
        } else if diseno == .ticket {
            content.padding(16).frame(maxWidth: .infinity, alignment: .leading).marcoTicket(tema.paletaTicket, corte: rellenoAmigos == nil ? .sencillo : .lateral(0.5), fondo: rellenoAmigos, radio: 12, mordida: 5.5)
        } else if diseno == .arcade {
            content.padding(16).frame(maxWidth: .infinity, alignment: .leading)
                .marcoArcade(tema.paletaArcade, fondo: rellenoAmigos, paso: 5, doble: true, sombra: CGSize(width: 2, height: 4))
        } else if diseno == .diario {
            content.padding(16).frame(maxWidth: .infinity, alignment: .leading)
                .recorteDiario(tema.paletaDiario, radio: 8, fondo: rellenoAmigos)
        } else if retro {
            content.padding(16).frame(maxWidth: .infinity, alignment: .leading)
                .cajaRetro(acento?.relleno(diseno, oscuro: paleta.oscura), radio: 12,
                           desplazamiento: sombraRetro, grosor: sombraRetro >= 5 ? 2 : 1.6)
        } else {
            content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(retro ? paleta.papel : (esHorizonte ? (acento?.relleno(diseno, oscuro: horizonte.oscura) ?? horizonte.superficie) : (rellenoAmigos ?? (esPlumon ? plumon.fondo : tema.superficie))), in: RoundedRectangle(cornerRadius: diseno == .terminal ? 0 : retro ? 12 : 18, style: .continuous))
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

struct AccionSalaPlano: ButtonStyle {
    let destacado: Bool
    var destructiva = false
    @Environment(\.temaApp) private var tema
    @Environment(\.isEnabled) private var habilitado

    func makeBody(configuration: Configuration) -> some View {
        let p = tema.paletaPlano
        let tinta = destacado ? p.sobre(p.cian) : destructiva ? p.coral : p.texto
        return PulsacionPlano().makeBody(configuration: configuration)
            .font(FuentePlano.titulo(14)).textCase(.uppercase).tracking(0.8)
            .foregroundStyle(tinta)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 9)
            .frame(minHeight: 48)
            .placaPlano(p, fondo: destacado ? p.cian : p.superficie, corte: 8)
            .opacity(habilitado ? 1 : 0.45)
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

extension DisenoApp {
    var usaAcentosAmigosPropios: Bool { [.plumon, .terminal, .diario, .arcade, .ticket, .plano].contains(self) }
}

/// Superficies y controles de Jugar con amigos.
enum AcentoSalaAmigos {
    case lavanda, menta, oro, coral, azul

    func relleno(_ diseno: DisenoApp, oscuro: Bool, destacado: Bool = false) -> Color? {
        let colores: (Int, Int, Int)
        switch diseno {
        case .plumon:
            colores = switch self {
            case .lavanda: (0xBFD7FF, 0xE8F0FF, 0x0D0D0D)
            case .menta: (0xBDECCE, 0xE6F7EB, 0x0D0D0D)
            case .oro: (0xFFE282, 0xFFF3CC, 0x0D0D0D)
            case .coral: (0xFFBFC5, 0xFCE7E9, 0x0D0D0D)
            case .azul: (0xBFD7FF, 0xE8F0FF, 0x0D0D0D)
            }
        case .terminal:
            colores = switch self {
            case .lavanda: (0xB5CCF5, 0xE6EDFA, 0x21252B)
            case .menta: (0xB4D9A2, 0xE8F1E2, 0x21252B)
            case .oro: (0xF0CB83, 0xF7EDD7, 0x21252B)
            case .coral: (0xEFB2B7, 0xF9E7E8, 0x21252B)
            case .azul: (0x9CDCD3, 0xE1F2EF, 0x21252B)
            }
        case .diario:
            colores = switch self {
            case .lavanda: (0xCADAF4, 0xE9EDF5, 0x25211D)
            case .menta: (0xBDE6D0, 0xE8F2E8, 0x25211D)
            case .oro: (0xF2CD81, 0xF8EED6, 0x25211D)
            case .coral: (0xF1B3A5, 0xF8E8E0, 0x25211D)
            case .azul: (0xC3DBEE, 0xE5EFF5, 0x25211D)
            }
        case .arcade:
            colores = switch self {
            case .lavanda: (0xDCE6FF, 0xDCE6FF, 0x0C1445)
            case .menta: (0xD5F7E0, 0xD5F7E0, 0x0C1445)
            case .oro: (0xFFF5CC, 0xFFF5CC, 0x0C1445)
            case .coral: (0xFFDCE0, 0xFFDCE0, 0x0C1445)
            case .azul: (0xD6F5FF, 0xD6F5FF, 0x0C1445)
            }
        case .ticket:
            colores = switch self {
            case .lavanda: (0xC7D3FF, 0xEEF1FD, 0x1B1826)
            case .menta: (0xB1E5CC, 0xE6F8F2, 0x1B1826)
            case .oro: (0xFFE19A, 0xFEF5E7, 0x1B1826)
            case .coral: (0xF6B6BD, 0xFDECEF, 0x1B1826)
            case .azul: (0xBBCFEB, 0xF3ECFD, 0x1B1826)
            }
        case .plano:
            colores = switch self {
            case .lavanda: (0xC5CFFF, 0xE6EAFC, 0x0F2D63)
            case .menta: (0xA0E4D0, 0xDFF5EE, 0x0F2D63)
            case .oro: (0xFFDF8E, 0xFFF3D3, 0x0F2D63)
            case .coral: (0xFFB5B1, 0xFCE7EA, 0x0F2D63)
            case .azul: (0x91DAF9, 0xDFF1FC, 0x0F2D63)
            }
        case .retro:
            colores = switch self {
            case .lavanda: (0xD9CEFF, 0xF2EAFB, 0x191919)
            case .menta: (0xA8E7CB, 0xE6F6EE, 0x191919)
            case .oro: (0xFFD269, 0xFFF2D8, 0x191919)
            case .coral: (0xFF907F, 0xFCE8E5, 0x191919)
            case .azul: (0xA8E7CB, 0xE9F2FD, 0x191919)
            }
        case .horizonte:
            colores = switch self {
            case .lavanda: (0xD2C4FF, 0xF2EAFB, 0x14193D)
            case .menta: (0xAEE8CE, 0xE6F6EE, 0x14193D)
            case .oro: (0xFFDC89, 0xFFF2D8, 0x14193D)
            case .coral: (0xFFB5AE, 0xFCE8E5, 0x14193D)
            case .azul: (0xB9DBFF, 0xE9F2FD, 0x14193D)
            }
        default:
            return nil
        }
        if diseno == .ticket && oscuro && destacado {
            let tintaOscura: Int = switch self {
            case .lavanda: 0x2A3372
            case .menta: 0x112C24
            case .oro: 0x2E2212
            case .coral: 0x321824
            case .azul: 0x26193A
            }
            return color(tintaOscura)
        }
        if oscuro && destacado && self == .menta {
            let botonOscuro: Int = switch diseno {
            case .retro: 0xD9F369
            case .horizonte: 0x6EF0C2
            case .plumon: 0x4ADE80
            case .terminal: 0x98C379
            case .diario: 0x45D49B
            case .arcade: 0x2DFF6B
            case .plano: 0x3CE89E
            default: 0x2EE6A6
            }
            return color(botonOscuro)
        }
        if destacado { return color(colores.0) }
        if oscuro { return color(colores.2) }
        return color(diseno == .retro ? colores.0 : colores.1)
    }

    func bordeOscuro(_ diseno: DisenoApp) -> Color? {
        let hex: Int? = switch diseno {
        case .retro:
            switch self {
            case .lavanda: 0xD9CEFF
            case .menta: 0xA8E7CB
            case .oro: 0xFFD269
            case .coral: 0xFF907F
            case .azul: 0xD9F369
            }
        case .horizonte:
            switch self {
            case .lavanda: 0xD2C4FF
            case .menta: 0x6EF0C2
            case .oro: 0xFFC75F
            case .coral: 0xFF8DA1
            case .azul: 0x8ED0FF
            }
        case .plumon:
            switch self {
            case .lavanda: 0x60A5FA
            case .menta: 0x4ADE80
            case .oro: 0xFFD43B
            case .coral: 0xFF5C5C
            case .azul: 0x60A5FA
            }
        case .terminal:
            switch self {
            case .lavanda: 0xC678DD
            case .menta: 0x98C379
            case .oro: 0xE5C07B
            case .coral: 0xE06C75
            case .azul: 0x61AFEF
            }
        case .diario:
            switch self {
            case .lavanda: 0x6EA8FF
            case .menta: 0x45D49B
            case .oro: 0xFFC247
            case .coral: 0xFF6B5B
            case .azul: 0x4ED3DF
            }
        case .arcade:
            switch self {
            case .lavanda: 0x4B7BFF
            case .menta: 0x2DFF6B
            case .oro: 0xFFD93B
            case .coral: 0xFF3B4E
            case .azul: 0x00F0FF
            }
        case .ticket:
            switch self {
            case .lavanda: 0x7B8FFF
            case .menta: 0x2EE6A6
            case .oro: 0xFFB830
            case .coral: 0xFF5C7A
            case .azul: 0xC084FC
            }
        case .plano:
            switch self {
            case .lavanda: 0xC084FC
            case .menta: 0x3CE89E
            case .oro: 0xFFD84D
            case .coral: 0xFF6B7A
            case .azul: 0x38E8FF
            }
        default:
            nil
        }
        return hex.map(color)
    }

    func sombraRetroOscura() -> Color {
        color(0x363636)
    }

    var tinta: Color { color(0x202039) }

    func tintaControl(_ diseno: DisenoApp, oscuro: Bool) -> Color {
        diseno == .ticket && oscuro ? color(0xF5EAF0) : tinta
    }

    private func color(_ hex: Int) -> Color {
        Color(red: Double((hex >> 16) & 255) / 255,
              green: Double((hex >> 8) & 255) / 255,
              blue: Double(hex & 255) / 255)
    }
}


extension EnvironmentValues {
    @Entry var coloresAmigos = false
}
