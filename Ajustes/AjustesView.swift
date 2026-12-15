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
                if temaApp.esTerminal {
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
            .background(temaApp.fondo)
            .foregroundStyle(temaApp.texto)
            .navigationTitle("Ajustes")
            .navigationBarTitleDisplayMode(.large)
            .toolbar(temaApp.esTerminal ? .hidden : .automatic, for: .navigationBar)
            .safeAreaInset(edge: .top, spacing: 0) {
                if temaApp.esTerminal { PestanaTerminal(titulo: Text("Ajustes")) {} }
            }
            .tint(temaApp.acento)
            .toolbarBackground(temaApp.fondo, for: .navigationBar)
            .toolbarColorScheme(temaApp.colorScheme, for: .navigationBar)
        }
        .sheet(isPresented: $mostrarSelectorTema) {
            TemaSelectorView(diseno: disenoApp)
        }
        .pantallaOHoja(presentada: $mostrarCuenta, pantallaCompleta: disenoApp == .terminal) {
            CuentaView(diseno: disenoApp)
        }
        .hojaTerminal(presentada: $mostrarExportador, tema: temaApp) {
            ExportarTiemposView(vm: vm, diseno: disenoApp)
        }
        .hojaTerminal(presentada: $mostrarImportador, tema: temaApp) {
            ImportarTiemposView(vm: vm, diseno: disenoApp)
        }
        .hojaTerminal(presentada: $mostrarRestablecer, tema: temaApp) {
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

    @ViewBuilder
    private var secciones: some View {
        SeccionAjustes(titulo: "CUENTA", acento: temaApp.acento, separacion: 8) {
            Button { mostrarCuenta = true } label: {
                if temaApp.esTerminal {
                    filaCuentaTerminal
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
        } else {
            filaTema(tema)
        }
    }
}

#Preview("Ajustes") {
    AjustesView(vm: RubikViewModel())
        .environmentObject(CuentaViewModel())
}
