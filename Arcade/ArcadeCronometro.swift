import SwiftUI

struct ArcadeCronometro: View {
    @ObservedObject var vm: RubikViewModel
    let abrirCompetencia: () -> Void
    @Environment(\.temaApp) private var tema
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    @AppStorage(AjustesInicioCronometro.claveMostrarScramble) private var mostrarScramble = AjustesInicioCronometro.mostrarScramblePredeterminado
    @AppStorage(AjustesInicioCronometro.claveMantenerParaIniciar) private var mantener = AjustesInicioCronometro.mantenerPredeterminado
    @AppStorage(AjustesInicioCronometro.claveTiempoEspera) private var espera = AjustesInicioCronometro.esperaPredeterminada
    @AppStorage(AjustesInicioCronometro.claveColorListo) private var colorListo = AjustesInicioCronometro.colorPredeterminado
    @AppStorage(AjustesInicioCronometro.claveTamanoTimer) private var tamano = AjustesInicioCronometro.tamanoTimerPredeterminado
    @AppStorage(AjustesInicioCronometro.claveFuenteTimer) private var fuente = AjustesInicioCronometro.fuenteTimerPredeterminada
    @AppStorage(AjustesInicioCronometro.claveTamanoScramble) private var tamanoScramble = AjustesInicioCronometro.tamanoScramblePredeterminado
    @State private var expandido = false
    @State private var verDiagrama = false
    @State private var borrar = false

    private var paleta: PaletaArcade { tema.paletaArcade }
    private var tiempos: [Tiempo] { vm.sesionActual.tiempos }
    private var activo: Bool { vm.timerState.intentoActivo }

