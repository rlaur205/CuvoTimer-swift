import SwiftUI

struct HorizonteAjustes: View {
    @ScaledMetric(relativeTo: .caption) private var textoCaption: CGFloat = 13.2
    @ScaledMetric(relativeTo: .subheadline) private var textoSubheadline: CGFloat = 16.5
    @ScaledMetric(relativeTo: .footnote) private var textoFootnote: CGFloat = 14.3
    @EnvironmentObject private var cuenta: CuentaViewModel
    @AppStorage(IdiomaAjuste.clave) private var idiomaElegido: IdiomaAjuste = .sistema
    let vm: RubikViewModel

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
        HorizontePantalla(alturaPaisaje: 142) {
            HorizonteEncabezado(titulo: "Ajustes") { EmptyView() }
            cuentaSeccion
            apariencia
            texto
            temporizador
            datos
            acerca
        }
        .sheet(item: $panel, content: contenidoPanel)
        .sheet(isPresented: $restablecer) {
            ConfirmacionHorizonte(
                titulo: "Restablecer ajustes",
                mensaje: "Se restaurarán los valores predeterminados de esta pantalla. No se modifican tus tiempos ni tus sesiones.",
                accionTitulo: "Restablecer",
                accion: restaurarValores
            )
        }
    }

    private var cuentaSeccion: some View {
        HorizonteSeccion(titulo: "Cuenta", tono: .coral, escalaTitulo: 1.1) {
            Button { panel = .cuenta } label: {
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
            botonFila("Idioma", detalle: idiomaElegido.nombre) { panel = .idioma }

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

            VStack(alignment: .leading, spacing: 8) {
                Text("Tema de la app")
                    .font(.system(size: textoSubheadline, weight: .semibold))
                HStack(spacing: 8) {
                    ForEach(VarianteHorizonte.allCases) { variante in
                        let activa = varianteHorizonte == variante
                        let colorIconoInactivo: Color = switch variante {
                        case .claro: paleta.dorado
                        case .oscuro: paleta.lavanda
                        case .sistema: paleta.acento
                        }
                        Button {
                            varianteHorizonte = variante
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

            botonFila("Vista previa de tema", detalle: varianteHorizonte.nombre) {
                panel = .tema
            }
            .accessibilityIdentifier("abrir-selector-tema")
        }
    }

    private var texto: some View {
        HorizonteSeccion(titulo: "Texto", tono: .dorado, escalaTitulo: 1.1) {
            Toggle("Mostrar scramble", isOn: $mostrarScramble)
                .toggleStyle(InterruptorHorizonte(tamanoTexto: textoSubheadline))

            HorizonteSeparador()

            botonFila("Fuente del scramble", detalle: LocalizedStringKey(fuenteScramble.nombre)) {
                panel = .fuenteScramble
            }

            HorizonteSeparador()

            opciones("Tamaño del scramble", valores: TamanoScramble.allCases, seleccion: $tamanoScramble) { $0.nombre }

            Text("R U2 F’ D L2 B R’ U")
                .font(fuenteScramble.font(tamano: tamanoScramble.tamanoFuente, pesoPredeterminado: .medium))
                .foregroundStyle(paleta.texto)
                .frame(maxWidth: .infinity)
                .padding(11)
                .background(paleta.superficieSecundaria.opacity(0.55), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .accessibilityLabel("Vista previa del scramble")
        }
    }

    private var temporizador: some View {
        HorizonteSeccion(titulo: "Temporizador", tono: .teal, escalaTitulo: 1.1) {
            controlNumerico("Tamaño del timer", valor: Binding(
                get: { AjustesInicioCronometro.tamanoTimerValido(tamanoTimer) },
                set: { tamanoTimer = $0 }
            ), rango: AjustesInicioCronometro.rangoTamanoTimer, paso: 1, texto: "\(Int(tamanoTimer)) pt")

            HorizonteSeparador()

            botonFila("Fuente del timer", detalle: LocalizedStringKey(fuenteTimer.nombre)) {
                panel = .fuenteTimer
            }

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
                .accessibilityLabel("Vista previa del temporizador")

            HorizonteSeparador()

            Group {
                Toggle("Inspección de 15 s", isOn: $inspeccionActivada)
                if inspeccionActivada {
                    Toggle("Avisos visuales a los 8 y 12 s", isOn: $avisosInspeccion)
                }
                Toggle("Ocultar tiempo en curso", isOn: $ocultarTiempo)
                Toggle("Mantener para iniciar", isOn: $mantener)
            }
            .toggleStyle(InterruptorHorizonte(tamanoTexto: textoSubheadline))

            controlNumerico("Tiempo de espera", valor: Binding(
                get: { AjustesInicioCronometro.esperaValida(espera) },
                set: { espera = $0 }
            ), rango: AjustesInicioCronometro.rangoEspera, paso: 0.1, texto: espera.formatted(.number.precision(.fractionLength(1))) + " s")
            .disabled(!mantener)
            .opacity(mantener ? 1 : 0.45)

            HorizonteSeparador()

            coloresListo
        }
    }

    private var coloresListo: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Color al estar listo")
                .font(.system(size: textoSubheadline, weight: .semibold))
            HStack(spacing: 8) {
                ForEach(ColorListoAjuste.allCases) { opcion in
                    let elegido = colorListo == opcion
                    Button {
                        colorListo = opcion
                    } label: {
                        Circle()
                            .fill(opcion.color)
                            .overlay {
                                if elegido {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: textoCaption, weight: .bold))
                                        .foregroundStyle(.white)
                                        .shadow(color: .black.opacity(0.5), radius: 1)
                                }
                            }
                            .frame(width: 24, height: 24)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(
                                elegido ? paleta.acento.opacity(0.14) : paleta.superficieSecundaria.opacity(0.45),
                                in: RoundedRectangle(cornerRadius: 11, style: .continuous)
                            )
                            .overlay {
                                RoundedRectangle(cornerRadius: 11, style: .continuous)
                                    .strokeBorder(elegido ? paleta.acento : paleta.borde.opacity(0.6), lineWidth: elegido ? 1.5 : 1)
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(LocalizedStringKey(opcion.nombre))
                    .accessibilityAddTraits(elegido ? .isSelected : [])
                }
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
            botonFila("Licencias de terceros") { panel = .licencias }
            HorizonteSeparador()
            botonFila("Restablecer ajustes", destructivo: true) { restablecer = true }
        }
    }

    @ViewBuilder
    private func contenidoPanel(_ panel: Panel) -> some View {
        switch panel {
        case .cuenta:
            CuentaView(diseno: .horizonte)
        case .tema:
            TemaSelectorView(diseno: .horizonte)
        case .idioma:
            HorizontePanel(titulo: "Idioma", conPaisaje: true) {
                ForEach(IdiomaAjuste.allCases) { idioma in
                    Button {
                        idiomaElegido = idioma
                        self.panel = nil
                    } label: {
                        HStack {
                            Text(idioma.nombre)
                            Spacer()
                            if idiomaElegido == idioma {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(paleta.acento)
                            }
                        }
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 14)
                    .superficieHorizonte(radio: 13, bordeAcento: idiomaElegido == idioma)
                    .accessibilityAddTraits(idiomaElegido == idioma ? .isSelected : [])
                }
                Text("Sigue los idiomas preferidos del iPhone al elegir Sistema.")
                    .font(.system(size: textoFootnote))
                    .foregroundStyle(paleta.secundario)
            }
        case .fuenteTimer:
            selectorFuente("Fuente del timer", ejemplo: AjustesInicioCronometro.ejemploTemporizador, seleccion: $fuenteTimer)
        case .fuenteScramble:
            selectorFuente("Fuente del scramble", ejemplo: "R U2 F’", seleccion: $fuenteScramble)
        case .licencias:
            HorizontePanel(titulo: "Licencias de terceros") {
                Text("El listado de licencias estará disponible en una próxima versión.")
                    .foregroundStyle(paleta.secundario)
            }
            .presentationDetents([.medium, .large])
        case .importar:
            ImportarTiemposView(vm: vm, diseno: .horizonte)
        case .exportar:
            ExportarTiemposView(vm: vm, diseno: .horizonte)
        }
    }

    private func selectorFuente<Fuente: FuenteAjuste>(_ titulo: LocalizedStringKey, ejemplo: String, seleccion: Binding<Fuente>) -> some View {
        HorizontePanel(titulo: titulo, conPaisaje: true) {
            ForEach(Fuente.allCases) { opcion in
                let activa = seleccion.wrappedValue == opcion
                Button {
                    seleccion.wrappedValue = opcion
                    panel = nil
                } label: {
                    HStack(spacing: 8) {
                        Text(LocalizedStringKey(opcion.nombre))
                            .font(opcion.fontLista(tamano: 16))
                        Spacer(minLength: 4)
                        Text(ejemplo)
                            .font(opcion.fontLista(tamano: 15))
                            .foregroundStyle(activa ? paleta.acento : paleta.secundario)
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 14)
                    .frame(minHeight: 46)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .superficieHorizonte(radio: 13, bordeAcento: activa)
                .accessibilityAddTraits(activa ? .isSelected : [])
            }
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
            Slider(value: valor, in: rango, step: paso)
                .tint(paleta.acento)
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
