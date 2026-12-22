import SwiftUI

struct RetroCronometro: View {
    @ObservedObject var vm: RubikViewModel
    let abrirCompetencia: () -> Void
    @Environment(\.retro) private var paleta
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    @Environment(\.dynamicTypeSize) private var tipoDinamico
    @ScaledMetric(relativeTo: .subheadline) private var alturaTiempoReciente = 18.0
    @AppStorage(AjustesInicioCronometro.claveMantenerParaIniciar) private var mantener = AjustesInicioCronometro.mantenerPredeterminado
    @AppStorage(AjustesInicioCronometro.claveTiempoEspera) private var espera = AjustesInicioCronometro.esperaPredeterminada
    @AppStorage(AjustesInicioCronometro.claveTamanoScramble) private var tamanoScramble = AjustesInicioCronometro.tamanoScramblePredeterminado
    @AppStorage(AjustesInicioCronometro.claveMostrarScramble) private var mostrarScramble = AjustesInicioCronometro.mostrarScramblePredeterminado
    @AppStorage(AjustesInicioCronometro.claveTamanoTimer) private var tamanoTimer = AjustesInicioCronometro.tamanoTimerPredeterminado
    @AppStorage(AjustesInicioCronometro.claveFuenteTimer) private var fuenteTimer = AjustesInicioCronometro.fuenteTimerPredeterminada
    @AppStorage(AjustesInicioCronometro.claveFuenteScramble) private var fuenteScramble = AjustesInicioCronometro.fuenteScramblePredeterminada
    @State private var mostrarDiagrama = false
    @State private var tiempoPorEliminar: Tiempo?
    @State private var expandido = false
    private var movimiento = Movimiento()

    private var tiempos: [Tiempo] { vm.sesionActual.tiempos }
    private var intentoActivo: Bool { vm.timerState.intentoActivo }
    private var corriendo: Bool { vm.timerState.estaCorriendo }

    var body: some View {
        GeometryReader { espacio in
            if !corriendo && (tipoDinamico.isAccessibilitySize || espacio.size.height < 530) {
                ScrollView {
                    contenido(compacto: true).frame(minHeight: espacio.size.height)
                }
                .scrollDisabled(intentoActivo)
                .scrollBounceBehavior(.basedOnSize)
            } else {
                contenido(compacto: false)
            }
        }
        .sheet(item: $tiempoPorEliminar) { tiempo in
            ConfirmacionRetro(
                titulo: "¿Eliminar último tiempo?",
                mensaje: "Se eliminará el tiempo \(tiempo.texto(largo: true)) de esta sesión.",
                accionTitulo: "Eliminar"
            ) {
                vm.borrarUltimoTiempo(id: tiempo.id)
            }
        }
    }

    private func contenido(compacto: Bool) -> some View {
        VStack(spacing: 14) {
            if !intentoActivo {
                encabezado.transition(movimiento.transicion(.offset(y: -16).combined(with: .opacity)))
                if mostrarScramble {
                    tarjetaScramble
                } else {
                    if !tiempos.isEmpty { recientes }
                    if !vm.scrambleListo { tarjetaScramble }
                }
            }
            instrumento(compacto: compacto)
            if !intentoActivo {
                if mostrarScramble && !tiempos.isEmpty { recientes }
                resumen.transition(movimiento.transicion(RespuestaMovimiento.elemento))
            }
        }
        .padding(.horizontal, intentoActivo ? 0 : 17)
        .padding(.top, intentoActivo ? 0 : 2)
        .padding(.bottom, intentoActivo ? 0 : 10)
        .frame(maxHeight: .infinity)
        .animarMovimiento(.estructura, valor: intentoActivo, habilitado: !intentoActivo)
    }

