import SwiftUI

struct TicketCronometro: View {
    private var movimiento = Movimiento()
    @ObservedObject var vm: RubikViewModel
    let abrirCompetencia: () -> Void
    @Environment(\.temaApp) private var tema
    @Environment(\.accessibilityReduceMotion) private var reducir
    @AppStorage(AjustesInicioCronometro.claveMostrarScramble) private var mostrarScramble = AjustesInicioCronometro.mostrarScramblePredeterminado
    @AppStorage(AjustesInicioCronometro.claveMantenerParaIniciar) private var mantener = AjustesInicioCronometro.mantenerPredeterminado
    @AppStorage(AjustesInicioCronometro.claveTiempoEspera) private var espera = AjustesInicioCronometro.esperaPredeterminada
    @AppStorage(AjustesInicioCronometro.claveTamanoTimer) private var tamano = AjustesInicioCronometro.tamanoTimerPredeterminado
    @AppStorage(AjustesInicioCronometro.claveFuenteTimer) private var fuente = AjustesInicioCronometro.fuenteTimerPredeterminada
    @AppStorage(AjustesInicioCronometro.claveTamanoScramble) private var tamanoScramble = AjustesInicioCronometro.tamanoScramblePredeterminado
    @State private var expandido = false
    @State private var verDiagrama = false
    @State private var borrar = false
    @State private var alturaHeroRecibo: CGFloat = 65

    private var paleta: PaletaTicket { tema.paletaTicket }
    private var tiempos: [Tiempo] { vm.sesionActual.tiempos }
    private var activo: Bool { vm.timerState.intentoActivo }

