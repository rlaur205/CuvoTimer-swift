import SwiftUI

enum PestanaCuvoTimer: CaseIterable {
    case cronometro, tiempos, estadisticas, sesiones, ajustes
    
}

extension EnvironmentValues {
    @Entry var visitaCronometroPrincipal: Binding<UUID?>? = nil
}

struct ContentView: View {
    @ObservedObject var vm: RubikViewModel
    @ObservedObject private var simulador: SimuladorCompetencia
    @StateObject private var cuenta = CuentaViewModel()
    @AppStorage("temaApp") private var temaElegido: TemaApp = .claro
    @AppStorage("temaDelSistema") private var temaDelSistema = true
    @AppStorage(AparienciaDiseno.claveDiseno) private var disenoApp: DisenoApp = .clasico
    @AppStorage(AparienciaRetro.claveOscura) private var retroOscuro = false
    @AppStorage(AparienciaDiseno.claveRetroSistema) private var retroDelSistema = true
    @AppStorage(AparienciaDiseno.claveVarianteHorizonte) private var varianteHorizonte: VarianteHorizonte = .sistema
    @AppStorage(AparienciaDiseno.claveVariantePlumon) private var variantePlumon: VariantePlumon = .sistema
    @AppStorage(AparienciaDiseno.claveVariantePlano) private var variantePlano: VarianteHorizonte = .sistema
    @AppStorage(AparienciaDiseno.claveVarianteTicket) private var varianteTicket: VarianteHorizonte = .sistema
    @AppStorage(AparienciaDiseno.claveVarianteArcade) private var varianteArcade: VarianteHorizonte = .sistema
    @AppStorage(AparienciaDiseno.claveVarianteDiario) private var varianteDiario: VarianteHorizonte = .sistema
    @AppStorage(AparienciaDiseno.claveVarianteTerminal) private var varianteTerminal: VarianteHorizonte = .sistema
    @AppStorage(AjustesInicioCronometro.claveInspeccion)
    private var inspeccionActivada = AjustesInicioCronometro.inspeccionPredeterminada
    @AppStorage(IdiomaAjuste.clave) private var idiomaElegido: IdiomaAjuste = .sistema
    @State private var pestanaActual: PestanaCuvoTimer = .cronometro
    @State private var visitaCronometro = UUID()
    @State private var movimientoPestanas = MovimientoPestanas<PestanaCuvoTimer>()
    @State private var mostrarCompetencia = false
    @State private var mostrarMenuCompetir = false
    @State private var simuladorTerminalAbierto = false
    @State private var abrirSimuladorAlCerrar = false
    @Environment(\.colorScheme) private var colorScheme

    init(vm: RubikViewModel = RubikViewModel(), simulador: SimuladorCompetencia = SimuladorCompetencia()) {
        self.vm = vm
        self.simulador = simulador
    }

    private var temaEfectivo: TemaApp {
        if disenoApp == .terminal { return PaletaTerminal(oscura: esquemaActivo == .dark).tema }
        if disenoApp == .plano { return PaletaPlano(oscura: esquemaActivo == .dark).tema }
        if disenoApp == .ticket { return PaletaTicket(oscura: esquemaActivo == .dark).tema }
        if disenoApp == .arcade { return PaletaArcade(oscura: esquemaActivo == .dark).tema }
        if disenoApp == .diario { return PaletaDiario(oscura: esquemaActivo == .dark).tema }
        guard temaDelSistema else { return temaElegido }
        return colorScheme == .dark ? .oscuro : .claro
    }

    private var sigueSistema: Bool {
        switch disenoApp {
        case .clasico: temaDelSistema
        case .retro: retroDelSistema
        case .horizonte: varianteHorizonte == .sistema
        case .plumon: variantePlumon == .sistema
        case .terminal: varianteTerminal == .sistema
        case .diario: varianteDiario == .sistema
        case .plano: variantePlano == .sistema
        case .ticket: varianteTicket == .sistema
        case .arcade: varianteArcade == .sistema
        }
    }

    private var esquemaManual: ColorScheme {
        switch disenoApp {
        case .clasico: temaElegido.colorScheme
        case .retro: retroOscuro ? .dark : .light
        case .horizonte: varianteHorizonte.colorScheme ?? colorScheme
        case .plumon: variantePlumon.colorScheme ?? colorScheme
        case .diario: varianteDiario.colorScheme ?? colorScheme
        case .plano: variantePlano.colorScheme ?? colorScheme
        case .ticket: varianteTicket.colorScheme ?? colorScheme
        case .arcade: varianteArcade.colorScheme ?? colorScheme
        case .terminal: varianteTerminal.colorScheme ?? colorScheme
        }
    }

