import SwiftUI

struct DiarioCronometro: View {
    @ObservedObject var vm: RubikViewModel
    let abrirCompetencia: () -> Void
    @Environment(\.temaApp) private var tema
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    @AppStorage("mostrarScramble") private var mostrarScramble = true
    @AppStorage(AjustesInicioCronometro.claveMantenerParaIniciar) private var mantener = AjustesInicioCronometro.mantenerPredeterminado
    @AppStorage(AjustesInicioCronometro.claveTiempoEspera) private var espera = AjustesInicioCronometro.esperaPredeterminada
    @AppStorage(AjustesInicioCronometro.claveColorListo) private var colorListo = AjustesInicioCronometro.colorPredeterminado
    @AppStorage(AjustesInicioCronometro.claveTamanoTimer) private var tamanoTimer = AjustesInicioCronometro.tamanoTimerPredeterminado
    @AppStorage(AjustesInicioCronometro.claveFuenteTimer) private var fuenteTimer = AjustesInicioCronometro.fuenteTimerPredeterminada
    @AppStorage(AjustesInicioCronometro.claveTamanoScramble) private var tamanoScramble = AjustesInicioCronometro.tamanoScramblePredeterminado
    @State private var expandido = false
    @State private var verDiagrama = false
    @State private var borrar = false

