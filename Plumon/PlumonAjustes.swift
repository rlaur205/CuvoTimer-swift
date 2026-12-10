import SwiftUI

struct PlumonAjustes: View {
    @ScaledMetric(relativeTo: .body) private var textoCuerpoTamano: CGFloat = 19.55
    @ScaledMetric(relativeTo: .subheadline) private var textoTamano: CGFloat = 17.25
    @ScaledMetric(relativeTo: .caption) private var captionTamano: CGFloat = 13.8
    @ScaledMetric(relativeTo: .footnote) private var pieTamano: CGFloat = 14.95
    @EnvironmentObject private var cuenta: CuentaViewModel
    @AppStorage(IdiomaAjuste.clave) private var idiomaElegido: IdiomaAjuste = .sistema
    let vm: RubikViewModel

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
    @AppStorage(AjustesInicioCronometro.claveAvisosInspeccion) private var avisosInspeccion = AjustesInicioCronometro.avisosInspeccionPredeterminados
    @AppStorage(AjustesInicioCronometro.claveOcultarTiempo) private var ocultarTiempo = AjustesInicioCronometro.ocultarTiempoPredeterminado
    @AppStorage(AjustesInicioCronometro.claveMantenerParaIniciar) private var mantener = AjustesInicioCronometro.mantenerPredeterminado
    @AppStorage(AjustesInicioCronometro.claveTiempoEspera) private var espera = AjustesInicioCronometro.esperaPredeterminada
    @AppStorage(AjustesInicioCronometro.claveColorListo) private var colorListo = AjustesInicioCronometro.colorPredeterminado
    @AppStorage(AjustesInicioCronometro.claveTamanoScramble) private var tamanoScramble = AjustesInicioCronometro.tamanoScramblePredeterminado
    @AppStorage(AjustesInicioCronometro.claveMostrarScramble) private var mostrarScramble = AjustesInicioCronometro.mostrarScramblePredeterminado
    @AppStorage(AjustesInicioCronometro.claveTamanoTimer) private var tamanoTimer = AjustesInicioCronometro.tamanoTimerPredeterminado
    @AppStorage(AjustesInicioCronometro.claveFuenteTimer) private var fuenteTimer = AjustesInicioCronometro.fuenteTimerPredeterminada
    @AppStorage(AjustesInicioCronometro.claveFuenteScramble) private var fuenteScramble = AjustesInicioCronometro.fuenteScramblePredeterminada

    @State private var panel: Panel?
    @State private var restablecer = false

    var body: some View {
        PlumonPantalla {
            PlumonEncabezado(titulo: "Ajustes") { EmptyView() }
            cuentaSeccion
            apariencia
            texto
            temporizador
            datos
            acerca
        }
        .sheet(item: $panel) { panel in
            contenidoPanel(panel).environment(\.escalaPanelAjustes, 1.15)
        }
        .sheet(isPresented: $restablecer) {
            PlumonConfirmacion(
                titulo: "Restablecer ajustes",
                mensaje: "Se restaurarán los valores predeterminados de esta pantalla. No se modifican tus tiempos ni tus sesiones.",
                accionTitulo: "Restablecer",
                accion: restaurarValores
            )
            .environment(\.escalaPanelAjustes, 1.15)
        }
    }

