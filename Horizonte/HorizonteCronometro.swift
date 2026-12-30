import SwiftUI

struct HorizonteCronometro<Fuente: FuenteCronometroTematico>: View {
    @ScaledMetric(relativeTo: .subheadline) private var recientesTamano: CGFloat = 18.75
    @ScaledMetric(relativeTo: .callout) private var metricaTamano: CGFloat = 20
    @ObservedObject var vm: Fuente
    let abrirCompetencia: (() -> Void)?
    var ajustes: AjustesCronometroTematico? = nil
    var salida: AnyView? = nil
    var fases: AnyView? = nil

    @Environment(\.horizonte) private var paleta
    @Environment(\.dynamicTypeSize) private var tipoDinamico
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento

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
    @State private var destacarNuevoResultado = false

    private var tiempos: [Tiempo] { vm.sesionActual.tiempos }
    private var movimiento = Movimiento()
    private var intentoActivo: Bool { vm.timerState.intentoActivo }
    private var corriendo: Bool { vm.timerState.estaCorriendo }

    var body: some View {
        GeometryReader { espacio in
            ZStack {
                // Nivel 0: Fondo pictórico tonal controlado (nunca intercepta toques).
                HorizontePaisajeView(modo: .completo(atenuado: intentoActivo))

                // Nivel 1: Superficie táctil amplia y dígitos centrales fijos.
                instrumento

                // Nivel 2: Niveles superior (sesión/scramble) e inferior (recientes/resumen).
                if !corriendo && tipoDinamico.isAccessibilitySize {
                    ScrollView {
                        capasSuperiorEInferior(altoDisponible: espacio.size.height)
                            .frame(minHeight: espacio.size.height)
                    }
                    .scrollDisabled(intentoActivo)
                    .scrollBounceBehavior(.basedOnSize)
                } else {
                    capasSuperiorEInferior(altoDisponible: espacio.size.height)
                }
            }
        }
        .panelAncladoTerminal(visible: mostrarDiagrama && !intentoActivo && vm.scrambleListo, margen: 18, cerrar: { mostrarDiagrama = false }) {
            VStack(spacing: 8) {
                if !(ajustes?.mostrarScramble ?? mostrarScramble) { textoScramble }
                ImagenScrambleView(scramble: vm.scrambleActual, categoria: vm.sesionActual.categoria)
                    .frame(height: 148)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .frame(width: 280)
            .foregroundStyle(paleta.texto)
            .background(paleta.superficieSolida, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(paleta.borde, lineWidth: 1)
                    .allowsHitTesting(false)
            }
            .padding(.top, BarraSuperiorCronometro.margenSuperior + BarraSuperiorCronometro.inicioPanel)
        }
        .toolbar(intentoActivo ? .hidden : .visible, for: .tabBar)
        .sheet(item: $tiempoPorEliminar) { tiempo in
            ConfirmacionHorizonte(
                titulo: "¿Eliminar último tiempo?",
                mensaje: "Se eliminará el tiempo \(tiempo.texto(largo: true)) de esta sesión.",
                accionTitulo: "Eliminar"
            ) {
                vm.borrarUltimoTiempo(id: tiempo.id)
            }
        }
        .onChange(of: intentoActivo) { _, activo in
            if activo {
                destacarNuevoResultado = false
                mostrarDiagrama = false
            }
        }
        .onChange(of: vm.scrambleListo) { _, listo in if !listo { mostrarDiagrama = false } }
        .onChange(of: vm.resultadoCronometro?.id) { _, nuevoID in
            guard let nuevoID else { return }
            if reducirMovimiento {
                destacarNuevoResultado = false
            } else {
                withAnimation(movimiento.animacion(.seleccion)) {
                    destacarNuevoResultado = true
                }
                Task { @MainActor in
                    try? await Task.sleep(for: .seconds(0.95))
                    guard vm.resultadoCronometro?.id == nuevoID, !intentoActivo else { return }
                    withAnimation(movimiento.animacion(.contenido)) {
                        destacarNuevoResultado = false
                    }
                }
            }
        }
    }

    private func capasSuperiorEInferior(altoDisponible: CGFloat) -> some View {
        let compacto = altoDisponible < 640

        return VStack(spacing: 0) {
            VStack(spacing: compacto ? 8 : 10) {
                encabezado
                if ajustes?.mostrarScramble ?? mostrarScramble {
                    bloqueScramble(compacto: compacto)
                } else {
                    if !tiempos.isEmpty {
                        recientes
                            .padding(.top, compacto ? 16 : 20)
                    }
                    if !vm.scrambleListo {
                        bloqueScramble(compacto: compacto)
                    }
                }
            }
            .opacity(intentoActivo ? 0 : 1)
            .allowsHitTesting(!intentoActivo)
            .accessibilityHidden(intentoActivo)

            Spacer(minLength: 0)

            VStack(spacing: compacto ? 7 : 8) {
                if (ajustes?.mostrarScramble ?? mostrarScramble) && !tiempos.isEmpty {
                    recientes
                }
                resumen
            }
            .opacity(intentoActivo ? 0 : 1)
            .allowsHitTesting(!intentoActivo)
            .accessibilityHidden(intentoActivo)
        }
        .padding(.horizontal, 18)
        .padding(.top, BarraSuperiorCronometro.margenSuperior)
        .padding(.bottom, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .animarMovimiento(.estructura, valor: intentoActivo, habilitado: !intentoActivo)
    }

    private var encabezado: some View {
        HStack(spacing: 10) {
            if let abrirCompetencia {
                BotonCompetencia(diseno: .horizonte, abrir: abrirCompetencia)
            } else if let salida {
                salida
            }

            HStack(spacing: 8) {
                LinearGradient(
                    colors: [paleta.acento, paleta.dorado],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(width: 3, height: 24)
                .clipShape(Capsule())
                .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 1) {
                    Text(vm.sesionActual.nombre)
                        .font(HorizonteTipografia.titulo(.title3, peso: .bold))
                        .foregroundStyle(paleta.texto)
                    Text(vm.sesionActual.categoria)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(paleta.secundario)
                }
            }
            .lineLimit(1)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier("horizonte-encabezado-sesion")

            Spacer(minLength: 4)

            HStack(spacing: 8) {
                if let ultimo = tiempos.last {
                    IconoBotonHorizonte(
                        titulo: "Eliminar último tiempo",
                        icono: "trash",
                        destructivo: true
                    ) {
                        tiempoPorEliminar = ultimo
                    }
                }
                IconoBotonHorizonte(
                    titulo: (ajustes?.mostrarScramble ?? mostrarScramble) ? "Ver diagrama" : "Ver scramble y diagrama",
                    icono: "cube.transparent",
                    colorAcento: paleta.lavanda
                ) {
                    mostrarDiagrama.toggle()
                }
                .disabled(!vm.scrambleListo)
            }
            .fixedSize()
        }
    }

    private func bloqueScramble(compacto: Bool) -> some View {
        Group {
            switch vm.estadoScramble {
            case .listo:
                MezclaCronometroDesplazable(scramble: vm.scrambleActual) { textoScramble }
            case .preparando:
                ProgressView("Preparando mezcla…")
                    .font(.subheadline)
                    .tint(paleta.acento)
            case .error:
                VStack(spacing: 8) {
                    Text("No se pudo generar el scramble.")
                        .font(.subheadline)
                    Button("Reintentar", action: vm.reintentarScramble)
                        .buttonStyle(BotonHorizonte(estilo: .secundario))
                }
            }
        }
        .foregroundStyle(paleta.texto)
        .padding(.horizontal, 14)
        .padding(.vertical, compacto ? 8 : 10)
        .frame(maxWidth: .infinity)
        .fixedSize(horizontal: false, vertical: true)
        .superficieHorizonte(translucida: true, radio: 10)
    }

    private var textoScramble: some View {
        Text(vm.scrambleActual)
            .font(fuenteScramble.font(
                tamano: (ajustes?.tamanoScramble ?? tamanoScramble).tamanoFuenteAjustado(para: vm.sesionActual.categoria),
                pesoPredeterminado: .medium
            ))
            .monospacedDigit()
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .textSelection(.enabled)
            .accessibilityIdentifier("horizonte-scramble")
    }

    private var instrumento: some View {
        SuperficieCronometro(
            vm: vm,
            mantenerParaIniciar: ajustes?.mantener ?? mantener,
            tiempoEspera: AjustesInicioCronometro.esperaValida(ajustes?.espera ?? espera),
            inspeccionForzada: ajustes?.inspeccion, ocultarTiempoForzado: ajustes?.ocultarTiempo
        ) { valor, color in
            let record = vm.esRecordDelUltimoResultado
            VStack(spacing: 6) {
                Text(valor)
                    .font(HorizonteTipografia.digito(
                        tamano: AjustesInicioCronometro.tamanoTimerValido(ajustes?.tamanoTimer ?? tamanoTimer),
                        fuente: fuenteTimer
                    ))
                    .foregroundStyle(color ?? paleta.texto)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.42)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 6)
                    .overlay(alignment: .bottom) {
                        if destacarNuevoResultado && !intentoActivo {
                            Rectangle()
                                .fill(paleta.acento)
                                .frame(width: 36, height: 2)
                                .offset(y: 2)
                        }
                    }
                    .accessibilityIdentifier("timer-digitos")
                    .fasesSobreDigitos(fases)

                if let ultimo = vm.resultadoCronometro, !intentoActivo, ultimo.penalizacion != .ninguna || record {
                    HStack(spacing: 6) {
                        InsigniaPenalizacionHorizonte(penalizacion: ultimo.penalizacion)
                        if record { EtiquetaRecordCronometro(color: paleta.positivo) }
                    }
                }
            }
            .offset(y: intentoActivo ? 0 : -14 - (expandido ? 24 : 0))
        }
        .ignoresSafeArea()
    }