    private var encabezado: some View {
        HStack(spacing: 6) {
            BotonCompetencia(diseno: .retro, abrir: abrirCompetencia)
            VStack(alignment: .leading, spacing: 2) {
                Text(vm.sesionActual.categoria.uppercased())
                    .font(.system(.headline, design: .monospaced, weight: .heavy))
                    .foregroundStyle(paleta.texto)
                    .sustituirContenido(alCambiar: vm.sesionActual.categoria)
                if vm.sesionActual.nombre.localizedCaseInsensitiveCompare(vm.sesionActual.categoria) != .orderedSame {
                    Text(vm.sesionActual.nombre.uppercased())
                        .font(.system(.caption, design: .monospaced, weight: .semibold))
                        .foregroundStyle(paleta.secundario)
                        .sustituirContenido(alCambiar: vm.sesionActual.nombre)
                }
            }
            .padding(.leading, 4)
            .multilineTextAlignment(.leading)
            .lineLimit(tipoDinamico.isAccessibilitySize ? nil : 2)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier("retro-encabezado-sesion")
            Spacer(minLength: 0)

            HStack(spacing: 6) {
                if let ultimo = tiempos.last {
                    IconoBotonRetro(titulo: "Eliminar último tiempo", icono: "trash", relleno: paleta.coral) { tiempoPorEliminar = ultimo }
                }
                IconoBotonRetro(
                    titulo: mostrarScramble ? "Ver diagrama" : "Ver scramble y diagrama",
                    icono: "cube.transparent", relleno: paleta.amarillo
                ) { mostrarDiagrama = true }
                .disabled(!vm.scrambleListo)
                .popover(isPresented: $mostrarDiagrama, arrowEdge: .top) {
                    VStack(spacing: 12) {
                        if !mostrarScramble { textoScramble }
                        ImagenScrambleView(scramble: vm.scrambleActual, categoria: vm.sesionActual.categoria)
                            .frame(width: 250, height: 173)
                    }
                    .padding(12)
                    .frame(idealWidth: mostrarScramble ? 278 : 340, maxWidth: 340)
                    .foregroundStyle(paleta.texto)
                    .presentationBackground(paleta.papel)
                    .presentationCompactAdaptation(.popover)
                }
            }
            .fixedSize()
            .animarMovimiento(.estructura, valor: tiempos.isEmpty)
        }
    }

