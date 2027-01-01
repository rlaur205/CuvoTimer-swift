import SwiftUI

struct PlumonAjustes: View {
    @ScaledMetric(relativeTo: .body) private var textoCuerpoTamano: CGFloat = 19.55
    @ScaledMetric(relativeTo: .subheadline) private var textoTamano: CGFloat = 17.25
    @ScaledMetric(relativeTo: .caption) private var captionTamano: CGFloat = 13.8
    @ScaledMetric(relativeTo: .footnote) private var pieTamano: CGFloat = 14.95
    @EnvironmentObject private var cuenta: CuentaViewModel
    @AppStorage(IdiomaAjuste.clave) private var idiomaElegido: IdiomaAjuste = .sistema
    let vm: RubikViewModel?
    let varianteSplits: Binding<VariantePlumon>?

    @Environment(\.plumon) private var paleta
    @Environment(\.colorScheme) private var colorScheme
    @AppStorage("temaApp") private var temaElegido: TemaApp = .claro
    @AppStorage("temaDelSistema") private var temaDelSistema = true
    @AppStorage(AparienciaDiseno.claveDiseno) private var disenoApp: DisenoApp = .plumon
    @AppStorage(AparienciaRetro.claveOscura) private var retroOscuro = false
    @AppStorage(AparienciaDiseno.claveRetroSistema) private var retroDelSistema = true
    @AppStorage(AparienciaDiseno.claveVarianteHorizonte) private var varianteHorizonte: VarianteHorizonte = .sistema
    @AppStorage(AparienciaDiseno.claveVariantePlumon) private var variantePlumon: VariantePlumon = .sistema

    @AppStorage(AjustesInicioCronometro.claveInspeccion) private var inspeccionActivada = AjustesInicioCronometro.inspeccionPredeterminada
    @AppStorage(AjustesInicioCronometro.claveOcultarTiempo) private var ocultarTiempo = AjustesInicioCronometro.ocultarTiempoPredeterminado
    private var vibracion = PreferenciasVibracionCronometro()
    @AppStorage(AjustesInicioCronometro.claveMantenerParaIniciar) private var mantener = AjustesInicioCronometro.mantenerPredeterminado
    @AppStorage(AjustesInicioCronometro.claveTiempoEspera) private var espera = AjustesInicioCronometro.esperaPredeterminada
    @AppStorage(AjustesInicioCronometro.claveTamanoScramble) private var tamanoScramble = AjustesInicioCronometro.tamanoScramblePredeterminado
    @AppStorage(AjustesInicioCronometro.claveMostrarScramble) private var mostrarScramble = AjustesInicioCronometro.mostrarScramblePredeterminado
    @AppStorage(AjustesInicioCronometro.claveTamanoTimer) private var tamanoTimer = AjustesInicioCronometro.tamanoTimerPredeterminado
    @AppStorage(AjustesInicioCronometro.claveFuenteTimer) private var fuenteTimer = AjustesInicioCronometro.fuenteTimerPredeterminada
    @AppStorage(AjustesInicioCronometro.claveFuenteScramble) private var fuenteScramble = AjustesInicioCronometro.fuenteScramblePredeterminada

    @State private var panel: Panel?
    @State private var mostrarCuenta = false
    @State private var restablecer = false

    init(vm: RubikViewModel? = nil, varianteSplits: Binding<VariantePlumon>? = nil) {
        self.vm = vm
        self.varianteSplits = varianteSplits
        if varianteSplits != nil {
            _inspeccionActivada = AppStorage(wrappedValue: AjustesInicioCronometro.inspeccionPredeterminada, "splits.inspeccion")
            _ocultarTiempo = AppStorage(wrappedValue: AjustesInicioCronometro.ocultarTiempoPredeterminado,
                                        AjustesInicioCronometro.claveOcultarTiempo, store: preferenciasSuperficieSplits)
            _mantener = AppStorage(wrappedValue: AjustesInicioCronometro.mantenerPredeterminado, "splits.mantener")
            _espera = AppStorage(wrappedValue: AjustesInicioCronometro.esperaPredeterminada, "splits.espera")
            _tamanoScramble = AppStorage(wrappedValue: AjustesInicioCronometro.tamanoScramblePredeterminado, "splits.tamanoScramble")
            _mostrarScramble = AppStorage(wrappedValue: AjustesInicioCronometro.mostrarScramblePredeterminado, "splits.mostrarMezcla")
            _tamanoTimer = AppStorage(wrappedValue: AjustesInicioCronometro.tamanoTimerPredeterminado, "splits.tamanoTimer")
        }
    }

