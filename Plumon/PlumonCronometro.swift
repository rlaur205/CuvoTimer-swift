import SwiftUI

struct PlumonCronometro: View {
    @ScaledMetric(relativeTo: .subheadline) private var tamanoReciente = 19.5
    @ScaledMetric(relativeTo: .callout) private var tamanoEstadistica = 20.8
    @ObservedObject var vm: RubikViewModel
    let abrirCompetencia: () -> Void

    @Environment(\.plumon) private var paleta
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
    @State private var idRecordAnimado: UUID?
    @State private var progresoTrazoRecord: CGFloat = 0

    private var tiempos: [Tiempo] { vm.sesionActual.tiempos }
    private var intentoActivo: Bool { vm.timerState.intentoActivo }
    private var corriendo: Bool { vm.timerState.estaCorriendo }

    private var esRecordPersonalActual: Bool {
        guard !intentoActivo,
              let resultado = vm.resultadoCronometro,
              resultado.segundosValidos != nil else { return false }
        return mejorTiempo(tiempos: tiempos)?.id == resultado.id
    }

    var body: some View {
        GeometryReader { espacio in
            ZStack {
                // Nivel 0: Hoja blanca o pizarrón negro limpio sin degradados ni texturas.
                paleta.fondo
                    .ignoresSafeArea()

                // Nivel 1: Superficie táctil amplia y dígitos centrales fijos.
                instrumento

                // Nivel 2: Encabezado/scramble arriba y bloque único inferior abajo.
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
        .alert("¿Eliminar último tiempo?", isPresented: Binding(
            get: { tiempoPorEliminar != nil },
            set: { if !$0 { tiempoPorEliminar = nil } }
        ), presenting: tiempoPorEliminar) { tiempo in
            Button("Eliminar", role: .destructive) { vm.borrarUltimoTiempo(id: tiempo.id) }
            Button("Cancelar", role: .cancel) {}
        } message: { tiempo in
            Text("Se eliminará el tiempo \(tiempo.texto(largo: true)) de esta sesión.")
        }
        .onChange(of: intentoActivo) { _, activo in
            if activo {
                progresoTrazoRecord = 0
            }
        }
        .onChange(of: vm.resultadoCronometro?.id) { _, nuevoID in
            guard let nuevoID, esRecordPersonalActual, idRecordAnimado != nuevoID else { return }
            idRecordAnimado = nuevoID
            if reducirMovimiento {
                progresoTrazoRecord = 1
            } else {
                progresoTrazoRecord = 0
                withAnimation(.easeInOut(duration: 0.65)) {
                    progresoTrazoRecord = 1
                }
            }
        }
    }

    private func capasSuperiorEInferior(altoDisponible: CGFloat) -> some View {
        let compacto = altoDisponible < 640

        return VStack(spacing: 0) {
            VStack(spacing: compacto ? 8 : 12) {
                encabezado
                if mostrarScramble {
                    bloqueScramble(compacto: compacto)
                } else {
                    if !tiempos.isEmpty {
                        recientes
                            .padding(.top, compacto ? 16 : 18)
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

            if !tiempos.isEmpty {
                VStack(spacing: compacto ? 8 : 10) {
                    if mostrarScramble {
                        recientes
                    }
                    bloqueEstadisticas(compacto: compacto)
                }
                .opacity(intentoActivo ? 0 : 1)
                .allowsHitTesting(!intentoActivo)
                .accessibilityHidden(intentoActivo)
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, compacto ? 4 : 8)
        .padding(.bottom, compacto ? 8 : 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .animation(reducirMovimiento ? nil : .easeOut(duration: 0.2), value: intentoActivo)
    }

    // MARK: - Encabezado y scramble

    private var encabezado: some View {
        HStack(spacing: 10) {
            BotonCompetencia(diseno: .plumon, abrir: abrirCompetencia)

            HStack(spacing: 8) {
                PlumonLineaForma(semilla: 17, grosor: 3.4, vertical: true)
                    .fill(paleta.azul)
                    .frame(width: 6, height: 24)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 1) {
                    Text(vm.sesionActual.categoria)
                        .font(PlumonTipografia.titulo(.title3, peso: .bold))
                        .foregroundStyle(paleta.tinta)
                    if vm.sesionActual.nombre.localizedCaseInsensitiveCompare(vm.sesionActual.categoria) != .orderedSame {
                        Text(vm.sesionActual.nombre)
                            .font(PlumonTipografia.etiqueta(.caption, peso: .semibold))
                            .foregroundStyle(paleta.secundario)
                    }
                }
            }
            .lineLimit(1)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier("plumon-encabezado-sesion")

            Spacer(minLength: 4)

            HStack(spacing: 8) {
                if let ultimo = tiempos.last {
                    IconoBotonPlumon(
                        titulo: "Eliminar último tiempo",
                        icono: "trash",
                        colorAcento: paleta.rojo,
                        semilla: 23
                    ) {
                        tiempoPorEliminar = ultimo
                    }
                }

                IconoBotonPlumon(
                    titulo: mostrarScramble ? "Ver diagrama" : "Ver scramble y diagrama",
                    icono: "cube.transparent",
                    colorAcento: paleta.tinta,
                    semilla: 29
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
                    .padding(16)
                    .frame(idealWidth: mostrarScramble ? 278 : 340, maxWidth: 340)
                    .foregroundStyle(paleta.tinta)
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
                if vm.scrambleActual.count > 100 {
                    ViewThatFits(in: .vertical) {
                        textoScramble
                            .fixedSize(horizontal: false, vertical: true)
                        ScrollView {
                            textoScramble
                                .padding(.trailing, 20)
                        }
                        .frame(height: compacto ? 88 : 114)
                        .scrollIndicators(.visible)
                        .overlay(alignment: .bottomTrailing) {
                            Image(systemName: "chevron.down")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(paleta.secundario)
                                .padding(4)
                                .background(paleta.fondo)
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
                    .font(PlumonTipografia.etiqueta(.subheadline, peso: .medium))
                    .tint(paleta.azul)
            case .error:
                VStack(spacing: 8) {
                    Text("No se pudo generar el scramble.")
                        .font(PlumonTipografia.etiqueta(.subheadline, peso: .medium))
                    Button("Reintentar", action: vm.reintentarScramble)
                        .buttonStyle(BotonPlumon(color: paleta.tinta, semilla: 41))
                }
            }
        }
        .foregroundStyle(paleta.tinta)
        .padding(.horizontal, 18)
        .padding(.vertical, compacto ? 12 : 14)
        .frame(maxWidth: .infinity)
        .fixedSize(horizontal: false, vertical: true)
        .background(paleta.fondo, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .marcoPlumon(color: paleta.tinta, semilla: 101, grosor: 3.5, radio: 16)
    }

    private var textoScramble: some View {
        Text(vm.scrambleActual)
            .font(fuenteScramble.font(
                tamano: tamanoScramble.tamanoFuenteAjustado(para: vm.sesionActual.categoria),
                pesoPredeterminado: .semibold
            ))
            .monospacedDigit()
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .textSelection(.enabled)
            .accessibilityIdentifier("plumon-scramble")
    }

    // MARK: - Cronómetro central

    private var instrumento: some View {
        SuperficieCronometro(
            vm: vm,
            mantenerParaIniciar: mantener,
            tiempoEspera: AjustesInicioCronometro.esperaValida(espera),
            colorListo: colorListo.color
        ) { valor, color in
            VStack(spacing: 6) {
                Text(valor)
                    .font(PlumonTipografia.digito(
                        tamano: AjustesInicioCronometro.tamanoTimerValido(tamanoTimer),
                        fuente: fuenteTimer
                    ))
                    .foregroundStyle(color ?? paleta.tinta)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.42)
                    .padding(.horizontal, 28)
                    .padding(.vertical, 14)
                    .overlay {
                        if esRecordPersonalActual {
                            let avance = reducirMovimiento ? 1.0 : progresoTrazoRecord
                            PlumonCirculoForma(
                                semilla: 407,
                                grosor: 3.4,
                                vueltasExtra: 0.10,
                                progreso: avance
                            )
                            .fill(paleta.verde)
                            .allowsHitTesting(false)
                            .accessibilityLabel("Récord personal")
                        }
                    }
                    .overlay(alignment: .topTrailing) {
                        if esRecordPersonalActual && (progresoTrazoRecord >= 0.85 || reducirMovimiento) {
                            HStack(spacing: 3) {
                                PlumonEstrellaForma(semilla: 419, grosor: 1.6)
                                    .fill(paleta.amarillo)
                                    .frame(width: 12, height: 12)
                                Text("PB")
                                    .font(PlumonTipografia.etiqueta(.caption2, peso: .heavy))
                                    .foregroundStyle(paleta.verde)
                            }
                            .offset(x: -8, y: 2)
                            .accessibilityHidden(true)
                        }
                    }
                    .accessibilityIdentifier("timer-digitos")

                if let ultimo = vm.resultadoCronometro, !intentoActivo, ultimo.penalizacion != .ninguna {
                    insigniaPenalizacionCentral(ultimo.penalizacion)
                }
            }
            .offset(y: intentoActivo ? 0 : (tiempos.isEmpty ? -12 : -18))
        }
        .ignoresSafeArea()
    }

    @ViewBuilder
    private func insigniaPenalizacionCentral(_ penalizacion: PenalizacionTiempo) -> some View {
        if penalizacion == .masDos {
            VStack(spacing: 2) {
                Text("+2")
                    .font(PlumonTipografia.cifra(.subheadline, peso: .heavy))
                    .monospacedDigit()
                    .foregroundStyle(paleta.amarilloTexto)
                PlumonSubrayadoForma(semilla: 431, grosor: 2.2)
                    .fill(paleta.amarillo)
                    .frame(width: 28, height: 4)
            }
            .accessibilityLabel("+2")
        } else if penalizacion == .dnf {
            VStack(spacing: 2) {
                HStack(spacing: 4) {
                    PlumonTacheForma(semilla: 433, grosor: 2.0)
                        .fill(paleta.rojo)
                        .frame(width: 10, height: 10)
                    Text("DNF")
                        .font(PlumonTipografia.cifra(.subheadline, peso: .heavy))
                        .foregroundStyle(paleta.rojo)
                }
                PlumonSubrayadoForma(semilla: 437, grosor: 2.2)
                    .fill(paleta.rojo)
                    .frame(width: 44, height: 4)
            }
            .accessibilityLabel("DNF")
        }
    }

    // MARK: - Tiempos recientes y bloque de estadísticas

    private func bloqueEstadisticas(compacto: Bool) -> some View {
        let metricas: [(String, String, Color?)] = [
            ("Solves", "\(tiempos.count)", nil),
            ("Media", EstiloVisual.promedio(mediaTotal(tiempos: tiempos)), paleta.azul),
            ("Mejor", mejorTiempo(tiempos: tiempos)?.texto(largo: false) ?? "—", paleta.verde),
            ("Peor", peorTiempo(tiempos: tiempos)?.texto(largo: false) ?? "—", paleta.rojo)
        ]
        let promedios: [(String, String, Color?)] = [
            ("Mo3", EstiloVisual.promedio(mo3(tiempos: tiempos)), paleta.azul),
            ("Ao5", EstiloVisual.promedio(avg(tiempos: tiempos, cantidad: 5)), paleta.azul),
            ("Ao12", EstiloVisual.promedio(avg(tiempos: tiempos, cantidad: 12)), paleta.azul),
            ("Ao50", EstiloVisual.promedio(avg(tiempos: tiempos, cantidad: 50)), paleta.azul)
        ]

        return Button {
            withAnimation(reducirMovimiento ? nil : .easeInOut(duration: 0.2)) {
                expandido.toggle()
            }
        } label: {
            VStack(spacing: compacto ? 6 : 8) {
                if tipoDinamico.isAccessibilitySize {
                    gridEstadisticas(metricas)
                    if expandido {
                        PlumonDivisorTrazo(semilla: 509, grosor: 1.7, corto: false)
                            .padding(.horizontal, 4)
                        gridEstadisticas(promedios)
                    }
                } else {
                    filaEstadisticas(metricas)
                    if expandido {
                        PlumonDivisorTrazo(semilla: 509, grosor: 1.7, corto: false)
                            .padding(.horizontal, 4)
                        filaEstadisticas(promedios)
                    }
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, compacto ? 9 : 11)
            .frame(maxWidth: .infinity)
            .background(paleta.fondo, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .marcoPlumon(color: paleta.tinta, semilla: 161, grosor: 3.6, radio: 18)
            .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityValue(expandido ? "Expandido" : "Contraído")
        .accessibilityHint(expandido ? "Oculta los promedios" : "Muestra los promedios")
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
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Últimos tiempos")
        .accessibilityIdentifier("plumon-ultimos-tiempos")
    }

    private func filaRecientes(_ invertidos: [Tiempo], base: [Tiempo]) -> some View {
        HStack(alignment: .top, spacing: 0.5) {
            ForEach(Array(invertidos.enumerated()), id: \.element.id) { idx, tiempo in
                if idx > 0 {
                    PlumonLineaForma(semilla: 480 + idx, grosor: 1.15, vertical: true, curvatura: 0.45)
                        .fill(paleta.trazoMedio.opacity(0.975))
                        .frame(width: 3, height: tamanoReciente * 1.06)
                        .padding(.top, 7)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }

                let estado = estadoTiempoReciente(tiempo, entre: base)
                let esMejor = estado == .mejor && tiempo.segundosValidos != nil
                let esPeorRojo = estado == .peor && tiempo.penalizacion != .masDos
                let colorTexto: Color = switch tiempo.penalizacion {
                case .dnf: paleta.rojo
                case .masDos: paleta.amarilloTexto
                case .ninguna:
                    switch estado {
                    case .mejor: paleta.verde
                    case .peor: paleta.rojo
                    case .normal: paleta.tinta
                    }
                }

                VStack(spacing: 3) {
                    Group {
                        if tiempo.penalizacion == .dnf {
                            HStack(spacing: 2) {
                                PlumonTacheForma(semilla: 260 + idx, grosor: 1.6)
                                    .fill(paleta.rojo)
                                    .frame(width: 8, height: 8)
                                Text("DNF")
                            }
                        } else {
                            Text(tiempoCompactoCronometro(textoPrincipalReciente(tiempo)))
                        }
                    }
                    .font(.system(size: tamanoReciente, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.68)
                    .foregroundStyle(colorTexto)
                    .padding(.horizontal, esMejor ? 9 : 4)
                    .padding(.vertical, 5)
                    .overlay {
                        if esMejor {
                            PlumonCirculoForma(semilla: 300 + idx, grosor: 2.4, vueltasExtra: 0.08)
                                .fill(paleta.verde)
                                .allowsHitTesting(false)
                                .accessibilityHidden(true)
                        }
                    }

                    if esPeorRojo {
                        PlumonSubrayadoForma(semilla: 201 + idx, grosor: 2.8)
                            .fill(paleta.rojo)
                            .frame(width: 28, height: 4)
                            .accessibilityHidden(true)
                    }

                    if tiempo.penalizacion == .masDos {
                        Text("+2")
                            .font(PlumonTipografia.etiqueta(.caption2, peso: .heavy))
                            .monospacedDigit()
                            .foregroundStyle(paleta.amarilloTexto)
                            .lineLimit(1)
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 36, alignment: .top)
                .accessibilityElement(children: .combine)
                .accessibilityLabel(tiempo.texto(largo: true))
                .accessibilityValue(valorAccesibleReciente(esMejor: esMejor, esPeor: esPeorRojo))
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private func textoPrincipalReciente(_ tiempo: Tiempo) -> String {
        switch tiempo.penalizacion {
        case .ninguna:
            return tiempo.texto(largo: false)
        case .masDos:
            return String(formatoTiempo(tiempo.segundosValidos ?? tiempo.tiempo).dropLast())
        case .dnf:
            return "DNF"
        }
    }

    private func valorAccesibleReciente(esMejor: Bool, esPeor: Bool) -> String {
        if esMejor { return "Mejor" }
        if esPeor { return "Peor" }
        return ""
    }

    private func filaEstadisticas(_ columnas: [(String, String, Color?)]) -> some View {
        HStack(spacing: 4) {
            ForEach(columnas, id: \.0) { dato in
                celdaResumen(dato.0, valor: dato.1, colorPersonalizado: dato.2)
            }
        }
    }

    private func gridEstadisticas(_ columnas: [(String, String, Color?)]) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 2), spacing: 6) {
            ForEach(columnas, id: \.0) { dato in
                celdaResumen(dato.0, valor: dato.1, colorPersonalizado: dato.2)
            }
        }
    }

    private func celdaResumen(_ titulo: String, valor: String, colorPersonalizado: Color?) -> some View {
        let ausente = valor == "—"
        let colorValor: Color = ausente ? paleta.terciario : (colorPersonalizado ?? paleta.tinta)

        return VStack(spacing: 1) {
            Text(LocalizedStringKey(titulo))
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(ausente ? paleta.terciario : paleta.secundario)
                .lineLimit(1)
                .minimumScaleFactor(0.78)
            Text(titulo == "Solves" ? valor : tiempoCompactoCronometro(valor))
                .font(.system(size: tamanoEstadistica, weight: ausente ? .regular : .bold, design: .rounded))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .foregroundStyle(colorValor)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 2)
        .padding(.horizontal, 2)
        .accessibilityElement(children: .combine)
    }
}