    var body: some View {
        VStack(spacing: 11) {
            if !activo {
                VStack(spacing: 12) {
                    encabezado
                    if mostrarScramble || !vm.scrambleListo { mezcla }
                    else if !tiempos.isEmpty { recientes }
                }
                .transition(movimiento.transicion(.offset(y: -16).combined(with: .opacity).combined(with: RespuestaMovimiento.salidaSinInteraccion)))
            }
            SuperficieCronometro(vm: vm, mantenerParaIniciar: mantener,
                                 tiempoEspera: AjustesInicioCronometro.esperaValida(espera)) { texto, color in
                DigitosTicket(texto: texto, color: color, tamano: CGFloat(tamano), fuente: fuente,
                              resultado: activo ? nil : vm.resultadoCronometro,
                              record: !activo && vm.resultadoCronometro.map { $0.id == (vm.resumenEstadistico.mejor ?? mejorTiempo(tiempos: tiempos))?.id } == true)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background { if !activo { papel.allowsHitTesting(false).transition(movimiento.transicion(.opacity)) } }
            .padding(.horizontal, 6)
            if !activo {
                VStack(spacing: 8) {
                    if mostrarScramble && !tiempos.isEmpty { recientes }
                    recibo
                }
                .transition(movimiento.transicion(RespuestaMovimiento.elemento))
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, activo ? 0 : 8)
        .animarMovimiento(.estructura, valor: activo, habilitado: !activo)
        .panelAncladoTerminal(visible: verDiagrama && !activo && vm.scrambleListo, margen: 14, cerrar: { verDiagrama = false }) {
            VStack(spacing: 8) {
                if !mostrarScramble { textoMezcla }
                ImagenScrambleView(scramble: vm.scrambleActual, categoria: vm.sesionActual.categoria).frame(height: 176)
            }
            .padding(.horizontal, 15)
            .padding(.vertical, 8)
            .frame(width: 300)
            .marcoTicket(paleta, radio: 14)
            .padding(.top, 58)
        }
        .onChange(of: activo) { _, enCurso in if enCurso { verDiagrama = false } }
        .overlay {
            if borrar, let ultimo = tiempos.last {
                DialogoTicket(titulo: "Eliminar tiempo", detalle: Text(ultimo.texto(largo: true)), aceptar: "Eliminar") {
                    borrar = false
                } confirmar: {
                    borrar = false
                    vm.borrarUltimoTiempo(id: ultimo.id)
                }
            }
        }
    }

    private var encabezado: some View {
        GeometryReader { espacio in
            let anchoTalon = min(66, espacio.size.width * 0.25)
            let corte = anchoTalon / max(1, espacio.size.width)
            HStack(spacing: 0) {
                Text(vm.sesionActual.categoria.uppercased())
                    .font(FuenteTicket.titulo(15)).tracking(0.6)
                    .lineLimit(1).minimumScaleFactor(0.65)
                    .foregroundStyle(paleta.sobre(.coral))
                    .frame(width: anchoTalon, height: 50)
                Text(vm.sesionActual.nombre)
                    .font(FuenteTicket.titulo(22)).lineLimit(1).minimumScaleFactor(0.60)
                    .padding(.leading, 12)
                Spacer(minLength: 3)
                HStack(spacing: 0) {
                    cupon("Competir", "trophy", .oro, accion: abrirCompetencia)
                    cupon("Eliminar último tiempo", "trash", .coral, habilitado: !tiempos.isEmpty) { borrar = true }
                    cupon("Ver diagrama", "cube.transparent", .indigo, habilitado: vm.scrambleListo) { verDiagrama = true }
                }
            }
            .marcoTicket(paleta, corte: .cabecera(talon: corte, cupones: 0.66), radio: 10, mordida: 4,
                         franjas: [(.izquierda(anchoTalon), paleta.acento), (.derecha(120), paleta.talon)])
        }
        .frame(height: 50)
    }

    private func cupon(_ titulo: LocalizedStringKey, _ icono: String, _ tinta: PaletaTicket.Tinta,
                       habilitado: Bool = true, accion: @escaping () -> Void) -> some View {
        BotonIconoTicket(titulo: titulo, icono: icono, tinta: tinta, cupon: true, accion: accion)
            .disabled(!habilitado)
            .overlay(alignment: .leading) {
                PerforacionTicket(color: paleta.borde.opacity(0.5), vertical: true).padding(.vertical, 6)
            }
    }

    private var mezcla: some View {
        Group {
            if vm.scrambleListo {
                MezclaCronometroDesplazable(scramble: vm.scrambleActual) { textoMezcla }
            } else if vm.estadoScramble == .error {
                Button("Reintentar", action: vm.reintentarScramble).buttonStyle(.plain)
            } else {
                ProgressView("Preparando mezcla…").tint(paleta.tinta(.indigo))
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .marcoTicket(paleta, corte: .recibo(doble: true))
        .animation(reducir ? nil : .terminalResorteRapido, value: vm.scrambleActual)
    }

    private var textoMezcla: some View {
        Text(paleta.mezcla(vm.scrambleActual))
            .font(TerminalFuente.negrita.font(tamanoScramble.tamanoFuenteAjustado(para: vm.sesionActual.categoria)))
            .multilineTextAlignment(.center)
            .textSelection(.enabled)
            .accessibilityIdentifier("scramble-texto")
    }

    private var papel: some View {
        GeometryReader { espacio in
            ZStack(alignment: .bottom) {
                Color.clear.marcoTicket(paleta, radio: 14)
                HStack {
                    margenPapel(altura: espacio.size.height)
                    Spacer(minLength: 0)
                    margenPapel(altura: espacio.size.height).scaleEffect(x: -1)
                }
                .padding(.horizontal, 10)
                CodigoBarrasTicket(color: paleta.borde.opacity(0.34))
                    .frame(width: 104, height: 10).padding(.bottom, 14)
            }
        }
    }

    private func margenPapel(altura: CGFloat) -> some View {
        HStack(spacing: 7) {
            Canvas { dibujo, espacio in
                for y in stride(from: CGFloat(18), through: max(17, altura - 18), by: 20) {
                    let hueco = Path(ellipseIn: CGRect(x: 0, y: y - 2.6, width: 5.2, height: 5.2))
                    dibujo.fill(hueco, with: .color(paleta.fondo))
                    dibujo.stroke(hueco, with: .color(paleta.borde.opacity(0.55)), lineWidth: 0.9)
                }
            }.frame(width: 5.2)
            PerforacionTicket(color: paleta.borde.opacity(0.25), vertical: true).padding(.vertical, 12)
        }
    }

    private var recientes: some View {
        let ultimos = Array(tiempos.suffix(5))
        let franjas: [(FormaBoletoFranja.Region, Color)] = ultimos.enumerated().compactMap { indice, tiempo in
            let estado = estadoTiempoReciente(tiempo, entre: ultimos)
            let tinta: PaletaTicket.Tinta? = estado == .mejor ? .teal : tiempo.penalizacion == .dnf || estado == .peor ? .coral : tiempo.penalizacion == .masDos ? .oro : nil
            return tinta.map { (.segmento(indice: indice, total: ultimos.count), paleta.suave($0)) }
        }
        return HStack(spacing: 0) {
            ForEach(ultimos) { tiempo in
                let estado = estadoTiempoReciente(tiempo, entre: ultimos)
                let tinta: PaletaTicket.Tinta? = estado == .mejor ? .teal : tiempo.penalizacion == .dnf || estado == .peor ? .coral : tiempo.penalizacion == .masDos ? .oro : nil
                Text(tiempo.texto(largo: false, formato: .compacto)).font(TerminalFuente.negrita.font(14))
                    .foregroundStyle(tinta.map(paleta.tinta) ?? paleta.texto)
                    .lineLimit(1).minimumScaleFactor(0.6)
                    .frame(maxWidth: .infinity, minHeight: 37)
                    .overlay(alignment: .trailing) {
                        if tiempo.id != ultimos.last?.id { PerforacionTicket(color: paleta.borde.opacity(0.5), vertical: true) }
                    }
            }
        }
        .marcoTicket(paleta, corte: .rifa(ultimos.count), mordida: 3.5, franjas: franjas)
        .accessibilityIdentifier("cronometro-tiempos-recientes")
    }

    private var recibo: some View {
        Button {
            withAnimation(movimiento.animacion(.estructura, alternativa: reducir ? nil : .terminalResorte)) {
                expandido.toggle()
            }
        } label: {
            VStack(spacing: 0) {
                fila([
                    ("Solves", String(tiempos.count), .yellow, .white),
                    ("Media", EstiloVisual.promedio(vm.resumenEstadistico.media), Color(red: 0.58, green: 0.77, blue: 0.99), .white),
                    ("Mejor", vm.resumenEstadistico.mejor?.texto(largo: true) ?? "—", .mint, .green),
                    ("Peor", vm.resumenEstadistico.peor?.texto(largo: true) ?? "—", .pink.opacity(0.75), .pink),
                ], divisor: .white.opacity(0.22))
                .padding(.vertical, 10)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { alturaHeroRecibo = $0 }
                if expandido {
                    PerforacionTicket(color: paleta.borde.opacity(0.55))
                    fila([
                        ("MO3", EstiloVisual.promedio(mo3(tiempos: tiempos)), paleta.tinta(.violeta), paleta.texto),
                        ("AO5", EstiloVisual.promedio(avg(tiempos: tiempos, cantidad: 5)), paleta.tinta(.teal), paleta.texto),
                        ("AO12", EstiloVisual.promedio(avg(tiempos: tiempos, cantidad: 12)), paleta.tinta(.indigo), paleta.texto),
                        ("AO50", EstiloVisual.promedio(avg(tiempos: tiempos, cantidad: 50)), paleta.tinta(.oro), paleta.texto),
                    ], divisor: paleta.borde.opacity(0.22))
                    .padding(.vertical, 11)
                    .transition(movimiento.transicion(RespuestaMovimiento.elemento))
                }
            }
            .padding(.bottom, 5)
            .marcoTicket(paleta, corte: .recibo(doble: false), fondo: expandido ? paleta.superficie : paleta.hero,
                         radio: 14, mordida: 5, franjas: expandido ? [(.superior(alturaHeroRecibo), paleta.hero)] : [])
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("ticket-resumen")
        .accessibilityValue(expandido ? Text("Expandido") : Text("Contraído"))
    }

    private func fila(_ elementos: [(LocalizedStringKey, String, Color, Color)], divisor: Color) -> some View {
        HStack(spacing: 0) {
            ForEach(elementos.indices, id: \.self) { indice in
                let (titulo, valor, etiqueta, cifras) = elementos[indice]
                VStack(spacing: 5) {
                    Text(titulo).textCase(.uppercase).tracking(0.7).font(FuenteTicket.titulo(12)).foregroundStyle(etiqueta)
                    Text(FormatoVisualTiempo.compacto.aplicar(valor)).font(TerminalFuente.negrita.font(22)).foregroundStyle(cifras)
                        .lineLimit(1).minimumScaleFactor(0.48)
                }
                .padding(.horizontal, 3)
                .frame(maxWidth: .infinity)
                if indice != elementos.count - 1 { divisor.frame(width: 1, height: 44) }
            }
        }
        .padding(.horizontal, 7)
    }
}

struct DigitosTicket: View {
    let texto: String
    var color: Color? = nil
    let tamano: CGFloat
    let fuente: FuenteTimerAjuste
    var resultado: Tiempo? = nil
    var record = false
    @Environment(\.temaApp) private var tema

    var body: some View {
        let paleta = tema.paletaTicket
        VStack(spacing: 6) {
            Text(resultado?.penalizacion == .dnf ? "DNF" : texto)
                .font(fuente == .predeterminado ? FuenteTicket.titulo(tamano * 1.18) : fuente.font(tamano: tamano, pesoPredeterminado: .bold))
                .tracking(fuente == .predeterminado ? 0.8 : 0)
                .monospacedDigit().lineLimit(1).minimumScaleFactor(0.36)
                .foregroundStyle(resultado?.penalizacion == .dnf ? paleta.acento : color ?? paleta.texto)
                .accessibilityIdentifier("timer-digitos")
            if resultado?.penalizacion == .masDos || record {
                HStack(spacing: 6) {
                    if resultado?.penalizacion == .masDos { insignia("+2", tinta: .oro) }
                    if record { insignia("PB", tinta: .teal) }
                }
            }
        }
        .padding(.horizontal, 16)
    }

    private func insignia(_ texto: String, tinta: PaletaTicket.Tinta) -> some View {
        let paleta = tema.paletaTicket
        return Text(verbatim: texto).font(TerminalFuente.negrita.font(11))
            .foregroundStyle(paleta.tinta(tinta)).padding(.horizontal, 6).padding(.vertical, 2)
            .background(paleta.suave(tinta))
            .overlay { Rectangle().strokeBorder(paleta.tinta(tinta).opacity(0.5)) }
    }
}

struct DialogoTicket: View {
    let titulo: LocalizedStringKey
    let detalle: Text
    let aceptar: LocalizedStringKey
    let cancelar: () -> Void
    let confirmar: () -> Void
    @Environment(\.temaApp) private var tema

    var body: some View {
        let paleta = tema.paletaTicket
        ZStack {
            Color.black.opacity(0.54).ignoresSafeArea().onTapGesture(perform: cancelar)
            VStack(alignment: .leading, spacing: 14) {
                Text(titulo).font(FuenteTicket.titulo(25)).accessibilityAddTraits(.isHeader)
                detalle.foregroundStyle(paleta.secundario)
                PerforacionTicket(color: paleta.borde)
                HStack {
                    Spacer()
                    Button("Cancelar", action: cancelar).buttonStyle(BotonTicket(relleno: false))
                    Button(aceptar, role: .destructive, action: confirmar).buttonStyle(BotonTicket())
                }
            }
            .padding(20)
            .frame(maxWidth: 340)
            .marcoTicket(paleta, corte: .recibo(doble: true), radio: 14)
            .padding(20)
            .accessibilityAddTraits(.isModal)
            .accessibilityAction(.escape, cancelar)
        }
    }
}