    private var tarjetaScramble: some View {
        Group {
            switch vm.estadoScramble {
            case .listo:
                MezclaCronometroDesplazable(scramble: vm.scrambleActual) { textoScramble }
            case .preparando:
                ProgressView("Preparando mezcla…").font(.subheadline)
            case .error:
                VStack(spacing: 8) {
                    Text("No se pudo generar el scramble.").font(.subheadline)
                    Button("Reintentar", action: vm.reintentarScramble)
                        .buttonStyle(BotonRetro(relleno: paleta.amarillo))
                }
            }
        }
        .animarMovimiento(.contenido, valor: vm.scrambleListo)
        .animarMovimiento(.contenido, valor: vm.estadoScramble == .error)
        .foregroundStyle(paleta.tinta)
        .tint(paleta.tinta)
        .padding(.horizontal, 10)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity)
        .fixedSize(horizontal: false, vertical: true)
        .cajaRetro(paleta.lavanda)
    }

    private var textoScramble: some View {
        Text(vm.scrambleActual)
            .font(fuenteScramble.font(tamano: tamanoScramble.tamanoFuenteAjustado(para: vm.sesionActual.categoria), pesoPredeterminado: .bold))
            .monospacedDigit()
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity)
            .textSelection(.enabled)
            .accessibilityIdentifier("retro-scramble")
    }

    private func instrumento(compacto: Bool) -> some View {
        SuperficieCronometro(
            vm: vm,
            mantenerParaIniciar: mantener,
            tiempoEspera: AjustesInicioCronometro.esperaValida(espera)
        ) { valor, color in
            let record = vm.esRecordDelUltimoResultado
            VStack(spacing: 6) {
                Text(valor)
                    .font(fuenteTimer == .predeterminado
                          ? .system(size: AjustesInicioCronometro.tamanoTimerValido(tamanoTimer), weight: .black, design: .monospaced)
                          : fuenteTimer.font(tamano: AjustesInicioCronometro.tamanoTimerValido(tamanoTimer), pesoPredeterminado: .black))
                    .foregroundStyle(color ?? paleta.texto)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.42)
                    .padding(.horizontal, 10)
                    .accessibilityIdentifier("timer-digitos")
                if record {
                    EtiquetaRecordCronometro(color: paleta.tinta, fondo: paleta.menta)
                        .transition(movimiento.transicion(RespuestaMovimiento.aparicion))
                }
            }
            .offset(y: intentoActivo ? 0 : (compacto && expandido ? -16 : -8))
            .animarMovimiento(.seleccion, valor: record, habilitado: !intentoActivo)
        }
        .frame(minHeight: tipoDinamico.isAccessibilitySize ? 240 : 152, maxHeight: .infinity)
        .background {
            if !intentoActivo {
                Color.clear.cajaRetro(radio: 19)
            }
        }
        .layoutPriority(1)
    }

    private var recientes: some View {
        let ultimos = Array(tiempos.suffix(5))
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: tipoDinamico.isAccessibilitySize ? 2 : 5), spacing: 5) {
            ForEach(ultimos.reversed()) { tiempo in
                let estado = estadoTiempoReciente(tiempo, entre: ultimos)
                Text(tiempo.texto(largo: false, formato: .compacto))
                    .font(.system(.subheadline, design: .monospaced, weight: .heavy))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, minHeight: alturaTiempoReciente)
                    .padding(.vertical, 7)
                    .padding(.horizontal, 3)
                    .foregroundStyle(estado == .normal ? paleta.texto : paleta.tinta)
                    .cajaRetro(estado == .mejor ? paleta.amarillo : estado == .peor ? paleta.coral : nil, relieve: false, radio: 8)
                    .sustituirContenido(alCambiar: tiempo.penalizacion)
                    .transition(movimiento.transicion(RespuestaMovimiento.elemento))
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .animarMovimiento(.estructura, valor: ultimos.map(\.id))
        .accessibilityLabel("Últimos tiempos")
        .accessibilityIdentifier("retro-ultimos-tiempos")
    }

    private var resumen: some View {
        let metricas = [
            ("Solves", "\(tiempos.count)"),
            ("Media", EstiloVisual.promedio(vm.resumenEstadistico.media)),
            ("Mejor", vm.resumenEstadistico.mejor?.texto(largo: false) ?? "—"),
            ("Peor", vm.resumenEstadistico.peor?.texto(largo: false) ?? "—")
        ]
        let promedios = [
            ("Mo3", EstiloVisual.promedio(mo3(tiempos: tiempos))),
            ("Ao5", EstiloVisual.promedio(avg(tiempos: tiempos, cantidad: 5))),
            ("Ao12", EstiloVisual.promedio(avg(tiempos: tiempos, cantidad: 12))),
            ("Ao50", EstiloVisual.promedio(avg(tiempos: tiempos, cantidad: 50)))
        ]

        return Button {
            withAnimation(movimiento.animacion(.estructura, alternativa: reducirMovimiento ? nil : .terminalResorte)) {
                expandido.toggle()
            }
        } label: {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: tipoDinamico.isAccessibilitySize ? 2 : 4), spacing: 7) {
                ForEach(expandido ? metricas + promedios : metricas, id: \.0) { dato in
                    VStack(spacing: 2) {
                        Text(LocalizedStringKey(dato.0)).font(.caption2.weight(.semibold))
                        Text(dato.0 == "Solves" ? dato.1 : FormatoVisualTiempo.compacto.aplicar(dato.1)).font(.system(.headline, design: .monospaced, weight: .black))
                            .lineLimit(1).minimumScaleFactor(0.6)
                            .sustituirContenido(alCambiar: dato.1)
                    }
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .transition(movimiento.transicion(RespuestaMovimiento.elemento))
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 10)
            .contentShape(Rectangle())
            .foregroundStyle(paleta.tinta)
            .cajaRetro(paleta.menta)
        }
        .buttonStyle(PulsacionPlana())
        .accessibilityHint(expandido ? "Oculta los promedios" : "Muestra los promedios")
    }
}
