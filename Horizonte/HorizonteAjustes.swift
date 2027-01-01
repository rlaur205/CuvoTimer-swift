import SwiftUI

struct HorizonteAjustes: View {
    @ScaledMetric(relativeTo: .caption) private var textoCaption: CGFloat = 13.2
    @ScaledMetric(relativeTo: .subheadline) private var textoSubheadline: CGFloat = 16.5
    @ScaledMetric(relativeTo: .footnote) private var textoFootnote: CGFloat = 14.3
    @EnvironmentObject private var cuenta: CuentaViewModel
    @AppStorage(IdiomaAjuste.clave) private var idiomaElegido: IdiomaAjuste = .sistema
    let vm: RubikViewModel?
    let varianteSplits: Binding<VarianteHorizonte>?

    @Environment(\.horizonte) private var paleta
    @Environment(\.colorScheme) private var colorScheme
    @AppStorage("temaApp") private var temaElegido: TemaApp = .claro
    @AppStorage("temaDelSistema") private var temaDelSistema = true
    @AppStorage(AparienciaDiseno.claveDiseno) private var disenoApp: DisenoApp = .horizonte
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

    init(vm: RubikViewModel? = nil, varianteSplits: Binding<VarianteHorizonte>? = nil) {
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

    @State private var panel: Panel?
    @State private var mostrarCuenta = false
    @State private var restablecer = false

    var body: some View {
        HorizontePantalla(alturaPaisaje: 142, margenSuperior: 13) {
            HorizonteEncabezado(titulo: "Ajustes") { EmptyView() }
            if vm != nil { cuentaSeccion }
            apariencia
            texto
            temporizador
            if vm != nil {
                datos
                acerca
            }
        }
        .sheet(item: $panel, content: contenidoPanel)
        .fullScreenCover(isPresented: $mostrarCuenta) {
            CuentaView(diseno: .horizonte)
        }
        .confirmacionAccion(
            presentada: $restablecer,
            estilo: .horizonte,
            titulo: "¿Restablecer los ajustes?",
            mensaje: "Se restaurarán los valores predeterminados de esta pantalla. No se modifican tus tiempos ni tus sesiones.",
            accionTitulo: "Restablecer",
            confirmar: restaurarValores
        )
    }

    private var cuentaSeccion: some View {
        HorizonteSeccion(titulo: "Cuenta", tono: .coral, escalaTitulo: 1.1) {
            Button { mostrarCuenta = true } label: {
                HStack(spacing: 10) {
                    Image(systemName: "person.crop.circle")
                        .font(.title3)
                        .foregroundStyle(paleta.acento)
                    if let usuario = cuenta.usuario {
                        Text(usuario.username ?? "Completar perfil").font(.system(size: textoSubheadline))
                    } else {
                        Text("Iniciar sesión").font(.system(size: textoSubheadline))
                    }
                    Spacer(minLength: 8)
                    Image(systemName: "chevron.right")
                        .font(.system(size: textoCaption, weight: .semibold))
                        .foregroundStyle(paleta.terciario)
                        .accessibilityHidden(true)
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("abrir-cuenta")
        }
    }

    private var apariencia: some View {
        HorizonteSeccion(titulo: "Apariencia", tono: .lavanda, escalaTitulo: 1.1) {
            if varianteSplits == nil {
            botonFila("Idioma", detalle: idiomaElegido.nombre) { panel = .idioma }
                .accessibilityIdentifier("abrir-idioma")

            HorizonteSeparador()

            SelectorDiseno(
                diseno: $disenoApp,
                esquemaClasico: temaDelSistema ? colorScheme : temaElegido.colorScheme,
                esquemaRetro: retroDelSistema ? colorScheme : (retroOscuro ? .dark : .light),
                esquemaHorizonte: paleta.oscura ? .dark : .light,
                esquemaPlumon: variantePlumon.colorScheme ?? colorScheme,
                texto: paleta.texto,
                linea: paleta.borde,
                seleccion: paleta.acento,
                escalaTexto: 1.1
            )

            HorizonteSeparador()

            }
            VStack(alignment: .leading, spacing: 8) {
                Text("Tema de la app")
                    .font(.system(size: textoSubheadline, weight: .semibold))
                HStack(spacing: 8) {
                    ForEach(VarianteHorizonte.allCases) { variante in
                        let activa = (varianteSplits?.wrappedValue ?? varianteHorizonte) == variante
                        let colorIconoInactivo: Color = switch variante {
                        case .claro: paleta.dorado
                        case .oscuro: paleta.lavanda
                        case .sistema: paleta.acento
                        }
                        Button {
                            if let varianteSplits { varianteSplits.wrappedValue = variante }
                            else { varianteHorizonte = variante }
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: variante.icono)
                                    .font(.system(size: textoCaption))
                                    .foregroundStyle(activa ? paleta.textoSobreAcento : colorIconoInactivo)
                                Text(variante.nombre)
                                    .font(.system(size: textoCaption, weight: .semibold))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.75)
                            }
                            .frame(maxWidth: .infinity, minHeight: 42)
                            .foregroundStyle(activa ? paleta.textoSobreAcento : paleta.texto)
                            .background(
                                activa ? paleta.acento : paleta.superficieSecundaria,
                                in: RoundedRectangle(cornerRadius: 9, style: .continuous)
                            )
                            .overlay {
                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                    .strokeBorder(activa ? paleta.acento : paleta.borde, lineWidth: 1)
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(activa ? .isSelected : [])
                        .accessibilityIdentifier("horizonte-variante-\(variante.rawValue)")
                    }
                }
            }
        }
    }

    private var texto: some View {
        HorizonteSeccion(titulo: "Texto", tono: .dorado, escalaTitulo: 1.1) {
            Toggle("Mostrar scramble", isOn: $mostrarScramble)
                .toggleStyle(InterruptorHorizonte(tamanoTexto: textoSubheadline))

            HorizonteSeparador()

            if varianteSplits == nil {
                botonFila("Fuente del scramble", detalle: LocalizedStringKey(fuenteScramble.nombre)) {
                    panel = .fuenteScramble
                }
                .accessibilityIdentifier("selector-fuente-scramble")
                HorizonteSeparador()
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Tamaño del scramble")
                    .font(.system(size: textoSubheadline, weight: .semibold))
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
                    colorActivo: paleta.acento,
                    colorInactivo: paleta.borde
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
                            .foregroundStyle(activo ? paleta.acento : paleta.secundario)
                            .frame(maxWidth: .infinity, alignment: .center)
                    }
                }
                .accessibilityHidden(true)
            }

            Text("R U2 F’ D L2 B R’ U")
                .font(fuenteScramble.font(tamano: tamanoScramble.tamanoFuente, pesoPredeterminado: .medium))
                .foregroundStyle(paleta.texto)
                .frame(maxWidth: .infinity)
                .padding(12)
                .background(paleta.superficieSecundaria.opacity(0.6), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(paleta.borde, lineWidth: 1)
                }
                .accessibilityLabel("Vista previa del scramble")
        }
    }

