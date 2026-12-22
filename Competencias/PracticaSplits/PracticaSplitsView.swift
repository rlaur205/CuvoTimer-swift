import SwiftUI

struct PracticaSplitsView: View {
    private enum Pestana: CaseIterable {
        case cronometro, tiempos, estadisticas, sesiones, ajustes

        var titulo: LocalizedStringKey {
            switch self {
            case .cronometro: "Práctica por splits"
            case .tiempos: "Tiempos"
            case .estadisticas: "Estadísticas"
            case .sesiones: "Sesiones"
            case .ajustes: "Ajustes"
            }
        }
    }

    @Environment(\.dismiss) private var cerrar
    @Environment(\.scenePhase) private var escena
    @Environment(\.temaApp) private var tema
    @StateObject private var modelo = PracticaSplitsModelo()
    @State private var pestana = Pestana.cronometro
    @State private var movimientoPestanas = MovimientoPestanas<Pestana>()
    @State private var confirmarSalida = false
    @State private var confirmarBorrado = false
    @State private var mostrarDiagrama = false
    @State private var editor: EditorSesionSplits?
    @AppStorage("splits.inspeccion") private var inspeccion = AjustesInicioCronometro.inspeccionPredeterminada
    @AppStorage("splits.mantener") private var mantener = AjustesInicioCronometro.mantenerPredeterminado
    @AppStorage("splits.espera") private var espera = AjustesInicioCronometro.esperaPredeterminada
    @AppStorage("splits.mostrarMezcla") private var mostrarMezcla = AjustesInicioCronometro.mostrarScramblePredeterminado

