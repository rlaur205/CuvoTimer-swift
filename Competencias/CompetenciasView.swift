import SwiftUI

struct CompetenciasView: View {
    @ObservedObject var simulador: SimuladorCompetencia
    let diseno: DisenoApp
    private var estiloRetro: Bool { diseno == .retro }
    @State private var resumen: CompetenciaSimulada?
    @State private var mostrarHistorial = false
    @Environment(\.dismiss) private var cerrar
    @Environment(\.temaApp) private var tema
    @Environment(\.retro) private var paleta
    @Environment(\.horizonte) private var horizonte
    @Environment(\.plumon) private var plumon

    private var estiloHorizonte: Bool { diseno == .horizonte }
    private var estiloPlumon: Bool { diseno == .plumon }
    private var rondaPendiente: RondaCompetencia? {
        guard simulador.activa?.rondaListaParaConfirmar == true else { return nil }
        return simulador.activa?.rondaActual
    }

    private var mostrarTarjeta: Bool { rondaPendiente != nil || resumen != nil }
    private var fondo: Color {
        switch diseno {
        case .clasico, .terminal, .diario, .arcade, .ticket, .plano: tema.fondo
        case .retro: paleta.fondo
        case .horizonte: horizonte.fondo
        case .plumon: plumon.fondo
        }
    }

    var body: some View {
        NavigationStack {
            GeometryReader { geometria in
                ZStack {
                    pantalla
                        .allowsHitTesting(!mostrarTarjeta)
                        .accessibilityHidden(mostrarTarjeta)

                    if mostrarTarjeta {
                        if estiloHorizonte {
                            HorizontePaisajeView(modo: .completo(atenuado: true))
                        }
                        Color.black.opacity(diseno == .terminal ? 0.60 : estiloHorizonte ? 0.25 : (estiloPlumon ? (plumon.oscura ? 0.72 : 0.42) : 0.46)).ignoresSafeArea()
                        ViewThatFits(in: .vertical) {
                            tarjeta.fixedSize(horizontal: false, vertical: true)
                            ScrollView { tarjeta }
                                .scrollBounceBehavior(.basedOnSize)
                        }
                            .frame(maxWidth: diseno == .terminal ? 500 : 390)
                            .frame(maxHeight: max(0, geometria.size.height - 32))
                            .padding(.horizontal, 18)
                    }
                }
            }
            .disabled(simulador.guardando)
            .background {
                if diseno == .plano { FondoPlano(paleta: tema.paletaPlano).ignoresSafeArea() }
                else if diseno == .ticket { FondoTicket(paleta: tema.paletaTicket).ignoresSafeArea() }
                else if diseno == .arcade { FondoArcade(paleta: tema.paletaArcade).ignoresSafeArea() }
                else if diseno == .diario { FondoPapelDiario(paleta: tema.paletaDiario).ignoresSafeArea() }
                else { fondo.ignoresSafeArea() }
            }
            .foregroundStyle(estiloRetro ? paleta.texto : (estiloHorizonte ? horizonte.texto : (estiloPlumon ? plumon.tinta : tema.texto)))
            .tint(estiloRetro ? (paleta.oscura ? paleta.lima : paleta.tinta) : (estiloHorizonte ? horizonte.acento : (estiloPlumon ? plumon.azul : tema.acento)))
            .navigationDestination(isPresented: $mostrarHistorial) {
                HistorialCompetenciasView(
                    historial: simulador.historial,
                    diseno: diseno,
                    repetir: iniciar,
                    eliminar: { id in Task { await simulador.eliminarDelHistorial(id) } }
                )
                .disabled(simulador.guardando)
                .background(fondo.ignoresSafeArea())
                .toolbar(diseno == .terminal || diseno == .diario || diseno == .arcade || diseno == .ticket || diseno == .plano ? .hidden : .visible, for: .navigationBar)
                .toolbarBackground(estiloPlumon ? plumon.fondo : .clear, for: .navigationBar)
                .toolbarColorScheme(estiloPlumon ? (plumon.oscura ? .dark : .light) : nil, for: .navigationBar)
            }
        }
        .task { await simulador.cargarHistorial() }
        .onDisappear { simulador.cancelarIntentoEnCurso() }
        .alert("Competencias", isPresented: Binding(
            get: { simulador.aviso != nil },
            set: { if !$0 { simulador.aviso = nil } }
        )) {
            if simulador.intentoPendiente != nil {
                Button("Reintentar") {
                    simulador.aviso = nil
                    simulador.reintentarGuardado()
                }
            }
            Button("Aceptar", role: .cancel) { simulador.aviso = nil }
        } message: {
            if let aviso = simulador.aviso { Text(LocalizedStringKey(aviso.rawValue)) }
        }
    }

