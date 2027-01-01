import SwiftUI
import UIKit

@MainActor let preferenciasSuperficieSplits = UserDefaults(suiteName: "CuvoTimer.PracticaSplits")

struct PracticaSplitsView: View {
    var diseno: DisenoApp = .clasico

    private enum Pestana: CaseIterable {
        case cronometro, tiempos, estadisticas, sesiones, ajustes
    }

    @Environment(\.dismiss) private var cerrar
    @Environment(\.scenePhase) private var escena
    @Environment(\.temaApp) private var temaEntorno
    @StateObject private var modelo = PracticaSplitsModelo()
    @State private var pestana = Pestana.cronometro
    @State private var movimientoPestanas = MovimientoPestanas<Pestana>()
    @State private var confirmarSalida = false
    @State private var mostrarFormulario = false
    @State private var mostrarSelectorTema = false
    @AppStorage("splits.inspeccion") private var inspeccion = AjustesInicioCronometro.inspeccionPredeterminada
    @AppStorage("splits.mantener") private var mantener = AjustesInicioCronometro.mantenerPredeterminado
    @AppStorage("splits.espera") private var espera = AjustesInicioCronometro.esperaPredeterminada
    @AppStorage("splits.mostrarMezcla") private var mostrarMezcla = AjustesInicioCronometro.mostrarScramblePredeterminado
    @AppStorage("splits.tamanoTimer") private var tamanoTimer = AjustesInicioCronometro.tamanoTimerPredeterminado
    @AppStorage(AjustesInicioCronometro.claveFuenteTimer)
    private var fuenteTimer = AjustesInicioCronometro.fuenteTimerPredeterminada
    @AppStorage("splits.tamanoScramble") private var tamanoScramble = AjustesInicioCronometro.tamanoScramblePredeterminado
    @AppStorage(AjustesInicioCronometro.claveFuenteScramble)
    private var fuenteScramble = AjustesInicioCronometro.fuenteScramblePredeterminada
    @AppStorage(AjustesInicioCronometro.claveOcultarTiempo, store: preferenciasSuperficieSplits)
    private var ocultarTiempo = AjustesInicioCronometro.ocultarTiempoPredeterminado
    @AppStorage("temaDelSistema") private var temaDelSistema = true
    @AppStorage("temaApp") private var paletaPrincipal: TemaApp = .claro
    @AppStorage("splits.temaApp", store: preferenciasSuperficieSplits) private var idTemaSplits = ""
    @AppStorage("splits.varianteRetro", store: preferenciasSuperficieSplits) private var idRetroSplits = ""
    @AppStorage("splits.varianteHorizonte", store: preferenciasSuperficieSplits) private var idHorizonteSplits = ""
    @AppStorage("splits.variantePlumon", store: preferenciasSuperficieSplits) private var idPlumonSplits = ""
    @AppStorage("splits.varianteDiario", store: preferenciasSuperficieSplits) private var idDiarioSplits = ""
    @AppStorage("splits.varianteTicket", store: preferenciasSuperficieSplits) private var idTicketSplits = ""
    @AppStorage("splits.varianteArcade", store: preferenciasSuperficieSplits) private var idArcadeSplits = ""
    @AppStorage("splits.variantePlano", store: preferenciasSuperficieSplits) private var idPlanoSplits = ""
    @AppStorage("splits.varianteTerminal", store: preferenciasSuperficieSplits) private var idTerminalSplits = ""
    @AppStorage(AparienciaDiseno.claveVarianteHorizonte) private var horizontePrincipal = VarianteHorizonte.sistema
    @AppStorage(AparienciaDiseno.claveVariantePlumon) private var plumonPrincipal = VariantePlumon.sistema
    @AppStorage(AparienciaDiseno.claveVarianteDiario) private var diarioPrincipal = VarianteHorizonte.sistema
    @AppStorage(AparienciaDiseno.claveVarianteTicket) private var ticketPrincipal = VarianteHorizonte.sistema
    @AppStorage(AparienciaDiseno.claveVarianteArcade) private var arcadePrincipal = VarianteHorizonte.sistema
    @AppStorage(AparienciaDiseno.claveVariantePlano) private var planoPrincipal = VarianteHorizonte.sistema
    @AppStorage(AparienciaDiseno.claveVarianteTerminal) private var terminalPrincipal = VarianteHorizonte.sistema
    @AppStorage(AparienciaDiseno.claveRetroSistema) private var retroSistema = true
    @AppStorage(AparienciaRetro.claveOscura) private var retroOscuro = false