    private var paleta: PaletaDiario { tema.paletaDiario }
    private var activo: Bool { vm.timerState.intentoActivo }
    private var tiempos: [Tiempo] { vm.sesionActual.tiempos }

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 10) {
                cabecera
                if mostrarScramble || !vm.scrambleListo { recorteMezcla }
                else if !tiempos.isEmpty { recientes }
            }
            .padding(.horizontal, 16)
            .modifier(ControlesDiario(ocultos: activo))

            SuperficieCronometro(vm: vm, mantenerParaIniciar: mantener,
                                 tiempoEspera: AjustesInicioCronometro.esperaValida(espera), colorListo: colorListo.color, digitosDiario: true) { texto, color in
                digitos(texto, color: color)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .overlay(alignment: .top) { ornamento.padding(.top, 12).opacity(activo ? 0 : 1) }
            .overlay(alignment: .bottom) { ornamento.padding(.bottom, 12).opacity(activo ? 0 : 1) }
            .animation(reducirMovimiento ? nil : .terminalFundido(0.18), value: activo)

            VStack(spacing: 8) {
                if mostrarScramble && !tiempos.isEmpty { recientes }
                folio
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 8)
            .modifier(ControlesDiario(ocultos: activo))
        }
        .panelAncladoTerminal(visible: verDiagrama && !activo && vm.scrambleListo, margen: 16, cerrar: { verDiagrama = false }) {
            ViewThatFits(in: .horizontal) {
                diagrama.frame(width: 320)
                diagrama.frame(maxWidth: 320)
            }
            .padding(.leading, 16)
            .padding(.top, 54)
        }
        .onChange(of: activo) { _, enCurso in if enCurso { verDiagrama = false } }
        .onChange(of: vm.scrambleListo) { _, listo in if !listo { verDiagrama = false } }
        .overlay {
            if borrar {
                DialogoDiario(titulo: "Eliminar último tiempo", accion: "Eliminar", tinta: .bermellon) {
                    borrar = false
                } confirmar: {
                    borrar = false
                    if let ultimo = tiempos.last { vm.borrarUltimoTiempo(id: ultimo.id) }
                }
            }
        }
    }

    private var diagrama: some View {
        VStack(spacing: 8) {
            if !mostrarScramble { textoMezcla }
            ImagenScrambleView(scramble: vm.scrambleActual, categoria: vm.sesionActual.categoria)
                .frame(height: 176)
                .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, 15)
        .padding(.vertical, 16)
        .recorteDiario(paleta, radio: 8, sombra: 0)
    }

    private var cabecera: some View {
        VStack(spacing: 7) {
            HStack(spacing: 7) {
                HStack(spacing: 10) {
                    Text(vm.sesionActual.categoria)
                        .font(FuenteDiario.negrita.font(14))
                        .foregroundStyle(paleta.sobre(.bermellon))
                        .padding(.horizontal, 11)
                        .padding(.vertical, 5)
                        .background(paleta.acento(.bermellon), in: RoundedRectangle(cornerRadius: 6))
                    if vm.sesionActual.nombre.caseInsensitiveCompare(vm.sesionActual.categoria) != .orderedSame {
                        Text(vm.sesionActual.nombre)
                            .font(FuenteDiario.negrita.font(23, relativa: .title2))
                            .lineLimit(1)
                            .minimumScaleFactor(0.65)
                    }
                }
                Spacer(minLength: 2)
                SelloDiario(titulo: "Competir", icono: "trophy", tinta: .ocre, accion: abrirCompetencia)
                if !tiempos.isEmpty {
                    SelloDiario(titulo: "Eliminar último tiempo", icono: "trash", tinta: .bermellon) { borrar = true }
                }
                SelloDiario(titulo: "Ver diagrama", icono: "cube.transparent", tinta: .cobalto) { verDiagrama = true }
                    .disabled(!vm.scrambleListo)
            }
            .padding(.bottom, 7)
            RegistroDiario(paleta: paleta)
        }
        .padding(.top, 14)
    }

    private var recorteMezcla: some View {
        ZStack {
            if vm.scrambleListo {
                Group {
                    if expandido && (vm.sesionActual.categoria.hasPrefix("5x5") ||
                                      ["6x6", "7x7", "Megaminx"].contains(vm.sesionActual.categoria)) {
                        ViewThatFits(in: .vertical) {
                            textoMezcla.fixedSize(horizontal: false, vertical: true)
                            ScrollView { textoMezcla }
                        }
                        .frame(maxHeight: 120)
                    } else {
                        textoMezcla
                    }
                }
                .id(vm.scrambleActual)
                .transition(reducirMovimiento ? .identity : .asymmetric(
                    insertion: .opacity.animation(.terminalFundido(0.15)),
                    removal: .opacity.animation(.terminalFundido(0.11))
                ))
            } else if vm.estadoScramble == .error {
                HStack(spacing: 8) {
                    Text("No se pudo generar el scramble.").foregroundStyle(paleta.acento(.bermellon))
                    Button("Reintentar", action: vm.reintentarScramble).buttonStyle(.plain)
                }
                .font(FuenteDiario.negrita.font(13))
            } else {
                ProgressView("Preparando mezcla…").tint(paleta.acento(.ocre))
                    .font(FuenteDiario.cursiva.font(13))
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 14)
        .padding(.top, 12)
        .padding(.bottom, 16)
        .background {
            BordeRasgadoDiario().fill(paleta.superficie)
                .overlay { BordeRasgadoDiario().stroke(paleta.borde.opacity(0.55), lineWidth: 1) }
        }
        .animation(reducirMovimiento ? nil : .terminalResorte, value: vm.scrambleActual)
    }

    private var textoMezcla: some View {
        Text(paleta.mezcla(vm.scrambleActual))
            .font(TerminalFuente.negrita.font(tamanoScramble.tamanoFuenteAjustado(para: vm.sesionActual.categoria)))
            .multilineTextAlignment(.center)
            .textSelection(.enabled)
            .accessibilityIdentifier("scramble-texto")
    }

    private func digitos(_ texto: String, color: Color?) -> some View {
        let resultado = activo ? nil : vm.resultadoCronometro
        return DigitosDiario(texto: texto, color: color, resultado: resultado,
                             record: resultado.map { mejorTiempo(tiempos: tiempos)?.id == $0.id } ?? false,
                             tamano: CGFloat(tamanoTimer), fuenteTimer: fuenteTimer,
                             colorListo: colorListo.color, corriendo: vm.timerState.estaCorriendo, paleta: paleta)
    }

    private var ornamento: some View {
        HStack(spacing: 8) {
            reglaOrnamento
            Text("◆").font(.system(size: 9)).foregroundStyle(paleta.acento(.ocre))
            reglaOrnamento
        }
        .padding(.horizontal, 42)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var reglaOrnamento: some View {
        VStack(spacing: 2) {
            paleta.regla.frame(height: 1)
            paleta.regla.opacity(0.65).frame(height: 0.6)
        }
    }

    private var recientes: some View {
        let ultimos = Array(tiempos.suffix(5))
        return HStack(spacing: 6) {
            ForEach(ultimos) { tiempo in
                let estado = estadoTiempoReciente(tiempo, entre: ultimos)
                let tinta: PaletaDiario.Tinta? = estado == .mejor ? .esmeralda : estado == .peor ? .bermellon : nil
                Text(tiempo.texto(largo: false))
                    .font(FuenteDiario.negrita.font(16))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                    .foregroundStyle(tinta.map(paleta.acento) ?? (tiempo.penalizacion == .masDos ? paleta.acento(.ocre) : paleta.texto))
                    .frame(maxWidth: .infinity, minHeight: 38)
                    .recorteDiario(paleta, tinta: tinta, radio: 5, sombra: tinta == nil ? 0 : 2, banda: true)
            }
        }
        .accessibilityIdentifier("cronometro-tiempos-recientes")
    }

    private var folio: some View {
        Button {
            expandido.toggle()
        } label: {
            VStack(spacing: 8) {
                HStack(spacing: 7) {
                    metrica("Solves", valor: String(tiempos.count), tinta: .ocre)
                    metrica("Media", valor: EstiloVisual.promedio(mediaTotal(tiempos: tiempos)), tinta: .cobalto)
                    metrica("Mejor", valor: mejorTiempo(tiempos: tiempos)?.texto(largo: false) ?? "—", tinta: .esmeralda)
                    metrica("Peor", valor: peorTiempo(tiempos: tiempos)?.texto(largo: false) ?? "—", tinta: .bermellon)
                }
                if expandido {
                    HStack(spacing: 7) {
                        metrica("Mo3", valor: EstiloVisual.promedio(mo3(tiempos: tiempos)), tinta: .ciruela)
                        metrica("Ao5", valor: EstiloVisual.promedio(avg(tiempos: tiempos, cantidad: 5)), tinta: .cobalto)
                        metrica("Ao12", valor: EstiloVisual.promedio(avg(tiempos: tiempos, cantidad: 12)), tinta: .petroleo)
                        metrica("Ao50", valor: EstiloVisual.promedio(avg(tiempos: tiempos, cantidad: 50)), tinta: .terracota)
                    }
                    .transition(reducirMovimiento ? .identity : .asymmetric(
                        insertion: .opacity.animation(.terminalFundido(0.15)),
                        removal: .opacity.animation(.terminalFundido(0.11))
                    ))
                }
            }
            .padding(9)
            .recorteDiario(paleta, radio: 8, doble: true)
        }
        .buttonStyle(.plain)
        .animation(reducirMovimiento ? nil : .terminalResorteRapido, value: expandido)
        .accessibilityValue(expandido ? "Expandido" : "Contraído")
    }

    private func metrica(_ titulo: LocalizedStringKey, valor: String, tinta: PaletaDiario.Tinta) -> some View {
        VStack(spacing: 0) {
            Text(titulo)
                .textCase(.uppercase)
                .font(TerminalFuente.negrita.font(8.8))
                .tracking(0.5)
                .lineLimit(1)
                .foregroundStyle(paleta.sobre(tinta))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 2)
                .background(paleta.acento(tinta))
            Text(valor)
                .font(FuenteDiario.negrita.font(20))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .foregroundStyle(tinta == .ocre ? paleta.texto : paleta.acento(tinta))
                .frame(maxWidth: .infinity, minHeight: 38)
        }
        .background(paleta.suave(tinta), in: RoundedRectangle(cornerRadius: 5))
        .clipShape(RoundedRectangle(cornerRadius: 5))
        .overlay { RoundedRectangle(cornerRadius: 5).strokeBorder(paleta.acento(tinta).opacity(0.55)) }
    }
}