    private var temporizador: some View {
        HorizonteSeccion(titulo: "Temporizador", tono: .teal, escalaTitulo: 1.1) {
            controlNumerico("Tamaño del timer", valor: Binding(
                get: { AjustesInicioCronometro.tamanoTimerValido(tamanoTimer) },
                set: { tamanoTimer = $0 }
            ), rango: AjustesInicioCronometro.rangoTamanoTimer, paso: 1, texto: "\(Int(tamanoTimer)) pt")

            Text(AjustesInicioCronometro.ejemploTemporizador)
                .font(HorizonteTipografia.digito(
                    tamano: AjustesInicioCronometro.tamanoTimerValido(tamanoTimer),
                    fuente: fuenteTimer
                ))
                .monospacedDigit()
                .minimumScaleFactor(0.4)
                .lineLimit(1)
                .frame(maxWidth: .infinity)
                .padding(10)
                .background(paleta.superficieSecundaria.opacity(0.55), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(paleta.borde, lineWidth: 1)
                }
                .accessibilityLabel("Vista previa del temporizador")

            HorizonteSeparador()

            if varianteSplits == nil {
                botonFila("Fuente del timer", detalle: LocalizedStringKey(fuenteTimer.nombre)) {
                    panel = .fuenteTimer
                }
                .accessibilityIdentifier("selector-fuente-timer")
                HorizonteSeparador()
            }

            Group {
                Toggle("Inspección de 15 s", isOn: $inspeccionActivada)
                Toggle("Ocultar tiempo en curso", isOn: $ocultarTiempo)
                Toggle("Mantener para iniciar", isOn: $mantener)
            }
            .toggleStyle(InterruptorHorizonte(tamanoTexto: textoSubheadline))

            controlNumerico("Tiempo de espera", valor: Binding(
                get: { AjustesInicioCronometro.esperaValida(espera) },
                set: { espera = AjustesInicioCronometro.esperaValida($0) }
            ), rango: AjustesInicioCronometro.rangoEspera, paso: 0.1, texto: AjustesInicioCronometro.esperaValida(espera).formatted(.number.precision(.fractionLength(1))) + " s")
            .disabled(!mantener)
            .opacity(mantener ? 1 : 0.45)

            if varianteSplits == nil {
                HorizonteSeparador()
                Group {
                    Toggle("Vibración", isOn: vibracion.interruptorVibracion)
                    Toggle("Avisos de inspección", isOn: vibracion.$avisosInspeccion)
                }
                .toggleStyle(InterruptorHorizonte(tamanoTexto: textoSubheadline))
            }
        }
    }