    private var paletaSplits: TemaApp? {
        TemaApp.temasClasicos.first { $0.rawValue == idTemaSplits }
    }

    private var temaPrincipal: TemaApp {
        if TemaApp.temasClasicos.contains(temaEntorno) { return temaEntorno }
        return temaDelSistema ? (temaEntorno.colorScheme == .dark ? .oscuro : .claro) : paletaPrincipal
    }

    private var seleccionTema: TemaApp? {
        if idTemaSplits == "sistema" { return nil }
        return paletaSplits ?? (temaDelSistema ? nil : temaPrincipal)
    }

    private var tema: TemaApp {
        if diseno == .clasico, let seleccionTema { return seleccionTema }
        let oscuro = (diseno == .clasico ? esquemaSistema : (variante.wrappedValue.colorScheme ?? esquemaSistema)) == .dark
        switch diseno {
        case .diario: return oscuro ? .diarioOscuro : .diarioClaro
        case .ticket: return oscuro ? .ticketOscuro : .ticketClaro
        case .arcade: return oscuro ? .arcadeOscuro : .arcadeClaro
        case .plano: return oscuro ? .planoOscuro : .planoClaro
        case .terminal: return oscuro ? .terminalOscuro : .terminalClaro
        default: return oscuro ? .oscuro : .claro
        }
    }

    private var esquemaSistema: ColorScheme {
        let pantalla = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first?.screen
        return pantalla?.traitCollection.userInterfaceStyle == .dark ? .dark : .light
    }

    private var variante: Binding<VarianteHorizonte> {
        let valor: Binding<String>
        let principal: VarianteHorizonte
        switch diseno {
        case .retro:
            valor = $idRetroSplits
            principal = retroSistema ? .sistema : (retroOscuro ? .oscuro : .claro)
        case .plumon:
            valor = $idPlumonSplits
            principal = VarianteHorizonte(rawValue: plumonPrincipal.rawValue) ?? .sistema
        case .diario:
            valor = $idDiarioSplits
            principal = diarioPrincipal
        case .ticket:
            valor = $idTicketSplits
            principal = ticketPrincipal
        case .arcade:
            valor = $idArcadeSplits
            principal = arcadePrincipal
        case .plano:
            valor = $idPlanoSplits
            principal = planoPrincipal
        case .terminal:
            valor = $idTerminalSplits
            principal = terminalPrincipal
        default:
            valor = $idHorizonteSplits
            principal = horizontePrincipal
        }
        return Binding(get: { VarianteHorizonte(rawValue: valor.wrappedValue) ?? principal },
                       set: { valor.wrappedValue = $0.rawValue })
    }

