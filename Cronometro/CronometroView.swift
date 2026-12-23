import SwiftUI

struct CronometroView: View {
    @ObservedObject var vm: RubikViewModel
    let abrirCompetencia: () -> Void
    @AppStorage(AjustesInicioCronometro.claveMantenerParaIniciar)
    private var mantenerParaIniciar = AjustesInicioCronometro.mantenerPredeterminado
    @AppStorage(AjustesInicioCronometro.claveTiempoEspera)
    private var tiempoEspera = AjustesInicioCronometro.esperaPredeterminada
    @AppStorage(AjustesInicioCronometro.claveTamanoScramble)
    private var tamanoScramble = AjustesInicioCronometro.tamanoScramblePredeterminado
    @AppStorage(AjustesInicioCronometro.claveMostrarScramble)
    private var mostrarScramble = AjustesInicioCronometro.mostrarScramblePredeterminado
    @AppStorage(AjustesInicioCronometro.claveTamanoTimer)
    private var tamanoTimer = AjustesInicioCronometro.tamanoTimerPredeterminado
    @AppStorage(AjustesInicioCronometro.claveFuenteTimer)
    private var fuenteTimer = AjustesInicioCronometro.fuenteTimerPredeterminada
    @AppStorage(AjustesInicioCronometro.claveFuenteScramble)
    private var fuenteScramble = AjustesInicioCronometro.fuenteScramblePredeterminada
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.temaApp) private var temaApp
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    private var movimiento = Movimiento()
    @State private var mostrarDiagrama = false
    @State private var mostrarPromedios = false
    @State private var confirmarBorrado = false

    private var tamanoScrambleAjustado: CGFloat {
        tamanoScramble.tamanoFuenteAjustado(para: vm.sesionActual.categoria)
    }

    private var diagramaTerminalDisponible: Bool {
        temaApp.esTerminal && !vm.timerState.intentoActivo && vm.scrambleListo
    }

    var body: some View {
        ContenedorNavegacionOpcional(omitirPila: temaApp.esTerminal) {
            Group {
                if dynamicTypeSize.isAccessibilitySize {
                    GeometryReader { espacio in
                        ScrollView {
                            contenido.frame(minHeight: espacio.size.height)
                        }
                        .scrollBounceBehavior(.basedOnSize)
                    }
                } else {
                    contenido
                }
            }
            .background(temaApp.fondo.ignoresSafeArea())
            .foregroundStyle(temaApp.texto)
            .panelAncladoTerminal(visible: diagramaTerminalDisponible && mostrarDiagrama, cerrar: { mostrarDiagrama = false }) {
                diagramaTerminal
            }
            .onChange(of: diagramaTerminalDisponible) { disponibleAntes, disponible in
                if disponibleAntes && !disponible { mostrarDiagrama = false }
            }
            .toolbar(.hidden, for: .navigationBar)
            .toolbar(vm.timerState.intentoActivo ? .hidden : .visible, for: .tabBar)
            .fondoNavegacion(temaApp)
            .alert("¿Eliminar último tiempo?", isPresented: Binding(
                get: { !temaApp.esTerminal && confirmarBorrado },
                set: { if !temaApp.esTerminal { confirmarBorrado = $0 } }
            ), presenting: vm.sesionActual.tiempos.last) { tiempo in
                Button("Eliminar", role: .destructive) { vm.borrarUltimoTiempo(id: tiempo.id) }
                Button("Cancelar", role: .cancel) {}
            } message: { tiempo in
                Text("Se eliminará el tiempo \(tiempo.texto(largo: true)) de esta sesión.")
            }
            .overlay {
                ZStack {
                    if temaApp.esTerminal, confirmarBorrado, let tiempo = vm.sesionActual.tiempos.last {
                        DialogoTerminal(titulo: "Eliminar último tiempo", accion: "Eliminar", destructiva: true) {
                            confirmarBorrado = false
                        } confirmar: {
                            confirmarBorrado = false
                            vm.borrarUltimoTiempo(id: tiempo.id)
                        }
                        .transition(.opacity)
                    }
                }
                .animation(
                    reducirMovimiento ? nil : .easeInOut(duration: confirmarBorrado ? 0.24 : 0.20),
                    value: confirmarBorrado
                )
                .allowsHitTesting(temaApp.esTerminal && confirmarBorrado)
            }
        }
    }

    private var barraClasica: some View {
        HStack(spacing: 6) {
            BotonCabeceraClasica(titulo: "Competir", icono: "trophy", accion: abrirCompetencia)
                .accessibilityIdentifier("abrir-competencia")
                .fondoControlesCabecera()
            tituloSesion
            Spacer(minLength: 4)
            HStack(spacing: 0) {
                BotonCabeceraClasica(titulo: "Eliminar último tiempo", icono: "trash", rol: .destructive) {
                    confirmarBorrado = true
                }
                .disabled(vm.sesionActual.tiempos.isEmpty)
                BotonCabeceraClasica(titulo: mostrarScramble ? "Ver diagrama" : "Ver scramble y diagrama", icono: "cube.transparent") {
                    mostrarDiagrama = true
                }
                .disabled(!vm.scrambleListo)
                .popover(isPresented: Binding(
                    get: { !temaApp.esTerminal && mostrarDiagrama },
                    set: { if !temaApp.esTerminal { mostrarDiagrama = $0 } }
                ), arrowEdge: .top) {
                    diagrama
                }
            }
            .fondoControlesCabecera()
        }
        .labelStyle(.iconOnly)
        .buttonStyle(.borderless)
        .padding(.horizontal, 16)
    }

    private var barraTerminal: some View {
        let paleta = temaApp.paletaTerminal
        let puzzle = Text(vm.sesionActual.categoria)
            .font(TerminalFuente.negrita.font(14.5))
            .foregroundColor(paleta.oro)
        let nombre = vm.sesionActual.categoria.caseInsensitiveCompare(vm.sesionActual.nombre) == .orderedSame
            ? "" : " / " + vm.sesionActual.nombre
        let sesion = Text(nombre)
            .font(TerminalFuente.media.font(12))
            .foregroundColor(paleta.secundario)
        return PestanaTerminal(titulo: Text("\(puzzle)\(sesion)"), maximoTitulo: 220) {
            BotonTerminal("Competir", icono: "trophy", color: paleta.oro) {
                mostrarDiagrama = false
                abrirCompetencia()
            }
            if !vm.sesionActual.tiempos.isEmpty {
                BotonTerminal("Eliminar último tiempo", icono: "trash", color: paleta.rojo) {
                    mostrarDiagrama = false
                    confirmarBorrado = true
                }
            }
            BotonTerminal(mostrarScramble ? "Ver diagrama" : "Ver scramble y diagrama", icono: "cube.transparent", color: paleta.cian) {
                mostrarDiagrama.toggle()
            }
            .disabled(!diagramaTerminalDisponible)
        }
    }

    private var diagramaTerminal: some View {
        VStack(spacing: 8) {
            if !mostrarScramble { mezcla }
            ImagenScrambleView(scramble: vm.scrambleActual, categoria: vm.sesionActual.categoria)
                .frame(width: 246, height: 176)
        }
        .padding(.horizontal, 15)
        .padding(.vertical, 16)
        .frame(maxWidth: 276)
        .panelTerminal(temaApp.paletaTerminal)
        .contentShape(Rectangle())
    }

    private var diagrama: some View {
        VStack(spacing: 16) {
            if !mostrarScramble { mezcla }
            ImagenScrambleView(scramble: vm.scrambleActual, categoria: vm.sesionActual.categoria)
                .frame(width: 260, height: 180)
        }
        .frame(minWidth: 0, idealWidth: mostrarScramble ? 260 : 330, maxWidth: mostrarScramble ? 260 : 330)
        .padding(mostrarScramble ? 24 : 16)
        .background(temaApp.fondo)
        .presentationBackground(temaApp.fondo)
        .presentationCompactAdaptation(.popover)
    }

    private var tituloSesion: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(vm.sesionActual.nombre)
                .font(.title3.weight(.semibold))
            Text(vm.sesionActual.categoria)
                .font(.caption)
                .foregroundStyle(temaApp.texto.opacity(0.65))
        }
        .lineLimit(1)
        .frame(maxWidth: 140, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private var mezcla: some View {
        Group {
            if temaApp.esTerminal {
                Text(temaApp.paletaTerminal.mezcla(vm.scrambleActual))
                    .font(fuenteScramble == .predeterminado
                          ? TerminalFuente.media.font(tamanoScrambleAjustado)
                          : fuenteScramble.fuenteTerminal(tamano: tamanoScrambleAjustado, pesoPredeterminado: .semibold))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                textoSuperior(vm.scrambleActual)
            }
        }
        .textSelection(.enabled)
        .accessibilityIdentifier("scramble-texto")
    }

    private func textoSuperior(_ texto: String) -> some View {
        Text(texto)
            .font(fuenteScramble.font(tamano: tamanoScrambleAjustado, pesoPredeterminado: .bold))
            .monospacedDigit()
            .foregroundStyle(temaApp.texto)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var contenido: some View {
        VStack(spacing: 0) {
            if !vm.timerState.intentoActivo {
                Group {
                    if temaApp.esTerminal { barraTerminal }
                    else { barraClasica }
                    contenidoSuperior
                }
                .transition(movimiento.transicion(.offset(y: -16).combined(with: .opacity).combined(with: RespuestaMovimiento.salidaSinInteraccion)))
            }

            TimerAreaView(
                vm: vm,
                mantenerParaIniciar: mantenerParaIniciar,
                tiempoEspera: AjustesInicioCronometro.esperaValida(tiempoEspera),
                tamanoTimer: AjustesInicioCronometro.tamanoTimerValido(tamanoTimer),
                fuenteTimer: fuenteTimer,
                desplazamientoDigitos: dynamicTypeSize.isAccessibilitySize && mostrarPromedios && !vm.timerState.intentoActivo ? -8 : 0
            )
            .frame(minHeight: dynamicTypeSize.isAccessibilitySize ? 240 : 140)
            .layoutPriority(1)

            if !vm.timerState.intentoActivo {
                VStack(spacing: temaApp.esTerminal ? 0 : 10.8) {
                    if mostrarScramble && !vm.sesionActual.tiempos.isEmpty { recientes }
                    if temaApp.esTerminal {
                        MetricasCronometroTerminal(tiempos: vm.sesionActual.tiempos, resumen: vm.resumenEstadistico, mostrarPromedios: $mostrarPromedios)
                    } else {
                        EstadisticasCronometroView(vm: vm, mostrarPromedios: $mostrarPromedios)
                    }
                }
                .padding(.horizontal, temaApp.esTerminal ? 16 : 20)
                .padding(.bottom, temaApp.esTerminal ? 6 : 16)
                .transition(movimiento.transicion(RespuestaMovimiento.elemento))
            }
        }
        .animarMovimiento(.estructura, valor: vm.timerState.intentoActivo, habilitado: !vm.timerState.intentoActivo)
    }

    @ViewBuilder
    private var recientes: some View {
        if temaApp.esTerminal {
            RecientesTerminal(tiempos: vm.sesionActual.tiempos)
        } else {
            TiemposRecientesCronometro(tiempos: vm.sesionActual.tiempos)
        }
    }

    @ViewBuilder
    private var contenidoSuperior: some View {
        if mostrarScramble || (temaApp.esTerminal && !vm.scrambleListo) {
            Group {
                if !vm.scrambleListo {
                    avisoScramble
                } else {
                    mezclaVisible
                }
            }
            .animarMovimiento(.contenido, valor: vm.scrambleListo)
            .animarMovimiento(.contenido, valor: vm.estadoScramble == .error)
            .modifier(CajaMezclaTerminal(tema: temaApp))
            .padding(.horizontal, temaApp.esTerminal ? 16 : 24)
            .padding(.top, temaApp.esTerminal ? 10 : 16)
        } else if !vm.sesionActual.tiempos.isEmpty || !vm.scrambleListo {
            VStack(spacing: 10) {
                if !vm.sesionActual.tiempos.isEmpty {
                    recientes
                }
                if !vm.scrambleListo { avisoScramble }
            }
            .fixedSize(horizontal: false, vertical: true)
            .animarMovimiento(.contenido, valor: vm.scrambleListo)
            .animarMovimiento(.contenido, valor: vm.estadoScramble == .error)
            .padding(.horizontal, temaApp.esTerminal ? 16 : 20)
            .padding(.top, temaApp.esTerminal ? 10 : 16)
        }
    }

    private var mezclaVisible: some View {
        MezclaCronometroDesplazable(scramble: vm.scrambleActual) { mezcla }
    }

    @ViewBuilder
    private var avisoScramble: some View {
        if temaApp.esTerminal {
            let paleta = temaApp.paletaTerminal
            if vm.estadoScramble == .error {
                HStack(spacing: 8) {
                    Text("No se pudo generar el scramble.")
                        .foregroundStyle(paleta.rojo)
                    Button("Reintentar", action: vm.reintentarScramble)
                        .font(TerminalFuente.negrita.font(12.5))
                        .foregroundStyle(paleta.azul)
                        .buttonStyle(.plain)
                }
                .font(TerminalFuente.media.font(12.5))
            } else {
                HStack(spacing: 10) {
                    ProgressView().controlSize(.small).tint(paleta.azul)
                    Text("Preparando mezcla…")
                        .font(TerminalFuente.media.font(12.5))
                        .foregroundStyle(paleta.secundario)
                }
            }
        } else if vm.estadoScramble == .error {
            VStack(spacing: 6) {
                Text("No se pudo generar el scramble.").font(.subheadline)
                Button("Reintentar", action: vm.reintentarScramble)
                    .buttonStyle(.bordered)
            }
        } else {
            ProgressView("Preparando mezcla…").font(.subheadline)
        }
    }

}

#Preview { ContentView() }

struct MezclaCronometroDesplazable<Contenido: View>: View {
    let scramble: String
    @ViewBuilder let contenido: () -> Contenido
    private var movimiento = Movimiento()

    var body: some View {
        AlturaMezclaCronometro {
            textoCompleto
                .hidden()
                .accessibilityHidden(true)
            if movimiento.activo {
                ZStack {
                    desplazable.transition(.opacity)
                }
                .animarMovimiento(.contenido, valor: scramble)
            } else {
                desplazable
            }
        }
    }

    private var desplazable: some View {
        ScrollView { textoCompleto }
            .id(scramble)
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.visible)
    }

    private var textoCompleto: some View {
        contenido()
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity)
    }
}

private struct AlturaMezclaCronometro: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        // Mide el texto completo antes de proponer una altura al ScrollView.
        let ancho = proposal.width.flatMap { $0.isFinite ? $0 : nil }
        let tamano = subviews[0].sizeThatFits(ProposedViewSize(width: ancho, height: nil))
        return CGSize(width: tamano.width, height: min(tamano.height, 116))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews[1].place(at: bounds.origin, anchor: .topLeading, proposal: ProposedViewSize(bounds.size))
    }
}
