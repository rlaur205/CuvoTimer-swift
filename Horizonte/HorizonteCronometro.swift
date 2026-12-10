import SwiftUI

struct HorizonteCronometro: View {
    @ObservedObject var vm: RubikViewModel
    let abrirCompetencia: () -> Void

    @Environment(\.horizonte) private var paleta
    @Environment(\.dynamicTypeSize) private var tipoDinamico
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento

    @AppStorage(AjustesInicioCronometro.claveMantenerParaIniciar) private var mantener = AjustesInicioCronometro.mantenerPredeterminado
    @AppStorage(AjustesInicioCronometro.claveTiempoEspera) private var espera = AjustesInicioCronometro.esperaPredeterminada
    @AppStorage(AjustesInicioCronometro.claveColorListo) private var colorListo = AjustesInicioCronometro.colorPredeterminado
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
            }
        }
        .onChange(of: vm.resultadoCronometro?.id) { _, nuevoID in
            guard nuevoID != nil else { return }
            if reducirMovimiento {
                destacarNuevoResultado = true
            } else {
                withAnimation(.easeOut(duration: 0.25)) {
                    destacarNuevoResultado = true
                }
                Task { @MainActor in
                    try? await Task.sleep(for: .seconds(0.95))
                    withAnimation(.easeOut(duration: 0.45)) {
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
                if mostrarScramble {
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
                if !tiempos.isEmpty {
                    if mostrarScramble {
                        recientes
                    }
                    resumen
                }
            }
            .opacity(intentoActivo ? 0 : 1)
            .allowsHitTesting(!intentoActivo)
            .accessibilityHidden(intentoActivo)
        }
        .padding(.horizontal, 18)
        .padding(.top, compacto ? 4 : 8)
        .padding(.bottom, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .animation(reducirMovimiento ? nil : .easeOut(duration: 0.2), value: intentoActivo)
    }

    private var encabezado: some View {
        HStack(spacing: 10) {
            BotonCompetencia(diseno: .horizonte, abrir: abrirCompetencia)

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
                    Text(vm.sesionActual.categoria)
                        .font(HorizonteTipografia.titulo(.title3, peso: .bold))
                        .foregroundStyle(paleta.texto)
                    if vm.sesionActual.nombre.localizedCaseInsensitiveCompare(vm.sesionActual.categoria) != .orderedSame {
                        Text(vm.sesionActual.nombre)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(paleta.secundario)
                    }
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
                    titulo: mostrarScramble ? "Ver diagrama" : "Ver scramble y diagrama",
                    icono: "cube.transparent",
                    colorAcento: paleta.lavanda
                ) {
                    mostrarDiagrama = true
                }
                .disabled(!vm.scrambleListo)
                .popover(isPresented: $mostrarDiagrama, arrowEdge: .top) {
                    VStack(spacing: 12) {
                        if !mostrarScramble {
                            textoScramble
                        }
                        ImagenScrambleView(scramble: vm.scrambleActual, categoria: vm.sesionActual.categoria)
                            .frame(width: 250, height: 173)
                    }
                    .padding(14)
                    .frame(idealWidth: mostrarScramble ? 278 : 340, maxWidth: 340)
                    .foregroundStyle(paleta.texto)
                    .presentationBackground(paleta.superficie)
                    .presentationCompactAdaptation(.popover)
                }
            }
            .fixedSize()
        }
    }

    private func bloqueScramble(compacto: Bool) -> some View {
        Group {
            switch vm.estadoScramble {
            case .listo:
                if vm.scrambleActual.count > 110 {
                    ViewThatFits(in: .vertical) {
                        textoScramble
                            .fixedSize(horizontal: false, vertical: true)
                        ScrollView {
                            textoScramble
                                .padding(.trailing, 18)
                        }
                        .frame(height: compacto ? 86 : 112)
                        .scrollIndicators(.visible)
                        .overlay(alignment: .bottomTrailing) {
                            Image(systemName: "chevron.down")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(paleta.secundario)
                                .padding(4)
                                .background(paleta.superficieTranslucida, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                                .allowsHitTesting(false)
                                .accessibilityHidden(true)
                        }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                } else {
                    textoScramble
                        .fixedSize(horizontal: false, vertical: true)
                }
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
                tamano: tamanoScramble.tamanoFuenteAjustado(para: vm.sesionActual.categoria),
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
            mantenerParaIniciar: mantener,
            tiempoEspera: AjustesInicioCronometro.esperaValida(espera),
            colorListo: colorListo.color
        ) { valor, color in
            VStack(spacing: 6) {
                Text(valor)
                    .font(HorizonteTipografia.digito(
                        tamano: AjustesInicioCronometro.tamanoTimerValido(tamanoTimer),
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

                if let ultimo = vm.resultadoCronometro, !intentoActivo {
                    InsigniaPenalizacionHorizonte(penalizacion: ultimo.penalizacion)
                }
            }
            .offset(y: -14)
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

                let muestraMinutos = (tiempo.segundosValidos ?? 0) >= 60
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
                    Text(tiempo.texto(largo: false))
                        .font(HorizonteTipografia.cifra(muestraMinutos ? .footnote : .subheadline, peso: .semibold))
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.68)
                        .foregroundStyle(colorTexto)
                }
                .frame(maxWidth: .infinity, minHeight: 34)
                .padding(.horizontal, 4)
                .overlay(alignment: .bottom) {
                    if estado == .mejor && tiempo.penalizacion == .ninguna {
                        Circle()
                            .fill(paleta.positivo)
                            .frame(width: 3, height: 3)
                            .padding(.bottom, 3)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityValue(estado == .mejor ? "Mejor" : (estado == .peor ? "Peor" : ""))
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private var resumen: some View {
        let metricas: [(String, String, Color?)] = [
            ("Solves", "\(tiempos.count)", nil),
            ("Media", EstiloVisual.promedio(mediaTotal(tiempos: tiempos)), paleta.acento),
            ("Mejor", mejorTiempo(tiempos: tiempos)?.texto(largo: false) ?? "—", paleta.positivo),
            ("Peor", peorTiempo(tiempos: tiempos)?.texto(largo: false) ?? "—", paleta.peligro)
        ]
        let promedios: [(String, String, Color?)] = [
            ("Mo3", EstiloVisual.promedio(mo3(tiempos: tiempos)), paleta.lavanda),
            ("Ao5", EstiloVisual.promedio(avg(tiempos: tiempos, cantidad: 5)), paleta.lavanda),
            ("Ao12", EstiloVisual.promedio(avg(tiempos: tiempos, cantidad: 12)), paleta.lavanda),
            ("Ao50", EstiloVisual.promedio(avg(tiempos: tiempos, cantidad: 50)), paleta.lavanda)
        ]

        return Button {
            withAnimation(reducirMovimiento ? nil : .easeInOut(duration: 0.2)) {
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
            Text(valor)
                .font(HorizonteTipografia.cifra(.callout, peso: ausente ? .regular : .bold))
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