    var body: some View {
        NavigationStack {
            Group {
                switch modelo.carga {
                case .pendiente, .cargando:
                    ProgressView("Abriendo práctica por splits…")
                case .error:
                    ContentUnavailableView {
                        Label("No se pudo abrir la práctica por splits.", systemImage: "tray")
                    } actions: {
                        Button("Reintentar") { Task { await modelo.cargar() } }
                    }
                case .listo:
                    pestanas
                }
            }
            .animarMovimiento(.contenido, valor: modelo.carga)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .overlay(alignment: .topLeading) {
                if pestana == .cronometro, modelo.carga == .listo, modelo.sesion == nil {
                    salidaSobreCronometro
                        .disabled(modelo.guardando)
                        .padding(.top, BarraSuperiorCronometro.margenSuperior)
                        .padding(.leading, 18)
                }
            }
            .background(tema.fondo.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .fondoNavegacion(tema)
        }
        .foregroundStyle(tema.texto)
        .tint(tema.acento)
        .task { await modelo.cargar() }
        .onChange(of: escena) { _, fase in
            if fase == .background, modelo.timerState.intentoActivo {
                modelo.cancelarIntento()
                modelo.prepararScramble()
            }
        }
        .hojaTerminal(presentada: $mostrarFormulario, tema: tema) {
            FormularioSesionSplits(diseno: diseno) { sesion in
                modelo.crearSesion(sesion)
                pestana = .cronometro
                mostrarFormulario = false
            }
        }
        .sheet(isPresented: $mostrarSelectorTema) {
            TemaSelectorView(seleccionPersonalizada: Binding(
                get: { seleccionTema },
                set: { idTemaSplits = $0?.rawValue ?? "sistema" }
            ))
        }
        .alert("¿Salir de la práctica por splits?", isPresented: $confirmarSalida) {
            Button("Seguir practicando", role: .cancel) {}
            Button("Salir", role: .destructive) {
                modelo.cancelarIntento()
                cerrar()
            }
        } message: {
            if modelo.cambiosSinGuardar {
                Text("Se perderán los cambios que no se pudieron guardar.")
            } else {
                Text("El intento en curso no se guardará.")
            }
        }
        .alert("No se pudieron guardar los cambios", isPresented: $modelo.avisoGuardado) {
            Button("Reintentar", action: modelo.guardar)
            Button("Cancelar", role: .cancel) {}
        }
        .alert("Historial de splits recuperado", isPresented: $modelo.avisoRecuperacion) {
            Button("Aceptar", role: .cancel) {}
        } message: {
            Text("Se conservó una copia del archivo dañado y se abrió un historial nuevo.")
        }
        .environment(\.temaApp, tema)
        .environment(\.disenoParcialesSplits, diseno)
        .environment(\.visitaCronometroPrincipal, nil)
        .environment(\.colorScheme, tema.colorScheme)
        .environment(\.retro, PaletaRetro(oscura: tema.colorScheme == .dark))
        .environment(\.horizonte, PaletaHorizonte(oscura: tema.colorScheme == .dark))
        .environment(\.plumon, PaletaPlumon(oscura: tema.colorScheme == .dark))
        .preferredColorScheme(tema.colorScheme)
    }

    private static let opcionesDock: [OpcionDock<Pestana>] = [
        OpcionDock(id: .cronometro, funcion: .cronometro),
        OpcionDock(id: .tiempos, funcion: .tiempos),
        OpcionDock(id: .estadisticas, funcion: .estadisticas),
        OpcionDock(id: .sesiones, funcion: .sesiones),
        OpcionDock(id: .ajustes, funcion: .ajustes),
    ]

    @ViewBuilder private var pestanas: some View {
        switch diseno {
        case .retro:
            DockRetro(seleccion: $pestana, opciones: Self.opcionesDock,
                      intentoActivo: modelo.timerState.intentoActivo, corriendo: modelo.timerState.estaCorriendo,
                      pantalla: pantalla)
        case .horizonte:
            DockHorizonte(seleccion: MovimientoPestanas.seleccion($pestana, movimiento: $movimientoPestanas),
                          opciones: Self.opcionesDock, paleta: PaletaHorizonte(oscura: tema.colorScheme == .dark)) { destino in
                pantalla(destino)
                    .entradaPestana(destino, movimiento: movimientoPestanas)
            }
        case .plumon:
            DockPlumon(seleccion: $pestana, opciones: Self.opcionesDock,
                       intentoActivo: modelo.timerState.intentoActivo,
                       corriendo: modelo.timerState.estaCorriendo, pantalla: pantalla)
        case .diario, .ticket, .arcade, .plano, .terminal:
            DockFlotanteCronometro(diseno: diseno, seleccion: $pestana, opciones: Self.opcionesDock,
                                    intentoActivo: modelo.timerState.intentoActivo,
                                    corriendo: modelo.timerState.estaCorriendo,
                                    tocarCronometro: modelo.detenerResolucion, pantalla: pantalla)
        default:
            DockClasico(seleccion: MovimientoPestanas.seleccion($pestana, movimiento: $movimientoPestanas),
                    opciones: Self.opcionesDock, tema: tema) { destino in
            pantalla(destino)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(tema.fondo.ignoresSafeArea())
                .entradaPestana(destino, movimiento: movimientoPestanas)
            }
        }
    }

    @ViewBuilder
    private func pantalla(_ destino: Pestana) -> some View {
        if diseno != .clasico {
            switch destino {
            case .cronometro:
                cronometro
            case .tiempos:
                tiempos
            case .estadisticas:
                estadisticas
            case .sesiones:
                switch diseno {
                case .retro:
                    SesionesRetroSplits(modelo: modelo) { mostrarFormulario = true }
                case .plumon:
                    PlumonSesiones(vm: modelo) { mostrarFormulario = true }
                case .diario, .ticket, .arcade, .plano, .terminal:
                    CategoriasView(vm: modelo) { mostrarFormulario = true }
                default:
                    SesionesHorizonteSplits(modelo: modelo) { mostrarFormulario = true }
                }
            case .ajustes:
                switch diseno {
                case .retro: RetroAjustes(varianteSplits: variante)
                case .plumon:
                    PlumonAjustes(varianteSplits: Binding(
                        get: { VariantePlumon(rawValue: variante.wrappedValue.rawValue) ?? .sistema },
                        set: { variante.wrappedValue = VarianteHorizonte(rawValue: $0.rawValue) ?? .sistema }
                    ))
                case .diario, .ticket, .arcade, .plano, .terminal: AjustesView(varianteSplits: variante)
                default: HorizonteAjustes(varianteSplits: variante)
                }
            }
        } else {
        switch destino {
        case .cronometro:
            cronometro
        case .tiempos:
            tiempos
        case .estadisticas:
            estadisticas
        case .sesiones:
            CategoriasView(vm: modelo) { mostrarFormulario = true }
        case .ajustes:
            ajustes
        }
        }
    }

    private var parcialesPorIntento: [UUID: [ParcialIntentoSplits]] {
        Dictionary((modelo.sesion?.intentos ?? []).map { ($0.id, $0.desglose) },
                   uniquingKeysWith: { _, reciente in reciente })
    }

    private var estadisticas: some View {
        Group {
            switch diseno {
            case .clasico: EstadisticasSplitsView(sesion: modelo.sesion)
            case .terminal:
                EstadisticasView(vm: modelo, sesionSplits: modelo.sesion.flatMap {
                    $0.intentosComparables.isEmpty ? nil : $0
                })
            case .retro, .horizonte: EstadisticasTematicasSplits(diseno: diseno, modelo: modelo)
            default: EstadisticasCompartidasSplits(diseno: diseno, modelo: modelo)
            }
        }
        .environment(\.parcialesSplits, parcialesPorIntento)
        .environment(\.filasEstadisticasSplits, true)
    }

    private var tiempos: some View {
        Group {
            switch diseno {
            case .clasico: TiemposSplitsView(sesion: modelo.sesion)
            case .plumon: PlumonTiempos(vm: modelo, soloLectura: true, mostrarAccionesSinEdicion: true)
            case .diario, .ticket, .arcade, .plano, .terminal: ListaTiemposView(vm: modelo, soloLectura: true, mostrarAccionesSinEdicion: true)
            default: TiemposTematicosSplits(diseno: diseno, modelo: modelo)
            }
        }
        .environment(\.parcialesSplits, parcialesPorIntento)
    }

    private var cronometro: some View {
        CronometroTematicoSplits(diseno: diseno, modelo: modelo,
            ajustes: AjustesCronometroTematico(inspeccion: inspeccion, ocultarTiempo: ocultarTiempo, mantener: mantener,
                espera: AjustesInicioCronometro.esperaValida(espera), mostrarScramble: mostrarMezcla, tamanoScramble: tamanoScramble, tamanoTimer: tamanoTimer),
            botonSalir: BotonSalidaTematicaSplits(diseno: diseno, salir: solicitarSalida))
    }

    @ViewBuilder private var salidaSobreCronometro: some View {
        let boton = BotonSalidaTematicaSplits(diseno: diseno, salir: solicitarSalida)
        if diseno == .clasico {
            boton.fondoControlesCabecera().labelStyle(.iconOnly).buttonStyle(.borderless)
        } else {
            boton
        }
    }

    private func solicitarSalida() {
        if modelo.timerState.intentoActivo || modelo.cambiosSinGuardar { confirmarSalida = true }
        else { cerrar() }
    }
    private var ajustes: some View {
        ListaAjustesClasica {
            Section("APARIENCIA") {
                Button { mostrarSelectorTema = true } label: {
                    AjustesFilaValor(titulo: "Tema de la app", valor: seleccionTema == nil ? "Sistema" : LocalizedStringKey(tema.nombre),
                                     muestraIndicador: true)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("splits-selector-tema")
                .filaAjustes(tema)
            }
            TextoSeccion(mostrarScramble: $mostrarMezcla, tamanoScramble: $tamanoScramble,
                         fuenteScramble: .constant(fuenteScramble), muestraFuenteScramble: false)
            TemporizadorSeccion(inspeccionActivada: $inspeccion, ocultarTiempo: $ocultarTiempo, tamanoTimer: $tamanoTimer,
                                fuenteTimer: .constant(fuenteTimer), mantenerParaIniciar: $mantener,
                                tiempoEspera: Binding(get: { AjustesInicioCronometro.esperaValida(espera) }, set: { espera = AjustesInicioCronometro.esperaValida($0) }),
                                muestraFuenteTimer: false, muestraVibracion: false)
            if modelo.cambiosSinGuardar {
                Button("Reintentar guardado", action: modelo.guardar)
                    .disabled(modelo.guardando)
                    .filaTema(tema)
            }
        }
        .scrollContentBackground(.hidden)
    }

}
