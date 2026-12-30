import SwiftUI

struct PlanoCronometro<Fuente: FuenteCronometroTematico>: View {
    private var movimiento = Movimiento()
    @ObservedObject var vm: Fuente
    let abrirCompetencia: (() -> Void)?
    var ajustes: AjustesCronometroTematico? = nil
    var salida: AnyView? = nil
    var fases: AnyView? = nil
    @Environment(\.temaApp) private var tema
    @Environment(\.accessibilityReduceMotion) private var reducir
    @AppStorage(AjustesInicioCronometro.claveMostrarScramble) private var mostrarScramblePrincipal = AjustesInicioCronometro.mostrarScramblePredeterminado
    private var mostrarScramble: Bool { ajustes?.mostrarScramble ?? mostrarScramblePrincipal }
    @AppStorage(AjustesInicioCronometro.claveMantenerParaIniciar) private var mantener = AjustesInicioCronometro.mantenerPredeterminado
    @AppStorage(AjustesInicioCronometro.claveTiempoEspera) private var espera = AjustesInicioCronometro.esperaPredeterminada
    @AppStorage(AjustesInicioCronometro.claveTamanoTimer) private var tamano = AjustesInicioCronometro.tamanoTimerPredeterminado
    @AppStorage(AjustesInicioCronometro.claveFuenteTimer) private var fuente = AjustesInicioCronometro.fuenteTimerPredeterminada
    @AppStorage(AjustesInicioCronometro.claveTamanoScramble) private var tamanoScramble = AjustesInicioCronometro.tamanoScramblePredeterminado
    @AppStorage(AjustesInicioCronometro.claveFuenteScramble) private var fuenteScramble = AjustesInicioCronometro.fuenteScramblePredeterminada
    @State private var expandido = false
    @State private var alturaResumen: CGFloat = 0
    @State private var opacidadResumen = 0.0
    @State private var diagrama = false
    @State private var borrar = false

    private var p: PaletaPlano { tema.paletaPlano }
    private var tiempos: [Tiempo] { vm.sesionActual.tiempos }
    private var activo: Bool { vm.timerState.intentoActivo }

    var body: some View {
        VStack(spacing: 0) {
            if !activo {
                VStack(spacing: mostrarScramble || !vm.scrambleListo ? 14 : 12) {
                    encabezado
                    if mostrarScramble || !vm.scrambleListo { mezcla }
                    else if !tiempos.isEmpty { recientes }
                }
                .transition(movimiento.transicion(.offset(y: -16).combined(with: .opacity).combined(with: RespuestaMovimiento.salidaSinInteraccion)))
            }
            SuperficieCronometro(vm: vm, mantenerParaIniciar: ajustes?.mantener ?? mantener,
                                 tiempoEspera: AjustesInicioCronometro.esperaValida(ajustes?.espera ?? espera),
                                 inspeccionForzada: ajustes?.inspeccion, ocultarTiempoForzado: ajustes?.ocultarTiempo) { texto, color in
                DigitosPlano(texto: texto, color: color, tamano: CGFloat(ajustes?.tamanoTimer ?? tamano), fuente: fuente,
                             resultado: activo ? nil : vm.resultadoCronometro,
                             record: vm.esRecordDelUltimoResultado)
                    .fasesSobreDigitos(fases)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background {
                if !activo {
                    Color.clear.marcoPlano(p, fondo: p.superficie.opacity(p.oscura ? 0.55 : 0.72), cronometro: true)
                        .allowsHitTesting(false)
                        .transition(movimiento.transicion(.opacity))
                }
            }
            .padding(.horizontal, 4)
            .padding(.vertical, activo ? 0 : 14)
            if !activo {
                VStack(spacing: 8) {
                    if mostrarScramble && vm.scrambleListo && !tiempos.isEmpty { recientes }
                    resumen
                }
                .transition(movimiento.transicion(RespuestaMovimiento.elemento))
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, activo ? 0 : BarraSuperiorCronometro.margenSuperior)
        .padding(.bottom, activo ? 0 : 4)
        .animarMovimiento(.estructura, valor: activo, habilitado: !activo)
        .panelAncladoTerminal(visible: diagrama && !activo && vm.scrambleListo, margen: 16, cerrar: { diagrama = false }) {
            VStack(spacing: 8) {
                if !mostrarScramble { textoMezcla }
                ImagenScrambleView(scramble: vm.scrambleActual, categoria: vm.sesionActual.categoria).frame(height: 176)
            }
            .padding(12).frame(width: 280).placaPlano(p, corte: 2)
            .padding(.top, BarraSuperiorCronometro.inicioPanel)
        }
        .onChange(of: activo) { _, activo in if activo { diagrama = false } }
        .overlay {
            if borrar, let ultimo = tiempos.last {
                DialogoPlano(titulo: "Eliminar tiempo", detalle: Text(ultimo.texto(largo: true)), aceptar: "Eliminar") {
                    borrar = false
                } confirmar: {
                    borrar = false
                    vm.borrarUltimoTiempo(id: ultimo.id)
                }
            }
        }
    }

    private var encabezado: some View {
        BarraSuperiorCronometro(
            estilo: .plano, sesion: vm.sesionActual, puedeBorrar: !tiempos.isEmpty,
            diagramaDisponible: vm.scrambleListo,
            tituloDiagrama: mostrarScramble ? "Ver diagrama" : "Ver scramble y diagrama",
            competir: abrirCompetencia,
            borrar: { borrar = true }, diagrama: { diagrama.toggle() }, salida: salida
        )
    }

    private var textoMezcla: some View {
        let tamano = (ajustes?.tamanoScramble ?? tamanoScramble).tamanoFuenteAjustado(para: vm.sesionActual.categoria)
        return Text(p.mezcla(vm.scrambleActual))
            .font(fuenteScramble.esPredeterminado ? TerminalFuente.negrita.font(tamano) : fuenteScramble.font(tamano: tamano).bold())
            .lineSpacing(tamano * 0.20)
            .multilineTextAlignment(.center)
            .textSelection(.enabled)
    }

    private var mezcla: some View {
        Group {
            if vm.scrambleListo {
                MezclaCronometroDesplazable(scramble: vm.scrambleActual) { textoMezcla }
            } else if vm.estadoScramble == .error {
                VStack(spacing: 4) {
                    Text("No se pudo generar la mezcla.").font(TerminalFuente.media.font(12)).foregroundStyle(p.coral)
                    Button("Reintentar") { vm.reintentarScramble() }.buttonStyle(BotonPlano(relleno: false))
                }
            } else {
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small)
                    Text("Preparando mezcla…").font(TerminalFuente.media.font(12))
                }
            }
        }
        .frame(maxWidth: .infinity).padding(.horizontal, 16).padding(.vertical, 12)
        .marcoPlano(p)
    }