    private var esquemaActivo: ColorScheme {
        switch disenoApp {
        case .diario: varianteDiario.colorScheme ?? colorScheme
        case .plano: variantePlano.colorScheme ?? colorScheme
        case .ticket: varianteTicket.colorScheme ?? colorScheme
        case .arcade: varianteArcade.colorScheme ?? colorScheme
        case .clasico: temaEfectivo.colorScheme
        case .retro: retroDelSistema ? colorScheme : (retroOscuro ? .dark : .light)
        case .horizonte: varianteHorizonte.colorScheme ?? colorScheme
        case .plumon: variantePlumon.colorScheme ?? colorScheme
        case .terminal: varianteTerminal.colorScheme ?? colorScheme
        }
    }

    private var pestana: Binding<PestanaCuvoTimer> {
        Binding(get: { pestanaActual }, set: { nueva in
            guard nueva != pestanaActual, !vm.timerState.intentoActivo else { return }
            if pestanaActual == .cronometro { visitaCronometro = UUID() }
            pestanaActual = nueva
        })
    }

    var body: some View {
        Group {
            switch vm.cargaHistorial {
            case .pendiente, .cargando:
                ProgressView("Abriendo historial…")
            case .error:
                ContentUnavailableView {
                    Label("No se pudo abrir el historial de práctica.", systemImage: "tray")
                } actions: {
                    Button("Reintentar") { Task { await vm.cargarHistorial() } }
                }
            case .listo:
                interfazDiseno
                    .environment(\.visitaCronometroPrincipal, Binding(
                        get: { pestanaActual == .cronometro ? visitaCronometro : nil },
                        set: { _ in }
                    ))
                    .transaction(value: vm.timerState.intentoActivo) {
                        if !inspeccionActivada && vm.timerState.intentoActivo {
                            $0.animation = nil
                            $0.disablesAnimations = true
                        }
                    }
                    .transaction {
                        if vm.timerState.enInspeccion {
                            $0.animation = nil
                            $0.disablesAnimations = true
                        }
                    }
            }
        }
        .animarMovimiento(.contenido, valor: vm.cargaHistorial)
        .task { await vm.cargarHistorial() }
        .task { await simulador.cargarHistorial() }
        .environmentObject(cuenta)
        .task { await cuenta.restaurarSesion() }
        .onOpenURL { InicioProveedorCuenta.manejarURL($0) }
        .environment(\.locale, idiomaElegido.locale)
        .preferredColorScheme(sigueSistema ? nil : esquemaManual)
        .alert("Historial de práctica", isPresented: Binding(
            get: { vm.avisoHistorial != nil },
            set: { if !$0 { vm.avisoHistorial = nil } }
        ), presenting: vm.avisoHistorial) { aviso in
            if aviso == .guardado {
                Button("Reintentar") { vm.reintentarGuardado() }
            }
            Button("Aceptar", role: .cancel) { vm.avisoHistorial = nil }
        } message: { aviso in
            switch aviso {
            case .recuperado: Text("El historial estaba dañado. Se conservó una copia y se abrió un historial nuevo.")
            case .guardado: Text("No se pudieron guardar los cambios del historial de práctica.")
            }
        }
        .pantallaOHoja(presentada: $mostrarMenuCompetir, pantallaCompleta: disenoApp == .terminal || disenoApp == .diario || disenoApp == .arcade || disenoApp == .ticket || disenoApp == .plano, alCerrar: {
            simuladorTerminalAbierto = false
            if abrirSimuladorAlCerrar {
                abrirSimuladorAlCerrar = false
                mostrarCompetencia = true
            }
        }) {
            let esquema = esquemaActivo
            Group {
                if (disenoApp == .terminal || disenoApp == .diario || disenoApp == .arcade || disenoApp == .ticket || disenoApp == .plano) && simuladorTerminalAbierto {
                    CompetenciasView(simulador: simulador, diseno: disenoApp)
                } else {
                    MenuCompetirView(simulador: simulador, diseno: disenoApp) {
                        if disenoApp == .terminal || disenoApp == .diario || disenoApp == .arcade || disenoApp == .ticket || disenoApp == .plano {
                            simuladorTerminalAbierto = true
                        } else {
                            abrirSimuladorAlCerrar = true
                            mostrarMenuCompetir = false
                        }
                    }
                }
            }
            .environmentObject(cuenta)
            .environment(\.locale, idiomaElegido.locale)
            .environment(\.temaApp, temaEfectivo)
            .environment(\.colorScheme, esquema)
            .environment(\.retro, PaletaRetro(oscura: esquema == .dark))
            .environment(\.horizonte, PaletaHorizonte(oscura: esquema == .dark))
            .environment(\.plumon, PaletaPlumon(oscura: esquema == .dark))
            .aparienciaTerminal(temaEfectivo)
        }
        .fullScreenCover(isPresented: $mostrarCompetencia) {
            let esquema = esquemaActivo
            CompetenciasView(simulador: simulador, diseno: disenoApp)
                .environment(\.locale, idiomaElegido.locale)
                .environment(\.temaApp, temaEfectivo)
                .environment(\.colorScheme, esquema)
                .environment(\.retro, PaletaRetro(oscura: esquema == .dark))
                .environment(\.horizonte, PaletaHorizonte(oscura: esquema == .dark))
                .environment(\.plumon, PaletaPlumon(oscura: esquema == .dark))
            .aparienciaTerminal(temaEfectivo)
        }
        .habilitarMovimiento(true)
    }

