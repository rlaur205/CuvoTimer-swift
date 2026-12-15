import SwiftUI

struct AjustesView: View {
    let vm: RubikViewModel
    @EnvironmentObject private var cuenta: CuentaViewModel
    @State private var mostrarCuenta = false
    @AppStorage(IdiomaAjuste.clave) private var idiomaElegido: IdiomaAjuste = .sistema
    @AppStorage(AparienciaDiseno.claveDiseno) private var disenoApp: DisenoApp = .clasico
    @State private var mostrarSelectorTema = false
    @State private var mostrarExportador = false
    @State private var mostrarImportador = false
    @State private var mostrarRestablecer = false
    @AppStorage(AjustesInicioCronometro.claveInspeccion)
    private var inspeccionActivada = AjustesInicioCronometro.inspeccionPredeterminada
    @AppStorage(AjustesInicioCronometro.claveAvisosInspeccion)
    private var avisosInspeccion = AjustesInicioCronometro.avisosInspeccionPredeterminados
    @AppStorage(AjustesInicioCronometro.claveOcultarTiempo)
    private var ocultarTiempo = AjustesInicioCronometro.ocultarTiempoPredeterminado
    @AppStorage(AjustesInicioCronometro.claveMantenerParaIniciar)
    private var mantenerParaIniciar = AjustesInicioCronometro.mantenerPredeterminado
    @AppStorage(AjustesInicioCronometro.claveTiempoEspera)
    private var tiempoEspera = AjustesInicioCronometro.esperaPredeterminada
    @AppStorage(AjustesInicioCronometro.claveColorListo)
    private var colorListo = AjustesInicioCronometro.colorPredeterminado
    @AppStorage(AjustesInicioCronometro.claveTamanoScramble)
    private var tamanoScramble = AjustesInicioCronometro.tamanoScramblePredeterminado
    @AppStorage(AjustesInicioCronometro.claveMostrarScramble)
    private var mostrarScramble = AjustesInicioCronometro.mostrarScramblePredeterminado
    @AppStorage(AjustesInicioCronometro.claveTamanoTimer)
    private var tamanoTimer = AjustesInicioCronometro.tamanoTimerPredeterminado
    @AppStorage(AjustesInicioCronometro.claveFuenteTimer)
    private var fuenteTimer = AjustesInicioCronometro.fuenteTimerPredeterminada
    @AppStorage(AjustesInicioCronometro.claveFuenteScramble)
    private var fuenteScramble = AjustesInicioCronometro.fuenteScramblePredeterminada
    @AppStorage(AparienciaDiseno.claveVariantePlano) private var variantePlano: VarianteHorizonte = .sistema
    @AppStorage(AparienciaDiseno.claveVarianteTicket) private var varianteTicket: VarianteHorizonte = .sistema
    @AppStorage(AparienciaDiseno.claveVarianteArcade) private var varianteArcade: VarianteHorizonte = .sistema
    @AppStorage(AparienciaDiseno.claveVarianteDiario) private var varianteDiario: VarianteHorizonte = .sistema
    @AppStorage(AparienciaDiseno.claveVarianteTerminal) private var varianteTerminal: VarianteHorizonte = .sistema
    @Environment(\.temaApp) private var temaApp

    private var esperaConfigurada: Binding<Double> {
        Binding(
            get: { AjustesInicioCronometro.esperaValida(tiempoEspera) },
            set: { tiempoEspera = $0 }
        )
    }

    private var tamanoTimerConfigurado: Binding<Double> {
        Binding(
            get: { AjustesInicioCronometro.tamanoTimerValido(tamanoTimer) },
            set: { tamanoTimer = AjustesInicioCronometro.tamanoTimerValido($0) }
        )
    }