    private var recientes: some View {
        let ultimos = Array(tiempos.suffix(5))
        let invertidos = Array(ultimos.reversed())

        return Group {
            if tipoDinamico.isAccessibilitySize {
                ScrollView(.horizontal, showsIndicators: false) {
                    filaRecientes(invertidos, base: ultimos)
                }
            } else {
                filaRecientes(invertidos, base: ultimos)
            }
        }
        .superficieHorizonte(translucida: true, radio: 10)
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Últimos tiempos")
        .accessibilityIdentifier("horizonte-ultimos-tiempos")
    }

    private func filaRecientes(_ invertidos: [Tiempo], base: [Tiempo]) -> some View {
        HStack(spacing: 0) {
            ForEach(Array(invertidos.enumerated()), id: \.element.id) { idx, tiempo in
                if idx > 0 {
                    HorizonteSeparador(vertical: true)
                        .padding(.vertical, 7)
                }

                let estado = estadoTiempoReciente(tiempo, entre: base)
                let colorTexto: Color = switch tiempo.penalizacion {
                case .dnf: paleta.peligro
                case .masDos: paleta.advertencia
                case .ninguna:
                    switch estado {
                    case .mejor: paleta.positivo
                    case .peor: paleta.peligro
                    case .normal: paleta.texto
                    }
                }
                VStack(spacing: 2) {
                    Text(tiempo.texto(largo: false, formato: .compacto))
                        .font(.system(size: recientesTamano, weight: .semibold, design: .serif))
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.68)
                        .foregroundStyle(colorTexto)
                }
                .frame(maxWidth: .infinity, minHeight: 34)
                .padding(.horizontal, 4)
                .accessibilityElement(children: .combine)
                .accessibilityValue(estado == .mejor ? "Mejor" : (estado == .peor ? "Peor" : ""))
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private var resumen: some View {
        let metricas: [(String, String, Color?)] = [
            ("Solves", "\(tiempos.count)", nil),
            ("Media", EstiloVisual.promedio(vm.resumenEstadistico.media), paleta.acento),
            ("Mejor", vm.resumenEstadistico.mejor?.texto(largo: false) ?? "—", paleta.positivo),
            ("Peor", vm.resumenEstadistico.peor?.texto(largo: false) ?? "—", paleta.peligro)
        ]
        let promedios: [(String, String, Color?)] = [
            ("Mo3", EstiloVisual.promedio(mo3(tiempos: tiempos)), paleta.lavanda),
            ("Ao5", EstiloVisual.promedio(avg(tiempos: tiempos, cantidad: 5)), paleta.lavanda),
            ("Ao12", EstiloVisual.promedio(avg(tiempos: tiempos, cantidad: 12)), paleta.lavanda),
            ("Ao50", EstiloVisual.promedio(avg(tiempos: tiempos, cantidad: 50)), paleta.lavanda)
        ]

        return Button {
            withAnimation(movimiento.animacion(.estructura, alternativa: reducirMovimiento ? nil : .terminalResorte)) {
                expandido.toggle()
            }
        } label: {
            VStack(spacing: 0) {
                HorizonteFranjaHorizonte(grosor: 2)

                if tipoDinamico.isAccessibilitySize {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 2), spacing: 8) {
                        ForEach(expandido ? metricas + promedios : metricas, id: \.0) { dato in
                            celdaResumen(dato.0, valor: dato.1, colorPersonalizado: dato.2)
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                } else {
                    filaResumen(metricas)
                    if expandido {
                        HorizonteSeparador()
                        filaResumen(promedios)
                    }
                }
            }
            .contentShape(Rectangle())
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .superficieHorizonte(translucida: true, radio: 10)
        }
        .buttonStyle(.plain)
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityValue(expandido ? "Expandido" : "Contraído")
        .accessibilityHint(expandido ? "Oculta los promedios" : "Muestra los promedios")
    }

    private func filaResumen(_ columnas: [(String, String, Color?)]) -> some View {
        HStack(spacing: 0) {
            ForEach(Array(columnas.enumerated()), id: \.element.0) { idx, dato in
                if idx > 0 {
                    HorizonteSeparador(vertical: true)
                        .padding(.vertical, 7)
                }
                celdaResumen(dato.0, valor: dato.1, colorPersonalizado: dato.2)
            }
        }
    }

    private func celdaResumen(_ titulo: String, valor: String, colorPersonalizado: Color?) -> some View {
        let ausente = valor == "—"
        let esPromedio = titulo == "Mo3" || titulo.hasPrefix("Ao")
        let colorValor: Color = if ausente {
            paleta.terciario
        } else if titulo == "Mejor" {
            paleta.positivo
        } else if titulo == "Media" {
            paleta.acento
        } else {
            paleta.texto
        }

        return VStack(spacing: 2) {
            Text(LocalizedStringKey(titulo))
                .font(.system(size: 11.5, weight: .bold))
                .tracking(0.35)
                .textCase(.uppercase)
                .foregroundStyle(ausente ? paleta.terciario : (esPromedio ? (colorPersonalizado ?? paleta.secundario) : paleta.secundario))
                .lineLimit(1)
                .minimumScaleFactor(0.78)
            Text(titulo == "Solves" ? valor : FormatoVisualTiempo.compacto.aplicar(valor))
                .font(.system(size: metricaTamano, weight: ausente ? .regular : .bold, design: .serif))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .foregroundStyle(colorValor)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .padding(.horizontal, 4)
        .accessibilityElement(children: .combine)
    }
}