    var body: some View {
        NavigationStack {
            Group {
                switch modelo.carga {
                case .pendiente, .cargando:
                    ProgressView("Abriendo práctica por splits…")
                case .error:
                    ContentUnavailableView {
                        Label("No se pudo abrir la práctica por splits.", systemImage: "tray")
                    } actions: {
                        Button("Reintentar") { Task { await modelo.cargar() } }
                    }
                case .listo:
                    pestanas
                }
            }
            .animarMovimiento(.contenido, valor: modelo.carga)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(tema.fondo.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .fondoNavegacion(tema)
        }
        .foregroundStyle(tema.texto)
        .tint(acentoLegibleSplits(tema))
        .task { await modelo.cargar() }
        .onChange(of: escena) { _, fase in
            if fase == .background, modelo.timerState.intentoActivo {
                modelo.cancelarIntento()
                modelo.prepararScramble()
            }
        }
        .sheet(item: $editor) { editor in
            FormularioSesionSplits(sesion: editor.sesion) { sesion in
                modelo.guardarSesion(sesion)
                pestana = .cronometro
            }
        }
        .alert("¿Eliminar último tiempo?", isPresented: $confirmarBorrado, presenting: modelo.sesion?.intentos.last) { intento in
            Button("Eliminar", role: .destructive) { modelo.borrarIntento(intento.id) }
            Button("Cancelar", role: .cancel) {}
        }
        .alert("¿Salir de la práctica por splits?", isPresented: $confirmarSalida) {
            Button("Seguir practicando", role: .cancel) {}
            Button("Salir", role: .destructive) {
                modelo.cancelarIntento()
                cerrar()
            }
        } message: {
            if modelo.cambiosSinGuardar {
                Text("Se perderán los cambios que no se pudieron guardar.")
            } else {
                Text("El intento en curso no se guardará.")
            }
        }
        .alert("No se pudieron guardar los cambios", isPresented: $modelo.avisoGuardado) {
            Button("Reintentar", action: modelo.guardar)
            Button("Cancelar", role: .cancel) {}
        }
        .alert("Historial de splits recuperado", isPresented: $modelo.avisoRecuperacion) {
            Button("Aceptar", role: .cancel) {}
        } message: {
            Text("Se conservó una copia del archivo dañado y se abrió un historial nuevo.")
        }
    }

    private var pestanas: some View {
        TabView(selection: MovimientoPestanas.seleccion($pestana, movimiento: $movimientoPestanas)) {
            CronometroSplitsView(modelo: modelo, inspeccion: inspeccion, mantener: mantener, espera: espera,
                                mostrarMezcla: mostrarMezcla, crearSesion: crearSesion, cabecera: cabeceraCronometro)
                .toolbar(modelo.timerState.intentoActivo ? .hidden : .visible, for: .tabBar)
                .entradaPestana(.cronometro, movimiento: movimientoPestanas)
                .tabItem { Image(systemName: "stopwatch.fill").accessibilityLabel("Cronómetro") }
                .tag(Pestana.cronometro)

            TiemposSplitsView(sesion: modelo.sesion) { cabecera(.tiempos) }
                .entradaPestana(.tiempos, movimiento: movimientoPestanas)
                .tabItem { Image(systemName: "tray").accessibilityLabel("Tiempos") }
                .tag(Pestana.tiempos)

            EstadisticasSplitsView(sesion: modelo.sesion) { cabecera(.estadisticas) }
                .entradaPestana(.estadisticas, movimiento: movimientoPestanas)
                .tabItem { Image(systemName: "chart.bar").accessibilityLabel("Estadísticas") }
                .tag(Pestana.estadisticas)

            SesionesSplitsView(modelo: modelo, crear: crearSesion) { sesion in
                editor = EditorSesionSplits(sesion: sesion)
            } seleccionar: { id in
                modelo.seleccionar(id)
                pestana = .cronometro
            } cabecera: {
                cabecera(.sesiones)
            }
            .entradaPestana(.sesiones, movimiento: movimientoPestanas)
            .tabItem { Image(systemName: "archivebox").accessibilityLabel("Sesiones") }
            .tag(Pestana.sesiones)

            ajustes
                .entradaPestana(.ajustes, movimiento: movimientoPestanas)
                .tabItem { Image(systemName: "gearshape").accessibilityLabel("Ajustes") }
                .tag(Pestana.ajustes)
        }
        .toolbarBackground(tema.fondo, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
        .toolbarColorScheme(tema.colorScheme, for: .tabBar)
    }

    private func cabecera(_ pestana: Pestana) -> some View {
        CabeceraNativaDesplazable(titulo: Text(pestana.titulo), margenAcciones: pestana == .sesiones ? 102 : 54) {
            if pestana == .sesiones {
                BotonCabeceraClasica(titulo: "Crear sesión de splits", icono: "plus", accion: crearSesion)
                    .disabled(!modelo.puedeEditar)
            }
            botonSalir
        }
    }

    @ViewBuilder private func cabeceraCronometro() -> some View {
        if let sesion = modelo.sesion {
            HStack(spacing: 4) {
                tituloSesion(sesion)
                Spacer(minLength: 4)
                BotonCabeceraClasica(titulo: "Eliminar último tiempo", icono: "trash", rol: .destructive) {
                    confirmarBorrado = true
                }
                .disabled(!modelo.puedeEditar || sesion.intentos.isEmpty)
                BotonCabeceraClasica(titulo: "Ver mezcla y diagrama", icono: "cube.transparent") {
                    mostrarDiagrama = true
                }
                .disabled(modelo.scramble == nil)
                .popover(isPresented: $mostrarDiagrama, arrowEdge: .top) {
                    if let mezcla = modelo.scramble {
                        VStack(spacing: 16) {
                            if !mostrarMezcla {
                                Text(mezcla).font(.headline).multilineTextAlignment(.center).textSelection(.enabled)
                            }
                            ImagenScrambleView(scramble: mezcla, categoria: sesion.categoria)
                                .frame(width: 240, height: 160)
                        }
                        .padding(16)
                        .background(tema.fondo)
                        .foregroundStyle(tema.texto)
                        .presentationCompactAdaptation(.popover)
                    }
                }
                botonSalir
            }
            .labelStyle(.iconOnly)
            .buttonStyle(.borderless)
            .padding(.horizontal, 12)
        } else {
            cabecera(.cronometro)
        }
    }

    private var botonSalir: some View {
        BotonCabeceraClasica(titulo: "Salir de la práctica por splits", icono: "xmark") {
            if modelo.timerState.intentoActivo || modelo.cambiosSinGuardar {
                confirmarSalida = true
            } else {
                cerrar()
            }
        }
        .disabled(modelo.guardando)
        .accessibilityIdentifier("splits-salir")
    }

    private func tituloSesion(_ sesion: SesionSplits) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(sesion.nombre).font(.title3.weight(.semibold))
            Text("\(sesion.categoria) · \(sesion.fases.count) fases")
                .font(.caption)
                .foregroundStyle(tema.texto.opacity(0.78))
        }
        .lineLimit(1)
        .frame(maxWidth: 140, alignment: .leading)
        .fixedSize(horizontal: true, vertical: false)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private var ajustes: some View {
        List {
            cabecera(.ajustes).filaCabeceraDesplazable()
            Section("Cronómetro de splits") {
                Toggle("Inspección de 15 segundos", isOn: $inspeccion)
                    .filaTema(tema)
                Toggle("Mantener para iniciar", isOn: $mantener)
                    .filaTema(tema)
                if mantener {
                    Stepper(value: $espera, in: AjustesInicioCronometro.rangoEspera, step: 0.1) {
                        Text("Espera: \(espera.formatted(.number.precision(.fractionLength(1)))) s")
                    }
                    .filaTema(tema)
                }
                Toggle("Mostrar mezcla", isOn: $mostrarMezcla)
                    .filaTema(tema)
            }
            if modelo.cambiosSinGuardar {
                Button("Reintentar guardado", action: modelo.guardar)
                    .disabled(modelo.guardando)
                    .filaTema(tema)
            }
        }
        .animarMovimiento(.estructura, valor: mantener)
        .scrollContentBackground(.hidden)
    }

    private func crearSesion() {
        editor = EditorSesionSplits(sesion: nil)
    }
}

private struct EditorSesionSplits: Identifiable {
    let id = UUID()
    let sesion: SesionSplits?
}

private struct CronometroSplitsView<Cabecera: View>: View {
    @ObservedObject var modelo: PracticaSplitsModelo
    let inspeccion: Bool
    let mantener: Bool
    let espera: Double
    let mostrarMezcla: Bool
    let crearSesion: () -> Void
    @ViewBuilder let cabecera: () -> Cabecera
    @Environment(\.temaApp) private var tema
    @Environment(\.dynamicTypeSize) private var tipoDinamico
    @AppStorage(AjustesInicioCronometro.claveTamanoTimer) private var tamanoTimer = AjustesInicioCronometro.tamanoTimerPredeterminado
    @AppStorage(AjustesInicioCronometro.claveFuenteTimer) private var fuenteTimer = AjustesInicioCronometro.fuenteTimerPredeterminada
    @AppStorage(AjustesInicioCronometro.claveTamanoScramble) private var tamanoScramble = AjustesInicioCronometro.tamanoScramblePredeterminado
    @AppStorage(AjustesInicioCronometro.claveFuenteScramble) private var fuenteScramble = AjustesInicioCronometro.fuenteScramblePredeterminada

