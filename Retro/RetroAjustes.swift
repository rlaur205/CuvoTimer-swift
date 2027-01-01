import SwiftUI

struct RetroAjustes: View {
    @EnvironmentObject private var cuenta: CuentaViewModel
    @AppStorage(IdiomaAjuste.clave) private var idiomaElegido: IdiomaAjuste = .sistema
    let vm: RubikViewModel?
    let varianteSplits: Binding<VarianteHorizonte>?
    @Environment(\.retro) private var paleta
    @Environment(\.colorScheme) private var colorScheme
    @AppStorage("temaApp") private var temaElegido: TemaApp = .claro
    @AppStorage("temaDelSistema") private var temaDelSistema = true
    @AppStorage(AparienciaDiseno.claveDiseno) private var disenoApp: DisenoApp = .retro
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
        PantallaRetro(margenSuperior: 13) {
            EncabezadoRetro(titulo: "Ajustes") { EmptyView() }
            if vm != nil { cuentaSeccion.padding(.top, 1) }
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
            CuentaView(diseno: .retro)
        }
        .confirmacionAccion(
            presentada: $restablecer,
            estilo: .retro,
            titulo: "¿Restablecer los ajustes?",
            mensaje: "Se restaurarán los valores predeterminados de esta pantalla. No se modifican tus tiempos ni tus sesiones.",
            accionTitulo: "Restablecer",
            confirmar: restaurarValores
        )
    }

    private var cuentaSeccion: some View {
        SeccionRetro(titulo: "CUENTA", color: paleta.lavanda) {
            Button { mostrarCuenta = true } label: {
                HStack {
                    if let usuario = cuenta.usuario {
                        if let nombre = usuario.username {
                            Text(nombre)
                        } else {
                            Text("Completar perfil")
                        }
                    } else {
                        Text("Iniciar sesión")
                    }
                    Spacer()
                    Image(systemName: "arrow.up.right").font(.caption.weight(.heavy))
                }
            }
            .buttonStyle(BotonRetro())
            .accessibilityIdentifier("abrir-cuenta")
        }
    }

    private var apariencia: some View {
        SeccionRetro(titulo: "APARIENCIA", color: paleta.lima) {
            if varianteSplits == nil {
            botonFila("Idioma", detalle: idiomaElegido.nombre) { panel = .idioma }
                .accessibilityIdentifier("abrir-idioma")
            SelectorDiseno(
                diseno: $disenoApp,
                esquemaClasico: temaDelSistema ? colorScheme : temaElegido.colorScheme,
                esquemaRetro: paleta.oscura ? .dark : .light,
                esquemaHorizonte: varianteHorizonte.colorScheme ?? colorScheme,
                esquemaPlumon: variantePlumon.colorScheme ?? colorScheme,
                texto: paleta.texto,
                linea: paleta.linea,
                seleccion: paleta.oscura ? paleta.lima : paleta.tinta
            )
            }
            VStack(alignment: .leading, spacing: 6) {
                Text("Tema de la app").font(.subheadline.weight(.semibold))
                HStack(spacing: 6) {
                    ForEach(VarianteHorizonte.allCases) { opcion in
                        let actual = varianteSplits?.wrappedValue ?? (retroDelSistema ? .sistema : (retroOscuro ? .oscuro : .claro))
                        let seleccionado = actual == opcion
                        Button {
                            if let varianteSplits {
                                varianteSplits.wrappedValue = opcion
                            } else {
                                retroDelSistema = opcion == .sistema
                                if opcion != .sistema { retroOscuro = opcion == .oscuro }
                            }
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: opcion == .claro ? "sun.max.fill" : (opcion == .oscuro ? "moon.fill" : "circle.lefthalf.filled"))
                                Text(opcion.nombre)
                            }
                            .font(.system(.caption, design: .monospaced, weight: .bold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                            .frame(maxWidth: .infinity, minHeight: 24)
                        }
                        .buttonStyle(BotonRetro(relleno: seleccionado ? paleta.lima : nil))
                        .accessibilityAddTraits(seleccionado ? .isSelected : [])
                    }
                }
                .animarMovimiento(.estructura, valor: retroDelSistema)
                .animarMovimiento(.estructura, valor: retroOscuro)
                .animarMovimiento(.estructura, valor: varianteSplits?.wrappedValue)
            }
        }
        .toggleStyle(InterruptorRetro())
    }

    private var texto: some View {
        SeccionRetro(titulo: "TEXTO", color: paleta.lavanda) {
            Toggle("Mostrar scramble", isOn: $mostrarScramble)
                .toggleStyle(InterruptorRetro())
            if varianteSplits == nil {
                botonFila("Fuente del scramble", detalle: LocalizedStringKey(fuenteScramble.nombre)) { panel = .fuenteScramble }
                    .accessibilityIdentifier("selector-fuente-scramble")
            }
            VStack(alignment: .leading, spacing: 6) {
                Text("Tamaño del scramble").font(.subheadline.weight(.semibold))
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
                    colorActivo: colorSlider,
                    colorInactivo: paleta.linea.opacity(0.25)
                )
                .frame(height: 36)
                .accessibilityLabel("Tamaño del scramble")
                .accessibilityValue(LocalizedStringKey(tamanoScramble.nombre))
                HStack {
                    ForEach(TamanoScramble.allCases) { tamano in
                        let activo = tamano == tamanoScramble
                        Text(LocalizedStringKey(tamano.nombre))
                            .font(.system(.caption, design: .monospaced, weight: activo ? .bold : .semibold))
                            .foregroundStyle(activo ? (paleta.oscura ? paleta.lima : paleta.tinta) : paleta.secundario)
                            .frame(maxWidth: .infinity, alignment: .center)
                    }
                }
                .accessibilityHidden(true)
            }
            Text("R U2 F’ D L2 B R’ U")
                .font(fuenteScramble.font(tamano: tamanoScramble.tamanoFuente, pesoPredeterminado: .bold))
                .frame(maxWidth: .infinity)
                .padding(9)
                .cajaRetro(relieve: false)
                .accessibilityLabel("Vista previa del scramble")
                .animarMovimiento(.estructura, valor: tamanoScramble)
                .animarMovimiento(.contenido, valor: fuenteScramble)
        }
    }

    private var temporizador: some View {
        SeccionRetro(titulo: "TEMPORIZADOR", color: paleta.amarillo) {
            controlNumerico("Tamaño del timer", valor: Binding(
                get: { AjustesInicioCronometro.tamanoTimerValido(tamanoTimer) },
                set: { tamanoTimer = $0 }
            ), rango: AjustesInicioCronometro.rangoTamanoTimer, paso: 1, texto: "\(Int(tamanoTimer)) pt")
            Text(AjustesInicioCronometro.ejemploTemporizador)
                .font(fuenteTimer == .predeterminado
                      ? .system(size: AjustesInicioCronometro.tamanoTimerValido(tamanoTimer), weight: .black, design: .monospaced)
                      : fuenteTimer.font(tamano: AjustesInicioCronometro.tamanoTimerValido(tamanoTimer), pesoPredeterminado: .black))
                .minimumScaleFactor(0.4)
                .lineLimit(1)
                .frame(maxWidth: .infinity)
                .padding(8)
                .cajaRetro(relieve: false)
                .accessibilityLabel("Vista previa del temporizador")
                .animarMovimiento(.seleccion, valor: tamanoTimer)
                .animarMovimiento(.contenido, valor: fuenteTimer)
            if varianteSplits == nil {
                botonFila("Fuente del timer", detalle: LocalizedStringKey(fuenteTimer.nombre)) { panel = .fuenteTimer }
                    .accessibilityIdentifier("selector-fuente-timer")
            }
            Toggle("Inspección de 15 s", isOn: $inspeccionActivada)
            Toggle("Ocultar tiempo en curso", isOn: $ocultarTiempo)
            Toggle("Mantener para iniciar", isOn: $mantener)
            controlNumerico("Tiempo de espera", valor: Binding(
                get: { AjustesInicioCronometro.esperaValida(espera) },
                set: { espera = AjustesInicioCronometro.esperaValida($0) }
            ), rango: AjustesInicioCronometro.rangoEspera, paso: 0.1, texto: AjustesInicioCronometro.esperaValida(espera).formatted(.number.precision(.fractionLength(1))) + " s")
                .disabled(!mantener)
                .opacity(mantener ? 1 : 0.5)
                 .animarMovimiento(.seleccion, valor: mantener)
            if varianteSplits == nil {
                Toggle("Vibración", isOn: vibracion.interruptorVibracion)
                Toggle("Avisos de inspección", isOn: vibracion.$avisosInspeccion)
            }
        }
        .toggleStyle(InterruptorRetro())
    }

    private var datos: some View {
        SeccionRetro(titulo: "DATOS", color: paleta.menta) {
            botonFila("Exportar tiempos", detalle: "JSON, CSV") { panel = .exportar }
            botonFila("Importar tiempos") { panel = .importar }
        }
    }

    private var acerca: some View {
        VStack(spacing: 12) {
            SeccionRetro(titulo: "ACERCA DE", color: paleta.coral) {
                HStack {
                    Text("Versión")
                    Spacer()
                    Text(AjustesInformacionApp.version).monospacedDigit()
                }
                .font(.subheadline.weight(.semibold))
            }
            Button {
                restablecer = true
            } label: {
                Text("Restablecer ajustes")
                    .font(.system(size: 15, weight: .black))
                    .foregroundStyle(paleta.tinta)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(BotonRetro(relleno: paleta.coral))
        }
    }

    @ViewBuilder
    private func contenidoPanel(_ panel: Panel) -> some View {
        switch panel {
        case .cuenta:
            CuentaView(diseno: .retro)
        case .idioma:
            IdiomaSelectorView(diseno: .retro)
        case .fuenteTimer:
            FuenteSelectorSheet(
                diseno: .retro,
                titulo: "Fuente del timer",
                ejemplo: AjustesInicioCronometro.ejemploTemporizador,
                pesoPredeterminado: .bold,
                identificador: "fuente-timer",
                seleccion: $fuenteTimer
            )
        case .fuenteScramble:
            FuenteSelectorSheet(
                diseno: .retro,
                titulo: "Fuente del scramble",
                ejemplo: "R U2 F′",
                pesoPredeterminado: .medium,
                identificador: "fuente-scramble",
                seleccion: $fuenteScramble
            )
        case .importar:
            if let vm { ImportarTiemposView(vm: vm, diseno: .retro) }
        case .exportar:
            if let vm { ExportarTiemposView(vm: vm, diseno: .retro) }
        }
    }

    private func opciones<Valor: Hashable>(_ titulo: LocalizedStringKey, valores: [Valor], seleccion: Binding<Valor>, etiqueta: @escaping (Valor) -> String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(titulo).font(.subheadline.weight(.semibold))
            HStack(spacing: 6) {
                ForEach(valores, id: \.self) { valor in
                    Button {
                        seleccion.wrappedValue = valor
                    } label: {
                        Text(LocalizedStringKey(etiqueta(valor)))
                            .font(.system(.caption, design: .monospaced, weight: .bold))
                            .minimumScaleFactor(0.65)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(BotonRetro(relleno: seleccion.wrappedValue == valor ? paleta.lima : nil))
                    .accessibilityAddTraits(seleccion.wrappedValue == valor ? .isSelected : [])
                }
            }
            .animarMovimiento(.estructura, valor: seleccion.wrappedValue)
        }
    }

    private var colorSlider: Color {
        paleta.oscura ? paleta.lima : Color(red: 0xA6 / 255.0, green: 0x26 / 255.0, blue: 0x39 / 255.0)
    }

    private func controlNumerico(_ titulo: LocalizedStringKey, valor: Binding<Double>, rango: ClosedRange<Double>, paso: Double, texto: String) -> some View {
        VStack(spacing: 4) {
            HStack {
                Text(titulo).font(.subheadline.weight(.semibold))
                Spacer()
                Text(texto).font(.system(.caption, design: .monospaced, weight: .bold))
            }
            AjustesDeslizador(
                value: valor,
                range: rango,
                step: paso,
                colorActivo: colorSlider,
                colorInactivo: paleta.linea.opacity(0.25)
            )
            .frame(height: 36)
            .accessibilityLabel(titulo)
            .accessibilityValue(texto)
        }
    }

    private func botonFila(_ titulo: LocalizedStringKey, detalle: LocalizedStringKey? = nil, accion: @escaping () -> Void) -> some View {
        Button(action: accion) {
            HStack(spacing: 6) {
                Text(titulo)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Spacer(minLength: 6)
                if let detalle {
                    Text(detalle)
                        .foregroundStyle(paleta.secundario)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .sustituirContenido(alCambiar: detalle)
                }
                Image(systemName: "arrow.up.right").font(.caption.weight(.heavy))
            }
            .font(.system(size: 13.5, weight: .bold, design: .monospaced))
        }
        .buttonStyle(BotonRetro(margenHorizontal: 10))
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

struct InterruptorRetro: ToggleStyle {
    var pomoCircular = false
    @Environment(\.retro) private var paleta

    func makeBody(configuration: Configuration) -> some View {
        Button {
            configuration.isOn.toggle()
        } label: {
            HStack(spacing: 10) {
                configuration.label
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(paleta.texto)
                Spacer(minLength: 6)
                HStack(spacing: 0) {
                    if configuration.isOn { Spacer(minLength: 0) }
                    RoundedRectangle(cornerRadius: pomoCircular ? 10 : 6)
                        .fill(configuration.isOn || pomoCircular ? paleta.tinta : paleta.texto)
                        .frame(width: 17, height: 16)
                    if !configuration.isOn { Spacer(minLength: 0) }
                }
                .padding(4)
                .frame(width: 48, height: 25)
                .cajaRetro(configuration.isOn ? paleta.lima : (pomoCircular ? paleta.lavanda : nil), relieve: false, radio: 12)
                .animarMovimiento(.estructura, valor: configuration.isOn)
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityRepresentation {
            Toggle(isOn: configuration.$isOn) { configuration.label }
                .toggleStyle(.switch)
        }
    }
}
