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
    @State private var mostrarCompetir = false
    @State private var simuladorAbierto = false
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
        NavigationStack {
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
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(isPresented: $mostrarCompetir) {
                pantallaCompetir
            }
        }
        .environment(\.temaApp, temaEfectivo)
        .environment(\.retro, PaletaRetro(oscura: esquemaActivo == .dark))
        .environment(\.horizonte, PaletaHorizonte(oscura: esquemaActivo == .dark))
        .environment(\.plumon, PaletaPlumon(oscura: esquemaActivo == .dark))
        .aparienciaTerminal(temaEfectivo)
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
        .habilitarMovimiento(true)
    }

    private var pantallaCompetir: some View {
        let esquema = esquemaActivo
        return Group {
            if simuladorAbierto {
                CompetenciasView(simulador: simulador, diseno: disenoApp)
            } else {
                MenuCompetirView(simulador: simulador, diseno: disenoApp) {
                    simuladorAbierto = true
                }
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .environment(\.temaApp, temaEfectivo)
        .environment(\.colorScheme, esquema)
        .environment(\.retro, PaletaRetro(oscura: esquema == .dark))
        .environment(\.horizonte, PaletaHorizonte(oscura: esquema == .dark))
        .environment(\.plumon, PaletaPlumon(oscura: esquema == .dark))
        .aparienciaTerminal(temaEfectivo)
    }

    private func abrirCompetencia() {
        simuladorAbierto = false
        mostrarCompetir = true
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
        DockClasico(seleccion: MovimientoPestanas.seleccion(pestana, movimiento: $movimientoPestanas),
                    opciones: PestanaCuvoTimer.opcionesDock, tema: temaEfectivo) { destino in
            pantallaClasica(destino)
                .entradaPestana(destino, movimiento: movimientoPestanas)
        }
        .background(temaEfectivo.fondo.ignoresSafeArea())
        .foregroundStyle(temaEfectivo.texto)
        .environment(\.temaApp, temaEfectivo)
        .environment(\.colorScheme, temaEfectivo.colorScheme)
    }

    @ViewBuilder
    private func pantallaClasica(_ destino: PestanaCuvoTimer) -> some View {
        switch destino {
        case .cronometro: CronometroView(vm: vm, abrirCompetencia: abrirCompetencia)
        case .tiempos: ListaTiemposView(vm: vm)
        case .estadisticas: EstadisticasView(vm: vm)
        case .sesiones: CategoriasView(vm: vm)
        case .ajustes: AjustesView(vm: vm)
        }
    }
}

#Preview {
    ContentView()
}