    var body: some View {
        if let sesion = modelo.sesion {
            if tipoDinamico.isAccessibilitySize && !modelo.timerState.intentoActivo {
                GeometryReader { espacio in
                    ScrollView {
                        contenido(sesion).frame(minHeight: espacio.size.height)
                    }
                    .scrollBounceBehavior(.basedOnSize)
                }
            } else {
                contenido(sesion)
            }
        } else {
            PantallaConCabeceraDesplazable(centrarContenido: true, cabecera: cabecera) {
                ContentUnavailableView {
                    Label("Práctica por splits", systemImage: "stopwatch")
                } description: {
                    Text("Crea una sesión y elige las fases que quieres cronometrar.")
                } actions: {
                    Button("Crear sesión de splits", action: crearSesion)
                        .buttonStyle(.borderedProminent)
                        .tint(tema.acento)
                        .foregroundStyle(tema.textoSobreAcento)
                        .accessibilityIdentifier("splits-crear-sesion")
                }
            }
        }
    }

    private func contenido(_ sesion: SesionSplits) -> some View {
        VStack(spacing: 0) {
            if !modelo.timerState.intentoActivo {
                cabecera()
                mezcla(sesion)
                    .padding(.horizontal, 24)
                    .padding(.top, 16)
            }
            SuperficieCronometro(vm: modelo, mantenerParaIniciar: mantener,
                                 tiempoEspera: AjustesInicioCronometro.esperaValida(espera),
                                 inspeccionForzada: inspeccion) { texto, color in
                VStack(spacing: 6) {
                    if modelo.timerState.estaCorriendo, modelo.parciales.count < sesion.fases.count {
                        let indice = modelo.parciales.count
                        Text("Fase \(indice + 1) de \(sesion.fases.count)")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(tema.texto.opacity(0.8))
                        Text(nombreFaseSplits(sesion.fases[indice], indice: indice))
                            .font(.headline)
                            .lineLimit(1)
                    }
                    Text(texto)
                        .font(fuenteTimer.font(tamano: AjustesInicioCronometro.tamanoTimerValido(tamanoTimer),
                                              pesoPredeterminado: .bold))
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.45)
                        .foregroundStyle(color ?? tema.texto)
                        .accessibilityIdentifier("splits-digitos")
                    if modelo.timerState.estaCorriendo, let anterior = modelo.parciales.last {
                        Text("Último parcial: \(textoTiempoSplits(anterior))")
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(tema.texto.opacity(0.8))
                    }
                }
                .padding(.horizontal, 24)
                .allowsHitTesting(false)
            }
            .frame(minHeight: tipoDinamico.isAccessibilitySize ? 240 : 140)
            .layoutPriority(1)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction {
                if modelo.timerState.estaCorriendo {
                    modelo.detenerResolucion()
                } else if inspeccion && !modelo.timerState.enInspeccion {
                    modelo.iniciarInspeccion()
                } else {
                    modelo.iniciarResolucion(desdeInspeccion: modelo.timerState.enInspeccion)
                }
            }

            if !modelo.timerState.intentoActivo {
                resumen(sesion)
                    .padding(.horizontal, 20)
                    .padding(.bottom, 16)
            }
        }
    }

