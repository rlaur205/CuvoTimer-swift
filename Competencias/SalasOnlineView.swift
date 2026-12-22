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
                    PanelSalaClasica {
                        LabeledContent {
                            Text(sala.codigo).monospaced().textSelection(.enabled)
                                .accessibilityIdentifier("salas-codigo")
                        } label: {
                            if modelo.esTorneo { Label("Código de torneo", systemImage: "number") }
                            else { Text("Código de sala") }
                        }
                        Divider().overlay(colores.borde)
                        LabeledContent { categoriaVisible(sala) } label: {
                            if modelo.esTorneo { Label("Categoría", systemImage: "cube") }
                            else { Text("Categoría") }
                        }
                        ShareLink(item: invitacionSala(codigo: sala.codigo))
                            .buttonSalaNativo()
                    }
                    PanelSalaClasica(modelo.esTorneo ? "Participantes" : "Jugadores",
                                     icono: modelo.esTorneo ? "person.2" : nil) {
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
                                if modelo.esTorneo {
                                    Spacer(minLength: 4)
                                    rolTorneo(participante)
                                }
                            }
                        }
                        .animarMovimiento(.estructura, valor: sala.participantes.map(\.id))
                    }
                    .accessibilityIdentifier("salas-participantes")
                    if modelo.esTorneo && sala.esAnfitrion {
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
                        if modelo.esTorneo && sala.esAnfitrion {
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
                                    botonSalidaNativo(anchoCompleto: true)
                                }
                                if let error = modelo.errorCierreSala {
                                    Text(error).font(.footnote).foregroundStyle(colores.peligro)
                                }
                            } else {
                                botonSalidaNativo(anchoCompleto: true)
                            }
                        } else if sala.esAnfitrion {
                            accion("Empezar ronda", id: "salas-empezar-ronda", destacado: true,
                                   deshabilitado: !modelo.puedeIniciarPrimeraRonda, anchoCompleto: true) {
                                Task { await modelo.iniciarRonda() }
                            }
                            CederAnfitrionSalaView(modelo: modelo, diseno: diseno, anchoCompleto: true)
                        } else {
                            Text("Esperando al anfitrión").accessibilityIdentifier("salas-esperando-anfitrion")
                        }
                        if modelo.iniciandoRonda { ProgressView("Preparando scramble…") }
                        if !modelo.esTorneo || !sala.esAnfitrion {
                            CerrarSalaControl(modelo: modelo, diseno: diseno, anchoCompleto: !modelo.esTorneo)
                            botonSalidaNativo(anchoCompleto: !modelo.esTorneo)
                        }
                    }
                } else {
                    if let codigo = modelo.codigoParaVolver {
                        accion(modelo.esTorneo ? "Volver al torneo \(codigo)" : "Volver a la sala \(codigo)", id: "salas-volver-guardada", destacado: true,
                               deshabilitado: modelo.conectando) {
                            Task { await modelo.volverSalaGuardada() }
                        }
                    }
                    PanelSalaClasica(unir ? (modelo.esTorneo ? "Unirse a torneo" : "Unirse a sala") : nil) {
                        Text(unir ? "Pide el código al anfitrión." : modelo.esTorneo ? "Organiza un torneo para 3 jugadores o más." : "Comparte una sala con tus amigos.")
                            .font(.subheadline).foregroundStyle(colores.secundario)
                            .sustituirContenido(alCambiar: unir)
                        VStack(spacing: 10) {
                            TextField("Tu nombre", text: $nombre)
                                .textInputAutocapitalization(.words).autocorrectionDisabled()
                                .accessibilityIdentifier("salas-nombre")
                                .padding(11)
                                .background(colores.campo, in: RoundedRectangle(cornerRadius: 10))
                            if unir {
                                TextField(modelo.esTorneo ? "Código de torneo" : "Código de sala", text: $codigo)
                                    .textInputAutocapitalization(.characters).autocorrectionDisabled()
                                    .accessibilityIdentifier("salas-codigo-entrada")
                                    .padding(11)
                                    .background(colores.campo, in: RoundedRectangle(cornerRadius: 10))
                                    .transition(movimiento.transicion(RespuestaMovimiento.elemento))
                            } else {
                                Picker("Categoría", selection: $categoria) {
                                    ForEach(puzzleList.flatMap(\.eventos).filter { ScrambleEngine.Puzzle(categoria: $0.id) != nil }) { evento in
                                        Text(evento.id).tag(evento.id)
                                    }
                                }
                                .pickerStyle(.menu)
                                .accessibilityIdentifier("salas-categoria-crear")
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(colores.campo, in: RoundedRectangle(cornerRadius: 10))
                            }
                        }
                        .disabled(modelo.conectando)
                        Text(nombre.isEmpty || nombreValido ? "Hasta 30 caracteres" : "Introduce un nombre válido de hasta 30 caracteres.")
                            .font(.caption)
                            .foregroundStyle(nombre.isEmpty || nombreValido ? colores.secundario : colores.peligro)
                        GrupoAccionesSalaClasica {
                            if unir {
                                accion("Unirse", id: "salas-confirmar-union", destacado: true,
                                       deshabilitado: !nombreValido || codigo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || modelo.conectando) {
                                    Task { await modelo.unirse(codigo: codigo, nombre: nombre) }
                                }
                                Button("Cancelar") { unir = false; modelo.limpiarError() }
                                    .buttonSalaNativo()
                                    .accessibilityIdentifier("salas-cancelar-union")
                            } else {
                                accion(modelo.esTorneo ? "Crear torneo" : "Crear sala", id: "salas-crear", destacado: true, deshabilitado: !nombreValido || modelo.conectando) {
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
                    historialTorneos
                }
                if modelo.relevoPendiente {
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

    private func botonSalidaNativo(anchoCompleto: Bool = false) -> some View {
        Button(role: .destructive) {
            salirAlFormulario = true
            confirmarSalidaTerminal = true
        } label: {
            Text("Salir de la sala")
                .frame(maxWidth: anchoCompleto ? .infinity : nil, minHeight: anchoCompleto ? 22 : nil)
        }
        .buttonSalaNativo(peligro: true)
        .accessibilityIdentifier("salas-salir")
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
        if modelo.sala?.esAnfitrion == true || participante.id == modelo.jugadorLocalID {
            let interruptor = Toggle(titulo, isOn: Binding(
                get: { espectador },
                set: { ver in Task { await modelo.cambiarRolTorneo(ver ? .espectador : .competidor, id: participante.id) } }
            ))
            Group {
                if estiloRetro { interruptor.toggleStyle(InterruptorRetro(pomoCircular: true)) }
                else { interruptor }
            }
            .font(.caption)
            .fixedSize()
            .accessibilityLabel("Modo espectador de \(modelo.nombreVisible(participante.nombre, id: participante.id))")
            .disabled(!modelo.puedeCambiarRolTorneo(participante.id))
        } else {
            Text(titulo).font(.caption)
                .foregroundStyle(estiloRetro ? paleta.secundario : PaletaSalaClasica(tema: tema).secundario)
        }
    }

    private var formularioTematico: some View {
        PantallaConCabeceraDesplazable {
            cabeceraDesplazable
        } contenido: {
            VStack(alignment: .leading, spacing: 16) {
                if let sala = modelo.sala {
                    salaView(sala)
                } else {
                    if let codigo = modelo.codigoParaVolver {
                            accion(modelo.esTorneo ? "Volver al torneo \(codigo)" : "Volver a la sala \(codigo)", id: "salas-volver-guardada", destacado: true,
                               deshabilitado: modelo.conectando) {
                            Task { await modelo.volverSalaGuardada() }
                        }
                    }
                    entrada
                    historialTorneos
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
            .animarMovimiento(.estructura, valor: modelo.sala?.codigo, habilitado: diseno != .clasico)
            .animarMovimiento(.contenido, valor: modelo.error != nil, habilitado: diseno != .clasico)
            .padding(.horizontal, 16)
            .padding(.vertical, 20)
            .frame(maxWidth: 580)
            .frame(maxWidth: .infinity, alignment: .top)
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
        switch diseno {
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
        }
    }

    private var cabeceraSala: some View {
        Text(modelo.esTorneo ? "Torneo online" : (modelo.sala == nil ? "Jugar con amigos" : "Sala privada"))
            .font(fuenteTituloSala)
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
                    .accessibilityAddTraits(.isHeader)
                    .sustituirContenido(alCambiar: unir)
            }
            if estiloPlumon {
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
                    HStack(spacing: 8) {
                        Text("Categoría: \(categoria)").font(fuenteSelectorSala).lineLimit(1).minimumScaleFactor(0.75)
                        Image(systemName: "chevron.down").font(.caption.weight(.bold))
                    }
                    .foregroundStyle(tema.texto)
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
        .tarjetaSala(diseno: diseno, semilla: 1501, acento: modelo.esTorneo ? nil : unir ? .azul : .lavanda)
        .animarMovimiento(.estructura, valor: unir, habilitado: diseno != .clasico)
        .animarMovimiento(.contenido, valor: modelo.conectando, habilitado: diseno != .clasico)
    }

    @ViewBuilder
    private func avatarSala(participante: Bool) -> some View {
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

    @ViewBuilder
    private var fondoSelectorSala: some View {
        switch diseno {
        case .terminal: Color.clear.panelTerminal(tema.paletaTerminal)
        case .diario, .arcade, .ticket, .plano: Color.clear.panelDiarioOArcade(tema)
        case .retro: Color.clear.cajaRetro(radio: 10, desplazamiento: 2)
        case .plumon:
            RoundedRectangle(cornerRadius: 12).fill(plumon.fondo)
                .marcoPlumon(color: plumon.tinta, semilla: 1506, grosor: 2.5, radio: 12)
        default:
            RoundedRectangle(cornerRadius: 10).fill(tema.superficie)
                .overlay { RoundedRectangle(cornerRadius: 10).strokeBorder(tema.linea, lineWidth: 1) }
        }
    }

    private func campoSala(_ etiqueta: LocalizedStringKey, valor: Binding<String>, id: String,
                           mayusculas: TextInputAutocapitalization, invalido: Bool = false) -> some View {
        let enfocado = campoActivo == id
        let borde: Color = invalido ? .red : enfocado ? tema.acento : tema.linea
        return VStack(alignment: .leading, spacing: 4) {
            Text(etiqueta).font(.system(size: 13))
                .foregroundStyle(invalido || enfocado ? borde : textoSecundario)
                .accessibilityHidden(true)
            TextField(etiqueta, text: valor, prompt: Text(""))
                .font(diseno == .terminal ? TerminalFuente.media.font(16) : diseno == .plano ? FuentePlano.cuerpo(16) : diseno == .diario ? FuenteDiario.negrita.font(16) : .system(size: 16))
                .textFieldStyle(.plain)
                .focused($campoActivo, equals: id)
                .textInputAutocapitalization(mayusculas)
                .autocorrectionDisabled()
                .disabled(modelo.conectando)
                .padding(.horizontal, 12)
                .frame(minHeight: 48)
                .background {
                    if diseno == .plano {
                        Color.clear.placaPlano(tema.paletaPlano, fondo: tema.superficie, borde: borde, corte: 6)
                    } else if diseno == .arcade {
                        Color.clear.marcoArcade(tema.paletaArcade, fondo: tema.superficie, borde: borde, paso: 4, doble: false)
                    } else if estiloPlumon {
                        RoundedRectangle(cornerRadius: 8).fill(plumon.fondo)
                            .marcoPlumon(color: borde, semilla: semillaPlumonEstable(id, salto: 7), grosor: 2.2, radio: 8)
                    } else {
                        let forma = RoundedRectangle(cornerRadius: diseno == .terminal ? 0 : 8)
                        forma.fill(tema.superficie)
                            .overlay { forma.strokeBorder(borde, lineWidth: enfocado ? 2 : 1) }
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

    private func salaView(_ sala: SalaOnline) -> some View {
        VStack(alignment: .leading, spacing: [.plano, .ticket, .arcade, .diario, .terminal, .plumon].contains(diseno) ? 10 : 16) {
            if diseno.arteTorneoOnline && modelo.esTorneo {
                PanelTorneoOnline("Código de torneo", icono: "number", diseno: diseno) {
                    let layout = tipoDinamico.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10)) : AnyLayout(HStackLayout(spacing: 10))
                    layout {
                        SelloTorneo(color: arte.amarillo) {
                            Text(sala.codigo).font(.system(.headline, design: .monospaced, weight: .heavy))
                                .textSelection(.enabled)
                                .accessibilityIdentifier("salas-codigo")
                        }
                        if !tipoDinamico.isAccessibilitySize { Spacer(minLength: 0) }
                        ShareLink(item: invitacionSala(codigo: sala.codigo)) {
                            Label("Compartir", systemImage: "square.and.arrow.up")
                        }
                        .buttonStyle(BotonAccionTematicoTorneo(diseno: diseno, color: arte.menta))
                    }
                    DatoTematicoTorneo(titulo: "Categoría", icono: "cube.transparent", color: arte.lima) {
                        categoriaVisible(sala)
                    }
                }
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    Text(modelo.esTorneo ? "Código de torneo" : "Código de sala").font(.subheadline.bold())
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
                .tarjetaSala(diseno: diseno, semilla: 1521, acento: modelo.esTorneo ? nil : .oro)

                HStack(spacing: 10) {
                    Image(systemName: "cube.transparent").font(.system(size: 22))
                        .accessibilityHidden(true)
                    categoriaVisible(sala).font(.system(size: 16, weight: .semibold))
                }
                .tarjetaSala(diseno: diseno, semilla: 1525, acento: modelo.esTorneo ? nil : .lavanda)
            }

            VStack(alignment: .leading, spacing: 8) {
                if diseno.arteTorneoOnline && modelo.esTorneo {
                    SelloTorneo(color: arte.menta) {
                        HStack {
                            Label("Participantes", systemImage: "person.2")
                            Spacer(minLength: 0)
                        }
                        .font(diseno.tituloPanelTorneo)
                    }
                } else {
                    Text(modelo.esTorneo ? "Participantes" : "Jugadores").font(fuenteTituloSala)
                }
                ForEach(sala.participantes) { participante in
                    HStack(spacing: 12) {
                        if diseno.arteTorneoOnline && modelo.esTorneo {
                            SelloTorneo(color: participante.rol == .anfitrion ? arte.amarillo : arte.lavanda) {
                                Image(systemName: "person.crop.circle")
                            }
                            .accessibilityHidden(true)
                        } else { avatarSala(participante: true) }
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
        } else {
            Text(modelo.desconectada ? "Desconectado" : modelo.conectando ? "Conectando" : "Conectado")
                .font(.subheadline)
                .foregroundStyle(textoSecundario)
        }
        if modelo.desconectada {
            accion("Reconectar", id: "salas-reconectar", destacado: true, deshabilitado: modelo.conectando) {
                Task { await modelo.reconectar() }
            }
        }
        if modelo.esTorneo && sala.esAnfitrion {
            filaAccionesTorneo {
                accion("Iniciar torneo", id: "salas-empezar-ronda", destacado: true,
                       deshabilitado: !modelo.puedeIniciarPrimeraRonda) {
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
            } else {
                Text("Esperando al anfitrión")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(textoSecundario)
                    .frame(maxWidth: .infinity)
                    .accessibilityIdentifier("salas-esperando-anfitrion")
            }
            CederAnfitrionSalaView(modelo: modelo, diseno: diseno)
            CerrarSalaControl(modelo: modelo, diseno: diseno)
            accion("Salir de la sala", id: "salas-salir", destacado: false) {
                salirAlFormulario = true
                confirmarSalidaTerminal = true
            }
        }
    }

    @ViewBuilder
    private func accion(_ titulo: LocalizedStringKey, id: String, destacado: Bool, deshabilitado: Bool = false,
                        icono: String? = nil, anchoCompleto: Bool = false, accion: @escaping () -> Void) -> some View {
        let destructiva = id == "salas-salir"
        let acento: AcentoSalaAmigos = destructiva ? .coral : id == "salas-confirmar-union" ? .menta : destacado ? .oro : .azul
        let relleno = modelo.esTorneo ? nil : acento.relleno(diseno, oscuro: tema.colorScheme == .dark, destacado: true)
        if let relleno, diseno.usaAcentosAmigosPropios {
            Button(action: accion) { Text(titulo).frame(maxWidth: .infinity) }
                .buttonStyle(BotonAccionTematicoTorneo(diseno: diseno, color: relleno, amigos: true))
                .disabled(deshabilitado)
                .accessibilityIdentifier(id)
        } else if modelo.esTorneo && diseno.accionIlustradaTorneo {
            Button(action: accion) {
                Group {
                    if id == "salas-empezar-ronda" { Label(titulo, systemImage: "play.fill") }
                    else { Text(titulo) }
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(BotonAccionTematicoTorneo(diseno: diseno,
                         color: destructiva ? arte.coral : destacado ? arte.amarillo : arte.lavanda))
            .disabled(deshabilitado)
            .accessibilityIdentifier(id)
        } else {
            switch diseno {
            case .retro:
                Button(action: accion) { Text(titulo).frame(maxWidth: .infinity) }
                    .buttonStyle(BotonRetro(relleno: relleno ?? (destructiva ? paleta.coral : destacado ? paleta.naranja : nil)))
                    .disabled(deshabilitado)
                    .accessibilityIdentifier(id)
            case .horizonte:
                Button(action: accion) { Text(titulo).frame(maxWidth: .infinity) }
                    .buttonStyle(BotonHorizonte(estilo: destructiva ? .destructivo : destacado ? .primario : .secundario,
                                                 rellenoSala: relleno, tintaSala: relleno.map { _ in acento.tinta }))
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
                Button(titulo, action: accion)
                    .buttonStyle(BotonDiario(tinta: destructiva || destacado ? .bermellon : nil, relleno: destacado, anchoCompleto: true, papelNeutro: destructiva))
                    .disabled(deshabilitado)
                    .accessibilityIdentifier(id)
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
    var fondo: Color { mezclar(tema.fondo, con: oscura ? .black : .white, proporcion: oscura ? 0.10 : 0.48) }
    var panel: Color { mezclar(tema.superficie, con: .white, proporcion: oscura ? 0.035 : 0.48) }
    var campo: Color { mezclar(panel, con: tema.acento, proporcion: oscura ? 0.09 : 0.06) }
    var realce: Color { mezclar(panel, con: tema.acento, proporcion: oscura ? 0.18 : 0.14) }
    var borde: Color { tema.linea.opacity(oscura ? 0.48 : 0.30) }
    var secundario: Color { tema.texto.opacity(oscura ? 0.76 : 0.70) }
    var tintaAcento: Color { oscura ? tema.acento : mezclar(tema.acento, con: tema.texto, proporcion: 0.32) }
    var peligro: Color { oscura ? Color(red: 1, green: 0.56, blue: 0.55) : Color(red: 0.68, green: 0.13, blue: 0.18) }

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

    func body(content: Content) -> some View {
        let colores = PaletaSalaClasica(tema: tema)
        let boton = content.font(.subheadline.weight(.semibold))
            .foregroundStyle(destacado ? tema.textoSobreAcento : peligro ? colores.peligro : colores.tintaAcento)
            .controlSize(.large)
        if #available(iOS 26, *) {
            if destacado {
                boton.tint(tema.acento).buttonStyle(.glassProminent)
            } else {
                boton.tint(peligro ? colores.peligro.opacity(0.13) : colores.realce).buttonStyle(.glass)
            }
        } else if destacado {
            boton.tint(tema.acento).buttonStyle(.borderedProminent)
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

extension View {
    func tarjetaSala(diseno: DisenoApp, semilla: Int = 1501, acento: AcentoSalaAmigos? = nil) -> some View {
        modifier(TarjetaSala(diseno: diseno, semilla: semilla, acento: acento))
    }

}

private struct TarjetaSala: ViewModifier {
    let diseno: DisenoApp
    let semilla: Int
    let acento: AcentoSalaAmigos?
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
            content.padding(16).frame(maxWidth: .infinity, alignment: .leading).cajaRetro(acento?.relleno(diseno, oscuro: paleta.oscura), radio: 12, desplazamiento: 2)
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
            case .lavanda: (0xD8C9FA, 0xF0EAFB, 0x302743)
            case .menta: (0xBDECCE, 0xE6F7EB, 0x203A34)
            case .oro: (0xFFE282, 0xFFF3CC, 0x413521)
            case .coral: (0xFFBFC5, 0xFCE7E9, 0x442A38)
            case .azul: (0xBFD7FF, 0xE8F0FF, 0x243653)
            }
        case .terminal:
            colores = switch self {
            case .lavanda: (0xB5CCF5, 0xE6EDFA, 0x293449)
            case .menta: (0xB4D9A2, 0xE8F1E2, 0x293A30)
            case .oro: (0xF0CB83, 0xF7EDD7, 0x423624)
            case .coral: (0xEFB2B7, 0xF9E7E8, 0x432C34)
            case .azul: (0x9CDCD3, 0xE1F2EF, 0x223B41)
            }
        case .diario:
            colores = switch self {
            case .lavanda: (0xCADAF4, 0xE9EDF5, 0x2D3548)
            case .menta: (0xBDE6D0, 0xE8F2E8, 0x2C3B31)
            case .oro: (0xF2CD81, 0xF8EED6, 0x423624)
            case .coral: (0xF1B3A5, 0xF8E8E0, 0x442D2A)
            case .azul: (0xC3DBEE, 0xE5EFF5, 0x283747)
            }
        case .arcade:
            colores = switch self {
            case .lavanda: (0xB9A9FF, 0xECE5FF, 0x302450)
            case .menta: (0x9DE982, 0xE9F7D3, 0x223A35)
            case .oro: (0xFFDA35, 0xFFF2BA, 0x473A24)
            case .coral: (0xFF91BD, 0xFFE3ED, 0x47283F)
            case .azul: (0x73E0FF, 0xDBF3FF, 0x223559)
            }
        case .ticket:
            colores = switch self {
            case .lavanda: (0xC7D3FF, 0xE8ECFB, 0x312E4A)
            case .menta: (0xB1E5CC, 0xE5F5ED, 0x243C36)
            case .oro: (0xFFE19A, 0xFFF3D3, 0x463824)
            case .coral: (0xF6B6BD, 0xFCE7EA, 0x46303E)
            case .azul: (0xBBCFEB, 0xE5EDF8, 0x26354A)
            }
        case .plano:
            colores = switch self {
            case .lavanda: (0xC5CFFF, 0xE6EAFC, 0x2C3358)
            case .menta: (0xA0E4D0, 0xDFF5EE, 0x233F49)
            case .oro: (0xFFDF8E, 0xFFF3D3, 0x423A34)
            case .coral: (0xFFB5B1, 0xFCE7EA, 0x462D47)
            case .azul: (0x91DAF9, 0xDFF1FC, 0x223E5A)
            }
        case .retro, .horizonte:
            colores = switch self {
            case .lavanda: (0xDED2FA, 0xF2EAFB, 0x352950)
            case .menta: (0xAEE8CE, 0xE6F6EE, 0x1D413C)
            case .oro: (0xFFDC89, 0xFFF2D8, 0x473522)
            case .coral: (0xFFB5AE, 0xFCE8E5, 0x492B3B)
            case .azul: (0xB9DBFF, 0xE9F2FD, 0x253A5A)
            }
        default:
            return nil
        }
        if diseno == .ticket && oscuro && destacado {
            let tintaOscura: Int = switch self {
            case .lavanda: 0x443C6A
            case .menta: 0x285044
            case .oro: 0x554229
            case .coral: 0x603144
            case .azul: 0x2C4561
            }
            return color(tintaOscura)
        }
        if destacado { return color(colores.0) }
        if oscuro { return color(colores.2) }
        return color(diseno == .retro ? colores.0 : colores.1)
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