    var body: some View {
        VStack(spacing: 10) {
            VStack(spacing: 14) {
                encabezado
                if mostrarScramble || !vm.scrambleListo { mezcla }
                else if !tiempos.isEmpty { recientes }
            }
            .modifier(ControlesDiario(ocultos: activo))
            SuperficieCronometro(vm: vm, mantenerParaIniciar: mantener, tiempoEspera: AjustesInicioCronometro.esperaValida(espera),
                                 colorListo: colorListo.color) { texto, color in
                ArcadeDigitos(texto: texto, color: color ?? paleta.texto, tamano: CGFloat(tamano), fuente: fuente,
                              resultado: activo ? nil : vm.resultadoCronometro,
                              record: !activo && vm.resultadoCronometro.map { $0.id == mejorTiempo(tiempos: tiempos)?.id } == true)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .overlay {
                esquinas
                    .opacity(activo ? 0 : 1)
                    .animation(reducirMovimiento ? nil : .terminalFundido(0.18), value: activo)
            }
            VStack(spacing: 8) {
                if mostrarScramble && !tiempos.isEmpty { recientes }
                marcador
            }
            .padding(.bottom, 8)
            .modifier(ControlesDiario(ocultos: activo))
        }
        .padding(.horizontal, 16)
        .padding(.top, 13)
        .panelAncladoTerminal(visible: verDiagrama && !activo && vm.scrambleListo, margen: 16, cerrar: { verDiagrama = false }) {
            VStack(spacing: 8) {
                if !mostrarScramble { textoMezcla }
                ImagenScrambleView(scramble: vm.scrambleActual, categoria: vm.sesionActual.categoria).frame(height: 176)
            }
            .padding(.horizontal, 15)
            .padding(.vertical, 8)
            .frame(width: 300)
            .background(paleta.superficie)
            .overlay { Rectangle().strokeBorder(paleta.borde, lineWidth: 2).allowsHitTesting(false) }
            .padding(.top, 56)
        }
        .onChange(of: activo) { _, enCurso in if enCurso { verDiagrama = false } }
        .overlay {
            if borrar, let ultimo = tiempos.last {
                DialogoArcade(titulo: "Eliminar tiempo", detalle: Text(ultimo.texto(largo: true)), confirmarTitulo: "Eliminar") {
                    borrar = false
                } confirmar: {
                    borrar = false
                    vm.borrarUltimoTiempo(id: ultimo.id)
                }
            }
        }
    }

    private var encabezado: some View {
        HStack(spacing: 8) {
            EtiquetaArcade(titulo: Text(vm.sesionActual.categoria), tinta: .amarillo, tamano: 13)
            if vm.sesionActual.nombre.caseInsensitiveCompare(vm.sesionActual.categoria) != .orderedSame {
                Text(vm.sesionActual.nombre)
                    .font(FuenteArcade.pixel(17)).tracking(1)
                    .lineLimit(1).minimumScaleFactor(0.55)
            }
            Spacer(minLength: 0)
            ArcadePulsador(titulo: "Competir", icono: "trophy", tinta: .amarillo, accion: abrirCompetencia)
            if !tiempos.isEmpty {
                ArcadePulsador(titulo: "Eliminar último tiempo", icono: "trash", tinta: .rojo) { borrar = true }
            }
            ArcadePulsador(titulo: "Ver diagrama", icono: "cube.transparent", tinta: .cian) { verDiagrama = true }
                .disabled(!vm.scrambleListo)
        }
    }

    private var mezcla: some View {
        Group {
            if vm.scrambleListo {
                if expandido && (["6x6", "7x7", "Megaminx"].contains(vm.sesionActual.categoria) || vm.sesionActual.categoria.hasPrefix("5x5")) {
                    ViewThatFits(in: .vertical) {
                        textoMezcla.fixedSize(horizontal: false, vertical: true)
                        ScrollView { textoMezcla }
                    }
                    .frame(maxHeight: 120)
                } else {
                    textoMezcla
                }
            } else if vm.estadoScramble == .error {
                Button("Reintentar", action: vm.reintentarScramble)
            } else {
                ProgressView("Preparando mezcla…").tint(paleta.tinta(.cian))
            }
        }
        .frame(maxWidth: .infinity)
        .padding(12)
        .marcoArcade(paleta, fondo: paleta.profunda, doble: true, sombra: CGSize(width: 2, height: 3))
        .animation(reducirMovimiento ? nil : .terminalResorteRapido, value: vm.scrambleActual)
    }

    private var textoMezcla: some View {
        Text(paleta.mezcla(vm.scrambleActual))
            .font(TerminalFuente.negrita.font(tamanoScramble.tamanoFuenteAjustado(para: vm.sesionActual.categoria)))
            .multilineTextAlignment(.center)
            .textSelection(.enabled)
            .accessibilityIdentifier("scramble-texto")
    }

    private var recientes: some View {
        let ultimos = Array(tiempos.suffix(5))
        let mejorID = mejorTiempo(tiempos: tiempos)?.id
        return HStack(spacing: 5) {
            ForEach(ultimos) { tiempo in
                let estado = estadoTiempoReciente(tiempo, entre: ultimos)
                let mejor = tiempo.id == mejorID || estado == .mejor
                let tinta: PaletaArcade.Tinta? = mejor ? .verde : tiempo.penalizacion == .dnf || estado == .peor ? .rojo :
                    tiempo.penalizacion == .masDos ? .amarillo : nil
                let fondo = tinta == .verde || tinta == .rojo ? tinta.map(paleta.suave) : nil
                Text(tiempo.texto(largo: false))
                    .font(TerminalFuente.negrita.font(14.5))
                    .foregroundStyle(tinta.map(paleta.tinta) ?? paleta.texto)
                    .lineLimit(1).minimumScaleFactor(0.65)
                    .frame(maxWidth: .infinity, minHeight: 33)
                    .marcoArcade(paleta, fondo: fondo ?? paleta.superficie, borde: tinta.map(paleta.tinta),
                                 paso: 3.5, sombra: CGSize(width: 1.5, height: 2.5), grosor: 1.7)
            }
        }
        .accessibilityIdentifier("cronometro-tiempos-recientes")
    }

    private var marcador: some View {
        Button { expandido.toggle() } label: {
            VStack(spacing: 7) {
                filaMarcador([
                    ("Solves", String(tiempos.count), .amarillo),
                    ("Media", EstiloVisual.promedio(mediaTotal(tiempos: tiempos)), .cian),
                    ("Mejor", mejorTiempo(tiempos: tiempos)?.texto(largo: false) ?? "—", .verde),
                    ("Peor", peorTiempo(tiempos: tiempos)?.texto(largo: true) ?? "—", .rojo)
                ])
                if expandido {
                    filaMarcador([
                        ("Mo3", EstiloVisual.promedio(mo3(tiempos: tiempos)), .magenta),
                        ("Ao5", EstiloVisual.promedio(avg(tiempos: tiempos, cantidad: 5)), .azul),
                        ("Ao12", EstiloVisual.promedio(avg(tiempos: tiempos, cantidad: 12)), .naranja),
                        ("Ao50", EstiloVisual.promedio(avg(tiempos: tiempos, cantidad: 50)), .verde)
                    ])
                    .transition(reducirMovimiento ? .identity : .asymmetric(
                        insertion: .opacity.animation(.terminalFundido(0.15)),
                        removal: .opacity.animation(.terminalFundido(0.11))))
                }
            }
            .padding(.horizontal, 8).padding(.vertical, 10)
            .marcoArcade(paleta, fondo: paleta.profunda, paso: 5, doble: true, sombra: CGSize(width: 2, height: 4))
        }
        .buttonStyle(.plain)
        .animation(reducirMovimiento ? nil : .terminalResorteRapido, value: expandido)
        .accessibilityValue(expandido ? "Expandido" : "Contraído")
    }

    private func filaMarcador(_ datos: [(LocalizedStringKey, String, PaletaArcade.Tinta)]) -> some View {
        HStack(spacing: 0) {
            ForEach(datos.indices, id: \.self) { i in
                let (titulo, valor, tinta) = datos[i]
                if i > 0 { paleta.borde.opacity(0.6).frame(width: 1, height: 46) }
                VStack(spacing: 5) {
                    Text(valor)
                        .font(TerminalFuente.negrita.font(20))
                        .foregroundStyle(paleta.tinta(tinta))
                        .lineLimit(1).minimumScaleFactor(0.56)
                    HStack(spacing: 4) {
                        paleta.tinta(tinta).frame(width: 5, height: 5)
                        Text(titulo).textCase(.uppercase).font(TerminalFuente.seminegrita.font(10))
                            .foregroundStyle(paleta.secundario)
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    private var esquinas: some View {
        Canvas { dibujo, espacio in
            let w = espacio.width
            let h = espacio.height
            let longitud: CGFloat = 15
            for (x, y, dx, dy) in [(8.0, 0.0, 1.0, 1.0), (w-8, 0, -1, 1), (8, h, 1, -1), (w-8, h, -1, -1)] {
                dibujo.stroke(Path { ruta in
                    ruta.move(to: CGPoint(x: x, y: y+dy*longitud))
                    ruta.addLine(to: CGPoint(x: x, y: y))
                    ruta.addLine(to: CGPoint(x: x+dx*longitud, y: y))
                }, with: .color(paleta.borde.opacity(0.55)), lineWidth: 1.6)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

struct ArcadeDigitos: View {
    let texto: String
    let color: Color
    let tamano: CGFloat
    let fuente: FuenteTimerAjuste
    var resultado: Tiempo? = nil
    var record = false
    @Environment(\.temaApp) private var tema
    @Environment(\.cronometroDiarioPresionado) private var presionado

    var body: some View {
        let paleta = tema.paletaArcade
        let valor = resultado?.penalizacion == .masDos && texto.hasSuffix("+") ? String(texto.dropLast()) : texto
        let tinta = resultado?.penalizacion == .dnf ? paleta.tinta(.rojo) : color
        VStack(spacing: 6) {
            Text(valor)
                .font(fuente == .predeterminado ? FuenteArcade.pixel(tamano) : fuente.font(tamano: tamano, pesoPredeterminado: .bold))
                .monospacedDigit()
                .lineLimit(1).minimumScaleFactor(0.43)
                .foregroundStyle(tinta)
                .shadow(color: paleta.sombra.opacity(paleta.oscura ? 1 : 0.28), radius: 0, x: 3, y: 4)
                .accessibilityIdentifier("timer-digitos")
            if !presionado {
                HStack(spacing: 6) {
                    if resultado?.penalizacion == .masDos { EtiquetaArcade(titulo: Text("+2"), tinta: .amarillo) }
                    if resultado?.penalizacion == .dnf { EtiquetaArcade(titulo: Text("DNF"), tinta: .rojo) }
                    if record { EtiquetaArcade(titulo: Text("PB"), tinta: .verde) }
                }
            }
        }
    }
}