    private func abrirCompetencia() {
        if disenoApp == .terminal {
            cambiarPantallaTerminal { mostrarMenuCompetir = true }
        } else {
            mostrarMenuCompetir = true
        }
    }

    @ViewBuilder private var interfazDiseno: some View {
        switch disenoApp {
        case .clasico:
            interfazOriginal
        case .retro:
            RetroContenedor(vm: vm, abrirCompetencia: abrirCompetencia, pestana: pestana)
        case .horizonte:
            HorizonteContenedor(vm: vm, abrirCompetencia: abrirCompetencia, pestana: pestana)
        case .plumon:
            PlumonContenedor(vm: vm, abrirCompetencia: abrirCompetencia, pestana: pestana)
        case .plano:
            PlanoContenedor(vm: vm, abrirCompetencia: abrirCompetencia, pestana: pestana)
                .environment(\.temaApp, temaEfectivo)
                .environment(\.colorScheme, esquemaActivo)
        case .ticket:
            TicketContenedor(vm: vm, abrirCompetencia: abrirCompetencia, pestana: pestana)
                .environment(\.temaApp, temaEfectivo)
                .environment(\.colorScheme, esquemaActivo)
        case .arcade:
            ArcadeContenedor(vm: vm, abrirCompetencia: abrirCompetencia, pestana: pestana)
                .environment(\.temaApp, temaEfectivo)
                .environment(\.colorScheme, esquemaActivo)
        case .diario:
            DiarioContenedor(vm: vm, abrirCompetencia: abrirCompetencia, pestana: pestana)
                .environment(\.temaApp, temaEfectivo)
                .environment(\.colorScheme, esquemaActivo)
        case .terminal:
            TerminalContenedor(vm: vm, abrirCompetencia: abrirCompetencia, pestana: pestana, paleta: temaEfectivo.paletaTerminal)
        }
    }

    private var interfazOriginal: some View {
        TabView(selection: MovimientoPestanas.seleccion(pestana, movimiento: $movimientoPestanas)) {
            Group {
                CronometroView(vm: vm, abrirCompetencia: abrirCompetencia)
                    .entradaPestana(.cronometro, movimiento: movimientoPestanas)
                    .tabItem {
                        Image(systemName: "stopwatch.fill").accessibilityLabel("Cronómetro")
                    }
                    .tag(PestanaCuvoTimer.cronometro)

                ListaTiemposView(vm: vm)
                    .entradaPestana(.tiempos, movimiento: movimientoPestanas)
                    .tabItem {
                        Image(systemName: "tray").accessibilityLabel("Tiempos")
                    }
                    .tag(PestanaCuvoTimer.tiempos)

                EstadisticasView(vm: vm)
                    .entradaPestana(.estadisticas, movimiento: movimientoPestanas)
                    .tabItem {
                        Image(systemName: "chart.bar").accessibilityLabel("Estadísticas")
                    }
                    .tag(PestanaCuvoTimer.estadisticas)

                CategoriasView(vm: vm)
                    .entradaPestana(.sesiones, movimiento: movimientoPestanas)
                    .tabItem {
                        Image(systemName: "archivebox").accessibilityLabel("Sesiones")
                    }
                    .tag(PestanaCuvoTimer.sesiones)


                AjustesView(vm: vm)
                    .entradaPestana(.ajustes, movimiento: movimientoPestanas)
                    .tabItem {
                        Image(systemName: "gearshape")
                            .accessibilityLabel("Ajustes")
                            .accessibilityIdentifier("tab-ajustes")
                    }
                    .tag(PestanaCuvoTimer.ajustes)
            }
            .toolbarBackground(temaEfectivo.fondo, for: .tabBar)
            .toolbarBackground(.visible, for: .tabBar)
            .toolbarColorScheme(temaEfectivo.colorScheme, for: .tabBar)
        }
        .tint(temaEfectivo.acento)
        .background(temaEfectivo.fondo.ignoresSafeArea())
        .foregroundStyle(temaEfectivo.texto)
        .environment(\.temaApp, temaEfectivo)
        .environment(\.colorScheme, temaEfectivo.colorScheme)
    }
}

#Preview {
    ContentView()
}