    private var recientes: some View {
        let ultimos = Array(tiempos.suffix(5).reversed())
        return HStack(spacing: 0) {
            ForEach(ultimos) { tiempo in
                let estado = estadoTiempoReciente(tiempo, entre: ultimos)
                let tinta = switch estado {
                case .mejor: p.esmeralda
                case .peor: p.coral
                case .normal: p.penalizacion(tiempo.penalizacion) ?? p.texto
                }
                VStack(spacing: 3) {
                    Text(tiempo.texto(largo: false, formato: .compacto))
                        .font(TerminalFuente.negrita.font(18.5)).foregroundStyle(tinta)
                        .lineLimit(1).minimumScaleFactor(0.62)
                    Rectangle().fill(tinta == p.texto ? p.bordeSuave : tinta)
                        .frame(height: 2.5).padding(.horizontal, 5)
                }
                .padding(.horizontal, 3)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .overlay(alignment: .trailing) {
                    if tiempo.id != ultimos.last?.id { p.bordeSuave.frame(width: 1).padding(.vertical, 3) }
                }
                .transition(movimiento.transicion(RespuestaMovimiento.elemento))
            }
        }
        .animarMovimiento(.estructura, valor: ultimos.map(\.id))
        .padding(.horizontal, 4).padding(.vertical, 3)
        .frame(height: 50).placaPlano(p)
        .accessibilityIdentifier("cronometro-tiempos-recientes")
    }