    var body: some View {
        NavigationStack {
            Group {
                if temaApp.esTerminal || temaApp.esDiario || temaApp.esArcade || temaApp.esTicket || temaApp.esPlano {
                    ScrollView {
                        LazyVStack(spacing: 20) { secciones }
                            .padding(.horizontal, 16)
                            .padding(.top, 6)
                            .padding(.bottom, 78)
                    }
                    .scrollIndicators(.hidden)
                } else {
                    List { secciones }
                        .listStyle(.insetGrouped)
                        .id(temaApp)
                }
            }
            .scrollContentBackground(.hidden)
            .background {
                if temaApp.esPlano { FondoPlano(paleta: temaApp.paletaPlano).ignoresSafeArea() }
                else if temaApp.esTicket { FondoTicket(paleta: temaApp.paletaTicket).ignoresSafeArea() }
                else if temaApp.esArcade { FondoArcade(paleta: temaApp.paletaArcade).ignoresSafeArea() }
                else if temaApp.esDiario { FondoPapelDiario(paleta: temaApp.paletaDiario).ignoresSafeArea() }
                else { temaApp.fondo }
            }
            .foregroundStyle(temaApp.texto)
            .navigationTitle("Ajustes")
            .navigationBarTitleDisplayMode(.large)
            .toolbar(temaApp.esTerminal || temaApp.esDiario || temaApp.esArcade || temaApp.esTicket || temaApp.esPlano ? .hidden : .automatic, for: .navigationBar)
            .safeAreaInset(edge: .top, spacing: 0) {
                if temaApp.esTerminal { PestanaTerminal(titulo: Text("Ajustes")) {} }
                if temaApp.esPlano { CabeceraPlano(titulo: "Ajustes") {} }
                if temaApp.esTicket { CabeceraTicket(titulo: "Ajustes") {} }
                if temaApp.esArcade { CabeceraArcade(titulo: "Ajustes") {} }
                if temaApp.esDiario {
                    CabeceraDiario(titulo: "Ajustes") {}
                        .background { FondoPapelDiario(paleta: temaApp.paletaDiario).ignoresSafeArea(edges: .top) }
                }
            }
            .tint(temaApp.acento)
            .toolbarBackground(temaApp.fondo, for: .navigationBar)
            .toolbarColorScheme(temaApp.colorScheme, for: .navigationBar)
        }
        .sheet(isPresented: $mostrarSelectorTema) {
            TemaSelectorView(diseno: disenoApp)
        }
        .pantallaOHoja(presentada: $mostrarCuenta, pantallaCompleta: disenoApp == .terminal || disenoApp == .diario || disenoApp == .arcade || disenoApp == .ticket || disenoApp == .plano) {
            CuentaView(diseno: disenoApp)
        }
        .hojaTerminal(presentada: $mostrarExportador, tema: temaApp) {
            ExportarTiemposView(vm: vm, diseno: disenoApp)
        }
        .hojaTerminal(presentada: $mostrarImportador, tema: temaApp) {
            ImportarTiemposView(vm: vm, diseno: disenoApp)
        }
        .overlay {
            if temaApp.esPlano && mostrarRestablecer {
                DialogoPlano(titulo: "¿Restablecer los ajustes?",
                             detalle: Text("Se restaurarán los valores predeterminados de esta pantalla. No se modifican tus tiempos ni tus sesiones."),
                             aceptar: "Restablecer") {
                    mostrarRestablecer = false
                } confirmar: {
                    mostrarRestablecer = false
                    restablecerAjustes()
                }
            }
        }
        .hojaTerminal(presentada: Binding(
            get: { !temaApp.esPlano && mostrarRestablecer },
            set: { if !temaApp.esPlano { mostrarRestablecer = $0 } }
        ), tema: temaApp) {
            if temaApp.esDiario {
                DialogoDiario(titulo: "¿Restablecer los ajustes?",
                             mensaje: "Se restaurarán los valores predeterminados de esta pantalla. No se modifican tus tiempos ni tus sesiones.",
                             accion: "Restablecer", tinta: .bermellon) {
                    mostrarRestablecer = false
                } confirmar: {
                    mostrarRestablecer = false
                    restablecerAjustes()
                }
                .presentationBackground(.clear)
            } else {
                DialogoTerminal(
                    titulo: "¿Restablecer los ajustes?",
                    mensaje: "Se restaurarán los valores predeterminados de esta pantalla. No se modifican tus tiempos ni tus sesiones.",
                    accion: "Restablecer",
                    destructiva: true,
                    superficie: true,
                    cerrar: { mostrarRestablecer = false },
                    confirmar: {
                        mostrarRestablecer = false
                        restablecerAjustes()
                    }
                )
            }
        }
    }