    private var cuentaSeccion: some View {
        seccionAjustes(titulo: "Cuenta", semilla: 801) {
            Button { panel = .cuenta } label: {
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
            botonFila("Idioma", detalle: idiomaElegido.nombre) { panel = .idioma }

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

            VStack(alignment: .leading, spacing: 8) {
                Text("Apariencia de Plumón")
                    .font(.system(size: textoTamano, weight: .semibold))
                HStack(spacing: 8) {
                    ForEach(Array(VariantePlumon.allCases.enumerated()), id: \.element.id) { idx, variante in
                        let activa = variantePlumon == variante
                        Button {
                            variantePlumon = variante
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

            divisorFino(semilla: 877)

            botonFila("Vista previa de tema", detalle: variantePlumon.nombre) {
                panel = .tema
            }
            .accessibilityIdentifier("abrir-selector-tema")
        }
    }

    private var texto: some View {
        seccionAjustes(titulo: "Texto", semilla: 821) {
            Toggle("Mostrar scramble", isOn: $mostrarScramble)
                .toggleStyle(InterruptorPlumon(tamanoTexto: textoTamano))

            divisorFino(semilla: 823)

            botonFila("Fuente del scramble", detalle: LocalizedStringKey(fuenteScramble.nombre)) {
                panel = .fuenteScramble
            }

            divisorFino(semilla: 825)

            opciones("Tamaño del scramble", valores: TamanoScramble.allCases, seleccion: $tamanoScramble, semillaBase: 826) { $0.nombre }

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

            divisorFino(semilla: 833)

            botonFila("Fuente del timer", detalle: LocalizedStringKey(fuenteTimer.nombre)) {
                panel = .fuenteTimer
            }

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

            divisorFino(semilla: 837)

            Group {
                Toggle("Inspección de 15 s", isOn: $inspeccionActivada)
                if inspeccionActivada {
                    Toggle("Avisos visuales a los 8 y 12 s", isOn: $avisosInspeccion)
                }
                Toggle("Ocultar tiempo en curso", isOn: $ocultarTiempo)
                Toggle("Mantener para iniciar", isOn: $mantener)
            }
            .toggleStyle(InterruptorPlumon(tamanoTexto: textoTamano))

            controlNumerico("Tiempo de espera", valor: Binding(
                get: { AjustesInicioCronometro.esperaValida(espera) },
                set: { espera = $0 }
            ), rango: AjustesInicioCronometro.rangoEspera, paso: 0.1, texto: espera.formatted(.number.precision(.fractionLength(1))) + " s")
            .disabled(!mantener)
            .opacity(mantener ? 1 : 0.45)

            divisorFino(semilla: 839)

            coloresListo
        }
    }

    private var coloresListo: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Color al estar listo")
                .font(.system(size: textoTamano, weight: .semibold))
            HStack(spacing: 8) {
                ForEach(Array(ColorListoAjuste.allCases.enumerated()), id: \.element.id) { idx, opcion in
                    let elegido = colorListo == opcion
                    Button {
                        colorListo = opcion
                    } label: {
                        ZStack {
                            PlumonPuntoTinta(semilla: 840 + idx)
                                .fill(opcion.color)
                                .frame(width: 24, height: 24)
                            if elegido {
                                PlumonCirculoForma(semilla: 846 + idx, grosor: 2.4, vueltasExtra: 0.08)
                                    .fill(paleta.tinta)
                                    .frame(width: 34, height: 34)
                                Image(systemName: "checkmark")
                                    .font(.caption2.weight(.heavy))
                                    .foregroundStyle(.white)
                                    .shadow(color: .black.opacity(0.6), radius: 1)
                            }
                        }
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(LocalizedStringKey(opcion.nombre))
                    .accessibilityAddTraits(elegido ? .isSelected : [])
                }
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
            botonFila("Licencias de terceros") { panel = .licencias }
            divisorFino(semilla: 855)
            botonFila("Restablecer ajustes", destructivo: true) { restablecer = true }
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
        case .tema:
            TemaSelectorView(diseno: .plumon)
        case .idioma:
            PlumonPanel(titulo: "Idioma") {
                VStack(spacing: 8) {
                    ForEach(Array(IdiomaAjuste.allCases.enumerated()), id: \.element.id) { idx, idioma in
                        let activo = idiomaElegido == idioma
                        Button {
                            idiomaElegido = idioma
                            self.panel = nil
                        } label: {
                            HStack {
                                Text(idioma.nombre)
                                    .font(.system(size: textoTamano, weight: activo ? .bold : .semibold))
                                    .foregroundStyle(activo ? paleta.azul : paleta.tinta)
                                Spacer()
                                if activo {
                                    PlumonCheckForma(semilla: 865 &+ idx * 13, grosor: 2.7)
                                        .fill(paleta.verde)
                                        .frame(width: 16, height: 16)
                                }
                            }
                            .padding(.horizontal, 14)
                            .frame(minHeight: 46)
                            .background(paleta.fondo, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                            .overlay {
                                PlumonCajaForma(
                                    semilla: 870 &+ idx * 29,
                                    grosor: activo ? 2.9 : 1.9,
                                    radio: 13,
                                    irregularidad: 2.0
                                )
                                .fill(activo ? paleta.azul : paleta.trazoMedio)
                                .allowsHitTesting(false)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(activo ? .isSelected : [])
                    }
                }
                Text("Sigue los idiomas preferidos del iPhone al elegir Sistema.")
                    .font(.system(size: pieTamano))
                    .foregroundStyle(paleta.secundario)
            }
        case .fuenteTimer:
            selectorFuente("Fuente del timer", ejemplo: AjustesInicioCronometro.ejemploTemporizador, seleccion: $fuenteTimer)
        case .fuenteScramble:
            selectorFuente("Fuente del scramble", ejemplo: "R U2 F’", seleccion: $fuenteScramble)
        case .licencias:
            PlumonPanel(titulo: "Licencias de terceros") {
                Text("El listado de licencias estará disponible en una próxima versión.")
                    .font(.system(size: textoCuerpoTamano))
                    .foregroundStyle(paleta.secundario)
            }
            .presentationDetents([.medium, .large])
        case .importar:
            ImportarTiemposView(vm: vm, diseno: .plumon)
        case .exportar:
            ExportarTiemposView(vm: vm, diseno: .plumon)
        }
    }

    private func selectorFuente<Fuente: FuenteAjuste>(_ titulo: LocalizedStringKey, ejemplo: String, seleccion: Binding<Fuente>) -> some View {
        PlumonPanel(titulo: titulo) {
            VStack(spacing: 8) {
                ForEach(Array(Fuente.allCases.enumerated()), id: \.element.id) { idx, opcion in
                    let activa = seleccion.wrappedValue == opcion
                    Button {
                        seleccion.wrappedValue = opcion
                        panel = nil
                    } label: {
                        HStack(spacing: 8) {
                            Text(LocalizedStringKey(opcion.nombre))
                                .font(opcion.fontLista(tamano: textoTamano / 15 * 16))
                                .foregroundStyle(activa ? paleta.azul : paleta.tinta)
                            Spacer(minLength: 4)
                            Text(ejemplo)
                                .font(opcion.fontLista(tamano: textoTamano))
                                .foregroundStyle(activa ? paleta.azul : paleta.secundario)
                                .lineLimit(1)
                            if activa {
                                PlumonCheckForma(semilla: 890 &+ idx * 13, grosor: 2.5)
                                    .fill(paleta.verde)
                                    .frame(width: 16, height: 16)
                            }
                        }
                        .padding(.horizontal, 14)
                        .frame(minHeight: 46)
                        .background(paleta.fondo, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                        .overlay {
                            PlumonCajaForma(
                                semilla: 900 &+ idx * 29,
                                grosor: activa ? 2.9 : 1.9,
                                radio: 13,
                                irregularidad: 2.0
                            )
                            .fill(activa ? paleta.azul : paleta.trazoMedio)
                            .allowsHitTesting(false)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(activa ? .isSelected : [])
                }
            }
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
            Slider(value: valor, in: rango, step: paso)
                .tint(paleta.azul)
                .accessibilityLabel(titulo)
                .accessibilityValue(texto)
        }
    }

    private func botonFila(_ titulo: LocalizedStringKey, detalle: LocalizedStringKey? = nil, destructivo: Bool = false, accion: @escaping () -> Void) -> some View {
        Button(action: accion) {
            HStack(spacing: 8) {
                Text(titulo)
                    .foregroundStyle(destructivo ? paleta.rojo : paleta.tinta)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8)
                if let detalle {
                    Text(detalle)
                        .foregroundStyle(paleta.secundario)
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
        idiomaElegido = .sistema
        inspeccionActivada = AjustesInicioCronometro.inspeccionPredeterminada
        avisosInspeccion = AjustesInicioCronometro.avisosInspeccionPredeterminados
        ocultarTiempo = AjustesInicioCronometro.ocultarTiempoPredeterminado
        mantener = AjustesInicioCronometro.mantenerPredeterminado
        espera = AjustesInicioCronometro.esperaPredeterminada
        colorListo = AjustesInicioCronometro.colorPredeterminado
        tamanoScramble = AjustesInicioCronometro.tamanoScramblePredeterminado
        mostrarScramble = AjustesInicioCronometro.mostrarScramblePredeterminado
        tamanoTimer = AjustesInicioCronometro.tamanoTimerPredeterminado
        fuenteTimer = AjustesInicioCronometro.fuenteTimerPredeterminada
        fuenteScramble = AjustesInicioCronometro.fuenteScramblePredeterminada
    }

    private enum Panel: String, Identifiable {
        case cuenta, idioma, tema, fuenteTimer, fuenteScramble, exportar, importar, licencias
        var id: Self { self }
    }
}