struct ControlesDiario: ViewModifier {
    let ocultos: Bool
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento

    func body(content: Content) -> some View {
        content
            .opacity(ocultos ? 0 : 1)
            .allowsHitTesting(!ocultos)
            .accessibilityHidden(ocultos)
            .animation(reducirMovimiento ? nil : .terminalFundido(0.18), value: ocultos)
    }
}

struct BordeRasgadoDiario: Shape {
    func path(in rect: CGRect) -> Path {
        let inferior = rect.maxY - 4
        let cantidad = max(1, Int(rect.width / 7))
        return Path { borde in
            borde.move(to: CGPoint(x: rect.minX, y: rect.minY))
            borde.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
            borde.addLine(to: CGPoint(x: rect.maxX, y: inferior))
            for paso in (0..<cantidad).reversed() {
                let x = rect.width * CGFloat(paso) / CGFloat(cantidad)
                let centro = x + rect.width / CGFloat(cantidad) / 2
                borde.addLine(to: CGPoint(x: centro, y: inferior + CGFloat(1 + (paso * 7) % 4)))
                borde.addLine(to: CGPoint(x: x, y: inferior))
            }
            borde.closeSubpath()
        }
    }
}

private struct DigitosDiario: View {
    let texto: String
    let color: Color?
    let resultado: Tiempo?
    let record: Bool
    let tamano: CGFloat
    let fuenteTimer: FuenteTimerAjuste
    let colorListo: Color
    let corriendo: Bool
    let paleta: PaletaDiario
    @Environment(\.cronometroDiarioPresionado) private var presionado
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento

    var body: some View {
        let penalizacion = resultado?.penalizacion
        let valor = penalizacion == .masDos && texto.hasSuffix("+") ? String(texto.dropLast()) : texto
        return VStack(spacing: 6) {
            Text(valor)
                .font(fuenteTimer == .predeterminado ? FuenteDiario.negrita.font(tamano) : fuenteTimer.font(tamano: tamano, pesoPredeterminado: .bold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.45)
                .foregroundStyle(penalizacion == .dnf ? paleta.acento(.bermellon) : color ?? paleta.texto)
                .scaleEffect(corriendo ? 1.03 : color == colorListo ? 1.04 : 1)
                .animation(reducirMovimiento ? nil : .terminalResorte, value: corriendo)
                .animation(reducirMovimiento ? nil : .terminalResorte, value: color == colorListo)
                .animation(reducirMovimiento ? nil : .terminalFundido(0.09), value: color)
                .accessibilityIdentifier("timer-digitos")
            if !presionado && (penalizacion == .masDos || penalizacion == .dnf || record) {
                HStack(spacing: 6) {
                    if penalizacion == .masDos { fichaResultado("+2", tinta: .ocre) }
                    if penalizacion == .dnf { fichaResultado("DNF", tinta: .bermellon) }
                    if record { fichaResultado("PB", tinta: .esmeralda) }
                }
            }
        }
        .padding(.horizontal, 16)
    }

    private func fichaResultado(_ titulo: String, tinta: PaletaDiario.Tinta) -> some View {
        Text(titulo)
            .font(TerminalFuente.negrita.font(11))
            .foregroundStyle(paleta.acento(tinta))
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .recorteDiario(paleta, tinta: tinta, radio: 2, sombra: 0)
    }

}
