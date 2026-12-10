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
            List {
                Section("CUENTA") {
                    Button { mostrarCuenta = true } label: {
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
                AcercaDeSeccion(version: AjustesInformacionApp.version) {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        idiomaElegido = .sistema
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
            }
            .listStyle(.insetGrouped)
            // Renueva las filas nativas para actualizar también los separadores.
            .id(temaApp)
            .scrollContentBackground(.hidden)
            .background(temaApp.fondo)
            .foregroundStyle(temaApp.texto)
            .navigationTitle("Ajustes")
            .navigationBarTitleDisplayMode(.large)
            .tint(temaApp.acento)
            .toolbarBackground(temaApp.fondo, for: .navigationBar)
            .toolbarColorScheme(temaApp.colorScheme, for: .navigationBar)
        }
        .sheet(isPresented: $mostrarSelectorTema) {
            TemaSelectorView(diseno: disenoApp)
        }
        .sheet(isPresented: $mostrarCuenta) {
            CuentaView()
        }
        .sheet(isPresented: $mostrarExportador) {
            ExportarTiemposView(vm: vm)
        }
        .sheet(isPresented: $mostrarImportador) {
            ImportarTiemposView(vm: vm)
        }
    }
}

#Preview("Ajustes") {
    AjustesView(vm: RubikViewModel())
        .environmentObject(CuentaViewModel())
}