    @ViewBuilder
    private func mezcla(_ sesion: SesionSplits) -> some View {
        switch modelo.estadoScramble {
        case .listo(let mezcla):
            if mostrarMezcla {
                MezclaCronometroDesplazable(scramble: mezcla) {
                    Text(mezcla)
                        .font(fuenteScramble.font(tamano: tamanoScramble.tamanoFuenteAjustado(para: sesion.categoria),
                                                  pesoPredeterminado: .bold))
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)
                }
            }
        case .preparando:
            ProgressView("Preparando mezcla…").controlSize(.small)
        case .error:
            VStack(spacing: 6) {
                Text("No se pudo generar la mezcla.")
                Button("Reintentar", action: modelo.prepararScramble)
            }
            .font(.subheadline)
        }
    }

    private func resumen(_ sesion: SesionSplits) -> some View {
        VStack(spacing: 10) {
            if modelo.cambiosSinGuardar && !modelo.guardando {
                Button("Reintentar guardado", action: modelo.guardar)
                    .buttonStyle(.bordered)
            }
            if !sesion.intentos.isEmpty {
                TiemposRecientesCronometro(tiempos: sesion.intentos.suffix(5).map(\.tiempo))
            }
            if let ultimo = sesion.intentos.last, !ultimo.parciales.isEmpty {
                ScrollView(.horizontal) {
                    HStack(spacing: 8) {
                        ForEach(ultimo.parciales.indices, id: \.self) { indice in
                            VStack(alignment: .leading, spacing: 3) {
                                Text(nombreFaseSplits(ultimo.fases[indice], indice: indice))
                                    .font(.caption.weight(.medium))
                                    .lineLimit(1)
                                Text(textoTiempoSplits(ultimo.parciales[indice]))
                                    .font(.subheadline.weight(.semibold).monospacedDigit())
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 9)
                            .background(tema.superficie, in: RoundedRectangle(cornerRadius: 12))
                        }
                    }
                }
                .scrollIndicators(.hidden)
            } else {
                Text("Toca al completar cada fase. La última detiene el cronómetro.")
                    .font(.subheadline)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(tema.texto.opacity(0.8))
            }
        }
    }
}

// Mantiene el matiz del Clásico cuando su acento original es demasiado claro para texto.
func acentoLegibleSplits(_ tema: TemaApp) -> Color {
    let rgb: UInt32
    switch tema {
    case .claro: rgb = 0x066B9E
    case .arena: rgb = 0x934B20
    case .sakura: rgb = 0xA7315D
    case .menta: rgb = 0x116D50
    default: return tema.acento
    }
    return Color(.sRGB, red: Double((rgb >> 16) & 255) / 255,
                 green: Double((rgb >> 8) & 255) / 255, blue: Double(rgb & 255) / 255)
}