    private var resumen: some View {
        Button {
            withAnimation(movimiento.animacion(.estructura, alternativa: reducir ? nil : .terminalResorte)) {
                expandido.toggle()
                alturaResumen = expandido ? 64.5 : 0
            }
            withAnimation(movimiento.animacion(.contenido)) { opacidadResumen = expandido ? 1 : 0 }
        } label: {
            VStack(spacing: 0) {
                cotas([
                    ("Solves", String(tiempos.count), colorPlano(0xFFD84D), .white),
                    ("Media", EstiloVisual.promedio(vm.resumenEstadistico.media), colorPlano(0x38E8FF), .white),
                    ("Mejor", vm.resumenEstadistico.mejor?.texto(largo: false) ?? "—", colorPlano(0x3CE89E), colorPlano(0x6EE7B7)),
                    ("Peor", vm.resumenEstadistico.peor?.texto(largo: false) ?? "—", colorPlano(0xFF6B7A), colorPlano(0xFF9AA5)),
                ], divisor: .white.opacity(0.24))
                .background(p.hero)
                VStack(spacing: 0) {
                    p.cian.opacity(0.78).frame(height: 1.5)
                    cotas([
                        ("MO3", EstiloVisual.promedio(mo3(tiempos: tiempos)), p.lila, p.texto),
                        ("AO5", EstiloVisual.promedio(avg(tiempos: tiempos, cantidad: 5)), p.cian, p.texto),
                        ("AO12", EstiloVisual.promedio(avg(tiempos: tiempos, cantidad: 12)), p.naranja, p.texto),
                        ("AO50", EstiloVisual.promedio(avg(tiempos: tiempos, cantidad: 50)), p.esmeralda, p.texto),
                    ], divisor: p.bordeSuave)
                    .background(p.superficie)
                }
                .fixedSize(horizontal: false, vertical: true)
                .opacity(opacidadResumen)
                .frame(height: max(0, alturaResumen), alignment: .bottom)
                .clipped()
                .accessibilityHidden(!expandido)
            }
            .clipShape(ChaflanPlano(corte: 11))
            .placaPlano(p, fondo: p.hero, corte: 11, grosor: 1.6)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("plano-resumen")
        .accessibilityValue(expandido ? Text("Expandido") : Text("Contraído"))
    }

    private func cotas(_ valores: [(LocalizedStringKey, String, Color, Color)], divisor: Color) -> some View {
        HStack(spacing: 0) {
            ForEach(valores.indices, id: \.self) { i in
                let (titulo, valor, color, texto) = valores[i]
                VStack(spacing: 1) {
                    HStack(spacing: 4) {
                        Rectangle().fill(color).frame(width: 5, height: 5).accessibilityHidden(true)
                        Text(titulo).textCase(.uppercase).font(FuentePlano.titulo(11.5)).tracking(0.7).foregroundStyle(color)
                            .lineLimit(1).minimumScaleFactor(0.7)
                    }
                    Text(FormatoVisualTiempo.compacto.aplicar(valor)).font(TerminalFuente.negrita.font(22.5)).foregroundStyle(valor == "—" && expandido ? p.terciario : texto)
                        .lineLimit(1).minimumScaleFactor(0.57)
                }
                .padding(.horizontal, 3)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .overlay(alignment: .trailing) {
                    if i < valores.count - 1 { divisor.frame(width: 1).padding(.vertical, 6) }
                }
            }
        }
        .padding(.horizontal, 6).padding(.bottom, 3)
        .frame(height: 63)
    }
}

struct DigitosPlano: View {
    let texto: String
    var color: Color?
    let tamano: CGFloat
    let fuente: FuenteTimerAjuste
    var resultado: Tiempo?
    var record = false
    @Environment(\.temaApp) private var tema

    var body: some View {
        let p = tema.paletaPlano
        let dnf = resultado?.penalizacion == .dnf
        let masDos = resultado?.penalizacion == .masDos
        let lectura = dnf ? "DNF" : masDos && texto.hasSuffix("+") ? String(texto.dropLast()) : texto
        VStack(spacing: 6) {
            Text(lectura)
                .font(fuente == .predeterminado ? FuentePlano.titulo(tamano * 1.10) : fuente.font(tamano: tamano, pesoPredeterminado: .bold))
                .tracking(fuente == .predeterminado ? 0.6 : 0)
                .monospacedDigit().lineLimit(1).minimumScaleFactor(0.35)
                .foregroundStyle(dnf ? p.coral : color ?? p.texto)
                .accessibilityIdentifier("timer-digitos")
            if masDos || record {
                HStack(spacing: 6) {
                    if masDos {
                        Text("+2").font(TerminalFuente.negrita.font(11)).foregroundStyle(p.amarillo)
                            .padding(.horizontal, 6).padding(.vertical, 2)
                            .background(p.amarillo.opacity(0.14))
                            .overlay { Rectangle().strokeBorder(p.amarillo.opacity(0.5)) }
                    }
                    if record { EtiquetaRecordCronometro(color: p.esmeralda) }
                }
            }
        }
        .padding(.horizontal, 16)
    }
}

struct DialogoPlano: View {
    let titulo: LocalizedStringKey
    let detalle: Text
    let aceptar: LocalizedStringKey
    var cancelarTitulo: LocalizedStringKey = "Cancelar"
    var estiloSala = false
    let cancelar: () -> Void
    let confirmar: () -> Void
    @Environment(\.temaApp) private var tema

    var body: some View {
        let p = tema.paletaPlano
        ZStack {
            Color.black.opacity(0.40).ignoresSafeArea().onTapGesture(perform: cancelar)
            VStack(alignment: .leading, spacing: 16) {
                Text(titulo).font(FuentePlano.titulo(21)).accessibilityAddTraits(.isHeader)
                detalle.font(FuentePlano.cuerpo(14))
                HStack(spacing: 10) {
                    Spacer()
                    if estiloSala {
                        Button(cancelarTitulo, action: cancelar)
                        Button(aceptar, action: confirmar)
                    } else {
                        Button(cancelarTitulo, action: cancelar).buttonStyle(BotonPlano(relleno: false))
                            .accessibilityLabel(cancelarTitulo)
                        Button(aceptar, action: confirmar).buttonStyle(BotonPlano(color: p.coral))
                            .accessibilityLabel(aceptar)
                    }
                }
            }
            .buttonStyle(.plain).font(FuentePlano.titulo(14))
            .padding(20).frame(maxWidth: estiloSala ? 280 : 340).placaPlano(p, corte: 6)
            .padding(.horizontal, 24)
        }
    }
}