    @ViewBuilder
    private var pantalla: some View {
        if simulador.cargaHistorial != .listo {
            Group {
                if simulador.cargaHistorial == .error {
                    ContentUnavailableView {
                        Label("No se pudo abrir el historial de competencias.", systemImage: "tray")
                    } actions: {
                        Button("Reintentar") { Task { await simulador.cargarHistorial() } }
                    }
                } else {
                    ProgressView("Abriendo historial…")
                }
            }
            .navigationTitle("Competencia")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cerrar") { cerrar() } }
            }
        } else if let torneo = simulador.activa, let ronda = torneo.rondaActual {
            CronometroCompetenciaView(
                simulador: simulador, competencia: torneo, ronda: ronda, diseno: diseno,
                cerrar: { cerrar() }, mostrarHistorial: { mostrarHistorial = true }
            )
            .toolbar(.hidden, for: .navigationBar)
        } else {
            Group {
                if diseno == .terminal, resumen != nil {
                    tema.fondo
                } else {
                    ConfiguracionCompetenciaView(diseno: diseno, iniciar: iniciar)
                }
            }
                .navigationTitle("Competencia")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar(mostrarTarjeta || diseno == .terminal || diseno == .diario || diseno == .arcade || diseno == .ticket || diseno == .plano ? .hidden : .visible, for: .navigationBar)
                .safeAreaInset(edge: .top, spacing: 0) {
                    if diseno == .plano {
                        CabeceraPlano(titulo: "Simular torneo") { HerramientaPlano(titulo: "Cerrar", icono: "xmark") { cerrar() } }
                    } else if diseno == .ticket {
                        CabeceraTicket(titulo: "Simular torneo") {
                            BotonIconoTicket(titulo: "Cerrar", icono: "xmark") { cerrar() }
                        }
                    } else if diseno == .arcade {
                        CabeceraArcade(titulo: "Competencia") {
                            ArcadePulsador(titulo: "Historial", icono: "clock.arrow.circlepath", tinta: .amarillo) { mostrarHistorial = true }
                            ArcadePulsador(titulo: "Cerrar", icono: "xmark", tinta: .rojo) { cerrar() }
                        }
                    } else if diseno == .diario {
                        CabeceraDiario(titulo: "Competencia") {
                            SelloDiario(titulo: "Historial", icono: "clock.arrow.circlepath", tinta: .ocre) { mostrarHistorial = true }
                            SelloDiario(titulo: "Cerrar", icono: "xmark", tinta: .bermellon) { cerrar() }
                        }
                    } else if diseno == .terminal {
                        PestanaTerminal(titulo: Text("Competencia")) {
                            BotonTerminal("Historial", icono: "clock.arrow.circlepath", color: tema.paletaTerminal.oro) { mostrarHistorial = true }
                            Button("Cerrar") { cerrar() }
                                .font(TerminalFuente.media.font(12))
                                .padding(.horizontal, 14)
                                .frame(minHeight: 46)
                                .buttonStyle(.plain)
                                .overlay(alignment: .leading) { tema.linea.frame(width: 1) }
                        }
                    }
                }
                .toolbarBackground(estiloPlumon ? plumon.fondo : .clear, for: .navigationBar)
                .toolbarColorScheme(estiloPlumon ? (plumon.oscura ? .dark : .light) : nil, for: .navigationBar)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Cerrar") { cerrar() } }
                    ToolbarItem(placement: .primaryAction) {
                        Button("Historial", systemImage: "clock.arrow.circlepath") { mostrarHistorial = true }
                    }
                }
        }
    }

    private func iniciar(_ configuracion: ConfiguracionCompetencia) async -> Bool {
        guard await simulador.iniciar(configuracion) else { return false }
        resumen = nil
        mostrarHistorial = false
        return true
    }

    @ViewBuilder
    private var tarjeta: some View {
        if let resumen {
            TarjetaResumenCompetencia(
                competencia: resumen, diseno: diseno,
                cerrar: { self.resumen = nil },
                repetir: { Task { _ = await iniciar(resumen.configuracion) } }
            )
        } else if let activa = simulador.activa, let ronda = rondaPendiente {
            let esFinal = ronda.indice == activa.configuracion.cortes.count - 1
            VStack(spacing: 6) {
                TarjetaRondaCompetencia(
                    competencia: activa, ronda: ronda, diseno: diseno,
                    cambiarPenalizacion: { id, penalizacion in
                        Task { await simulador.cambiarPenalizacion(id, penalizacion) }
                    },
                    tituloAccion: esFinal || !activa.clasifica(ronda: ronda) ? "Ver resumen" : "Continuar",
                    accion: { Task { resumen = await simulador.confirmarRonda() } },
                    pausar: diseno == .terminal || diseno == .diario || diseno == .arcade || diseno == .ticket || diseno == .plano ? { cerrar() } : nil
                )
                if estiloPlumon {
                    Button("Pausar competencia") { cerrar() }
                        .buttonStyle(BotonPlumon(color: plumon.tinta, semilla: 1191))
                        .accessibilityIdentifier("pausar-competencia-ronda")
                } else if diseno != .terminal && diseno != .diario && diseno != .arcade && diseno != .ticket && diseno != .plano {
                    Button("Pausar competencia") { cerrar() }
                        .buttonStyle(.bordered)
                        .tint(.white)
                        .accessibilityIdentifier("pausar-competencia-ronda")
                }
            }
        }
    }
}