    private var datos: some View {
        HorizonteSeccion(titulo: "Datos", tono: .cielo, escalaTitulo: 1.1) {
            botonFila("Exportar tiempos", detalle: "JSON, CSV") { panel = .exportar }
            HorizonteSeparador()
            botonFila("Importar tiempos") { panel = .importar }
        }
    }

    private var acerca: some View {
        HorizonteSeccion(titulo: "Acerca de", tono: .lavanda, escalaTitulo: 1.1) {
            HStack {
                Text("Versión")
                Spacer()
                Text(AjustesInformacionApp.version)
                    .monospacedDigit()
                    .foregroundStyle(paleta.secundario)
            }
            .font(.system(size: textoSubheadline))
            .frame(minHeight: 36)

            HorizonteSeparador()
            Button {
                restablecer = true
            } label: {
                Text("Restablecer ajustes")
                    .font(.system(size: textoSubheadline, weight: .semibold))
                    .foregroundStyle(paleta.peligro)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }

    @ViewBuilder
    private func contenidoPanel(_ panel: Panel) -> some View {
        switch panel {
        case .cuenta:
            CuentaView(diseno: .horizonte)
        case .idioma:
            IdiomaSelectorView(diseno: .horizonte)
        case .fuenteTimer:
            FuenteSelectorSheet(
                diseno: .horizonte,
                titulo: "Fuente del timer",
                ejemplo: AjustesInicioCronometro.ejemploTemporizador,
                pesoPredeterminado: .bold,
                identificador: "fuente-timer",
                seleccion: $fuenteTimer
            )
        case .fuenteScramble:
            FuenteSelectorSheet(
                diseno: .horizonte,
                titulo: "Fuente del scramble",
                ejemplo: "R U2 F′",
                pesoPredeterminado: .medium,
                identificador: "fuente-scramble",
                seleccion: $fuenteScramble
            )
        case .importar:
            if let vm { ImportarTiemposView(vm: vm, diseno: .horizonte) }
        case .exportar:
            if let vm { ExportarTiemposView(vm: vm, diseno: .horizonte) }
        }
    }

    private func opciones<Valor: Hashable>(_ titulo: LocalizedStringKey, valores: [Valor], seleccion: Binding<Valor>, etiqueta: @escaping (Valor) -> String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(titulo)
                .font(.system(size: textoSubheadline, weight: .semibold))
            HStack(spacing: 8) {
                ForEach(valores, id: \.self) { valor in
                    let activo = seleccion.wrappedValue == valor
                    Button {
                        seleccion.wrappedValue = valor
                    } label: {
                        Text(LocalizedStringKey(etiqueta(valor)))
                            .font(.system(size: textoCaption, weight: .semibold))
                            .minimumScaleFactor(0.7)
                            .frame(maxWidth: .infinity, minHeight: 42)
                            .foregroundStyle(activo ? paleta.textoSobreAcento : paleta.texto)
                            .background(
                                activo ? paleta.acento : paleta.superficieSecundaria.opacity(0.65),
                                in: RoundedRectangle(cornerRadius: 11, style: .continuous)
                            )
                            .overlay {
                                RoundedRectangle(cornerRadius: 11, style: .continuous)
                                    .strokeBorder(activo ? paleta.acento : paleta.borde, lineWidth: 1)
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(activo ? .isSelected : [])
                }
            }
            .animarMovimiento(.estructura, valor: seleccion.wrappedValue)
        }
    }

    private func controlNumerico(_ titulo: LocalizedStringKey, valor: Binding<Double>, rango: ClosedRange<Double>, paso: Double, texto: String) -> some View {
        VStack(spacing: 4) {
            HStack {
                Text(titulo).font(.system(size: textoSubheadline, weight: .semibold))
                Spacer()
                Text(texto)
                    .font(.system(size: textoCaption, weight: .semibold).monospacedDigit())
                    .foregroundStyle(paleta.secundario)
            }
            AjustesDeslizador(
                value: valor,
                range: rango,
                step: paso,
                colorActivo: paleta.acento,
                colorInactivo: paleta.borde
            )
            .frame(height: 36)
            .accessibilityLabel(titulo)
            .accessibilityValue(texto)
        }
    }

    private func botonFila(_ titulo: LocalizedStringKey, detalle: LocalizedStringKey? = nil, destructivo: Bool = false, accion: @escaping () -> Void) -> some View {
        Button(action: accion) {
            HStack(spacing: 8) {
                Text(titulo)
                    .foregroundStyle(destructivo ? paleta.peligro : paleta.texto)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8)
                if let detalle {
                    Text(detalle)
                        .foregroundStyle(paleta.secundario)
                }
                Image(systemName: "chevron.right")
                    .font(.system(size: textoCaption, weight: .semibold))
                    .foregroundStyle(paleta.terciario)
                    .accessibilityHidden(true)
            }
            .font(.system(size: textoSubheadline, weight: .medium))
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