    var body: some View {
        AjustesDesplazables(
            separacion: 18,
            margenes: EdgeInsets(top: 18, leading: 18, bottom: 24, trailing: 18)
        ) {
            PlumonEncabezado(titulo: "Ajustes") { EmptyView() }
                .padding(.horizontal, 18)
                .padding(.top, 13)
        } contenido: {
            if varianteSplits == nil { cuentaSeccion }
            apariencia
            texto
            temporizador
            if varianteSplits == nil {
                datos
                acerca
            }
        }
        .background { paleta.fondo.ignoresSafeArea() }
        .sheet(item: $panel) { panel in
            contenidoPanel(panel).environment(\.escalaPanelAjustes, 1.15)
        }
        .fullScreenCover(isPresented: $mostrarCuenta) {
            CuentaView(diseno: .plumon)
        }
        .confirmacionAccion(
            presentada: $restablecer,
            estilo: .plumon,
            titulo: "¿Restablecer los ajustes?",
            mensaje: "Se restaurarán los valores predeterminados de esta pantalla. No se modifican tus tiempos ni tus sesiones.",
            accionTitulo: "Restablecer",
            confirmar: restaurarValores
        )
    }

    private var cuentaSeccion: some View {
        seccionAjustes(titulo: "Cuenta", semilla: 801) {
            Button { mostrarCuenta = true } label: {
                HStack(spacing: 10) {
                    Image(systemName: "person.crop.circle")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(paleta.azul)
                    if let usuario = cuenta.usuario {
                        Text(usuario.username ?? "Completar perfil")
                    } else {
                        Text("Iniciar sesión")
                    }
                    Spacer(minLength: 8)
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(paleta.terciario)
                        .accessibilityHidden(true)
                }
                .font(.system(size: textoTamano, weight: .semibold))
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("abrir-cuenta")
        }
    }

    private var apariencia: some View {
        seccionAjustes(titulo: "Apariencia", semilla: 811) {
            if varianteSplits == nil {
            botonFila("Idioma", detalle: idiomaElegido.nombre) { panel = .idioma }
                .accessibilityIdentifier("abrir-idioma")

            divisorFino(semilla: 813)

            SelectorDiseno(
                diseno: $disenoApp,
                esquemaClasico: temaDelSistema ? colorScheme : temaElegido.colorScheme,
                esquemaRetro: retroDelSistema ? colorScheme : (retroOscuro ? .dark : .light),
                esquemaHorizonte: varianteHorizonte.colorScheme ?? colorScheme,
                esquemaPlumon: paleta.oscura ? .dark : .light,
                texto: paleta.tinta,
                linea: paleta.trazoMedio,
                seleccion: paleta.azul,
                escalaTexto: 1.15
            )

            divisorFino(semilla: 845)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Apariencia de Plumón")
                    .font(.system(size: textoTamano, weight: .semibold))
                HStack(spacing: 8) {
                    ForEach(Array(VariantePlumon.allCases.enumerated()), id: \.element.id) { idx, variante in
                        let activa = (varianteSplits?.wrappedValue ?? variantePlumon) == variante
                        Button {
                            if let varianteSplits { varianteSplits.wrappedValue = variante }
                            else { variantePlumon = variante }
                        } label: {
                            VStack(spacing: 2) {
                                HStack(spacing: 5) {
                                    Image(systemName: variante.icono)
                                        .font(.caption.weight(.semibold))
                                    Text(variante.nombre)
                                        .font(.system(size: captionTamano, weight: activa ? .bold : .semibold))
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.75)
                                }
                                .foregroundStyle(activa ? paleta.azul : paleta.tinta)

                                if activa {
                                    PlumonSubrayadoForma(semilla: 816 + idx, grosor: 2.0)
                                        .fill(paleta.azul)
                                        .frame(width: 28, height: 3)
                                        .accessibilityHidden(true)
                                }
                            }
                            .frame(maxWidth: .infinity, minHeight: 42)
                            .background(paleta.fondo, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                            .overlay {
                                PlumonCajaForma(
                                    semilla: 818 &+ idx * 31,
                                    grosor: activa ? 2.8 : 1.9,
                                    radio: 11,
                                    irregularidad: 2.0
                                )
                                .fill(activa ? paleta.azul : paleta.trazoMedio)
                                .allowsHitTesting(false)
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(activa ? .isSelected : [])
                        .accessibilityIdentifier("plumon-variante-\(variante.rawValue)")
                    }
                }
            }
        }
    }

    private var texto: some View {
        seccionAjustes(titulo: "Texto", semilla: 821) {
            Toggle("Mostrar scramble", isOn: $mostrarScramble)
                .toggleStyle(InterruptorPlumon(tamanoTexto: textoTamano))

            divisorFino(semilla: 823)

            if varianteSplits == nil {
                botonFila("Fuente del scramble", detalle: LocalizedStringKey(fuenteScramble.nombre)) {
                    panel = .fuenteScramble
                }
                .accessibilityIdentifier("selector-fuente-scramble")
                divisorFino(semilla: 825)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Tamaño del scramble")
                    .font(.system(size: textoTamano, weight: .semibold))
                AjustesDeslizador(
                    value: Binding(
                        get: { Double(TamanoScramble.allCases.firstIndex(of: tamanoScramble) ?? 1) },
                        set: { idx in
                            let limitado = min(max(Int(idx.rounded()), 0), TamanoScramble.allCases.count - 1)
                            tamanoScramble = TamanoScramble.allCases[limitado]
                        }
                    ),
                    range: 0...2,
                    step: 1,
                    colorActivo: paleta.azul,
                    colorInactivo: paleta.trazoMedio.opacity(0.45)
                )
                .frame(height: 36)
                .accessibilityLabel("Tamaño del scramble")
                .accessibilityValue(LocalizedStringKey(tamanoScramble.nombre))
                HStack {
                    ForEach(TamanoScramble.allCases) { tamano in
                        let activo = tamano == tamanoScramble
                        Text(LocalizedStringKey(tamano.nombre))
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundStyle(activo ? paleta.azul : paleta.secundario)
                            .frame(maxWidth: .infinity, alignment: .center)
                    }
                }
                .accessibilityHidden(true)
            }

            Text("R U2 F’ D L2 B R’ U")
                .font(fuenteScramble.font(tamano: tamanoScramble.tamanoFuente, pesoPredeterminado: .semibold))
                .foregroundStyle(paleta.tinta)
                .frame(maxWidth: .infinity)
                .padding(12)
                .background(paleta.fondo, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                .overlay {
                    PlumonCajaForma(semilla: 829, grosor: 2.6, radio: 13, irregularidad: 2.0)
                        .fill(paleta.tinta)
                        .allowsHitTesting(false)
                }
                .accessibilityLabel("Vista previa del scramble")
        }
    }

    private var temporizador: some View {
        seccionAjustes(titulo: "Temporizador", semilla: 831) {
            controlNumerico("Tamaño del timer", valor: Binding(
                get: { AjustesInicioCronometro.tamanoTimerValido(tamanoTimer) },
                set: { tamanoTimer = $0 }
            ), rango: AjustesInicioCronometro.rangoTamanoTimer, paso: 1, texto: "\(Int(tamanoTimer)) pt")

            Text(AjustesInicioCronometro.ejemploTemporizador)
                .font(PlumonTipografia.digito(
                    tamano: AjustesInicioCronometro.tamanoTimerValido(tamanoTimer),
                    fuente: fuenteTimer
                ))
                .monospacedDigit()
                .minimumScaleFactor(0.4)
                .lineLimit(1)
                .frame(maxWidth: .infinity)
                .padding(12)
                .background(paleta.fondo, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                .overlay {
                    PlumonCajaForma(semilla: 835, grosor: 2.6, radio: 13, irregularidad: 2.0)
                        .fill(paleta.tinta)
                        .allowsHitTesting(false)
                }
                .accessibilityLabel("Vista previa del temporizador")

            divisorFino(semilla: 833)

            if varianteSplits == nil {
                botonFila("Fuente del timer", detalle: LocalizedStringKey(fuenteTimer.nombre)) {
                    panel = .fuenteTimer
                }
                .accessibilityIdentifier("selector-fuente-timer")
                divisorFino(semilla: 837)
            }

            Group {
                Toggle("Inspección de 15 s", isOn: $inspeccionActivada)
                Toggle("Ocultar tiempo en curso", isOn: $ocultarTiempo)
                Toggle("Mantener para iniciar", isOn: $mantener)
            }
            .toggleStyle(InterruptorPlumon(tamanoTexto: textoTamano))

            controlNumerico("Tiempo de espera", valor: Binding(
                get: { AjustesInicioCronometro.esperaValida(espera) },
                set: { espera = AjustesInicioCronometro.esperaValida($0) }
            ), rango: AjustesInicioCronometro.rangoEspera, paso: 0.1, texto: AjustesInicioCronometro.esperaValida(espera).formatted(.number.precision(.fractionLength(1))) + " s")
            .disabled(!mantener)
            .opacity(mantener ? 1 : 0.45)

            if varianteSplits == nil {
                divisorFino(semilla: 839)
                Group {
                    Toggle("Vibración", isOn: vibracion.interruptorVibracion)
                    Toggle("Avisos de inspección", isOn: vibracion.$avisosInspeccion)
                }
                .toggleStyle(InterruptorPlumon(tamanoTexto: textoTamano))
            }
        }
    }

    private var datos: some View {
        seccionAjustes(titulo: "Datos", semilla: 841) {
            botonFila("Exportar tiempos", detalle: "JSON, CSV") { panel = .exportar }
            divisorFino(semilla: 843)
            botonFila("Importar tiempos") { panel = .importar }
        }
    }

    private var acerca: some View {
        seccionAjustes(titulo: "Acerca de", semilla: 851) {
            HStack {
                Text("Versión")
                Spacer()
                Text(AjustesInformacionApp.version)
                    .monospacedDigit()
                    .foregroundStyle(paleta.secundario)
            }
            .font(.system(size: textoTamano, weight: .semibold))
            .frame(minHeight: 36)

            divisorFino(semilla: 853)
            Button {
                restablecer = true
            } label: {
                Text("Restablecer ajustes")
                    .font(.system(size: textoTamano, weight: .semibold))
                    .foregroundStyle(paleta.rojo)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }

    private func seccionAjustes<Contenido: View>(
        titulo: LocalizedStringKey,
        semilla: Int,
        @ViewBuilder contenido: @escaping () -> Contenido
    ) -> some View {
        PlumonSeccion(titulo: titulo, semilla: semilla, intensidadMarco: 1.0, tamanoTitulo: textoTamano, contenido: contenido)
    }

    private func divisorFino(semilla: Int) -> some View {
        PlumonDivisorTrazo(semilla: semilla, grosor: 2.0, corto: false)
    }

    @ViewBuilder
    private func contenidoPanel(_ panel: Panel) -> some View {
        switch panel {
        case .cuenta:
            CuentaView(diseno: .plumon)
        case .idioma:
            IdiomaSelectorView(diseno: .plumon)
        case .fuenteTimer:
            FuenteSelectorSheet(
                diseno: .plumon,
                titulo: "Fuente del timer",
                ejemplo: AjustesInicioCronometro.ejemploTemporizador,
                pesoPredeterminado: .bold,
                identificador: "fuente-timer",
                seleccion: $fuenteTimer
            )
        case .fuenteScramble:
            FuenteSelectorSheet(
                diseno: .plumon,
                titulo: "Fuente del scramble",
                ejemplo: "R U2 F′",
                pesoPredeterminado: .medium,
                identificador: "fuente-scramble",
                seleccion: $fuenteScramble
            )
        case .importar:
            if let vm { ImportarTiemposView(vm: vm, diseno: .plumon) }
        case .exportar:
            if let vm { ExportarTiemposView(vm: vm, diseno: .plumon) }
        }
    }

    private func opciones<Valor: Hashable>(_ titulo: LocalizedStringKey, valores: [Valor], seleccion: Binding<Valor>, semillaBase: Int, etiqueta: @escaping (Valor) -> String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(titulo)
                .font(.system(size: textoTamano, weight: .semibold))
            HStack(spacing: 8) {
                ForEach(Array(valores.enumerated()), id: \.element) { idx, valor in
                    let activo = seleccion.wrappedValue == valor
                    Button {
                        seleccion.wrappedValue = valor
                    } label: {
                        VStack(spacing: 2) {
                            Text(LocalizedStringKey(etiqueta(valor)))
                                .font(.system(size: captionTamano, weight: activo ? .bold : .semibold))
                                .minimumScaleFactor(0.7)
                                .foregroundStyle(activo ? paleta.azul : paleta.tinta)
                            if activo {
                                PlumonSubrayadoForma(semilla: semillaBase + idx, grosor: 2.0)
                                    .fill(paleta.azul)
                                    .frame(width: 26, height: 3)
                                    .accessibilityHidden(true)
                            }
                        }
                        .frame(maxWidth: .infinity, minHeight: 42)
                        .background(paleta.fondo, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                        .overlay {
                            PlumonCajaForma(
                                semilla: semillaBase &+ 20 &+ idx * 31,
                                grosor: activo ? 2.8 : 1.9,
                                radio: 11,
                                irregularidad: 2.0
                            )
                            .fill(activo ? paleta.azul : paleta.trazoMedio)
                            .allowsHitTesting(false)
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(activo ? .isSelected : [])
                }
            }
        }
    }

    private func controlNumerico(_ titulo: LocalizedStringKey, valor: Binding<Double>, rango: ClosedRange<Double>, paso: Double, texto: String) -> some View {
        VStack(spacing: 4) {
            HStack {
                Text(titulo).font(.system(size: textoTamano, weight: .semibold))
                Spacer()
                Text(texto)
                    .font(.system(size: captionTamano, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(paleta.secundario)
            }
            AjustesDeslizador(
                value: valor,
                range: rango,
                step: paso,
                colorActivo: paleta.azul,
                colorInactivo: paleta.trazoMedio.opacity(0.45)
            )
            .frame(height: 36)
            .accessibilityLabel(titulo)
            .accessibilityValue(texto)
        }
    }

    private func botonFila(_ titulo: LocalizedStringKey, detalle: LocalizedStringKey? = nil, destructivo: Bool = false, accion: @escaping () -> Void) -> some View {
        Button(action: accion) {
            HStack(spacing: 6) {
                Text(titulo)
                    .foregroundStyle(destructivo ? paleta.rojo : paleta.tinta)
                    .lineLimit(1)
                    .minimumScaleFactor(0.76)
                Spacer(minLength: 6)
                if let detalle {
                    Text(detalle)
                        .foregroundStyle(paleta.secundario)
                        .lineLimit(1)
                        .minimumScaleFactor(0.76)
                }
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(paleta.terciario)
                    .accessibilityHidden(true)
            }
            .font(.system(size: textoTamano, weight: .semibold))
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func restaurarValores() {
        inspeccionActivada = AjustesInicioCronometro.inspeccionPredeterminada
        ocultarTiempo = AjustesInicioCronometro.ocultarTiempoPredeterminado
        vibracion.restablecer()
        mantener = AjustesInicioCronometro.mantenerPredeterminado
        espera = AjustesInicioCronometro.esperaPredeterminada
        tamanoScramble = AjustesInicioCronometro.tamanoScramblePredeterminado
        mostrarScramble = AjustesInicioCronometro.mostrarScramblePredeterminado
        tamanoTimer = AjustesInicioCronometro.tamanoTimerPredeterminado
        fuenteTimer = AjustesInicioCronometro.fuenteTimerPredeterminada
        fuenteScramble = AjustesInicioCronometro.fuenteScramblePredeterminada
    }

    private enum Panel: String, Identifiable {
        case cuenta, idioma, fuenteTimer, fuenteScramble, exportar, importar
        var id: Self { self }
    }
}