    @ViewBuilder
    private var secciones: some View {
        SeccionAjustes(titulo: "CUENTA", acento: temaApp.acento, separacion: 8) {
            Button { mostrarCuenta = true } label: {
                if temaApp.esTerminal {
                    filaCuentaTerminal
                } else if temaApp.esDiario || temaApp.esArcade || temaApp.esTicket || temaApp.esPlano {
                    HStack(spacing: 12) {
                        GlifoTerminal(sistema: "person.crop.circle", tamano: 20)
                        if let nombre = cuenta.usuario?.username {
                            Text(nombre)
                        } else {
                            Text(cuenta.usuario == nil ? "Iniciar sesión" : "Completar perfil")
                        }
                        Spacer()
                        GlifoTerminal(sistema: "chevron.right", tamano: 12)
                            .foregroundStyle(temaApp.paletaDiario.secundario)
                    }
                    .font(temaApp.esPlano ? FuentePlano.titulo(16) : .system(size: 16, weight: .semibold))
                    .padding(.horizontal, 16)
                    .frame(minHeight: 52)
                    .contentShape(Rectangle())
                } else {
                    HStack {
                        if let usuario = cuenta.usuario {
                            Label {
                                if let nombre = usuario.username {
                                    Text(nombre)
                                } else {
                                    Text("Completar perfil")
                                }
                            } icon: {
                                Image(systemName: "person.crop.circle")
                            }
                        } else {
                            Label("Iniciar sesión", systemImage: "person.crop.circle")
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(temaApp.texto.opacity(0.4))
                            .accessibilityHidden(true)
                    }
                    .foregroundStyle(temaApp.texto)
                }
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("abrir-cuenta")
            .filaTema(temaApp)
        }
        AparienciaSeccion {
            mostrarSelectorTema = true
        }
        TextoSeccion(
            mostrarScramble: $mostrarScramble,
            tamanoScramble: $tamanoScramble,
            fuenteScramble: $fuenteScramble
        )
        TemporizadorSeccion(
            inspeccionActivada: $inspeccionActivada,
            avisosInspeccion: $avisosInspeccion,
            ocultarTiempo: $ocultarTiempo,
            tamanoTimer: tamanoTimerConfigurado,
            fuenteTimer: $fuenteTimer,
            mantenerParaIniciar: $mantenerParaIniciar,
            tiempoEspera: esperaConfigurada,
            colorListo: $colorListo
        )
        DatosSeccion(
            abrirExportador: { mostrarExportador = true },
            abrirImportador: { mostrarImportador = true }
        )
        AcercaDeSeccion(version: AjustesInformacionApp.version,
                        abrirRestablecerTerminal: { mostrarRestablecer = true },
                        restablecer: restablecerAjustes)
    }

    private func restablecerAjustes() {
        withAnimation(.easeInOut(duration: 0.2)) {
            idiomaElegido = .sistema
            if disenoApp == .terminal { varianteTerminal = .sistema }
            if disenoApp == .diario { varianteDiario = .sistema }
            if disenoApp == .arcade { varianteArcade = .sistema }
            if disenoApp == .plano { variantePlano = .sistema }
            if disenoApp == .ticket { varianteTicket = .sistema }
            inspeccionActivada = AjustesInicioCronometro.inspeccionPredeterminada
            avisosInspeccion = AjustesInicioCronometro.avisosInspeccionPredeterminados
            ocultarTiempo = AjustesInicioCronometro.ocultarTiempoPredeterminado
            mantenerParaIniciar = AjustesInicioCronometro.mantenerPredeterminado
            tiempoEspera = AjustesInicioCronometro.esperaPredeterminada
            colorListo = AjustesInicioCronometro.colorPredeterminado
            tamanoScramble = AjustesInicioCronometro.tamanoScramblePredeterminado
            mostrarScramble = AjustesInicioCronometro.mostrarScramblePredeterminado
            tamanoTimer = AjustesInicioCronometro.tamanoTimerPredeterminado
            fuenteTimer = AjustesInicioCronometro.fuenteTimerPredeterminada
            fuenteScramble = AjustesInicioCronometro.fuenteScramblePredeterminada
        }
    }

    private var filaCuentaTerminal: some View {
        let paleta = temaApp.paletaTerminal
        return HStack(spacing: 12) {
            GlifoTerminal(sistema: "person.crop.circle", tamano: 18)
                .foregroundStyle(paleta.azul)
                .frame(width: 34, height: 34)
                .background(paleta.fondo)
                .overlay { Rectangle().strokeBorder(paleta.azul, lineWidth: 1) }
                .accessibilityHidden(true)
            if let usuario = cuenta.usuario {
                if let nombre = usuario.username {
                    Text(nombre)
                } else {
                    Text("Completar perfil")
                }
            } else {
                Text("Iniciar sesión")
            }
            Spacer(minLength: 8)
            GlifoTerminal(sistema: "chevron.right", tamano: 14)
                .foregroundStyle(paleta.secundario)
        }
        .font(TerminalFuente.seminegrita.font(14.5))
        .foregroundStyle(paleta.texto)
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(minHeight: 56)
        .contentShape(Rectangle())
    }
}

struct SeccionAjustes<Filas: View>: View {
    let titulo: LocalizedStringKey
    let acento: Color
    var separacion: CGFloat = 10
    var tintaDiario: PaletaDiario.Tinta = .bermellon
    @ViewBuilder var filas: () -> Filas
    @Environment(\.temaApp) private var tema

    var body: some View {
        if tema.esTerminal {
            VStack(spacing: separacion) {
                EncabezadoPanelTerminal(titulo: titulo, acento: acento, alturaMinima: 42)
                VStack(spacing: 0, content: filas)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .panelTerminal(tema.paletaTerminal)
            }
        } else if tema.esPlano {
            let paleta = tema.paletaPlano
            VStack(spacing: separacion) {
                CotaPlano(titulo: titulo, color: acento)
                VStack(spacing: 0, content: filas)
                    .font(FuentePlano.titulo(15))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .placaPlano(paleta, corte: 10)
                    .toggleStyle(InterruptorPlano())
            }
        } else if tema.esTicket {
            let paleta = tema.paletaTicket
            let tinta: PaletaTicket.Tinta = switch tintaDiario {
            case .esmeralda: .teal
            case .cobalto: .indigo
            case .ciruela: .violeta
            case .ocre: .oro
            default: .coral
            }
            VStack(spacing: separacion) {
                CorteSeccionTicket(titulo: titulo, tinta: tinta)
                VStack(spacing: 0, content: filas)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .marcoTicket(paleta, radio: 14)
                    .toggleStyle(InterruptorTicket())
            }
        } else if tema.esArcade {
            let paleta = tema.paletaArcade
            let tinta: PaletaArcade.Tinta = switch tintaDiario {
            case .esmeralda: .verde
            case .cobalto: .cian
            case .ciruela, .ocre: .amarillo
            default: .amarillo
            }
            VStack(spacing: separacion) {
                SelloArcade(titulo: titulo, tinta: tinta)
                VStack(spacing: 0, content: filas)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .marcoArcade(paleta, paso: 5, doble: true, sombra: CGSize(width: 2, height: 4))
                    .toggleStyle(InterruptorArcade(paleta: paleta))
            }
        } else if tema.esDiario {
            VStack(spacing: separacion) {
                EncabezadoSeccionDiario(titulo: titulo, tinta: tintaDiario)
                VStack(spacing: 0, content: filas)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .recorteDiario(tema.paletaDiario, radio: 8, doble: true)
                    .toggleStyle(InterruptorDiario(paleta: tema.paletaDiario, tinta: tintaDiario))
            }
        } else {
            Section(content: filas, header: { Text(titulo) })
        }
    }
}

extension View {
    @ViewBuilder
    func filaAjustes(_ tema: TemaApp) -> some View {
        if tema.esTerminal {
            padding(.horizontal, 16)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .overlay(alignment: .bottom) { tema.paletaTerminal.divisor.frame(height: 1) }
        } else if tema.esPlano {
            padding(.horizontal, 16).padding(.vertical, 13)
                .frame(maxWidth: .infinity, alignment: .leading)
                .overlay(alignment: .bottom) {
                    ReglaPlano(borde: tema.paletaPlano.bordeSuave, acento: tema.paletaPlano.bordeSuave)
                        .frame(height: 4).padding(.horizontal, 15)
                }
        } else if tema.esTicket {
            padding(.horizontal, 15)
                .padding(.vertical, 13)
                .frame(maxWidth: .infinity, alignment: .leading)
                .overlay(alignment: .bottom) { PerforacionTicket(color: tema.linea.opacity(0.48)).padding(.horizontal, 14) }
        } else if tema.esArcade {
            padding(.horizontal, 16)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .overlay(alignment: .bottom) { tema.linea.opacity(0.45).frame(height: 1).padding(.horizontal, 16) }
        } else if tema.esDiario {
            padding(.horizontal, 16)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .overlay(alignment: .bottom) { tema.paletaDiario.regla.frame(height: 1).padding(.horizontal, 16) }
        } else {
            filaTema(tema)
        }
    }
}

#Preview("Ajustes") {
    AjustesView(vm: RubikViewModel())
        .environmentObject(CuentaViewModel())
}
